class_name ShipView
extends Node3D
## The 3D model of a ship. It follows the ship's 2D body, bobs on the waves, and goes under
## as a wreck fades. It keeps bobbing under the results card. A ship hidden in the dark fades
## in while the beam is on it and out once it has gone.

var _projection: SeaProjection
var _ship: Ship
var _body: Node2D
var _size_scale: float = 1.0
var _model: MeshInstance3D
var _glow_nodes: Array[MeshInstance3D] = []
var _glows: Array[ShaderMaterial] = []
var _time_s: float = 0.0
## True for a ship drawn only while lit, which then fades by _reveal, from 0 to 1.
var _hidden_in_dark: bool = false
var _reveal: float = 1.0


## body is the part of ship that moves and fades.
func setup(projection: SeaProjection, ship: Ship, body: Node2D, size_scale: float) -> void:
	_size_scale = size_scale
	_projection = projection
	_ship = ship
	_body = body
	process_mode = Node.PROCESS_MODE_ALWAYS
	var type: ShipType = ship.get_type()
	var look: Visuals = projection.visuals
	if type.look.ghostly:
		NightMaterials.tint_ghost(look)
	_model = MeshInstance3D.new()
	_model.mesh = ShipMeshBuilder.cached(type.look, type.length_px, type.width_px)
	add_child(_model)
	var glow_color: Color = look.lamp_color * type.look.lantern_color
	for point: Vector3 in ShipMeshBuilder.lantern_points(type.look, type.length_px, type.width_px):
		var glow: MeshInstance3D = NightMaterials.glow_quad(
			glow_color, look.lantern_glow_size_px / size_scale
		)
		glow.position = point
		add_child(glow)
		_glow_nodes.append(glow)
		_glows.append((glow.mesh as QuadMesh).material as ShaderMaterial)
	_hidden_in_dark = type.hidden_in_dark
	if _hidden_in_dark:
		_reveal = 0.0
		_show_reveal()
	# Each ship rocks to its own time.
	_time_s = float(get_instance_id() % 97) * 0.1
	_follow()


func _process(delta: float) -> void:
	_time_s += delta
	if _hidden_in_dark:
		_step_reveal(delta)
	_follow()


## How much of a ship hidden in the dark shows, from 0 to 1. Always 1 for other ships.
func get_reveal() -> float:
	return _reveal


func _step_reveal(delta: float) -> void:
	var look: Visuals = _projection.visuals
	var was: float = _reveal
	if _ship.is_lit():
		_reveal = minf(_reveal + delta / maxf(look.ghost_reveal_in_s, 0.001), 1.0)
	else:
		_reveal = maxf(_reveal - delta / maxf(look.ghost_reveal_out_s, 0.001), 0.0)
	if _reveal != was:
		_show_reveal()


## Fades the model and its halos. A fully hidden ship is not drawn at all, to spare the phone
## the see-through surface.
func _show_reveal() -> void:
	_model.set_instance_shader_parameter("reveal", _reveal)
	var shown: bool = _reveal > 0.0
	_model.visible = shown
	for glow: MeshInstance3D in _glow_nodes:
		glow.visible = shown


func _follow() -> void:
	var look: Visuals = _projection.visuals
	var alpha: float = _body.modulate.a
	var glow_alpha: float = alpha * _reveal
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
		glow.set_shader_parameter("alpha", glow_alpha)
