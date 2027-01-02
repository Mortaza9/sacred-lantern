class_name IslandView
extends Node3D
## An island with a grassy top and its small rocks standing out of the sea, all with surf
## around them. One mesh for the land and rocks and one for the foam, to keep draw calls low.
## In fog it is hidden: it fades in while its island is lit and back out once the beam has
## gone.

var _projection: SeaProjection
var _island: Island
var _land: MeshInstance3D
var _foam: MeshInstance3D
## True on nights that hide islands, when the island shows by _reveal, from 0 to 1.
var _hidden_in_dark: bool = false
var _reveal: float = 1.0


func setup(
	projection: SeaProjection, data: IslandData, island: Island, hidden_in_dark: bool = false
) -> void:
	_projection = projection
	_island = island
	var look: Visuals = projection.visuals
	var centre: Vector2 = data.land.position
	transform = Transform3D(projection.footprint_basis(), projection.to_world(centre))
	var shore: PackedVector2Array = Island.outline(data.land.radius, data.shape_seed)
	var rocks: Array[PackedVector2Array] = Island.rock_outlines(data)
	var offsets: PackedVector2Array = PackedVector2Array()
	for rock: RockData in data.rocks:
		offsets.append(rock.position - centre)
	_land = MeshInstance3D.new()
	_land.name = "Land"
	_land.mesh = SceneryMeshBuilder.wild_island(shore, rocks, offsets, data.shape_seed, look)
	add_child(_land)
	var outlines: Array[PackedVector2Array] = [shore]
	outlines.append_array(rocks)
	var all_offsets: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	all_offsets.append_array(offsets)
	_foam = MeshInstance3D.new()
	_foam.name = "Foam"
	_foam.mesh = SceneryMeshBuilder.bands(outlines, all_offsets, look.foam_width_ratio)
	_foam.material_override = NightMaterials.foam(projection)
	_foam.position.y = look.wave_height_px * 1.5
	add_child(_foam)
	_hidden_in_dark = hidden_in_dark
	set_process(_hidden_in_dark)
	if _hidden_in_dark:
		_land.material_override = NightMaterials.fog_island(projection)
		_reveal = 0.0
		_show_reveal()
		# The hidden land is first drawn when the beam finds it: draw it once now, unseen,
		# so its shader does not stall that frame.
		var prewarm: PrewarmView = PrewarmView.new()
		prewarm.name = "FogPrewarm"
		add_child(prewarm)
		prewarm.setup(_land.mesh, _land.material_override)


func _process(delta: float) -> void:
	if not _hidden_in_dark:
		return
	var look: Visuals = _projection.visuals
	var was: float = _reveal
	if _island.is_lit():
		_reveal = minf(_reveal + delta / maxf(look.fog_reveal_in_s, 0.001), 1.0)
	else:
		_reveal = maxf(_reveal - delta / maxf(look.fog_reveal_out_s, 0.001), 0.0)
	if _reveal != was:
		_show_reveal()


## How much of the island shows, from 0 to 1. Always 1 on nights that do not hide islands.
func get_reveal() -> float:
	return _reveal


## A fully hidden island is not drawn at all, which looks the same as the sea around it.
func _show_reveal() -> void:
	_land.set_instance_shader_parameter("reveal", _reveal)
	_foam.set_instance_shader_parameter("reveal", _reveal)
	var shown: bool = _reveal > 0.0
	_land.visible = shown
	_foam.visible = shown
