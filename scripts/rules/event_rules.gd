class_name EventRules
extends RefCounted
## Pure rules for the day's event: which one a day brings, and which upgrade a sale is on.
## Each draw has its own seed from the game's run_seed and the day, so the same day of the
## same game always brings the same, also after loading.


## The event this day brings, or null for none. Nothing comes before Balance.event_first_day
## or an event's own first day, and an event that happens once never comes again (seen holds
## the ids of every event that has happened). An event that has not come by its
## guaranteed_by_day comes on it, before any roll. Otherwise Balance.event_chance_per_day of
## days bring one, picked by weight.
static func pick(
	events: Array[GameEvent], day: int, run_seed: int, seen: Array[String], b: Balance
) -> GameEvent:
	if day < b.event_first_day:
		return null
	var open: Array[GameEvent] = _can_come(events, day, seen)
	var due: GameEvent = _due(open, day)
	if due != null:
		return due
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([run_seed, day, "event"])
	if rng.randf() >= b.event_chance_per_day:
		return null
	return _by_weight(open, rng)


## The events that may come on this day: past their first day, and not a once-only event that
## has happened.
static func _can_come(events: Array[GameEvent], day: int, seen: Array[String]) -> Array[GameEvent]:
	var open: Array[GameEvent] = []
	for event: GameEvent in events:
		if event == null or day < event.first_day:
			continue
		if event.once and event.id in seen:
			continue
		open.append(event)
	return open


## The event that must come today, the one overdue the longest first, or null.
static func _due(open: Array[GameEvent], day: int) -> GameEvent:
	var due: GameEvent = null
	for event: GameEvent in open:
		if event.guaranteed_by_day <= 0 or day < event.guaranteed_by_day:
			continue
		if due == null or event.guaranteed_by_day < due.guaranteed_by_day:
			due = event
	return due


static func _by_weight(open: Array[GameEvent], rng: RandomNumberGenerator) -> GameEvent:
	var total: float = 0.0
	for event: GameEvent in open:
		total += maxf(event.weight, 0.0)
	if total <= 0.0:
		return null
	var roll: float = rng.randf() * total
	for event: GameEvent in open:
		var weight: float = maxf(event.weight, 0.0)
		if roll < weight:
			return event
		roll -= weight
	# Float leftovers land on the last event that can be picked.
	for i: int in range(open.size() - 1, -1, -1):
		if open[i].weight > 0.0:
			return open[i]
	return null


## The upgrade a sale on this day is on: one not yet at its top level, at random, the same
## one for the same day of the same game. Null when every upgrade is at its top level.
static func sale_target(
	upgrades: Array[Upgrade], levels: Dictionary, day: int, run_seed: int
) -> Upgrade:
	var open: Array[Upgrade] = []
	for u: Upgrade in upgrades:
		var level: int = int(levels.get(u.id, 0))
		if EconomyRules.upgrade_cost(u, level) >= 0:
			open.append(u)
	if open.is_empty():
		return null
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([run_seed, day, "sale"])
	return open[rng.randi_range(0, open.size() - 1)]


## The events that can bring what they promise now: a sale needs an upgrade not yet at its
## top level. GameState picks from these, so a sale never comes with nothing to sell.
static func possible(
	events: Array[GameEvent], upgrades: Array[Upgrade], levels: Dictionary
) -> Array[GameEvent]:
	var any_open: bool = sale_target(upgrades, levels, 0, 0) != null
	var found: Array[GameEvent] = []
	for event: GameEvent in events:
		if event != null and (event.sale_ratio <= 0.0 or any_open):
			found.append(event)
	return found
