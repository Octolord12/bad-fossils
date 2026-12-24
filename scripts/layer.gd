class_name PaintLayer
extends Node2D
## A blank layer that asks someone else to paint it every frame.

var paint: Callable

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	paint.call(self)
