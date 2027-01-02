class_name WeatherRules
extends RefCounted
## Pure rule for each night's weather, what it does to the beam and the ships, and whether it
## brings a visitor.


## Weathers that may come on this day. Days past the cap use the cap day's.
static func unlocked(weathers: Array[Weather], day: int, cap_day: int) -> Array[Weather]:
	var d: int = mini(day, cap_day)
	var found: Array[Weather] = []
	for w: Weather in weathers:
		if w.first_day <= d:
			found.append(w)
	return found


## The same day of the same game always has the same weather. A weather's guaranteed day
## brings it; otherwise each weather gets its chance and the fallback takes the rest. Null only
## when the list has no fallback and nothing else came.
static func pick(weathers: Array[Weather], day: int, run_seed: int, cap_day: int) -> Weather:
	for w: Weather in weathers:
		if w.guaranteed_day > 0 and w.guaranteed_day == day:
			return w
	var options: Array[Weather] = unlocked(weathers, day, cap_day)
	options.sort_custom(func(a: Weather, b: Weather) -> bool: return a.id < b.id)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	# Its own seed, so the weather never moves in step with the night NightPlanner picks.
	rng.seed = hash([run_seed, day, "weather"])
	var roll: float = rng.randf()
	var fallback: Weather = null
	var total: float = 0.0
	for w: Weather in options:
		if w.is_fallback:
			fallback = w
			continue
		total += w.chance
		if roll < total:
			return w
	if fallback == null:
		push_warning("WeatherRules: no fallback weather for day %d" % day)
	return fallback


## Whether the weather's visitor comes tonight. The same day of the same game always gives the
## same answer. Never before its first day, nor for a weather with no visitor.
static func visitor_comes(w: Weather, day: int, run_seed: int) -> bool:
	if w == null or w.visitor == null or w.visitor_chance <= 0.0 or day < w.visitor_first_day:
		return false
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	# Its own seed, so it never moves in step with the weather or the night.
	rng.seed = hash([run_seed, day, "visitor"])
	return rng.randf() < w.visitor_chance


## A copy of b with the weather's effect on the beam and the ships' sway. Null weather
## changes nothing.
static func apply(b: Balance, w: Weather) -> Balance:
	var result: Balance = b.duplicate() as Balance
	if w != null:
		result.beam_range_ratio *= w.beam_range_multiplier
		result.ship_sway_px = w.sway_px
		result.ship_sway_period_s = w.sway_period_s
	return result
