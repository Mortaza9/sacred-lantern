class_name LightRules
extends RefCounted
## Pure rules for what the beam's cone touches, so islands are lit by the same sector the
## ships are (NightRules.cone_polygon). No nodes, so they can be unit tested.


## True when any part of the circle touches the sector with its tip at tip, pointing along
## angle_rad, cone_deg wide and range_px long. Angles in radians, y down as in the play world.
static func is_circle_in_cone(
	centre: Vector2, radius: float, tip: Vector2, angle_rad: float, cone_deg: float, range_px: float
) -> bool:
	var offset: Vector2 = centre - tip
	var distance: float = offset.length()
	if distance <= radius:
		return true
	if distance > range_px + radius:
		return false
	var half: float = deg_to_rad(cone_deg) * 0.5
	if absf(angle_difference(angle_rad, offset.angle())) <= half:
		return true
	# Outside the cone's angle: the nearest part of the cone is one of its two straight edges.
	# Both are checked in turn rather than through an array, so nothing is allocated per call.
	return (
		_is_circle_near_edge(centre, radius, tip, angle_rad - half, range_px)
		or _is_circle_near_edge(centre, radius, tip, angle_rad + half, range_px)
	)


## True when the circle touches the straight edge from tip along edge_angle_rad.
static func _is_circle_near_edge(
	centre: Vector2, radius: float, tip: Vector2, edge_angle_rad: float, range_px: float
) -> bool:
	var edge_end: Vector2 = tip + Vector2.from_angle(edge_angle_rad) * range_px
	var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(centre, tip, edge_end)
	return nearest.distance_to(centre) <= radius
