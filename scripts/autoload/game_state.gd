# gdlint: disable=max-public-methods
# It owns every piece of lasting state (CLAUDE.md), so it has more entry points than most.
extends Node
## Single owner of all lasting game state. Scenes read and change state here,
## and listen to its signals. SaveManager serializes it with to_save_dict / from_dict.

signal coins_changed(new_value: int)
signal oil_changed(new_value: float)
signal driftwood_changed(new_value: int)
signal day_started(day: int)
## The game moved between the day and the night. SaveManager saves on it.
signal phase_changed(phase: Phase)
## Something was bought in the shop. SaveManager saves on it.
signal purchase_made
## A letter was opened for the first time. SaveManager saves on it.
signal letter_read(letter_id: String)
## A part was damaged by a storm or fixed. A fix also emits purchase_made, which saves.
signal damage_changed
## The day that just dawned brought this event, and what it brings is given. The save that
## follows at dawn (phase_changed) keeps it.
signal event_arrived(event_id: String)

enum Phase { DAY, NIGHT }

const SAVE_VERSION: int = 3
const UPGRADES_DIR: String = "res://data/upgrades"
const NIGHTS_DIR: String = "res://data/nights"
const WEATHER_DIR: String = "res://data/weather"
const LETTERS_DIR: String = "res://data/letters"
const REPAIRS_DIR: String = "res://data/repairs"
const EVENTS_DIR: String = "res://data/events"
const ISLAND_DIR: String = "res://data/island"
const DECORATIONS_DIR: String = "res://data/decorations"
## Less room than this in the tank counts as none, so float leftovers never sell free oil.
const FULL_EPSILON: float = 0.01

var balance: Balance = preload("res://data/balance.tres")
## The player's settings. Not part of a game: SaveManager keeps them in their own file.
var settings: GameSettings = (
	(preload("res://data/default_settings.tres") as GameSettings).duplicate()
)
var day: int = 1
var coins: int = 0
var oil: float = balance.tank_size
var driftwood: int = 0
var ships_saved_total: int = 0
## Every ship that ran aground in this game. Wreck letters arrive on it.
var wrecks_total: int = 0
## Upgrade id -> current level (0 = not bought).
var upgrade_levels: Dictionary = {}
var letters_read: Array[String] = []
## Ids of the lighthouse parts damaged by storms and not fixed yet.
var damaged_parts: Array[String] = []
## Nights a visitor such as the ghost ship was sighted in the beam.
var ghost_sightings: int = 0
## Ids of the decorations earned for the island, each once, in the order they were earned.
var decorations: Array[String] = []
## Id of the event today brought, given at dawn. Empty on a day without one.
var today_event_id: String = ""
## Ids of every event that has happened in this game, each once.
var events_seen: Array[String] = []
## Id of the upgrade today's sale is on. Empty when there is no sale, or once it is bought.
var sale_upgrade_id: String = ""
## The stray cat has come: the keeper can pet it on the island.
var pet_unlocked: bool = false
var full_game_unlocked: bool = false
## Picks each day's night, so a day replayed after a crash plays the same one.
var run_seed: int = 0
## Every upgrade and night in data/. Tests may replace them.
var upgrades: Array[Upgrade] = []
var nights: Array[NightSchedule] = []
var weathers: Array[Weather] = []
var letters: Array[Letter] = []
var repair_parts: Array[RepairPart] = []
var events: Array[GameEvent] = []
## The island's stages, fewest ships first, and every decoration the island can show.
var island_stages: Array[IslandStage] = []
var decoration_items: Array[Decoration] = []
## Whether a night is being played. Not saved: a game always loads into the day.
var phase: Phase = Phase.DAY
## Oil the supply boat brought this dawn, for the day hub. Not saved.
var last_ration: float = 0.0
## The night being played. Not saved.
var selected_night: NightSchedule
## The weather of the night being played. Not saved: the day and run_seed pick it again.
var selected_weather: Weather
## This night's islands, placed at random as it starts. Not saved.
var night_layout: HazardLayout
## The night that just ended, for the results card. Not saved.
var last_night_result: NightResult
## The saved values from just before the night, written while it is played. Not saved.
var _before_night: Dictionary = {}
## Tonight's night as played, made once from what _tonight_key names (the written night,
## whether it is mirrored, the visitor), so asking again gives the same copy. Not saved: the
## day and run_seed make it again.
var _tonight: NightSchedule
var _tonight_key: Array = []
## The day whose event card the day hub has shown since the game was loaded. Not saved, so a
## game loaded mid-day shows today's event once more, and never gives it again.
var _event_card_day: int = 0


