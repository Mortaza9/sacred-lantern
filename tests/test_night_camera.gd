extends GutTest
## The night's perspective camera: what each screen shows, and turning touches into sea points.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const BASE: Vector2 = Vector2(1080.0, 1920.0)
const TALL: Vector2 = Vector2(1080.0, 2520.0)
const TABLET: Vector2 = Vector2(1440.0, 1920.0)
const TOLERANCE_PX: float = 0.01
const POINTS: PackedVector2Array = [
	Vector2(540, 960), Vector2(10, 200), Vector2(1080, 1900), Vector2(230, 1500)
]


func _fit(view_size: Vector2) -> NightCamera:
	return NightCamera.fit(view_size, BASE, BALANCE)


func test_screen_and_sea_points_map_there_and_back() -> void:
	for view_size: Vector2 in [BASE, TALL, TABLET]:
		var camera: NightCamera = _fit(view_size)
		for point: Vector2 in POINTS:
			var back: Vector2 = camera.screen_to_plane(camera.plane_to_screen(point))
			assert_almost_eq(
				back.distance_to(point), 0.0, TOLERANCE_PX, "%s %s" % [view_size, point]
			)


func test_the_bottom_edge_shows_the_whole_width_one_pixel_to_one() -> void:
	var view: PackedVector2Array = _fit(BASE).view_polygon()
	assert_almost_eq(view[2].y, BASE.y, TOLERANCE_PX)
	assert_almost_eq(view[3].x, 0.0, TOLERANCE_PX)
	assert_almost_eq(view[2].x, BASE.x, TOLERANCE_PX)


func test_far_away_shows_wider_and_smaller() -> void:
	var view: PackedVector2Array = _fit(BASE).view_polygon()
	assert_gt(view[1].x - view[0].x, view[2].x - view[3].x)
	var camera: NightCamera = _fit(BASE)
	var near: float = (
		camera.plane_to_screen(Vector2(600, 1800)).x - camera.plane_to_screen(Vector2(500, 1800)).x
	)
	var far: float = (
		camera.plane_to_screen(Vector2(600, 200)).x - camera.plane_to_screen(Vector2(500, 200)).x
	)
	assert_lt(far, near * 0.85)


func test_the_view_ends_at_the_horizon_with_sky_above() -> void:
	for view_size: Vector2 in [BASE, TALL, TABLET]:
		var camera: NightCamera = _fit(view_size)
		assert_almost_eq(camera.view_polygon()[0].y, BALANCE.horizon_px, TOLERANCE_PX)
		var horizon_row: float = camera.plane_to_screen(Vector2(540.0, BALANCE.horizon_px)).y
		assert_gt(horizon_row, view_size.y * 0.1, "some sky shows")
		assert_gt(camera.sky_height_px(), 0.0)


func test_touches_above_the_horizon_aim_at_it() -> void:
	var camera: NightCamera = _fit(BASE)
	var up_left: Vector2 = camera.screen_to_plane(Vector2(100.0, 10.0))
	assert_almost_eq(up_left.y, BALANCE.horizon_px, TOLERANCE_PX)
	assert_lt(up_left.x, 540.0)


func test_a_wider_screen_shows_more_at_both_sides() -> void:
	var phone: PackedVector2Array = _fit(BASE).view_polygon()
	var tablet: PackedVector2Array = _fit(TABLET).view_polygon()
	assert_lt(tablet[3].x, phone[3].x)
	assert_gt(tablet[2].x, phone[2].x)
	assert_almost_eq(tablet[2].y, phone[2].y, TOLERANCE_PX)


func test_a_tall_thing_past_the_bottom_edge_still_shows_its_top() -> void:
	var camera: NightCamera = _fit(BASE)
	var rise: float = camera.rise_past_bottom_px(100.0)
	assert_gt(rise, 0.0)
	var foot: Vector2 = Vector2(540.0, BASE.y + rise)
	assert_almost_eq(camera.plane_to_screen(foot, 100.0).y, BASE.y, 0.05)
