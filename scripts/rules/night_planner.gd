class_name NightPlanner
extends RefCounted
## Pure rule for which night a day plays.


## Nights that may be played on this day. Days past the cap play the cap day's nights.
static func nights_for_day(
	nights: Array[NightSchedule], day: int, cap_day: int
) -> Array[NightSchedule]:
	var d: int = mini(day, cap_day)
	var found: Array[NightSchedule] = []
	for night: NightSchedule in nights:
		if night.covers_day(d):
			found.append(night)
	return found


## The same day of the same game always plays the same night. When no night covers the day,
## the latest one that has started does, so play never stops.
static func pick(
	nights: Array[NightSchedule], day: int, run_seed: int, cap_day: int
) -> NightSchedule:
	var options: Array[NightSchedule] = nights_for_day(nights, day, cap_day)
	if not options.is_empty():
		return options[absi(hash([run_seed, day])) % options.size()]
	var best: NightSchedule = null
	for night: NightSchedule in nights:
		if night.first_day <= mini(day, cap_day):
			if best == null or night.first_day > best.first_day:
				best = night
	if best == null and not nights.is_empty():
		best = nights[0]
	return best