func _ready() -> void:
	upgrades.assign(ContentLoader.load_all(UPGRADES_DIR))
	upgrades.sort_custom(func(a: Upgrade, b: Upgrade) -> bool: return a.sort_order < b.sort_order)
	nights.assign(ContentLoader.load_all(NIGHTS_DIR))
	weathers.assign(ContentLoader.load_all(WEATHER_DIR))
	letters.assign(ContentLoader.load_all(LETTERS_DIR))
	repair_parts.assign(ContentLoader.load_all(REPAIRS_DIR))
	repair_parts.sort_custom(
		func(a: RepairPart, b: RepairPart) -> bool: return a.sort_order < b.sort_order
	)
	events.assign(ContentLoader.load_all(EVENTS_DIR))
	events.sort_custom(func(a: GameEvent, b: GameEvent) -> bool: return a.id < b.id)
	island_stages.assign(ContentLoader.load_all(ISLAND_DIR))
	island_stages.sort_custom(
		func(a: IslandStage, b: IslandStage) -> bool:
			return a.ships_saved_needed < b.ships_saved_needed
	)
	decoration_items.assign(ContentLoader.load_all(DECORATIONS_DIR))
	settings.changed.connect(_apply_locale)
	_apply_locale()


func add_coins(amount: int) -> void:
	coins = maxi(coins + amount, 0)
	coins_changed.emit(coins)


func spend_coins(amount: int) -> bool:
	if amount > coins:
		return false
	coins -= amount
	coins_changed.emit(coins)
	return true


func add_driftwood(amount: int) -> void:
	driftwood = maxi(driftwood + amount, 0)
	driftwood_changed.emit(driftwood)


func spend_driftwood(amount: int) -> bool:
	if amount > driftwood:
		return false
	driftwood -= amount
	driftwood_changed.emit(driftwood)
	return true


func set_oil(value: float) -> void:
	oil = maxf(value, 0.0)
	oil_changed.emit(oil)


func get_upgrade_level(upgrade_id: String) -> int:
	return int(upgrade_levels.get(upgrade_id, 0))


## The tuning with every bought upgrade added. The beam and the tank read this.
func upgraded_balance() -> Balance:
	return UpgradeRules.apply(balance, upgrades, upgrade_levels)


func tank_size() -> float:
	return upgraded_balance().tank_size


## Room left in the tank. A sliver below FULL_EPSILON counts as full.
func tank_space() -> float:
	var space: float = tank_size() - oil
	return space if space >= FULL_EPSILON else 0.0


## Tonight's night for this day of this game, as it is played: mirrored on some days, with
## the ship today's event sends trailing one of the night's lanes, and with the weather's
## visitor on the nights it comes. The same day of the same game always gives the same night,
## also after loading, and the same copy while the day lasts, so the day hub and the night
## agree on it. Extra ships sail the mirrored night mirrored too.
func tonight() -> NightSchedule:
	var base: NightSchedule = NightPlanner.pick(nights, day, run_seed, balance.difficulty_cap_day)
	if base == null:
		return null
	var mirror: bool = base.can_mirror and NightVariants.is_mirrored(day, run_seed, balance)
	var follower: ShipSpawn = tonight_event_ship()
	var visitor: ShipSpawn = tonight_visitor()
	if not mirror and follower == null and visitor == null:
		return base
	var key: Array = [base, mirror, follower, visitor]
	if _tonight == null or _tonight_key != key:
		_tonight_key = key
		var night: NightSchedule = base
		if follower != null:
			night = NightVariants.with_follower(night, follower, balance)
		if visitor != null:
			night = NightVariants.with_extras(night, [visitor])
		if mirror:
			night = NightVariants.mirrored(night, mirror_width_px())
		_tonight = night
	return _tonight


