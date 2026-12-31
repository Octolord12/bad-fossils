class_name Net
extends Node
## Online play. Both games run the same fight and only send each other their buttons.
## A tick runs once both players' buttons for it have arrived.

# Settings: the server address and how buttons are packaged and timed.
const Rules := preload("res://scripts/rules.gd")
const RELAY := "wss://bad-dinos-relay.virajrpoddar.workers.dev"
const DELAY := 8        # ticks between pressing and acting, which hides the trip over the internet
const BATCH := 3        # ticks sent per message, to stay well inside the relay's free limits
const NEXT := 512       # sent along with the buttons: ready for the next round
const VERSION := 3      # raise this whenever a change would make two games play out differently
const GIVE_UP := 10000  # milliseconds of silence before the match is called off

# Messages this file sends to the rest of the game.
signal started(seed_value: int)
signal failed(why: String)
signal said(n: int)

# The connection, which side you are, and the buttons collected from both players.
var ws: WebSocketPeer
var side := 0            # 0 made the room, 1 joined it
var code := ""
var their_pick := -1
var their_map := 0       # only the player who made the room sends this, and the match rule
var their_rule := 0
var tick := 0            # next tick to run
var mine := {}           # tick -> buttons
var theirs := {}
var my_hash := {}
var their_hash := {}
var _out := []
var _sampled := 0
var _received := 0
var _heard := 0

# Connects to a room on the server, either creating it or joining it.
func open(room: String, create: bool) -> void:
	close()
	code = room
	side = 0 if create else 1
	ws = WebSocketPeer.new()
	var base := OS.get_environment("DINO_RELAY")
	if base == "": base = RELAY
	if ws.connect_to_url("%s/room/%s%s" % [base, room, "?create" if create else ""]) != OK:
		_fail("Can't reach the server")

# Hangs up and forgets the other player's choices.
func close() -> void:
	if ws: ws.close()
	ws = null
	their_pick = -1
	their_map = 0
	their_rule = 0

# Empties the button records and starts counting ticks from zero.
## Called when both have picked, and again for nothing else: a rematch keeps counting.
func begin() -> void:
	tick = 0
	mine.clear()
	theirs.clear()
	my_hash.clear()
	their_hash.clear()
	_out.clear()
	# The first few ticks have no buttons, which creates the small input delay.
	for i in DELAY:
		mine[i] = 0
		theirs[i] = 0
	_sampled = DELAY
	_received = DELAY
	_heard = Time.get_ticks_msec()

# Sends one message as text.
func send(msg: Dictionary) -> void:
	if ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(msg))

## Books this frame's buttons for a little in the future and sends them off.
func sample(bits: int) -> void:
	# Store a button reading for each upcoming tick.
	while _sampled <= tick + DELAY:
		mine[_sampled] = bits
		_out.append(bits)
		_sampled += 1
	# Send them in small groups, with a fingerprint of the game attached.
	if _out.size() >= BATCH:
		var msg := {t = "in", b = _out}
		if not my_hash.is_empty():
			var last: int = my_hash.keys().max()
			msg.h = [last, my_hash[last]]
		send(msg)
		_out = []

# True when both players' buttons for the next tick are here.
func ready_to_run() -> bool:
	return mine.has(tick) and theirs.has(tick)

# True when the other player is well ahead and we should catch up.
func behind() -> bool:
	return _received - tick > DELAY + BATCH

# True when nothing has arrived for too long.
func silent() -> bool:
	return Time.get_ticks_msec() - _heard > GIVE_UP

## Both games note what they see once a second. A difference means they've drifted apart.
func check(state: int) -> bool:
	if tick % 60 == 0: my_hash[tick] = state
	for t in their_hash:
		if my_hash.has(t) and my_hash[t] != their_hash[t]: return false
	return true

# Called every tick: read incoming messages and notice a dropped connection.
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

# Handles one message according to its type.
func _take(msg: Dictionary) -> void:
	_heard = Time.get_ticks_msec()
	match msg.get("t", ""):
		"start": started.emit(int(msg.seed))
		"pick":
			# Two versions of the game would drift apart mid-fight, so say so now instead.
			var other := int(msg.get("v", 1))
			if other != VERSION:
				send({t = "old", v = VERSION})
				_fail("Your rival's game is older. Ask them to refresh" if other < VERSION else "Your game is older. Refresh the page")
				return
			their_pick = clampi(int(msg.d), 0, Tuning.DINOS.size() - 1)
			their_map = clampi(int(msg.get("m", 0)), 0, Maps.LIST.size() - 1)
			their_rule = Rules.checked(int(msg.get("r", 0)))
		"in":
			for b in msg.b:
				theirs[_received] = int(b)
				_received += 1
			if msg.has("h"): their_hash[int(msg.h[0])] = int(msg.h[1])
		"old": _fail("Your rival's game is older. Ask them to refresh" if int(msg.v) < VERSION else "Your game is older. Refresh the page")
		"say":
			if msg.get("n") is float: said.emit(int(msg.n))
		"left": _fail("The other player left")
		"nobody": _fail("No room with that code")
		"full": _fail("That room is full")
		"taken": _fail("Code in use, try again")

# Gives up on the match and reports why.
func _fail(why: String) -> void:
	close()
	failed.emit(why)
