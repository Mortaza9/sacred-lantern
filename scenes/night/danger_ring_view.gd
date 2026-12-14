class_name DangerRingView
extends MeshInstance3D
## Draws a DangerRing on the water around its ship.

const RING_SHADER: Shader = preload("res://art/shaders/danger_ring.gdshader")

var _projection: SeaProjection
var _ring: DangerRing
var _body: Node2D
var _material: ShaderMaterial


func setup(
	projection: SeaProjection, ring: DangerRing, body: Node2D, reach_px: float, b: Balance
) -> void:
	_projection = projection
	_ring = ring
	_body = body
	var look: Visuals = projection.visuals
	_material = ShaderMaterial.new()
	_material.shader = RING_SHADER
	_material.set_shader_parameter("fill_color", look.ring_fill_color)
	_material.set_shader_parameter("track_color", look.ring_track_color)
	_material.set_shader_parameter("radius", reach_px)
	_material.set_shader_parameter("fill_width", b.ring_fill_width_px)
	_material.set_shader_parameter("track_width", b.ring_track_width_px)
	_material.set_shader_parameter("wave_count", float(b.ring_wave_count))
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * (reach_px + b.ring_wave_px + b.ring_fill_width_px) * 2.0
	mesh = plane
	material_override = _material
	visible = false


func _process(_delta: float) -> void:
	visible = _ring.visible
	if not visible:
		return
	var look: Visuals = _projection.visuals
	var size: float = _ring.global_scale.x
	var turn: Basis = _projection.footprint_basis() * Basis(Vector3.UP, -_ring.global_rotation)
	turn *= Basis.from_scale(Vector3(size, 1.0, size))
	transform = Transform3D(
		turn, _projection.to_world(_ring.global_position, look.wave_height_px * 2.5)
	)
	_material.set_shader_parameter("fill", _ring.get_fill())
	_material.set_shader_parameter("ripple", _ring.get_ripple_px())
	_material.set_shader_parameter("drift", _ring.get_drift())
	_material.set_shader_parameter("alpha", _ring.modulate.a * _body.modulate.a)
