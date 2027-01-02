class_name ShipRules
extends RefCounted
## Pure rules for what sets one ship type apart: fleeing when lit, not fearing rocks, visitors
## and what each pays, wrecked ones too; and how waves sway a ship. No nodes, so they can be
## unit tested.
## Danger and avoidance are in NightRules.

## (1 + sqrt(5)) / 2. Steps of it around a circle never line up, however many.
const GOLDEN_RATIO: float = 1.618033988749895


## Coins a ship pays on leaving safely. A visitor pays nothing; a ship that fled pays its
## lit reward, which may be negative; a ship that never earns the bonus pays its base reward.
static func exit_reward(type: ShipType, max_danger: float, fled: bool, b: Balance) -> int:
	if type.is_visitor:
		return 0
	if fled:
		return type.lit_reward
	if not type.pays_safe_bonus:
		return type.reward
	return NightRules.ship_reward(type.reward, max_danger, b)


## Coins the rowboat's rescued crew pays for a wrecked ship: a share of its base reward
## (Balance.wreck_reward_ratio, 0 until the rowboat is bought), never the safe-exit bonus.
static func rescue_reward(base_reward: int, b: Balance) -> int:
	return roundi(base_reward * b.wreck_reward_ratio)


## True when rocks are no danger to the ship: its danger never rises.
static func is_rock_immune(type: ShipType) -> bool:
	return type.danger_rate_multiplier <= 0.0


## True once a ship that flees when lit has been in the beam long enough, added up.
static func should_flee(type: ShipType, lit_time_s: float, b: Balance) -> bool:
	return type.flees_when_lit and lit_time_s >= b.flee_after_lit_s


## True when a ship counts towards the night: saved, wrecked and keeping the night going.
static func counts_for_night(type: ShipType) -> bool:
	return not type.is_visitor


## True once a visitor has been in the beam long enough, added up, to count as sighted.
static func is_sighted(type: ShipType, lit_time_s: float, b: Balance) -> bool:
	return type.is_visitor and lit_time_s >= b.visitor_sighted_after_lit_s


## How far waves have swayed a ship across its route time_s after it appeared: a smooth
## to and fro of b.ship_sway_px either side, once every b.ship_sway_period_s. phase, in
## whole sways, sets where in its sway each ship starts. 0 on calm water.
static func sway_offset(time_s: float, phase: float, b: Balance) -> float:
	if b.ship_sway_px <= 0.0 or b.ship_sway_period_s <= 0.0:
		return 0.0
	return b.ship_sway_px * sin(TAU * (time_s / b.ship_sway_period_s + phase))


## Where in its sway a ship starts, in whole sways, from its place in the night's list of
## ships. Spread by the golden ratio, so no two ships of a night sway in step.
static func sway_phase(index: int) -> float:
	return fposmod(float(index) * GOLDEN_RATIO, 1.0)


## How much of the sway reaches a ship whose nearest rock edge is gap_px away, from 0 to 1.
## None within the danger reach (Balance.danger_radius_ship_lengths ship lengths), growing to
## all of it over Balance.ship_sway_shelter_px beyond. As that is at least the sway itself,
## swaying never takes a ship nearer a rock than its danger reach: the waves never put a
## ship in danger, and near rocks it sails just as on a calm night.
static func sway_shelter(gap_px: float, ship_length_px: float, b: Balance) -> float:
	var reach: float = b.danger_radius_ship_lengths * ship_length_px
	var fade: float = maxf(b.ship_sway_shelter_px, b.ship_sway_px)
	if fade <= 0.0:
		return 1.0
	return clampf((gap_px - reach) / fade, 0.0, 1.0)
