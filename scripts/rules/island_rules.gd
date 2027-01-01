class_name IslandRules
extends RefCounted
## How the keeper's island grows with the total ships saved. Pure rules: the stages come
## from data/island/ and may be in any order.


## The highest stage the island has reached, or null when no stage is reached (or none exist).
static func stage_for(stages: Array[IslandStage], ships_saved: int) -> IslandStage:
	var best: IslandStage = null
	for stage: IslandStage in stages:
		if stage.ships_saved_needed > ships_saved:
			continue
		if best == null or stage.ships_saved_needed > best.ships_saved_needed:
			best = stage
	return best


## The stage the island grows into next, or null at the top stage.
static func next_stage(stages: Array[IslandStage], ships_saved: int) -> IslandStage:
	var next: IslandStage = null
	for stage: IslandStage in stages:
		if stage.ships_saved_needed <= ships_saved:
			continue
		if next == null or stage.ships_saved_needed < next.ships_saved_needed:
			next = stage
	return next


## Ships still to save before the next stage. 0 at the top stage: below it at least one ship
## is always needed, so 0 only ever means there is nothing left to grow into.
static func ships_to_next(stages: Array[IslandStage], ships_saved: int) -> int:
	var next: IslandStage = next_stage(stages, ships_saved)
	if next == null:
		return 0
	return next.ships_saved_needed - ships_saved
