class_name Pad
## Turns keyboards, gamepads and touch into one number per tick.
## Fighters only ever see that number, which is also what online play would send.

const LEFT := 1
const RIGHT := 2
const JUMP := 4
const DODGE := 8
const LIGHT := 16
const HEAVY := 32
const POUNCE := 64
const ROAR := 128
const THROW := 256

const KEYS := [
	{KEY_A: LEFT, KEY_D: RIGHT, KEY_W: JUMP, KEY_S: DODGE, KEY_F: LIGHT, KEY_G: HEAVY, KEY_H: POUNCE, KEY_R: ROAR, KEY_E: THROW},
	{KEY_LEFT: LEFT, KEY_RIGHT: RIGHT, KEY_UP: JUMP, KEY_DOWN: DODGE, KEY_J: LIGHT, KEY_K: HEAVY, KEY_L: POUNCE, KEY_I: ROAR, KEY_U: THROW},
]
const BUTTONS := {
	JOY_BUTTON_DPAD_LEFT: LEFT, JOY_BUTTON_DPAD_RIGHT: RIGHT, JOY_BUTTON_A: JUMP, JOY_BUTTON_B: DODGE,
	JOY_BUTTON_X: LIGHT, JOY_BUTTON_Y: HEAVY, JOY_BUTTON_RIGHT_SHOULDER: POUNCE, JOY_BUTTON_LEFT_SHOULDER: ROAR,
}

static func read(player: int) -> int:
	var bits := 0
	for k in KEYS[player]:
		if Input.is_physical_key_pressed(k):
			bits |= KEYS[player][k]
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
