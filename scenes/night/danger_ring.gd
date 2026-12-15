class_name DangerRing
extends Node2D
## The state of the pulsing ring around a ship, which DangerRingView draws. It fills as the
## danger rises, then ripples and swings once the danger is high, so it reads without colour.

var _balance: Balance
var _fill: float = 0.0
var _wobbling: bool = false
var _time_s: float = 0.0


func _ready() -> void:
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


func setup(b: Balance) -> void:
	_balance = b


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


## How much of the circle is filled, from 0 to 1.
func get_fill() -> float:
	return _fill


func get_ripple_px() -> float:
	return _balance.ring_wave_px if _wobbling else 0.0


## How far the ripples have travelled, in radians.
func get_drift() -> float:
	return _time_s * TAU * _balance.ring_wobble_hz