## The ship today's event sends tonight, such as a lost rowboat, or null. It trails a lane
## of the night (NightVariants.with_follower).
func tonight_event_ship() -> ShipSpawn:
	var event: GameEvent = today_event()
	return event.night_spawn if event != null else null


## The visitor that sails tonight, as tonight's weather brings it, or null on most nights.
func tonight_visitor() -> ShipSpawn:
	var weather: Weather = tonight_weather()
	return weather.visitor if WeatherRules.visitor_comes(weather, day, run_seed) else null


## Nights are mirrored about the lighthouse: this is twice its distance from the left edge.
func mirror_width_px() -> float:
	return 2.0 * NightRules.lighthouse_position(balance, NightRules.base_size()).x


## Tonight's weather for this day of this game. The day hub shows it as the forecast.
func tonight_weather() -> Weather:
	return WeatherRules.pick(weathers, day, run_seed, balance.difficulty_cap_day)


## The tuning with every bought upgrade added and every damaged part's penalty taken off.
func repaired_balance() -> Balance:
	return RepairRules.apply(upgraded_balance(), repair_parts, damaged_parts)


## The tuning the night plays with: the upgrades, the damage, then the weather on top.
func night_balance() -> Balance:
	return WeatherRules.apply(repaired_balance(), selected_weather)


## The damaged parts, in the order the repairs screen lists them.
func damaged_repair_parts() -> Array[RepairPart]:
	return RepairRules.damaged_parts(repair_parts, damaged_parts)


## Whether this part can be fixed now: damaged, and enough coins and driftwood for it.
func can_repair(part: RepairPart) -> bool:
	return part.id in damaged_parts and part.coin_cost <= coins and part.driftwood_cost <= driftwood


## Fixes a damaged part with its coins and driftwood. False, and nothing changes, when the part
## is not damaged or either is short.
func repair(part: RepairPart) -> bool:
	if not can_repair(part):
		return false
	spend_coins(part.coin_cost)
	if part.driftwood_cost > 0:
		spend_driftwood(part.driftwood_cost)
	damaged_parts.erase(part.id)
	damage_changed.emit()
	purchase_made.emit()
	return true


## Letters in the mailbox, in the order it lists them: all that have arrived, or only those
## not read yet.
func mailbox_letters(unread_only: bool = false) -> Array[Letter]:
	var counters: Dictionary = {
		"day": day, "ships_saved": ships_saved_total, "wrecks": wrecks_total
	}
	var arrived: Array[Letter] = LetterRules.arrived(letters, counters)
	return LetterRules.unread(arrived, letters_read) if unread_only else arrived


## Marks a letter read. Reading it again changes nothing and emits nothing.
func mark_letter_read(letter_id: String) -> void:
	if letter_id.is_empty() or letter_id in letters_read:
		return
	letters_read.append(letter_id)
	letter_read.emit(letter_id)


func start_next_day() -> void:
	day += 1
	day_started.emit(day)


## Starts over: day 1, the starting purse, a full base tank, no upgrades.
func new_game() -> void:
	from_dict({})
	coins = balance.starting_coins
	run_seed = randi()
	coins_changed.emit(coins)
	driftwood_changed.emit(driftwood)
	oil_changed.emit(oil)
	damage_changed.emit()
	phase_changed.emit(phase)


## Buys up to this much oil, capped at the room in the tank. False, and nothing changes, when
## the tank is full or the coins are short.
func buy_oil(units: float) -> bool:
	var amount: float = minf(units, tank_space())
	if amount <= 0.0:
		return false
	if not spend_coins(EconomyRules.oil_cost(amount, balance)):
		return false
	set_oil(minf(oil + amount, tank_size()))
	purchase_made.emit()
	return true


## Coins to fill the tank to the top.
func fill_tank_cost() -> int:
	return EconomyRules.oil_cost(tank_space(), balance)


## The event today brought, or null on a day without one.
func today_event() -> GameEvent:
	if today_event_id.is_empty():
		return null
	for event: GameEvent in events:
		if event.id == today_event_id:
			return event
	return null


