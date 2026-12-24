class_name Net
extends Node
## Online play. Both games run the same fight and only send each other their buttons.
## A tick runs once both players' buttons for it have arrived.

const RELAY := "wss://bad-dinos-relay.virajrpoddar.workers.dev"
const DELAY := 8        # ticks between pressing and acting, which hides the trip over the internet
const BATCH := 3        # ticks sent per message, to stay well inside the relay's free limits
const NEXT := 512       # sent along with the buttons: ready for the next round
const GIVE_UP := 10000  # milliseconds of silence before the match is called off

signal started(seed_value: int)
signal failed(why: String)

var ws: WebSocketPeer
var side := 0            # 0 made the room, 1 joined it
var code := ""
var their_pick := -1
var their_map := 0       # only the player who made the room sends this
var tick := 0            # next tick to run
var mine := {}           # tick -> buttons
var theirs := {}
var my_hash := {}
var their_hash := {}
var _out := []
var _sampled := 0
var _received := 0
var _heard := 0

func open(room: String, create: bool) -> void:
	close()
	code = room
	side = 0 if create else 1
	ws = WebSocketPeer.new()
	var base := OS.get_environment("DINO_RELAY")
	if base == "": base = RELAY
	if ws.connect_to_url("%s/room/%s%s" % [base, room, "?create" if create else ""]) != OK:
		_fail("Can't reach the server")

func close() -> void:
	if ws: ws.close()
	ws = null
	their_pick = -1
	their_map = 0

## Called when both have picked, and again for nothing else: a rematch keeps counting.
func begin() -> void:
	tick = 0
	mine.clear()
	theirs.clear()
	my_hash.clear()
	their_hash.clear()
	_out.clear()
	for i in DELAY:
		mine[i] = 0
		theirs[i] = 0
	_sampled = DELAY
	_received = DELAY
	_heard = Time.get_ticks_msec()

func send(msg: Dictionary) -> void:
	if ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(msg))

## Books this frame's buttons for a little in the future and sends them off.
func sample(bits: int) -> void:
	while _sampled <= tick + DELAY:
		mine[_sampled] = bits
		_out.append(bits)
		_sampled += 1
	if _out.size() >= BATCH:
		var msg := {t = "in", b = _out}
		if not my_hash.is_empty():
			var last: int = my_hash.keys().max()
			msg.h = [last, my_hash[last]]
		send(msg)
		_out = []

func ready_to_run() -> bool:
	return mine.has(tick) and theirs.has(tick)

func behind() -> bool:
	return _received - tick > DELAY + BATCH

func silent() -> bool:
	return Time.get_ticks_msec() - _heard > GIVE_UP

## Both games note what they see once a second. A difference means they've drifted apart.
func check(state: int) -> bool:
	if tick % 60 == 0: my_hash[tick] = state
	for t in their_hash:
		if my_hash.has(t) and my_hash[t] != their_hash[t]: return false
	return true

func poll() -> void:
	if not ws: return
	ws.poll()
	while ws and ws.get_available_packet_count() > 0:
		var msg = JSON.parse_string(ws.get_packet().get_string_from_utf8())
		if msg is Dictionary: _take(msg)
	if ws and ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		# A refusal can arrive as the reason for closing, with the message itself lost.
		var why := ws.get_close_reason()
		if why in ["nobody", "full", "taken", "left"]: _take({t = why})
		else: _fail("Lost the connection")

func _take(msg: Dictionary) -> void:
	_heard = Time.get_ticks_msec()
	match msg.get("t", ""):
		"start": started.emit(int(msg.seed))
		"pick":
			their_pick = clampi(int(msg.d), 0, Tuning.DINOS.size() - 1)
			their_map = clampi(int(msg.get("m", 0)), 0, Maps.LIST.size() - 1)
		"in":
			for b in msg.b:
				theirs[_received] = int(b)
				_received += 1
			if msg.has("h"): their_hash[int(msg.h[0])] = int(msg.h[1])
		"left": _fail("The other player left")
		"nobody": _fail("No room with that code")
		"full": _fail("That room is full")
		"taken": _fail("Code in use, try again")

func _fail(why: String) -> void:
	close()
	failed.emit(why)
