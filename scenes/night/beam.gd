class_name Beam
extends Node2D
## The turning beam: a cone that detects ships, drawn by a BeamView with the same shape.
## This node's rotation is the beam's current angle.

## Points along the arc of the cone polygon.
const CONE_SEGMENTS: int = 12

var _balance: Balance
var _target_angle: float = 0.0
var _range_px: float = 0.0
var _view: BeamView

@onready var _cone: Area2D = $Cone
@onready var _cone_shape: CollisionPolygon2D = $Cone/Shape


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	rotation = NightRules.step_beam_angle(rotation, _target_angle, delta, _balance)
	if _view != null:
		_view.set_angle(rotation)


## Builds the cone from the balance values and starts turning. Without a projection nothing
## is drawn.
func setup(b: Balance, projection: SeaProjection = null) -> void:
	_balance = b
	_target_angle = deg_to_rad(b.beam_start_angle_deg)
	rotation = _target_angle
	var range_px: float = b.beam_range_ratio * NightRules.base_size().y
	_range_px = range_px
	_cone_shape.polygon = NightRules.cone_polygon(b.beam_angle_deg, range_px, CONE_SEGMENTS)
	if projection != null:
		if _view == null:
			_view = BeamView.new()
			add_child(_view)
		_view.setup(projection, global_position, b.beam_angle_deg, range_px, b.horizon_px)
		_view.set_angle(rotation)
	set_physics_process(true)


func set_target_angle(rad: float) -> void:
	_target_angle = rad


func set_light_on(is_on: bool) -> void:
	if _view != null:
		_view.set_light_on(is_on)


## True when any part of the area touches the cone, whether or not the light is on.
func is_area_lit(area: Area2D) -> bool:
	return _cone.overlaps_area(area)


## True when any part of the circle, in the play world, touches the cone, whether or not the
## light is on. The same cone as is_area_lit, worked out without physics.
func is_circle_lit(centre: Vector2, radius: float) -> bool:
	if _balance == null:
		return false
	return LightRules.is_circle_in_cone(
		centre, radius, global_position, global_rotation, _balance.beam_angle_deg, _range_px
	)
