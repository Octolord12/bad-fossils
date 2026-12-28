class_name PaintLayer
extends Node2D
## A blank layer that asks someone else to paint it every frame.

# The function that does the drawing, handed over by main.gd.
var paint: Callable

# Ask Godot to redraw every frame.
func _process(_d: float) -> void:
	queue_redraw()

# Draw by calling that function.
func _draw() -> void:
	paint.call(self)
