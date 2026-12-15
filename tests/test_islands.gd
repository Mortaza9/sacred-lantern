extends GutTest
## Tests for building the night's islands from its layout.

const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")


func after_each() -> void:
	GameState.selected_night = null
	GameState.night_layout = null


func _add_night() -> Node2D:
	var night: Node2D = NIGHT_SCENE.instantiate()
	add_child_autofree(night)
	return night


func _island_positions(night: Node2D) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for island: Island in night.get_node("Islands").get_children():
		positions.append(island.position)
	return positions


func _island_with_rocks() -> IslandData:
	var island: IslandData = IslandData.new(Vector2(300.0, 600.0), 50.0, 77)
	island.rocks.append(IslandData.circle(Vector2(380.0, 600.0), 18.0))
	island.rocks.append(IslandData.circle(Vector2(300.0, 690.0), 15.0))
	return island


func test_night_builds_one_island_per_island_of_its_layout() -> void:
	var layout: HazardLayout = HazardLayout.new()
	layout.islands.append(_island_with_rocks())
	layout.islands.append(IslandData.new(Vector2(800.0, 1500.0), 60.0, 5))
	GameState.night_layout = layout
	var night: Node2D = _add_night()
	var expected: Array[Vector2] = [Vector2(300.0, 600.0), Vector2(800.0, 1500.0)]
	assert_eq(_island_positions(night), expected)


func test_island_draws_its_land_and_foam_as_one_mesh_each() -> void:
	var layout: HazardLayout = HazardLayout.new()
	layout.islands.append(_island_with_rocks())
	GameState.night_layout = layout
	var night: Node2D = _add_night()
	var island: Island = night.get_node("Islands").get_child(0)
	var meshes: Array[Node] = island.find_children("*", "MeshInstance3D", true, false)
	assert_eq(meshes.size(), 2)


func test_night_without_a_layout_places_new_islands_and_drops_them_on_leaving() -> void:
	var night: Node2D = _add_night()
	assert_not_null(GameState.night_layout)
	assert_gt(_island_positions(night).size(), 0)
	remove_child(night)
	assert_null(GameState.night_layout, "the next night gets new islands")


func test_obstacles_are_the_island_then_its_rocks() -> void:
	var island: IslandData = _island_with_rocks()
	var obstacles: Array[RockData] = island.obstacles()
	assert_eq(obstacles.size(), 3)
	assert_same(obstacles[0], island.land)
	assert_almost_eq(island.extent(), 90.0 + 15.0, 0.001)


func test_moving_an_island_moves_its_rocks() -> void:
	var island: IslandData = _island_with_rocks()
	island.move_by(Vector2(10.0, -20.0))
	assert_eq(island.land.position, Vector2(310.0, 580.0))
	assert_eq(island.rocks[0].position, Vector2(390.0, 580.0))


func test_outline_stays_within_radius_and_repeats_for_a_seed() -> void:
	var points: PackedVector2Array = Island.outline(70.0, 1234)
	assert_eq(points.size(), Island.POINT_COUNT)
	for point: Vector2 in points:
		assert_between(point.length(), 70.0 * Island.MIN_RADIUS_RATIO - 0.01, 70.01)
	assert_eq(Island.outline(70.0, 1234), points)
	assert_false(Geometry2D.triangulate_polygon(points).is_empty())
