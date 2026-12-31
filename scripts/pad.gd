class_name Pad
## Turns keyboards, gamepads and touch into one number per tick.
## Fighters only ever see that number, which is also what online play would send.

# Each button is a power of two, so any combination adds up to one unique number.
const LEFT := 1
const RIGHT := 2
const JUMP := 4
const DODGE := 8
const LIGHT := 16
const HEAVY := 32
const POUNCE := 64
const ROAR := 128
const THROW := 256

# The usual keys for player 1, then player 2.
const KEYS := [
	{KEY_A: LEFT, KEY_D: RIGHT, KEY_W: JUMP, KEY_S: DODGE, KEY_F: LIGHT, KEY_G: HEAVY, KEY_H: POUNCE, KEY_R: ROAR, KEY_E: THROW},
	{KEY_LEFT: LEFT, KEY_RIGHT: RIGHT, KEY_UP: JUMP, KEY_DOWN: DODGE, KEY_J: LIGHT, KEY_K: HEAVY, KEY_L: POUNCE, KEY_I: ROAR, KEY_U: THROW},
]
# The keys in use now. The settings screen can change them.
static var keys: Array = KEYS.duplicate(true)

static func reset() -> void:
	keys = KEYS.duplicate(true)

# Which key a player presses for a move.
static func key_of(player: int, move: int) -> int:
	for k in keys[player]:
		if keys[player][k] == move: return k
	return KEY_NONE

const SHORT := {KEY_BACKSPACE: "Back", KEY_CAPSLOCK: "Caps", KEY_PAGEUP: "PgUp", KEY_PAGEDOWN: "PgDn"}

# Whether each player last touched a gamepad, so hints can name its buttons instead of keys.
static var on_pad := [false, false]
static var names := [PAD_NAMES, PAD_NAMES]
const PAD_NAMES := {LEFT: "<", RIGHT: ">", JUMP: "A", DODGE: "B", LIGHT: "X", HEAVY: "Y", POUNCE: "RB", ROAR: "LB", THROW: "RT"}
const SONY_NAMES := {LEFT: "<", RIGHT: ">", JUMP: "Cross", DODGE: "Circle", LIGHT: "Square", HEAVY: "Tri", POUNCE: "R1", ROAR: "L1", THROW: "R2"}

## Notes which kind of controls a player is using.
static func notice(e: InputEvent) -> void:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		var who := Input.get_connected_joypads().find(e.device)
		if (who == 0 or who == 1) and not on_pad[who]:
			on_pad[who] = true
			names[who] = _names_on(Input.get_joy_name(e.device))
	elif e is InputEventKey and e.pressed:
		for p in 2:
			if keys[p].has(e.physical_keycode): on_pad[p] = false

# Buttons go by other names on a PlayStation gamepad.
static func _names_on(kind: String) -> Dictionary:
	kind = kind.to_lower()
	for word in ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony", "054c"]:
		if kind.contains(word): return SONY_NAMES
	return PAD_NAMES

## Shakes every gamepad. power goes from 0 to 1.
static func buzz(power: float) -> void:
	for id in Input.get_connected_joypads():
		Input.start_joy_vibration(id, power * 0.6, power, 0.08 + power * 0.25)

## What a player presses for a move: a gamepad button if they are holding one, otherwise a key.
static func label(player: int, move: int) -> String:
	return names[player][move] if on_pad[player] else key_label(player, move)

## The name of the key for a move, as it is printed on this keyboard.
static func key_label(player: int, move: int) -> String:
	var k := key_of(player, move)
	if k == KEY_LEFT: return "<"
	if k == KEY_RIGHT: return ">"
	var printed := k
	if not OS.has_feature("web"): printed = DisplayServer.keyboard_get_keycode_from_physical(k as Key)
	if printed == 0: printed = k
	if SHORT.has(printed): return SHORT[printed]
	if printed > 32 and printed < 127: return char(printed)     # letters and punctuation, shown as they are
	return OS.get_keycode_string(printed as Key).replace("Kp ", "Pad").left(6)

## Several keys in a row, such as "W A S D".
static func labels(player: int, moves: Array) -> String:
	return " ".join(moves.map(func(m): return label(player, m)))

# Gamepad buttons.
const BUTTONS := {
	JOY_BUTTON_DPAD_LEFT: LEFT, JOY_BUTTON_DPAD_RIGHT: RIGHT, JOY_BUTTON_A: JUMP, JOY_BUTTON_B: DODGE,
	JOY_BUTTON_X: LIGHT, JOY_BUTTON_Y: HEAVY, JOY_BUTTON_RIGHT_SHOULDER: POUNCE, JOY_BUTTON_LEFT_SHOULDER: ROAR,
}

# Returns what a player is holding right now.
static func read(player: int) -> int:
	var bits := 0
	# Keyboard.
	for k in keys[player]:
		if Input.is_physical_key_pressed(k):
			bits |= keys[player][k]
	# Gamepad, if one is plugged in, including the stick and right trigger.
	var pads := Input.get_connected_joypads()
	if player < pads.size():
		var id: int = pads[player]
		for b in BUTTONS:
			if Input.is_joy_button_pressed(id, b):
				bits |= BUTTONS[b]
		var x := Input.get_joy_axis(id, JOY_AXIS_LEFT_X)
		if Input.get_joy_axis(id, JOY_AXIS_TRIGGER_RIGHT) > 0.5: bits |= THROW
		if x < -0.4: bits |= LEFT
		if x > 0.4: bits |= RIGHT
	return bits
