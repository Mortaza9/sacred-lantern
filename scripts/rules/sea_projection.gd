class_name SeaProjection
extends RefCounted
## Maps the flat play world (pixels, y down) onto the 3D sea, which is deeper than the play
## world by Balance.camera_depth_stretch (see NightCamera). Heights are not stretched.

var visuals: Visuals
var _centre: Vector2
var _unit: float
var _stretch: float


func _init(look: Visuals, base_size_px: Vector2, depth_stretch: float) -> void:
	visuals = look
	_centre = base_size_px * 0.5
	_unit = look.world_units_per_px
	_stretch = depth_stretch


func to_world(point_px: Vector2, height_px: float = 0.0) -> Vector3:
	var from_centre: Vector2 = point_px - _centre
	return Vector3(from_centre.x, height_px, from_centre.y * _stretch) * _unit


## The play world point under a 3D point at sea level.
func to_plane(world: Vector3) -> Vector2:
	return Vector2(world.x, world.z / _stretch) / _unit + _centre


func units(length_px: float) -> float:
	return length_px * _unit


## For flat things whose outline must match the rules, such as rocks and the beam: local x
## and z are play world pixels.
func footprint_basis() -> Basis:
	return Basis.from_scale(Vector3(1.0, 1.0, _stretch) * _unit)


## Turns 3D x and z at sea level into play world pixels, without the centre shift: what the
## sea and surf shaders need to share one swell.
func px_per_unit() -> Vector2:
	return Vector2(1.0, 1.0 / _stretch) / _unit


## For models, which are never stretched: turns local +x to a heading in the play world.
func model_basis(heading: Vector2) -> Basis:
	var yaw: float = atan2(-heading.y * _stretch, heading.x)
	return Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * _unit)


## The 3D camera that shows what camera works out.
func camera_transform(camera: NightCamera) -> Transform3D:
	return Transform3D(camera.basis(), to_world(camera.eye_ground_px, camera.eye_height_px))
