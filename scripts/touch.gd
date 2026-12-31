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
	# All the discs, then all the rims, then the labels, so the graphics chip gets few batches.
	for b in LAYOUT: Maps.dot(self, b[1], b[2], Color(1, 0.96, 0.85, 0.5 if bits & b[0] != 0 else 0.2))
	for b in LAYOUT:
		for i in 28:
			var one := Vector2.from_angle(TAU * i / 28.0)
			var two := Vector2.from_angle(TAU * (i + 1) / 28.0)
			Maps.shape(self, [b[1] + one * (b[2] - 1), b[1] + one * (b[2] + 1), b[1] + two * (b[2] + 1), b[1] + two * (b[2] - 1)], Color(1, 0.96, 0.85, 0.75))
	for b in LAYOUT:
		var w := font.get_string_size(b[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string_outline(font, b[1] + Vector2(-w / 2, 6), b[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color("1c1026"))
		draw_string(font, b[1] + Vector2(-w / 2, 6), b[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("fff6e0"))
