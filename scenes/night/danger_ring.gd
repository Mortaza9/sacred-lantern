class_name DangerRing
extends Node2D
## The pulsing ring around a ship that fills as its danger rises, then ripples and swings
## once the danger is high. Shape and motion carry the meaning, so it reads without colour.

## Points along the filled arc.
const ARC_SEGMENTS: int = 64
## The fill starts at the top of the ring and grows clockwise.
const START_ANGLE: float = -PI * 0.5

@export var fill_color: Color = Color.WHITE
@export var track_color: Color = Color(1.0, 1.0, 1.0, 0.25)

var _balance: Balance
var _radius: float = 0.0
var _fill: float = 0.0
var _wobbling: bool = false
var _time_s: float = 0.0
var _points: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	_points.resize(ARC_SEGMENTS + 1)
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_time_s += delta
	var pulse: float = sin(_time_s * TAU * _balance.ring_pulse_hz)
	scale = Vector2.ONE * (1.0 + pulse * _balance.ring_pulse_scale)
	var swing: float = 0.0
	if _wobbling:
		var phase: float = sin(_time_s * TAU * _balance.ring_wobble_hz)
		swing = deg_to_rad(_balance.ring_wobble_deg) * phase
	# Set in world terms, so the ring does not turn with the ship.
	global_rotation = swing
	queue_redraw()


func _draw() -> void:
	if _balance == null:
		return
	var track_width: float = _balance.ring_track_width_px
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, ARC_SEGMENTS, track_color, track_width, true)
	var ripple: float = _balance.ring_wave_px if _wobbling else 0.0
	var drift: float = _time_s * TAU * _balance.ring_wobble_hz
	for i: int in ARC_SEGMENTS + 1:
		var angle: float = START_ANGLE + TAU * _fill * float(i) / float(ARC_SEGMENTS)
		var wave: float = sin(angle * _balance.ring_wave_count - drift)
		_points[i] = Vector2.from_angle(angle) * (_radius + ripple * wave)
	draw_polyline(_points, fill_color, _balance.ring_fill_width_px, true)


## Sizes the ring for its ship. Call after adding it to the tree.
func setup(radius_px: float, b: Balance) -> void:
	_balance = b
	_radius = radius_px


## Shows the ring filled to match the danger. An empty meter hides it.
func set_danger(value: float) -> void:
	_fill = clampf(value / NightRules.DANGER_MAX, 0.0, 1.0)
	_wobbling = value > _balance.danger_wobble_threshold
	var shown: bool = value > 0.0
	if shown != visible:
		visible = shown
		set_process(shown)


## Stops the pulse and spreads the ring outwards like a splash while it fades. progress goes
## from 0 to 1, where the ring is gone.
func burst(progress: float) -> void:
	set_process(false)
	scale = Vector2.ONE * lerpf(1.0, _balance.wreck_splash_scale, progress)
	modulate.a = 1.0 - progress
	visible = progress < 1.0


func is_wobbling() -> bool:
	return _wobbling
