class_name CoinIcon
extends Control
## A placeholder coin, drawn with smooth edges so it stays sharp at any screen size.

## Sizes as fractions of the coin's radius.
const FACE_RATIO: float = 0.76
const SHINE_RATIO: float = 0.52
const SHINE_WIDTH_RATIO: float = 0.14
const SHINE_POINTS: int = 16

@export var rim_color: Color = Color.WHITE
@export var face_color: Color = Color.WHITE
@export var shine_color: Color = Color.WHITE


func _draw() -> void:
	var centre: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5
	draw_circle(centre, radius, rim_color, true, -1.0, true)
	draw_circle(centre, radius * FACE_RATIO, face_color, true, -1.0, true)
	var width: float = radius * SHINE_WIDTH_RATIO
	draw_arc(centre, radius * SHINE_RATIO, PI, PI * 1.5, SHINE_POINTS, shine_color, width, true)