## True when today's sale is on this upgrade.
func is_on_sale(upgrade: Upgrade) -> bool:
	return not sale_upgrade_id.is_empty() and upgrade.id == sale_upgrade_id


## The share today's sale takes off this upgrade's coin price, or 0 when it is not on sale.
func sale_ratio(upgrade: Upgrade) -> float:
	var event: GameEvent = today_event()
	return event.sale_ratio if event != null and is_on_sale(upgrade) else 0.0


## Coins for the next level of the upgrade today, a sale taken off: the one place prices
## come from. -1 at the top level.
func upgrade_price(upgrade: Upgrade) -> int:
	var level: int = get_upgrade_level(upgrade.id)
	return EconomyRules.upgrade_cost(upgrade, level, sale_ratio(upgrade))


## True when the day hub has still to show the card of today's event.
func event_card_due() -> bool:
	return today_event() != null and _event_card_day != day


## The day hub has shown today's event card.
func mark_event_card_shown() -> void:
	_event_card_day = day


## Whether the next level can be bought now: not at the top level, and enough coins and
## driftwood for it.
func can_buy_upgrade(upgrade: Upgrade) -> bool:
	var level: int = get_upgrade_level(upgrade.id)
	var cost: int = upgrade_price(upgrade)
	var wood: int = EconomyRules.upgrade_driftwood_cost(upgrade, level)
	return cost >= 0 and wood >= 0 and cost <= coins and wood <= driftwood


## Buys the next level with its coins and driftwood. False, and nothing changes, at the top
## level or when either is short. A sale is on one item: buying it ends the sale.
func buy_upgrade(upgrade: Upgrade) -> bool:
	if not can_buy_upgrade(upgrade):
		return false
	var level: int = get_upgrade_level(upgrade.id)
	spend_coins(upgrade_price(upgrade))
	var wood: int = EconomyRules.upgrade_driftwood_cost(upgrade, level)
	if wood > 0:
		spend_driftwood(wood)
	upgrade_levels[upgrade.id] = level + 1
	if is_on_sale(upgrade):
		sale_upgrade_id = ""
	purchase_made.emit()
	return true


## The night starts: saving now keeps the day as it was, so a night cut short is replayed.
## Picks tonight's weather unless one is already set, as tests do. Places the night's islands,
## unless a layout made for this night, or one made by hand as tests do, is already set. They
## are placed for the weather's beam and a damaged lens, so every ship can be reached on a
## rainy night too.
func begin_night(schedule: NightSchedule) -> void:
	_before_night = to_dict()
	selected_night = schedule
	if selected_weather == null:
		selected_weather = tonight_weather()
	var fits: bool = night_layout != null and night_layout.night_id in ["", schedule.id]
	if not fits:
		var damaged: Balance = RepairRules.apply(balance, repair_parts, damaged_parts)
		var layout_balance: Balance = WeatherRules.apply(damaged, selected_weather)
		night_layout = HazardGenerator.generate(schedule, layout_balance, randi())
	phase = Phase.NIGHT
	phase_changed.emit(phase)


## The night is over: keeps its coins, counts its saved ships, and the next day dawns with
## the supply boat's oil, the driftwood washed up, the storm's damage and the day's event,
## given here once so the dawn save keeps it. The result is told the driftwood and the newly
## damaged parts, for the results card.
func finish_night(result: NightResult) -> void:
	last_night_result = result
	add_coins(result.coins)
	ships_saved_total += result.saved
	wrecks_total += result.wrecked
	_count_sighting(result.sighted_visitor)
	_dawn_after(result)
	start_next_day()
	var before: float = oil
	set_oil(EconomyRules.dawn_oil(oil, tank_size(), balance))
	last_ration = oil - before
	selected_weather = null
	_dawn_event()
	_before_night = {}
	phase = Phase.DAY
	phase_changed.emit(phase)


## A sighted visitor is counted, and leaves its decoration the first time.
func _count_sighting(visitor: ShipType) -> void:
	if visitor == null:
		return
	ghost_sightings += 1
	var decoration: String = visitor.sighting_decoration
	if not decoration.is_empty() and not decoration in decorations:
		decorations.append(decoration)


