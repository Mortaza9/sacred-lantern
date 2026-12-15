class_name IslandData
extends RefCounted
## One small island with its ring of small rocks, placed for one night only.

## The island itself, as a circle around its outline.
var land: RockData
## The small rocks around it, in the play world.
var rocks: Array[RockData] = []
## Picks the outline shapes, so the island looks the same for as long as it is used.
var shape_seed: int = 0


func _init(centre: Vector2 = Vector2.ZERO, radius: float = 0.0, seed_value: int = 0) -> void:
	land = IslandData.circle(centre, radius)
	shape_seed = seed_value


## A circle the danger rules understand.
static func circle(centre: Vector2, radius: float) -> RockData:
	var rock: RockData = RockData.new()
	rock.position = centre
	rock.radius = radius
	return rock


## Moves the island and its rocks together.
func move_by(offset: Vector2) -> void:
	for obstacle: RockData in obstacles():
		obstacle.position += offset


## The island first, then its rocks.
func obstacles() -> Array[RockData]:
	var all: Array[RockData] = [land]
	all.append_array(rocks)
	return all


## How far from the island's centre its farthest rock edge reaches.
func extent() -> float:
	var reach: float = land.radius
	for rock: RockData in rocks:
		reach = maxf(reach, land.position.distance_to(rock.position) + rock.radius)
	return reach
