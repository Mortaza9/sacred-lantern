extends GutTest
## The 3D camera must show every sea level point where the 2D camera does, or touches and
## the rules would not match what the player sees.

const VISUALS: Visuals = preload("res://data/visuals.tres")
const BALANCE: Balance = preload("res://data/balance.tres")
## 9:16 and 9:21 phones and a 3:4 tablet, in world pixels.
const VIEWS: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2520), Vector2i(1440, 1920)]
const POINTS: PackedVector2Array = [
	Vector2(540, 960), Vector2(0, 0), Vector2(1080, 1920), Vector2(230, 1500)
]
const TOLERANCE_PX: float = 0.05

var _projection: SeaProjection


func before_each() -> void:
	_projection = SeaProjection.new(VISUALS, NightRules.base_size())


func _camera(view_size: Vector2i) -> Camera3D:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = view_size
	add_child_autofree(viewport)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.transform = _projection.camera_transform()
	camera.size = _projection.camera_size(view_size)
	viewport.add_child(camera)
	return camera


## Where the 2D camera, centred on the play world, puts a point on this screen.
func _on_screen(point: Vector2, view_size: Vector2i) -> Vector2:
	return point - NightRules.view_rect(view_size, NightRules.base_size()).position


func test_a_point_on_the_sea_maps_there_and_back() -> void:
	for point: Vector2 in POINTS:
		var back: Vector2 = _projection.to_plane(_projection.to_world(point))
		assert_almost_eq(back.distance_to(point), 0.0, TOLERANCE_PX)


func test_sea_points_show_where_the_2d_camera_shows_them() -> void:
	for view_size: Vector2i in VIEWS:
		var camera: Camera3D = _camera(view_size)
		for point: Vector2 in POINTS:
			var shown: Vector2 = camera.unproject_position(_projection.to_world(point))
			var gap: float = shown.distance_to(_on_screen(point, view_size))
			assert_almost_eq(gap, 0.0, TOLERANCE_PX, "%s %s" % [view_size, point])


func test_height_rises_straight_up_the_screen() -> void:
	var camera: Camera3D = _camera(VIEWS[0])
	for point: Vector2 in POINTS:
		var shown: Vector2 = camera.unproject_position(_projection.to_world(point, 100.0))
		var expected: Vector2 = point - Vector2(0.0, _projection.rise_px(100.0))
		assert_almost_eq(shown.distance_to(expected), 0.0, TOLERANCE_PX)


func test_a_model_bow_points_along_its_heading() -> void:
	var camera: Camera3D = _camera(VIEWS[0])
	var centre: Vector2 = NightRules.base_size() * 0.5
	for degrees: float in [0.0, 40.0, 135.0, -100.0]:
		var heading: Vector2 = Vector2.from_angle(deg_to_rad(degrees))
		var bow: Vector3 = _projection.model_basis(heading) * Vector3(100.0, 0.0, 0.0)
		var shown: Vector2 = camera.unproject_position(_projection.to_world(centre) + bow)
		assert_almost_eq((shown - centre).angle(), heading.angle(), 0.001, str(degrees))


func test_the_lamp_room_shows_at_the_lamp() -> void:
	var camera: Camera3D = _camera(VIEWS[0])
	var lamp: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	var foot: Vector2 = lamp + Vector2(0.0, VISUALS.tower_rise_px)
	var height: float = _projection.height_for_rise_px(VISUALS.tower_rise_px)
	var shown: Vector2 = camera.unproject_position(_projection.to_world(foot, height))
	assert_almost_eq(shown.distance_to(lamp), 0.0, TOLERANCE_PX)
