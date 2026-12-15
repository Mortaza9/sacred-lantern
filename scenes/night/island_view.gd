class_name IslandView
extends Node3D
## An island with a grassy top and its small rocks standing out of the sea, all with surf
## around them. One mesh for the land and rocks and one for the foam, to keep draw calls low.


func setup(projection: SeaProjection, data: IslandData) -> void:
	var look: Visuals = projection.visuals
	var centre: Vector2 = data.land.position
	transform = Transform3D(projection.footprint_basis(), projection.to_world(centre))
	var shore: PackedVector2Array = Island.outline(data.land.radius, data.shape_seed)
	var rocks: Array[PackedVector2Array] = Island.rock_outlines(data)
	var offsets: PackedVector2Array = PackedVector2Array()
	for rock: RockData in data.rocks:
		offsets.append(rock.position - centre)
	var land: MeshInstance3D = MeshInstance3D.new()
	land.name = "Land"
	land.mesh = SceneryMeshBuilder.wild_island(shore, rocks, offsets, data.shape_seed, look)
	add_child(land)
	var outlines: Array[PackedVector2Array] = [shore]
	outlines.append_array(rocks)
	var all_offsets: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	all_offsets.append_array(offsets)
	var foam: MeshInstance3D = MeshInstance3D.new()
	foam.name = "Foam"
	foam.mesh = SceneryMeshBuilder.bands(outlines, all_offsets, look.foam_width_ratio)
	foam.material_override = NightMaterials.foam(look.foam_color)
	foam.position.y = look.wave_height_px * 1.5
	add_child(foam)
