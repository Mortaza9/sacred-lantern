class_name WreckMotion
extends Node
## Moves a wrecked ship's body: it drifts on along its own heading, slowing to a stop, while
## it heels over, goes under and fades. It never turns towards an island or rock. Its ring
## bursts as soon as the ship is lost. ShipView turns the fade into the heel and the sinking,
## so the wreck reads from the motion alone, without colour.

var _balance: Balance
var _body: Node2D
var _ring: DangerRing
var _speed_px_s: float = 0.0
var _time_s: float = 0.0


## Takes over the body where it is now. Call once, as the danger meter fills.
func start(body: Node2D, ring: DangerRing, speed_px_s: float, b: Balance) -> void:
	_balance = b
	_body = body
	_ring = ring
	_speed_px_s = speed_px_s
	_time_s = 0.0
	_ring.burst(0.0)


## One physics step. True once the ship has gone under.
func step(delta: float) -> bool:
	var before_px: float = NightRules.wreck_drift_px(_speed_px_s, _time_s, _balance)
	_time_s += delta
	var after_px: float = NightRules.wreck_drift_px(_speed_px_s, _time_s, _balance)
	_ring.burst(clampf(_time_s / _balance.wreck_burst_duration_s, 0.0, 1.0))
	# The body's own x axis is its heading, in the ship's frame like its position.
	_body.position += _body.transform.x * (after_px - before_px)
	var sunk: float = NightRules.wreck_sunk_ratio(_time_s, _balance)
	# Slow to start, so the ship is seen going over before it goes.
	_body.modulate.a = 1.0 - sunk * sunk
	return sunk >= 1.0
