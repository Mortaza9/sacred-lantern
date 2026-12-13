extends GutTest
## Tests for building the night's rocks from data.

const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const DAY1_NIGHT: NightSchedule = preload("res://data/nights/night_day1.tres")


func after_each() -> void:
	GameState.selected_night = null


func _add_night() -> Node2D:
	var night: Node2D = NIGHT_SCENE.instantiate()
	add_child_autofree(night)
	return night


func _rock_positions(night: Node2D) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for rock: Rock in night.get_node("Rocks").get_children():
		positions.append(rock.position)
	return positions


func test_day1_night_is_used_when_none_is_selected() -> void:
	var expected: Array[Vector2] = []
	for data: RockData in DAY1_NIGHT.rocks:
		expected.append(data.position)
	assert_eq(expected.size(), 4)
	assert_eq(_rock_positions(_add_night()), expected)


func test_selected_night_replaces_the_default() -> void:
	var rock: RockData = RockData.new()
	rock.position = Vector2(100.0, 200.0)
	var schedule: NightSchedule = NightSchedule.new()
	schedule.rocks = [rock]
	GameState.selected_night = schedule
	assert_eq(_rock_positions(_add_night()), [rock.position] as Array[Vector2])


func test_outline_stays_within_radius_and_repeats_for_a_seed() -> void:
	var points: PackedVector2Array = Rock.outline(70.0, 1234)
	assert_eq(points.size(), Rock.POINT_COUNT)
	for point: Vector2 in points:
		assert_between(point.length(), 70.0 * Rock.MIN_RADIUS_RATIO - 0.01, 70.01)
	assert_eq(Rock.outline(70.0, 1234), points)
	assert_false(Geometry2D.triangulate_polygon(points).is_empty())
