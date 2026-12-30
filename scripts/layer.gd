class_name PaintLayer
extends Node2D
## A blank layer that asks someone else to paint it.

# The function that does the drawing, handed over by main.gd.
var paint: Callable
# A layer that rarely changes names what it shows here. It is painted again only when that changes.
var shows: Callable
var shown = null

# The game moves 60 times a second, so painting more often than that would be the same picture.
func _physics_process(_d: float) -> void:
	if shows.is_valid():
		var now = shows.call()
		if now == shown: return
		shown = now
	queue_redraw()

# Draw by calling that function.
func _draw() -> void:
	paint.call(self)
