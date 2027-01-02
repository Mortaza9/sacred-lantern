class_name RepairRules
extends RefCounted
## Pure rules for the lighthouse's damaged parts: what damage does to the tuning, and which
## parts a storm damages.


## A copy of b with every damaged part's stat weakened by its penalty. Ids of parts not in
## the list change nothing. The base is never changed.
static func apply(b: Balance, parts: Array[RepairPart], damaged: Array[String]) -> Balance:
	var result: Balance = b.duplicate() as Balance
	for part: RepairPart in parts:
		if not part.id in damaged:
			continue
		if part.stat in result:
			result.set(part.stat, float(result.get(part.stat)) * (1.0 - part.penalty_ratio))
		else:
			push_warning("RepairRules: %s weakens unknown stat %s" % [part.id, part.stat])
	return result


## The ids of the parts a night of this weather damages, in the parts' order. The weather
## damages a count of different parts from its damage_count range, picked from every part
## whether damaged already or not (a part hit again just stays damaged). Each hit is then
## stopped with block_chance. The same seed always gives the same parts.
static func storm_damage(
	parts: Array[RepairPart], w: Weather, block_chance: float, rng_seed: int
) -> Array[String]:
	var hit: Array[String] = []
	if w == null or w.damage_count.y <= 0 or parts.is_empty():
		return hit
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = rng_seed
	var low: int = maxi(w.damage_count.x, 0)
	var count: int = mini(rng.randi_range(low, maxi(w.damage_count.y, low)), parts.size())
	# Picked by id, so the order the files load in never changes the result.
	var ids: Array[String] = []
	for part: RepairPart in parts:
		ids.append(part.id)
	ids.sort()
	_shuffle(ids, rng)
	var kept: Array[String] = []
	for i: int in count:
		if rng.randf() >= block_chance:
			kept.append(ids[i])
	for part: RepairPart in parts:
		if part.id in kept:
			hit.append(part.id)
	return hit


## The parts of the list that are damaged, in the list's order.
static func damaged_parts(parts: Array[RepairPart], damaged: Array[String]) -> Array[RepairPart]:
	var found: Array[RepairPart] = []
	for part: RepairPart in parts:
		if part.id in damaged:
			found.append(part)
	return found


## Fisher-Yates with the given generator, so a seed always gives the same order.
static func _shuffle(items: Array[String], rng: RandomNumberGenerator) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: String = items[i]
		items[i] = items[j]
		items[j] = swap
