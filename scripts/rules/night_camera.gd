class_name NightCamera
extends RefCounted
## The night's perspective camera, worked out in play world pixels (heights in pixels too), so
## the rules, touch and the 3D view all agree on what the screen shows. It stands behind the
## lighthouse and above the sea, looking out towards the horizon: far things show smaller.
##
## The 3D sea is the play world stretched in depth by Balance.camera_depth_stretch, which lets
## a low camera still frame all of it. The bottom edge of a base-size screen shows play y = base
## height at one screen pixel per play pixel. A taller or wider screen shows more around the
## same middle, as the 2D camera used to.
##
## Below, "depth" is a play y stretched into 3D, and the eye's ground point is in play pixels.

var view_size: Vector2
var pitch_rad: float
## Screen pixels per unit of tangent: the same on every screen.
var focal_px: float
var eye_ground_px: Vector2
var eye_height_px: float
var horizon_px: float
var depth_stretch: float


static func fit(size: Vector2, base_size_px: Vector2, b: Balance) -> NightCamera:
	var camera: NightCamera = NightCamera.new()
	camera.view_size = size
	camera.pitch_rad = deg_to_rad(b.camera_pitch_deg)
	camera.depth_stretch = b.camera_depth_stretch
	camera.horizon_px = b.horizon_px
	var half_fov: float = deg_to_rad(b.camera_fov_deg) * 0.5
	camera.focal_px = base_size_px.y * 0.5 / tan(half_fov)
	# The ray through the bottom edge of a base-size screen meets the sea at the base height,
	# where one screen pixel spans one play pixel across.
	var down: float = camera.pitch_rad + half_fov
	camera.eye_height_px = camera.focal_px * sin(down) / cos(half_fov)
	var back: float = camera.eye_height_px / tan(down)
	camera.eye_ground_px = Vector2(
		base_size_px.x * 0.5, base_size_px.y + back / camera.depth_stretch
	)
	return camera


## The camera's vertical field of view on this screen, in degrees.
func fov_deg() -> float:
	return rad_to_deg(2.0 * atan(view_size.y * 0.5 / focal_px))


## Turns the camera to look down by its pitch.
func basis() -> Basis:
	return Basis(Vector3.RIGHT, -pitch_rad)


## Where a point, height_px above the sea, shows on the screen.
func plane_to_screen(point_px: Vector2, height_px: float = 0.0) -> Vector2:
	var depth: float = _depth(point_px.y, height_px)
	var up: float = (
		(height_px - eye_height_px) * cos(pitch_rad) + _ahead(point_px.y) * sin(pitch_rad)
	)
	return Vector2(
		view_size.x * 0.5 + (point_px.x - eye_ground_px.x) / depth * focal_px,
		view_size.y * 0.5 - up / depth * focal_px
	)


## The sea point under a screen point. Past the horizon, where the sea cannot show, it gives
## the point on the horizon in the same direction, so aiming still works up there.
func screen_to_plane(screen_px: Vector2) -> Vector2:
	var across: float = (screen_px.x - view_size.x * 0.5) / focal_px
	var up: float = (view_size.y * 0.5 - screen_px.y) / focal_px
	var fall: float = sin(pitch_rad) - up * cos(pitch_rad)
	var forward: float = cos(pitch_rad) + up * sin(pitch_rad)
	if fall > 0.0:
		var reach: float = eye_height_px / fall
		var hit: Vector2 = Vector2(
			eye_ground_px.x + reach * across, eye_ground_px.y - reach * forward / depth_stretch
		)
		if hit.y >= horizon_px:
			return hit
	var to_horizon: float = _ahead(horizon_px) / maxf(forward, 0.0001)
	return Vector2(eye_ground_px.x + to_horizon * across, horizon_px)


## What the screen shows of the sea, from the bottom edge up to the horizon: a trapezoid, wider
## far away. Corners go top left, top right, bottom right, bottom left.
func view_polygon() -> PackedVector2Array:
	var top: float = screen_to_plane(Vector2(view_size.x * 0.5, 0.0)).y
	var bottom: float = screen_to_plane(Vector2(view_size.x * 0.5, view_size.y)).y
	var top_half: float = _half_width(top)
	var bottom_half: float = _half_width(bottom)
	var middle: float = eye_ground_px.x
	return PackedVector2Array(
		[
			Vector2(middle - top_half, top),
			Vector2(middle + top_half, top),
			Vector2(middle + bottom_half, bottom),
			Vector2(middle - bottom_half, bottom),
		]
	)


## How far past the bottom edge something this tall can stand and still show its top.
func rise_past_bottom_px(height_px: float) -> float:
	var bottom: float = screen_to_plane(Vector2(view_size.x * 0.5, view_size.y)).y
	return _ahead(bottom) / depth_stretch * height_px / eye_height_px


## Where something height_px tall must stand for its top to show over the sea point top_px.
func foot_under(top_px: Vector2, height_px: float) -> Vector2:
	var keep: float = (eye_height_px - height_px) / eye_height_px
	return eye_ground_px + (top_px - eye_ground_px) * keep


## How high the sky must reach, standing on the horizon, to fill the top of this screen.
func sky_height_px() -> float:
	var up: float = view_size.y * 0.5 / focal_px
	var fall: float = sin(pitch_rad) - up * cos(pitch_rad)
	var forward: float = cos(pitch_rad) + up * sin(pitch_rad)
	return eye_height_px - _ahead(horizon_px) * fall / forward


## Distance from the eye to a sea point, along the way the camera looks.
func _depth(y_px: float, height_px: float) -> float:
	return (eye_height_px - height_px) * sin(pitch_rad) + _ahead(y_px) * cos(pitch_rad)


## How far ahead of the eye, in 3D depth, a play world y lies.
func _ahead(y_px: float) -> float:
	return (eye_ground_px.y - y_px) * depth_stretch


func _half_width(y_px: float) -> float:
	return view_size.x * 0.5 * _depth(y_px, 0.0) / focal_px
