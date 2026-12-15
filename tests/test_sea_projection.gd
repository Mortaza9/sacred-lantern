extends GutTest
## The 3D camera must show every sea point where NightCamera says it shows, or touches and
## the rules would not match what the player sees.

const VISUALS: Visuals = preload("res://data/visuals.tres")
const BALANCE: Balance = preload("res://data/balance.tres")
## 9:16 and 9:21 phones and a 3:4 tablet, in base pixels.
const VIEWS: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2520), Vector2i(1440, 1920)]
const POINTS: PackedVector2Array = [
	Vector2(540, 960), Vector2(0, 300), Vector2(1080, 1920), Vector2(230, 1500), Vector2(900, 120)
]
const TOLERANCE_PX: float = 0.05

var _projection: SeaProjection


func before_each() -> void:
	_projection = SeaProjection.new(VISUALS, NightRules.base_size(), BALANCE.camera_depth_stretch)


func _fit(view_size: Vector2i) -> NightCamera:
	return NightCamera.fit(Vector2(view_size), NightRules.base_size(), BALANCE)


## A 3D camera set up as the night sets up its own.
func _camera(view_size: Vector2i) -> Camera3D:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = view_size
	add_child_autofree(viewport)
	var fit: NightCamera = _fit(view_size)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = fit.fov_deg()
	camera.transform = _projection.camera_transform(fit)
	viewport.add_child(camera)
	return camera


func test_a_point_on_the_sea_maps_there_and_back() -> void:
	for point: Vector2 in POINTS:
		var back: Vector2 = _projection.to_plane(_projection.to_world(point))
		assert_almost_eq(back.distance_to(point), 0.0, TOLERANCE_PX)


func test_sea_points_show_where_the_night_camera_says() -> void:
	for view_size: Vector2i in VIEWS:
		var camera: Camera3D = _camera(view_size)
		var fit: NightCamera = _fit(view_size)
		for point: Vector2 in POINTS:
			for height: float in [0.0, 120.0]:
				var world: Vector3 = _projection.to_world(point, height)
				var gap: float = camera.unproject_position(world).distance_to(
					fit.plane_to_screen(point, height)
				)
				assert_almost_eq(gap, 0.0, TOLERANCE_PX, "%s %s %s" % [view_size, point, height])


func test_a_model_bow_points_along_its_heading() -> void:
	var camera: Camera3D = _camera(VIEWS[0])
	var fit: NightCamera = _fit(VIEWS[0])
	var centre: Vector2 = NightRules.base_size() * 0.5
	var middle: Vector2 = fit.plane_to_screen(centre)
	for degrees: float in [0.0, 40.0, 135.0, -100.0]:
		var heading: Vector2 = Vector2.from_angle(deg_to_rad(degrees))
		var bow: Vector3 = _projection.model_basis(heading) * Vector3(10.0, 0.0, 0.0)
		var shown: Vector2 = camera.unproject_position(_projection.to_world(centre) + bow)
		var expected: Vector2 = fit.plane_to_screen(centre + heading * 10.0) - middle
		var turn: float = angle_difference((shown - middle).angle(), expected.angle())
		assert_almost_eq(turn, 0.0, 0.01, str(degrees))


func test_the_lamp_room_shows_at_the_lamp() -> void:
	var lamp: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	for view_size: Vector2i in VIEWS:
		var camera: Camera3D = _camera(view_size)
		var fit: NightCamera = _fit(view_size)
		var height: float = VISUALS.tower_height_px
		var foot: Vector2 = fit.foot_under(lamp, height)
		var shown: Vector2 = camera.unproject_position(_projection.to_world(foot, height))
		var gap: float = shown.distance_to(fit.plane_to_screen(lamp))
		assert_almost_eq(gap, 0.0, TOLERANCE_PX, str(view_size))
