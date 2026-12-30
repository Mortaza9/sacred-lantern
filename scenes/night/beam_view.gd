class_name BeamView
extends Node3D
## What the beam looks like: a hazy wedge matching the cone the rules use, and a spot light
## that picks out the ships and rocks in it.

const HAZE_SHADER: Shader = preload("res://art/shaders/beam_haze.gdshader")

var _projection: SeaProjection
var _lamp_px: Vector2
var _range_px: float
var _half_angle: float
var _haze: MeshInstance3D
var _light: SpotLight3D


## horizon_px is the play world y where the sea ends: the haze fades out before it.
func setup(
	projection: SeaProjection,
	lamp_px: Vector2,
	angle_deg: float,
	range_px: float,
	horizon_px: float,
) -> void:
	_projection = projection
	_lamp_px = lamp_px
	_range_px = range_px
	_half_angle = deg_to_rad(angle_deg) * 0.5
	var look: Visuals = projection.visuals
	if _haze == null:
		_add_nodes(look)
	_haze.mesh = BeamMeshBuilder.fan(angle_deg, range_px)
	var material: ShaderMaterial = _haze.material_override
	var fade_start_px: float = horizon_px + look.beam_horizon_fade_px
	material.set_shader_parameter("horizon_z", projection.to_world(Vector2(0.0, horizon_px)).z)
	material.set_shader_parameter(
		"fade_start_z", projection.to_world(Vector2(0.0, fade_start_px)).z
	)
	_light.spot_range = projection.units(range_px * 1.2)


## Turns the wedge and its light to an angle in the play world.
func set_angle(rad: float) -> void:
	var look: Visuals = _projection.visuals
	var turn: Basis = _projection.footprint_basis() * Basis(Vector3.UP, -rad)
	# Just above the waves.
	_haze.transform = Transform3D(turn, _projection.to_world(_lamp_px, look.wave_height_px * 2.0))
	var from: Vector3 = _projection.to_world(_lamp_px, look.beam_light_height_px)
	var reach: float = _range_px * look.beam_light_aim_ratio
	var aim: Vector3 = _projection.to_world(_lamp_px + Vector2.from_angle(rad) * reach)
	_light.transform = Transform3D(Basis.looking_at(aim - from), from)
	# The stretched sea makes the cone's width depend on where it points.
	var side: Vector3 = _projection.to_world(
		_lamp_px + Vector2.from_angle(rad + _half_angle) * reach
	)
	var ground: Vector3 = _projection.to_world(_lamp_px)
	var spread: float = (aim - ground).angle_to(side - ground)
	_light.spot_angle = rad_to_deg(spread) * look.beam_light_angle_ratio


func set_light_on(on: bool) -> void:
	visible = on


func _add_nodes(look: Visuals) -> void:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = HAZE_SHADER
	material.set_shader_parameter("color", look.beam_color)
	material.set_shader_parameter("alpha", look.beam_haze_alpha)
	_haze = MeshInstance3D.new()
	_haze.material_override = material
	add_child(_haze)
	_light = SpotLight3D.new()
	_light.light_color = look.beam_color
	_light.light_energy = look.beam_light_energy
	_light.spot_attenuation = 0.4
	add_child(_light)
