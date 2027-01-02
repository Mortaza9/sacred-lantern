class_name FogHorn
extends Node
## The lighthouse's fog horn, once the keeper has bought it: Balance.fog_horn_charges blasts a
## night. For Balance.fog_horn_duration_s after a blast every ship sails slower and danger
## near rocks rises slower; the night asks for both scales each step. Draws nothing.

## A blast started. The night plays blast and slows the ships.
signal horn_sounded
## The blast is over: ships sail and danger rises as usual again.
signal horn_faded

## The sound of one blast, played by the night.
@export var blast: AudioStream

var _balance: Balance
var _charges_left: int = 0
## Seconds until the blast is over. 0 while the horn is quiet.
var _time_left_s: float = 0.0


func _ready() -> void:
	# The night steps it, so it changes in the same physics step as the ships.
	set_physics_process(false)


## Readies the horn for a new night, quiet, with the night's charges.
func setup(b: Balance) -> void:
	_balance = b
	_charges_left = maxi(roundi(b.fog_horn_charges), 0)
	_time_left_s = 0.0


## Sounds the horn. False, and nothing happens, with no charge left or while it still sounds.
func sound() -> bool:
	if _balance == null or _charges_left <= 0 or is_sounding():
		return false
	_charges_left -= 1
	_time_left_s = _balance.fog_horn_duration_s
	horn_sounded.emit()
	return true


func step(delta: float) -> void:
	if not is_sounding():
		return
	_time_left_s = maxf(_time_left_s - delta, 0.0)
	if not is_sounding():
		horn_faded.emit()


func is_sounding() -> bool:
	return _time_left_s > 0.0


func charges_left() -> int:
	return _charges_left


## What every ship's speed is multiplied by: 1 while quiet. Ships ease down to
## Balance.fog_horn_speed_ratio over Balance.fog_horn_ease_s and back up before the end.
func speed_scale() -> float:
	if not is_sounding():
		return 1.0
	var duration: float = _balance.fog_horn_duration_s
	var ease_s: float = minf(_balance.fog_horn_ease_s, duration * 0.5)
	var weight: float = 1.0
	if ease_s > 0.0:
		var from_edge: float = minf(duration - _time_left_s, _time_left_s)
		weight = smoothstep(0.0, ease_s, from_edge)
	return lerpf(1.0, _balance.fog_horn_speed_ratio, weight)


## What the rise of danger near rocks is multiplied by: 1 while quiet. The fall inside the
## beam stays as it is.
func danger_scale() -> float:
	return _balance.fog_horn_danger_ratio if is_sounding() else 1.0