## The island's stage for every ship saved so far.
func island_stage() -> IslandStage:
	return IslandRules.stage_for(island_stages, ships_saved_total)


## True when the night just played took the island to a new stage. Worked out from that
## night's result, which is not saved: after the game is reloaded it is false.
func stage_grew_last_night() -> bool:
	if last_night_result == null or last_night_result.saved <= 0:
		return false
	var before: int = ships_saved_total - last_night_result.saved
	if before < 0:
		return false
	return IslandRules.stage_for(island_stages, before) != island_stage()


## The decorations earned, in the order they were earned.
func owned_decorations() -> Array[Decoration]:
	var owned: Array[Decoration] = []
	for decoration_id: String in decorations:
		for item: Decoration in decoration_items:
			if item.id == decoration_id:
				owned.append(item)
	return owned


## Picks the new day's event and gives what it brings. Yesterday's sale ends.
func _dawn_event() -> void:
	sale_upgrade_id = ""
	var possible: Array[GameEvent] = EventRules.possible(events, upgrades, upgrade_levels)
	var event: GameEvent = EventRules.pick(possible, day, run_seed, events_seen, balance)
	today_event_id = event.id if event != null else ""
	if event == null:
		return
	if not event.id in events_seen:
		events_seen.append(event.id)
	_give_event(event)
	event_arrived.emit(event.id)


func _give_event(event: GameEvent) -> void:
	if event.coins != 0:
		add_coins(event.coins)
	if event.driftwood != 0:
		add_driftwood(event.driftwood)
	if event.fill_tank:
		set_oil(tank_size())
	if event.sale_ratio > 0.0:
		var target: Upgrade = EventRules.sale_target(upgrades, upgrade_levels, day, run_seed)
		sale_upgrade_id = target.id if target != null else ""
	if event.unlocks_pet:
		pet_unlocked = true
	if not event.decoration_id.is_empty() and not event.decoration_id in decorations:
		decorations.append(event.decoration_id)


## What the night left on the shore and broke, rolled from the day of the night just played,
## so a night replayed after a crash ends the same way.
func _dawn_after(result: NightResult) -> void:
	var wood_seed: int = hash([run_seed, day, "driftwood"])
	result.driftwood = EconomyRules.dawn_driftwood(
		result.wrecked, selected_weather, wood_seed, balance
	)
	result.driftwood += maxi(result.guided_driftwood, 0)
	if result.driftwood > 0:
		add_driftwood(result.driftwood)
	var block: float = upgraded_balance().storm_damage_block_chance
	var storm_seed: int = hash([run_seed, day, "storm"])
	var hit: Array[String] = RepairRules.storm_damage(
		repair_parts, selected_weather, block, storm_seed
	)
	result.damaged.clear()
	for part_id: String in hit:
		if not part_id in damaged_parts:
			damaged_parts.append(part_id)
			result.damaged.append(part_id)
	if not result.damaged.is_empty():
		damage_changed.emit()


## What the save file holds: the day as it was before the night while a night is played.
func to_save_dict() -> Dictionary:
	if phase == Phase.NIGHT and not _before_night.is_empty():
		return _before_night.duplicate(true)
	return to_dict()


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"day": day,
		"coins": coins,
		"oil": oil,
		"driftwood": driftwood,
		"ships_saved_total": ships_saved_total,
		"wrecks_total": wrecks_total,
		"upgrade_levels": upgrade_levels.duplicate(),
		"letters_read": letters_read.duplicate(),
		"damaged_parts": damaged_parts.duplicate(),
		"ghost_sightings": ghost_sightings,
		"decorations": decorations.duplicate(),
		"today_event_id": today_event_id,
		"events_seen": events_seen.duplicate(),
		"sale_upgrade_id": sale_upgrade_id,
		"pet_unlocked": pet_unlocked,
		"run_seed": run_seed,
	}


