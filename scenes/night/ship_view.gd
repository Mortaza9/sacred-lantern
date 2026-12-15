class_name ShipView
extends Node3D
## The 3D model of a ship. It follows the ship's 2D body, bobs on the waves, and goes under
## as a wreck fades. It keeps bobbing under the results card.

var _projection: SeaProjection
var _body: Node2D
var _size_scale: float = 1.0
var _glows: Array[ShaderMaterial] = []
var _time_s: float = 0.0


func setup(projection: SeaProjection, type: ShipType, body: Node2D, size_scale: float) -> void:
	_size_scale = size_scale
	_projection = projection
	_body = body
	process_mode = Node.PROCESS_MODE_ALWAYS
	var look: Visuals = projection.visuals
	var model: MeshInstance3D = MeshInstance3D.new()
	model.mesh = ShipMeshBuilder.cached(type.look, type.length_px, type.width_px)
	add_child(model)
	for point: Vector3 in ShipMeshBuilder.lantern_points(type.look, type.length_px, type.width_px):
		var glow: MeshInstance3D = NightMaterials.glow_quad(
			look.lamp_color, look.lantern_glow_size_px / size_scale
		)
		glow.position = point
		add_child(glow)
		_glows.append((glow.mesh as QuadMesh).material as ShaderMaterial)
	# Each ship rocks to its own time.
	_time_s = float(get_instance_id() % 97) * 0.1
	_follow()


func _process(delta: float) -> void:
	_time_s += delta
	_follow()


func _follow() -> void:
	var look: Visuals = _projection.visuals
	var alpha: float = _body.modulate.a
	var gone: float = 1.0 - alpha
	var wave: float = sin(_time_s * TAU * look.bob_hz)
	# A bigger ship has to go further down to be gone.
	var height: float = wave * look.bob_height_px - gone * look.wreck_sink_px * _size_scale
	var roll_deg: float = look.bob_roll_deg * cos(_time_s * TAU * look.bob_hz * 0.8)
	roll_deg += look.wreck_roll_deg * gone
	var turn: Basis = _projection.model_basis(_body.global_transform.x.normalized())
	turn *= Basis(Vector3.RIGHT, deg_to_rad(roll_deg))
	turn *= Basis.from_scale(Vector3.ONE * _body.global_scale.x * _size_scale)
	transform = Transform3D(turn, _projection.to_world(_body.global_position, height))
	for glow: ShaderMaterial in _glows:
		glow.set_shader_parameter("alpha", alpha)
