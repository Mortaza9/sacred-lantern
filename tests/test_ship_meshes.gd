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


## So the keeper can find it in the dark. A ship drawn only in the beam needs none.
func test_every_ship_shows_a_lantern() -> void:
	for type: ShipType in _types():
		if type.hidden_in_dark:
			continue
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


func _vertex_count(mesh: ArrayMesh, surface: int) -> int:
	return mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX].size()


func test_a_ghostly_model_is_drawn_see_through_all_over() -> void:
	for type: ShipType in _types():
		var mesh: ArrayMesh = _mesh(type)
		for i: int in mesh.get_surface_count():
			var ghost: bool = mesh.surface_get_material(i) == NightMaterials.ghost()
			assert_eq(ghost, type.look.ghostly, "%s surface %d" % [type.id, i])


func test_sails_cabins_and_decks_change_the_model() -> void:
	var plain: ShipLook = ShipLook.new()
	var base: ArrayMesh = ShipMeshBuilder.build(plain, 100.0, 40.0)
	var open_boat: ShipLook = ShipLook.new()
	open_boat.cabin = ShipLook.Cabin.NONE
	var open_mesh: ArrayMesh = ShipMeshBuilder.build(open_boat, 100.0, 40.0)
	assert_lt(_vertex_count(open_mesh, 0), _vertex_count(base, 0), "No cabin, less to paint")
	assert_lt(_vertex_count(open_mesh, 1), _vertex_count(base, 1), "No cabin, no windows")
	var two_decks: ShipLook = ShipLook.new()
	two_decks.upper_deck = true
	var decks_mesh: ArrayMesh = ShipMeshBuilder.build(two_decks, 100.0, 40.0)
	assert_gt(_vertex_count(decks_mesh, 1), _vertex_count(base, 1) * 2, "Rows of windows")
	var rigged: ShipLook = ShipLook.new()
	rigged.mast_along = PackedFloat32Array([0.0])
	var bare: int = _vertex_count(ShipMeshBuilder.build(rigged, 100.0, 40.0), 0)
	rigged.sail_count = 2
	assert_gt(_vertex_count(ShipMeshBuilder.build(rigged, 100.0, 40.0), 0), bare, "Square sails")
	rigged.has_boom = true
	assert_gt(_vertex_count(ShipMeshBuilder.build(rigged, 100.0, 40.0), 0), bare, "Fore and aft")


## The smuggler's single lantern is dimmer than a plain one, so it shows but does not shout.
func test_a_tinted_lantern_glows_dimmer() -> void:
	var dim: ShipLook = ShipLook.new()
	dim.lantern_color = Color(0.5, 0.5, 0.5, 0.5)
	var colors: PackedColorArray = ShipMeshBuilder.build(dim, 100.0, 40.0).surface_get_arrays(1)[
		Mesh.ARRAY_COLOR
	]
	var plain: PackedColorArray = (
		ShipMeshBuilder.build(ShipLook.new(), 100.0, 40.0).surface_get_arrays(1)[Mesh.ARRAY_COLOR]
	)
	assert_lt(colors[colors.size() - 1].v, plain[plain.size() - 1].v)