## Loads saved values, filling the gaps with a new game's. Values of the wrong type count as
## missing, so a damaged save never stops the game from starting. Always lands in the day.
func from_dict(data: Dictionary) -> void:
	day = maxi(int(_read_number(data, "day", 1.0)), 1)
	coins = maxi(int(_read_number(data, "coins", 0.0)), 0)
	driftwood = maxi(int(_read_number(data, "driftwood", 0.0)), 0)
	ships_saved_total = maxi(int(_read_number(data, "ships_saved_total", 0.0)), 0)
	wrecks_total = maxi(int(_read_number(data, "wrecks_total", 0.0)), 0)
	upgrade_levels = {}
	var levels: Variant = data.get("upgrade_levels", {})
	if levels is Dictionary:
		for key: Variant in levels:
			if levels[key] is float or levels[key] is int:
				upgrade_levels[str(key)] = int(levels[key])
	letters_read.clear()
	var saved_letters: Variant = data.get("letters_read", [])
	if saved_letters is Array:
		for letter: Variant in saved_letters:
			if letter is String:
				letters_read.append(letter)
	_read_damaged_parts(data)
	ghost_sightings = maxi(int(_read_number(data, "ghost_sightings", 0.0)), 0)
	_read_decorations(data)
	_read_events(data)
	run_seed = int(_read_number(data, "run_seed", 0.0))
	oil = clampf(_read_number(data, "oil", tank_size()), 0.0, tank_size())
	phase = Phase.DAY
	_before_night = {}
	last_ration = 0.0
	selected_weather = null
	_event_card_day = 0


## Damaged part ids from a save. A save from before repairs has none, and ids of parts that
## are no longer in data/repairs are dropped.
func _read_damaged_parts(data: Dictionary) -> void:
	damaged_parts.clear()
	var known: Array[String] = []
	for part: RepairPart in repair_parts:
		known.append(part.id)
	var saved: Variant = data.get("damaged_parts", [])
	if not saved is Array:
		return
	for part_id: Variant in saved:
		if part_id is String and part_id in known and not part_id in damaged_parts:
			damaged_parts.append(part_id)


## Decoration ids from a save. A save from before decorations has none; ids of decorations
## no longer in data/decorations, and second copies, are dropped.
func _read_decorations(data: Dictionary) -> void:
	decorations.clear()
	var known: Array[String] = []
	for item: Decoration in decoration_items:
		known.append(item.id)
	var saved: Variant = data.get("decorations", [])
	if not saved is Array:
		return
	for decoration: Variant in saved:
		if decoration is String and decoration in known and not decoration in decorations:
			decorations.append(decoration)


## The day's event and what is left of it, and every event seen, from a save. A save from
## before events has none; ids of events or upgrades no longer in data/ are dropped, and a
## sale stays only on a day whose event is a sale.
func _read_events(data: Dictionary) -> void:
	var known: Array[String] = []
	for event: GameEvent in events:
		known.append(event.id)
	var today: Variant = data.get("today_event_id", "")
	today_event_id = today if today is String and today in known else ""
	events_seen.clear()
	var seen: Variant = data.get("events_seen", [])
	if seen is Array:
		for event_id: Variant in seen:
			if event_id is String and event_id in known and not event_id in events_seen:
				events_seen.append(event_id)
	sale_upgrade_id = ""
	var sale: Variant = data.get("sale_upgrade_id", "")
	var event: GameEvent = today_event()
	if sale is String and event != null and event.sale_ratio > 0.0:
		for u: Upgrade in upgrades:
			if u.id == sale:
				sale_upgrade_id = sale
	var pet: Variant = data.get("pet_unlocked", false)
	pet_unlocked = pet if pet is bool else false


## The game's language: the chosen one, or the phone's when none is chosen.
func _apply_locale() -> void:
	var wanted: String = settings.locale if not settings.locale.is_empty() else OS.get_locale()
	if TranslationServer.get_locale() != wanted:
		TranslationServer.set_locale(wanted)


## A number from a save, or the fallback when it is missing or not a number.
func _read_number(data: Dictionary, key: String, fallback: float) -> float:
	var value: Variant = data.get(key, fallback)
	if value is float or value is int:
		return float(value)
	return fallback
