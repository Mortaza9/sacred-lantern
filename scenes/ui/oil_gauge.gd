class_name OilGauge
extends Control
## The oil left in the tank: a drop beside a level bar. It pulses when oil is low, and the
## drop turns hollow and struck through when it is gone, so it reads without colour.

## Drop outline around the drop's centre, as fractions of the control's height.
const DROP_TIP_Y: float = -0.46
const DROP_BULB_Y: float = 0.14
const DROP_RADIUS: float = 0.29
const DROP_POINTS: int = 24
## Sizes as fractions of the control's height.
const TANK_HEIGHT_RATIO: float = 0.46
const GAP_RATIO: float = 0.18
const EDGE_RATIO: float = 0.05
const STRIKE_RATIO: float = 0.09

@export var oil_color: Color = Color.WHITE
@export var empty_color: Color = Color.WHITE
@export var outline_color: Color = Color.BLACK

@export var track_style: StyleBox
@export var fill_style: StyleBox

var _balance: Balance
## Oil left as a share of the tank, from 0 to 1.
var _fraction: float = 1.0
var _time_s: float = 0.0
## The drop, and the same points closed into a line.
var _drop: PackedVector2Array = PackedVector2Array()
var _drop_line: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	set_process(false)
	resized.connect(_build_drop)
	_build_drop()


func _process(delta: float) -> void:
	_time_s += delta
	queue_redraw()


func _draw() -> void:
	if _balance == null:
		return
	var swell: float = _pulse_scale()
	draw_set_transform(size * 0.5 * (1.0 - swell), 0.0, Vector2.ONE * swell)
	_draw_drop()
	_draw_tank()


## Call before set_oil().
func setup(b: Balance) -> void:
	_balance = b
	_show_fraction(1.0)


## Redraws only when the level changes, as the night calls this every physics step.
func set_oil(value: float) -> void:
	var fraction: float = clampf(value / _balance.tank_size, 0.0, 1.0)
	if fraction != _fraction:
		_show_fraction(fraction)


func _show_fraction(fraction: float) -> void:
	_fraction = fraction
	var low: bool = is_low()
	if low != is_processing():
		_time_s = 0.0
		set_process(low)
	queue_redraw()


## Running low, but not yet empty.
func is_low() -> bool:
	return _fraction > 0.0 and _fraction <= _balance.oil_low_ratio


func is_empty() -> bool:
	return _fraction <= 0.0


func _pulse_scale() -> float:
	if not is_low():
		return 1.0
	var beat: float = 0.5 - 0.5 * cos(_time_s * TAU * _balance.oil_low_pulse_hz)
	return 1.0 + beat * _balance.oil_low_pulse_scale


func _draw_drop() -> void:
	var edge: float = size.y * EDGE_RATIO
	if not is_empty():
		draw_colored_polygon(_drop, oil_color)
		draw_polyline(_drop_line, outline_color, edge, true)
		return
	draw_polyline(_drop_line, outline_color, edge * 3.0, true)
	draw_polyline(_drop_line, empty_color, edge, true)
	var reach: Vector2 = Vector2.ONE * size.y * DROP_RADIUS * 1.3
	var centre: Vector2 = Vector2(size.y * 0.5, size.y * (0.5 + DROP_BULB_Y * 0.5))
	var width: float = size.y * STRIKE_RATIO
	draw_line(centre - reach, centre + reach, outline_color, width * 1.8, true)
	draw_line(centre - reach, centre + reach, empty_color, width, true)


## The bar fills from the left. The drop sits in a square at the left of the control.
func _draw_tank() -> void:
	var left: float = size.y * (1.0 + GAP_RATIO)
	var height: float = size.y * TANK_HEIGHT_RATIO
	var tank: Rect2 = Rect2(left, (size.y - height) * 0.5, size.x - left, height)
	draw_style_box(track_style, tank)
	if is_empty():
		return
	var inner: Rect2 = tank.grow(-size.y * EDGE_RATIO * 1.6)
	inner.size.x = maxf(inner.size.x * _fraction, inner.size.y * 0.5)
	draw_style_box(fill_style, inner)


## A round bulb with straight sides running up to a point.
func _build_drop() -> void:
	var radius: float = size.y * DROP_RADIUS
	var bulb: Vector2 = Vector2(size.y * 0.5, size.y * (0.5 + DROP_BULB_Y))
	var tip: Vector2 = Vector2(size.y * 0.5, size.y * (0.5 + DROP_TIP_Y))
	# Where the sides leave the circle, measured from straight up.
	var side: float = acos(clampf(radius / (bulb.y - tip.y), 0.0, 1.0))
	_drop.clear()
	_drop.append(tip)
	for i: int in DROP_POINTS + 1:
		var angle: float = lerpf(side, TAU - side, float(i) / float(DROP_POINTS))
		_drop.append(bulb + Vector2.UP.rotated(angle) * radius)
	_drop_line = _drop.duplicate()
	_drop_line.append(tip)
	queue_redraw()
