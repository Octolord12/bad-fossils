extends RefCounted
## The settings screen: how loud, how much the screen shakes, full screen, and which keys each
## player uses. It opens from the title and from the pause menu. game is main.gd.

const SAVE := "user://settings.cfg"
## Every move, in the order the keys pages list them.
const MOVES := [[Pad.LEFT, "Left"], [Pad.RIGHT, "Right"], [Pad.JUMP, "Jump"], [Pad.DODGE, "Dodge"], [Pad.LIGHT, "Bite"], [Pad.HEAVY, "Heavy"], [Pad.POUNCE, "Leap"], [Pad.ROAR, "Roar"], [Pad.THROW, "Throw"]]
# These already do something everywhere in the game, so they can't be a move.
const TAKEN := [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_M, KEY_1, KEY_2, KEY_3, KEY_4]
const SHAKES := ["Off", "Half", "Full"]
const LEADS := ["None", "Player 1", "Player 2"]
const LEAD := 2          # extra bones that player starts with

var game
var from := "menu"        # the screen to go back to
var page := -1            # -1 for the main page, otherwise whose keys are showing
var waiting := false      # the next key pressed becomes the highlighted move
var note := ""
var rounds := Tuning.ROUNDS_TO_WIN     # how many rounds win a match. Online and one-round modes ignore it.
var lead := 0             # who gets a head start with two players: a spot in LEADS
var shakes := 2           # how much the screen shakes: a spot in SHAKES

func _init(g) -> void:
	game = g
	var f := ConfigFile.new()
	if f.load(SAVE) != OK: return
	shakes = clampi(f.get_value("look", "shake", 2), 0, 2)
	rounds = clampi(f.get_value("match", "rounds", rounds), 1, 3)
	lead = clampi(f.get_value("match", "lead", 0), 0, 2)
	for p in 2:
		# A key saved wrong, twice or not at all would leave a move with no button, so check them all.
		var saved: Dictionary = f.get_value("keys", "player%d" % p, {})
		if saved.size() == MOVES.size() and MOVES.all(func(m): return saved.values().has(m[0])): Pad.keys[p] = saved
	if Pad.keys[0].keys().any(func(k): return Pad.keys[1].has(k)): Pad.reset()

func _save() -> void:
	var f := ConfigFile.new()
	f.set_value("look", "shake", shakes)
	f.set_value("match", "rounds", rounds)
	f.set_value("match", "lead", lead)
	for p in 2: f.set_value("keys", "player%d" % p, Pad.keys[p])
	f.save(SAVE)

func open(where: String) -> void:
	from = where
	_turn(-1)
	game.mode = "settings"

# Shows another page, with its first button highlighted.
func _turn(to: int, at := 0) -> void:
	page = to
	waiting = false
	note = ""
	game.pick = at

func back() -> void:
	if waiting: waiting = false
	elif page >= 0: _turn(-1, _items().find("keys%d" % page))
	else:
		game.mode = from
		game.pick = 5 if from == "menu" else 1

## How far the screen is allowed to shake.
func shake() -> float:
	return shakes / 2.0

## With two players on one keyboard, the one who needs it can start with more bones.
func apply() -> void:
	if lead == 0 or game.vs_cpu or game.online or game.demo or not game.rules.allowed(): return
	var f: Fighter = game.fighters[lead - 1]
	f.bones += LEAD
	for i in 3:
		if f.bones >= Tuning.SIZE_AT[i]: f.size = i

# The rows of the main page. Phones have no keys, and always fill the screen.
func _items() -> Array:
	return ["music", "effects", "shake", "rounds"] + ([] if game.phone else ["lead", "full", "keys0", "keys1"]) + ["back"]

func _is_full() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

func choose(i: int) -> void:
	if page >= 0:
		if waiting: waiting = false
		elif i < MOVES.size():
			waiting = true
			note = ""
		elif i == MOVES.size(): back()
		else:
			Pad.reset()
			note = "Both players are back to the usual keys"
			_save()
		return
	match _items()[i]:
		"keys0": _turn(0)
		"keys1": _turn(1)
		"back": back()
		_: _change(i, 1, true)

# Steps a setting up or down. Choosing it with a click or Enter goes round and round.
func _change(i: int, by: int, around := false) -> void:
	match _items()[i]:
		"music": Sfx.set_loud(_step(Sfx.music_loud, by, Sfx.LOUDEST, around), Sfx.fx_loud)
		"effects": Sfx.set_loud(Sfx.music_loud, _step(Sfx.fx_loud, by, Sfx.LOUDEST, around))
		"shake":
			shakes = _step(shakes, by, 2, around)
			game.shake = 9.0
			_save()
		"rounds":
			rounds = _step(rounds - 1, by, 2, around) + 1
			_save()
		"lead":
			lead = _step(lead, by, 2, around)
			_save()
		"full": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if _is_full() else DisplayServer.WINDOW_MODE_FULLSCREEN)
	Sfx.play("select", 1.4)

