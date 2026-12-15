extends GutTest
## Every ship type has a 3D design that matches the size the rules give it.

const VISUALS: Visuals = preload("res://data/visuals.tres")
const BALANCE: Balance = preload("res://data/balance.tres")
const SHIPS_DIR: String = "res://data/ships"
## How far rails and lamps may stick out beyond the hull that the beam detects.
const OVERHANG: float = 1.1
const MAX_VERTICES: int = 6000


func _types() -> Array[ShipType]:
	var types: Array[ShipType] = []
	for file: String in DirAccess.get_files_at(SHIPS_DIR):
		if file.ends_with(".tres"):
			types.append(load(SHIPS_DIR.path_join(file)))
	return types


func _mesh(type: ShipType) -> ArrayMesh:
	return ShipMeshBuilder.cached(type.look, type.length_px, type.width_px)


func test_every_ship_type_has_a_design() -> void:
	for type: ShipType in _types():
		assert_not_null(type.look, type.id)


func test_models_fit_the_hull_the_rules_use() -> void:
	for type: ShipType in _types():
		var box: AABB = _mesh(type).get_aabb()
		assert_lte(maxf(-box.position.x, box.end.x), type.length_px * 0.5 * OVERHANG, type.id)
		assert_lte(maxf(-box.position.z, box.end.z), type.width_px * 0.5 * OVERHANG, type.id)


## A ship counts as gone through the bottom edge only once its mast can no longer show.
func test_nothing_stands_taller_than_the_leaving_rule_allows() -> void:
	for view_size: Vector2 in [Vector2(1080, 1920), Vector2(1080, 2520), Vector2(1440, 1920)]:
		var camera: NightCamera = NightCamera.fit(view_size, NightRules.base_size(), BALANCE)
		for type: ShipType in _types():
			var top: float = _mesh(type).get_aabb().end.y * BALANCE.ship_size_scale
			var rise: float = camera.rise_past_bottom_px(top)
			assert_lte(rise, BALANCE.ship_rise_margin_px, "%s %s" % [type.id, view_size])


func test_every_ship_shows_a_lantern() -> void:
	for type: ShipType in _types():
		var points: PackedVector3Array = ShipMeshBuilder.lantern_points(
			type.look, type.length_px, type.width_px
		)
		assert_gt(points.size(), 0, type.id)


func test_models_are_cheap_enough_for_a_phone_and_built_once() -> void:
	for type: ShipType in _types():
		var mesh: ArrayMesh = _mesh(type)
		assert_eq(mesh.get_surface_count(), 2, "painted and glowing")
		var vertices: int = 0
		for i: int in mesh.get_surface_count():
			vertices += mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX].size()
		assert_lte(vertices, MAX_VERTICES, type.id)
		assert_same(_mesh(type), mesh)
