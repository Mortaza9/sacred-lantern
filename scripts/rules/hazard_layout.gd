class_name HazardLayout
extends RefCounted
## The islands of one night, placed at random when the night starts. Not saved.

var islands: Array[IslandData] = []
## The night the layout was made for. Empty for a layout made by hand, which fits any night.
var night_id: String = ""
## The seed the layout was made from, so a layout can be made again for a bug report.
var layout_seed: int = 0
## True when no random layout passed and the night's fallback seed was used.
var used_fallback: bool = false


## A layout of one bare island, mostly for tests.
static func one_island(centre: Vector2, radius: float) -> HazardLayout:
	var layout: HazardLayout = HazardLayout.new()
	layout.islands.append(IslandData.new(centre, radius))
	return layout


## Every island and rock in one list, the islands' own circles among them.
func obstacles() -> Array[RockData]:
	var all: Array[RockData] = []
	for island: IslandData in islands:
		all.append_array(island.obstacles())
	return all