func _step(now: int, by: int, top: int, around: bool) -> int:
	return posmod(now + by, top + 1) if around else clampi(now + by, 0, top)

## A key or gamepad button while this screen is open. True when it was used up here.
func key(code: int, joy: int) -> bool:
	if waiting:
		if code == KEY_ESCAPE or code < 0: waiting = false
		elif code in TAKEN: note = "That key is already busy. Try another"
		else: _give(code)
		return true
	if page >= 0 or game.pick >= _items().size() or _items()[game.pick] in ["keys0", "keys1", "back"]: return false
	var by := 0
	if code in [KEY_LEFT, KEY_A] or joy == JOY_BUTTON_DPAD_LEFT: by = -1
	if code in [KEY_RIGHT, KEY_D] or joy == JOY_BUTTON_DPAD_RIGHT: by = 1
	if by != 0: _change(game.pick, by)
	return by != 0

# Gives the highlighted move a new key. If another move had that key, the two swap.
func _give(code: int) -> void:
	var move: int = MOVES[game.pick][0]
	var old: int = Pad.key_of(page, move)
	waiting = false
	Sfx.play("grow")
	for p in 2:
		if Pad.keys[p].has(code) and code != old:
			var other: int = Pad.keys[p][code]
			Pad.keys[p].erase(code)
			Pad.keys[p][old] = other
			note = "Swapped with player %d's %s" % [p + 1, str(MOVES.filter(func(m): return m[0] == other)[0][1]).to_lower()]
			if p != page: Pad.keys[page].erase(old)
			Pad.keys[page][code] = move
			_save()
			return
	Pad.keys[page].erase(old)
	Pad.keys[page][code] = move
	_save()

func paint(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 640, 360), Color(0.11, 0.06, 0.15, 0.88))
	game._text(c, "Settings" if page < 0 else "Player %d keys" % (page + 1), Vector2(320, 44), 32, game.CREAM, 1)
	if page >= 0:
		for i in MOVES.size():
			_row(c, Rect2(24 + int(i / 5.0) * 300, 66 + i % 5 * 42, 292, 32), MOVES[i][1], "Press a key" if waiting and game.pick == i else Pad.key_label(page, MOVES[i][0]), i)
		game._button(c, Rect2(20, 318, 120, 28), "Back", game.pick == MOVES.size())
		game._button(c, Rect2(152, 318, 150, 28), "Reset keys", game.pick == MOVES.size() + 1)
		var say := note
		if say == "": say = "Esc cancels" if waiting else "Pick a move, then press its new key"
		game._text(c, say, Vector2(320, 294), 16, game.HOT, 1, game.font)
		return
	var items := _items()
	for i in items.size() - 1:
		var r := Rect2(120, 56 + i * 32, 400, 28)
		match items[i]:
			"music": _row(c, r, "Music", "", i, Sfx.music_loud)
			"effects": _row(c, r, "Effects", "", i, Sfx.fx_loud)
			"shake": _row(c, r, "Screen shake", SHAKES[shakes], i)
			"rounds": _row(c, r, "Rounds to win", str(rounds), i)
			"lead": _row(c, r, "Head start", LEADS[lead], i)
			"full": _row(c, r, "Full screen", "On" if _is_full() else "Off", i)
			_: _row(c, r, "Player %s keys" % ("1" if items[i] == "keys0" else "2"), "Change", i)
	game._button(c, Rect2(20, 318, 120, 28), "Back", game.pick == items.size() - 1)
	var tip := "Muted. M turns the sound back on" if Sfx.muted else ("Tap to change" if game.phone else "Left and right to change")
	if not Sfx.muted and items[game.pick] == "lead": tip = "Two players only: %d more bones" % LEAD
	game._text(c, tip, Vector2(620, 338), 16, game.HOT if Sfx.muted else game.CREAM, 2, game.font)

# One wide button: the name on the left, and what it is set to on the right. A loudness shows as bars.
func _row(c: CanvasItem, r: Rect2, label: String, value: String, i: int, loud := -1) -> void:
	var on: bool = game.pick == i
	game._button(c, r, "", on)
	var ink: Color = game.DARK if on else game.CREAM
	var y := r.position.y + (r.size.y + 14.0) * 0.5
	game._plain(c, label, Vector2(r.position.x + 12, y), ink)
	if loud < 0:
		game._plain(c, value, Vector2(r.end.x - 12 - game.bold.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, y), ink)
		return
	for k in Sfx.LOUDEST:
		c.draw_rect(Rect2(r.end.x - 12 - (Sfx.LOUDEST - k) * 16, r.position.y + 7, 12, 14), Color(ink, 1.0 if k < loud else 0.25))
