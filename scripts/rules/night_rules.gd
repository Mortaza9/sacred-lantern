class_name NightRules
extends RefCounted
## Pure night shift rules with no nodes, so they can be unit tested.

## Top of the danger meter: the ship runs aground here.
const DANGER_MAX: float = 100.0


## Where the lamp stands in the fixed play world.
static func lighthouse_position(balance: Balance, base_size: Vector2) -> Vector2:
	return base_size * balance.lighthouse_pos_ratio


## The design resolution from the project settings, not the current window size.
static func base_size() -> Vector2:
	var width: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	return Vector2(width, height)


## One physics step of the beam turning towards target, the shortest way round. Angles in radians.
## Turns at full speed, then slows once the gap is under beam_ease_deg.
static func step_beam_angle(current: float, target: float, delta: float, balance: Balance) -> float:
	var gap: float = angle_difference(current, target)
	var ease_rad: float = deg_to_rad(balance.beam_ease_deg)
	var speed_ratio: float = 1.0
	if ease_rad > 0.0:
		speed_ratio = clampf(absf(gap) / ease_rad, balance.beam_ease_min_ratio, 1.0)
	var step: float = deg_to_rad(balance.beam_rotation_deg_s) * speed_ratio * delta
	if absf(gap) <= step:
		return wrapf(target, -PI, PI)
	return wrapf(current + signf(gap) * step, -PI, PI)


## Oil left after one physics step. It burns only while the lamp is on and never goes below 0.
static func step_oil(oil: float, delta: float, lamp_on: bool, balance: Balance) -> float:
	var burnt: float = balance.oil_use_per_s * delta if lamp_on else 0.0
	return maxf(oil - burnt, 0.0)


## True when a finger that went down at start and up at end was a short tap on the lamp.
static func is_lamp_tap(
	start: Vector2, end: Vector2, duration_s: float, lamp_pos: Vector2, balance: Balance
) -> bool:
	return (
		start.distance_to(lamp_pos) <= balance.lamp_tap_radius_px
		and duration_s <= balance.tap_max_duration_s
		and start.distance_to(end) <= balance.tap_max_move_px
	)


## True when the night's time is up, or every scheduled ship has appeared and none is left.
## A wrecking ship counts as left until it has faded.
static func is_night_over(
	elapsed_s: float, all_spawned: bool, ships_left: int, balance: Balance
) -> bool:
	return elapsed_s >= balance.night_duration_s or (all_spawned and ships_left == 0)


## True when a ship's centre is within reach of the rock's edge for danger to rise.
static func is_near_rock(
	point: Vector2, rock: RockData, ship_length_px: float, balance: Balance
) -> bool:
	var reach: float = rock.radius + balance.danger_radius_ship_lengths * ship_length_px
	return point.distance_to(rock.position) <= reach


## The rock with the closest edge among those within reach of point, or null when clear.
static func find_near_rock(
	point: Vector2, rocks: Array[RockData], ship_length_px: float, balance: Balance
) -> RockData:
	var nearest: RockData = null
	var nearest_gap: float = INF
	for rock: RockData in rocks:
		var gap: float = point.distance_to(rock.position) - rock.radius
		if gap < nearest_gap and is_near_rock(point, rock, ship_length_px, balance):
			nearest = rock
			nearest_gap = gap
	return nearest


## One physics step of a ship's danger meter. Light wins over rocks; a dark ship clear of
## rocks holds its value.
static func step_danger(
	danger: float, delta: float, lit: bool, near_rock: bool, rise_mult: float, balance: Balance
) -> float:
	var rate: float = 0.0
	if lit:
		rate = -balance.danger_fall_per_s
	elif near_rock:
		rate = balance.danger_rise_per_s * rise_mult
	return clampf(danger + rate * delta, 0.0, DANGER_MAX)


## Which way along side_axis leads away from the rock: -1 or 1. With the rock dead ahead or
## astern, the ship keeps to the side it already leans to.
static func avoid_side(
	point: Vector2, rock_position: Vector2, side_axis: Vector2, offset: float
) -> float:
	var away: float = (point - rock_position).dot(side_axis)
	if is_zero_approx(away):
		return -1.0 if offset < 0.0 else 1.0
	return signf(away)


## True once the rock is so far astern that drifting back to the route cannot bring the
## ship within its reach again. heading is a unit vector.
static func is_rock_behind(
	point: Vector2, heading: Vector2, rock: RockData, ship_length_px: float, balance: Balance
) -> bool:
	var reach: float = rock.radius + balance.danger_radius_ship_lengths * ship_length_px
	return (rock.position - point).dot(heading) < -reach


## One physics step of a ship's sideways offset from its route. push is -1 or 1 while the
## ship eases away from a rock, otherwise 0. holding keeps the offset until that rock is behind.
static func step_avoid_offset(
	offset: float, delta: float, push: float, holding: bool, turn_rate: float, balance: Balance
) -> float:
	if not is_zero_approx(push):
		var step: float = push * balance.avoid_speed_px_s * turn_rate * delta
		return clampf(offset + step, -balance.avoid_offset_max_px, balance.avoid_offset_max_px)
	if holding:
		return offset
	return move_toward(offset, 0.0, balance.return_speed_px_s * delta)


## Coins paid for a ship that leaves safely: its base reward, plus a bonus when its highest
## danger never passed the threshold. Rounded per ship.
static func ship_reward(base: int, max_danger: float, balance: Balance) -> int:
	var reward: float = float(base)
	if max_danger <= balance.safe_bonus_threshold:
		reward *= 1.0 + balance.safe_bonus_ratio
	return roundi(reward)


## Where a wrecking ship comes to rest: on its own side of the rock, with the bow up on it.
static func wreck_rest_point(
	from: Vector2, rock: RockData, ship_length_px: float, balance: Balance
) -> Vector2:
	var reach: float = rock.radius + ship_length_px * (0.5 - balance.wreck_beach_overlap_ratio)
	return rock.position + rock.position.direction_to(from) * reach


## A sector with its tip at the origin, pointing along +x. Has segments + 2 points.
static func cone_polygon(angle_deg: float, range_px: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	var half: float = deg_to_rad(angle_deg) * 0.5
	for i: int in segments + 1:
		var angle: float = lerpf(-half, half, float(i) / float(segments))
		points.append(Vector2.from_angle(angle) * range_px)
	return points


## What a screen shows of the play world. The camera keeps the world centred, and view_size
## is the viewport's size in world pixels.
static func view_rect(view_size: Vector2, base_size_px: Vector2) -> Rect2:
	return Rect2((base_size_px - view_size) * 0.5, view_size)


## The view grown downwards, as something tall that has sunk below the bottom edge can still
## show its top.
static func view_with_rise(view: Rect2, rise_px: float) -> Rect2:
	return view.grow_side(SIDE_BOTTOM, rise_px)


## True when something drawn up to reach from centre can show in view.
static func is_in_view(centre: Vector2, reach: float, view: Rect2) -> bool:
	return view.grow(reach).has_point(centre)
