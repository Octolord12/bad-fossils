class_name TouchPad
extends Node2D
## On-screen buttons for phones and tablets. Shows up after the first touch.

# Each on-screen button: what it does, where it is, how big, and its label.
const LAYOUT := [
	[Pad.LEFT, Vector2(48, 300), 30, "<"], [Pad.RIGHT, Vector2(122, 300), 30, ">"], [Pad.DODGE, Vector2(85, 242), 23, "Dodge"],
	[Pad.JUMP, Vector2(592, 236), 25, "Jump"], [Pad.LIGHT, Vector2(528, 252), 27, "Bite"],
	[Pad.HEAVY, Vector2(592, 304), 29, "Heavy"], [Pad.POUNCE, Vector2(526, 318), 25, "Leap"], [Pad.ROAR, Vector2(466, 314), 22, "Roar"],
	[Pad.THROW, Vector2(464, 260), 22, "Throw"],
]
# Fingers touching the screen, the buttons they add up to, and whether touch has been used.
var fingers := {}
var bits := 0
var seen := false
var font: Font

# Tracks fingers as they touch, slide and lift.
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		seen = true
		if e.pressed: fingers[e.index] = e.position
		else: fingers.erase(e.index)
		_update()
	elif e is InputEventScreenDrag:
		fingers[e.index] = e.position
		_update()

# Each finger presses the nearest button, with a little room for near misses.
func _update() -> void:
	bits = 0
	for p in fingers.values():
		var best := 0
		var near := 1.35
		for b in LAYOUT:
			var d: float = p.distance_to(b[1]) / b[2]
			if d < near:
				near = d
				best = b[0]
		bits |= best
	queue_redraw()

# Draws the round buttons, brighter while pressed.
func _draw() -> void:
	for b in LAYOUT:
		var on: bool = bits & b[0] != 0
		draw_circle(b[1], b[2], Color(1, 0.96, 0.85, 0.5 if on else 0.2))
		draw_arc(b[1], b[2], 0, TAU, 28, Color(1, 0.96, 0.85, 0.75), 2.0)
		var fs := 16 if b[3].length() == 1 else 8
		var w := font.get_string_size(b[3], 0, -1, fs).x
		draw_string(font, b[1] + Vector2(-w / 2, fs * 0.4), b[3], 0, -1, fs, Color("fff6e0"))
