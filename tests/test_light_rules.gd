extends GutTest
## Tests for what the beam's cone touches: a circle (an island or rock) against a sector.

const TIP: Vector2 = Vector2(540.0, 1250.0)
const CONE_DEG: float = 30.0
const RANGE_PX: float = 800.0
const RADIUS: float = 50.0
## Up the screen, as the beam starts.
const UP: float = -PI * 0.5


func _in_cone(centre: Vector2, angle: float = UP, radius: float = RADIUS) -> bool:
	return LightRules.is_circle_in_cone(centre, radius, TIP, angle, CONE_DEG, RANGE_PX)


## A point at distance from the tip, turned by off_deg from the angle.
func _at(angle: float, off_deg: float, distance: float) -> Vector2:
	return TIP + Vector2.from_angle(angle + deg_to_rad(off_deg)) * distance


func test_a_circle_in_the_middle_of_the_cone_is_lit() -> void:
	assert_true(_in_cone(_at(UP, 0.0, 400.0)))


func test_a_circle_behind_the_lamp_is_not_lit() -> void:
	assert_false(_in_cone(_at(UP, 180.0, 400.0)))


func test_a_circle_over_the_tip_is_lit_whichever_way_the_beam_points() -> void:
	assert_true(_in_cone(TIP + Vector2(0.0, 30.0)))


func test_a_circle_past_the_range_is_not_lit_until_its_edge_reaches_it() -> void:
	assert_false(_in_cone(_at(UP, 0.0, RANGE_PX + RADIUS + 1.0)))
	assert_true(_in_cone(_at(UP, 0.0, RANGE_PX + RADIUS - 1.0)))


func test_the_edge_of_the_cone_lights_a_circle_it_touches() -> void:
	var half: float = CONE_DEG * 0.5
	var on_edge: Vector2 = _at(UP, half, 400.0)
	var outward: Vector2 = Vector2.from_angle(UP + deg_to_rad(half) + PI * 0.5)
	assert_true(_in_cone(on_edge), "centre on the edge")
	assert_true(_in_cone(on_edge + outward * (RADIUS - 1.0)), "just touching")
	assert_false(_in_cone(on_edge + outward * (RADIUS + 1.0)), "just clear")


func test_both_edges_of_the_cone_light_alike() -> void:
	var half: float = CONE_DEG * 0.5
	for side: float in [-1.0, 1.0]:
		var inside: Vector2 = _at(UP, side * (half - 1.0), 400.0)
		var outside: Vector2 = _at(UP, side * (half + 20.0), 400.0)
		assert_true(_in_cone(inside), "side %d inside" % side)
		assert_false(_in_cone(outside), "side %d outside" % side)


func test_a_circle_just_past_the_far_corner_is_lit_when_it_touches_it() -> void:
	var corner: Vector2 = _at(UP, CONE_DEG * 0.5, RANGE_PX)
	var away: Vector2 = (corner - TIP).normalized().rotated(PI * 0.25)
	assert_true(_in_cone(corner + away * (RADIUS - 1.0)))
	assert_false(_in_cone(corner + away * (RADIUS + 1.0)))


func test_a_beam_pointing_left_lights_across_the_wrap_of_angles() -> void:
	# Pointing along -x: angles just under PI and just over -PI are both inside.
	var left: float = PI
	assert_true(_in_cone(_at(left, 10.0, 400.0), left))
	assert_true(_in_cone(_at(left, -10.0, 400.0), left))
	assert_true(_in_cone(_at(left, 10.0, 400.0), -PI), "the same beam given as -PI")
	assert_false(_in_cone(_at(left, 40.0, 400.0), left))
	assert_false(_in_cone(_at(0.0, 0.0, 400.0), left), "the other side")


func test_a_circle_of_no_size_is_a_point() -> void:
	assert_true(_in_cone(_at(UP, 0.0, RANGE_PX - 1.0), UP, 0.0))
	assert_false(_in_cone(_at(UP, 0.0, RANGE_PX + 1.0), UP, 0.0))
