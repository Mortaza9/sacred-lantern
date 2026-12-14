class_name SeaProjection
extends RefCounted
## Maps the flat play world (pixels, y down) onto the 3D sea, seen by a tilted orthographic
## camera. Every point at sea level shows exactly where the 2D camera would show it, so touch
## and the rules need no change. Heights only rise straight up the screen.

var visuals: Visuals
var _centre: Vector2
var _unit: float
var _tilt_rad: float


func _init(look: Visuals, base_size_px: Vector2) -> void:
	visuals = look
	_centre = base_size_px * 0.5
	_unit = look.world_units_per_px
	_tilt_rad = deg_to_rad(look.tilt_deg)


func to_world(point_px: Vector2, height_px: float = 0.0) -> Vector3:
	var from_centre: Vector2 = point_px - _centre
	return Vector3(from_centre.x, height_px, from_centre.y / sin(_tilt_rad)) * _unit


## The play world point under a 3D point at sea level.
func to_plane(world: Vector3) -> Vector2:
	return Vector2(world.x, world.z * sin(_tilt_rad)) / _unit + _centre


func units(length_px: float) -> float:
	return length_px * _unit


## For flat things whose outline must match the rules, such as rocks and the beam: local x
## and z are play world pixels.
func footprint_basis() -> Basis:
	return Basis.from_scale(Vector3(1.0, 1.0, 1.0 / sin(_tilt_rad)) * _unit)


## For models, which are never stretched: turns local +x to a heading in the play world.
func model_basis(heading: Vector2) -> Basis:
	var yaw: float = atan2(-heading.y / sin(_tilt_rad), heading.x)
	return Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * _unit)


## How far up the screen something this high is drawn.
func rise_px(height_px: float) -> float:
	return height_px * cos(_tilt_rad)


func height_for_rise_px(rise: float) -> float:
	return rise / cos(_tilt_rad)


## The camera, aimed at the middle of the play world.
func camera_transform() -> Transform3D:
	var basis: Basis = Basis(Vector3.RIGHT, -_tilt_rad)
	return Transform3D(basis, basis.z * units(visuals.camera_distance_px))


## The camera's orthographic height for a viewport of this size in world pixels.
func camera_size(view_size_px: Vector2) -> float:
	return units(view_size_px.y)
