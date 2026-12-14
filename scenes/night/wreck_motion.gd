class_name WreckMotion
extends Node
## Moves a wrecked ship's body: it swings onto the rock, shudders as it strikes, then settles
## and fades. Its ring bursts as soon as the swing starts, since the ship can no longer be
## saved. The wreck reads from the motion alone, without colour.

## Emitted once, when the swing ends and the bow is up on the rock.
signal struck

var _balance: Balance
var _body: Node2D
var _ring: DangerRing
## The ship node holds still from the strike on. These turn play world values into its own.
var _to_ship: Transform2D
var _ship_angle: float = 0.0
## The swing is a curve from _start to _rest that leaves along the ship's old heading.
var _start: Vector2 = Vector2.ZERO
var _control: Vector2 = Vector2.ZERO
var _rest: Vector2 = Vector2.ZERO
var _start_angle: float = 0.0
var _rest_angle: float = 0.0
var _time_s: float = 0.0
var _has_struck: bool = false


## Takes over the body where it is now. Call once, as the ship runs aground.
func start(
	ship: Node2D, body: Node2D, ring: DangerRing, rock: RockData, type: ShipType, b: Balance
) -> void:
	_balance = b
	_body = body
	_ring = ring
	_time_s = 0.0
	_has_struck = false
	_to_ship = ship.transform.affine_inverse()
	_ship_angle = ship.rotation
	_start = ship.transform * body.position
	_start_angle = _ship_angle + body.rotation
	var carry_px: float = type.speed * b.wreck_veer_duration_s * 0.5
	_control = _start + Vector2.from_angle(_start_angle) * carry_px
	# The drawn length, so the bow sits on the rock as it looks.
	var length_px: float = type.length_px * b.ship_size_scale
	_rest = NightRules.wreck_rest_point(_start, rock, length_px, b)
	_rest_angle = _rest.angle_to_point(rock.position)
	_ring.burst(0.0)


## One physics step. True once the ship has faded away.
func step(delta: float) -> bool:
	_time_s += delta
	_ring.burst(clampf(_time_s / _balance.wreck_burst_duration_s, 0.0, 1.0))
	if _time_s < _balance.wreck_veer_duration_s:
		_step_swing(_time_s / _balance.wreck_veer_duration_s)
		return false
	if not _has_struck:
		_has_struck = true
		struck.emit()
	var settle_s: float = _time_s - _balance.wreck_veer_duration_s
	var settled: float = clampf(settle_s / _balance.wreck_fade_duration_s, 0.0, 1.0)
	_step_settle(settle_s, settled)
	return settled >= 1.0


func _step_swing(t: float) -> void:
	var point: Vector2 = _start.lerp(_control, t).lerp(_control.lerp(_rest, t), t)
	_place(point, lerp_angle(_start_angle, _rest_angle, smoothstep(0.0, 1.0, t)))


func _step_settle(settle_s: float, settled: float) -> void:
	var swing: float = sin(settle_s * TAU * _balance.wreck_jolt_hz) * (1.0 - settled)
	_place(_rest, _rest_angle + deg_to_rad(_balance.wreck_jolt_deg) * swing)
	_body.scale = Vector2.ONE * lerpf(1.0, _balance.wreck_sink_scale, settled)
	# Slow to start, so the strike is seen before the ship goes.
	_body.modulate.a = 1.0 - settled * settled


func _place(point: Vector2, angle: float) -> void:
	_body.position = _to_ship * point
	_body.rotation = angle - _ship_angle
