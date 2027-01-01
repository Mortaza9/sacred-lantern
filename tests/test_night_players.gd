extends GutTest
## Plays whole nights with a simple simulated player, to check what wasting oil costs.
##
## The ships are the real ones: routes, danger, avoidance, wrecks and leaving the screen.
## Each night is played with the islands of several random layouts.
## The player is a model. It always knows which ship is closest to wrecking, turns the beam
## there with the game's own turn step, and counts a ship as lit when the ship's centre is
## inside the cone. It does not capture finger aim error, the tap on the lamp, the Area2D
## overlap (which lights a hull a little more generously than its centre), noticing a
## danger late beyond REACTION_S, or a player who holds the beam somewhere useless.
##
## It runs on the shipped data on purpose: a failure after tuning means the tune broke a
## SPEC rule for the prototype nights. Change the tune, or agree a SPEC change with the user.

const BALANCE: Balance = preload("res://data/balance.tres")
const DAY1_NIGHT: NightSchedule = preload("res://data/nights/night_day1.tres")
const HARDER_NIGHT: NightSchedule = preload("res://data/nights/night_harder.tres")
const NIGHTS_DIR: String = "res://data/nights"
const WEATHER_DIR: String = "res://data/weather"
const REPAIRS_DIR: String = "res://data/repairs"
## The last day of the first difficulty band, whose nights forgive a lamp left on.
const FIRST_BAND_LAST_DAY: int = 3
const SHIP_SCENE: PackedScene = preload("res://scenes/night/ship.tscn")
const DELTA: float = 1.0 / 60.0
## 9:16 and 9:21 phones and a 3:4 tablet, in world pixels.
const VIEWS: Array[Vector2] = [
	Vector2(1080.0, 1920.0), Vector2(1080.0, 2520.0), Vector2(1440.0, 1920.0)
]
## How long a ship is in a rock zone before the player reacts to it.
const REACTION_S: float = 0.5
## The player stays on one ship until another is this close to wrecking.
const URGENT_S: float = 2.0
## A player who never chooses to switch off.
const NEVER_OFF: float = -1.0
## More light than any one ship should take to get past its rock.
const MOST_LIGHT_S: float = 6.0
## Island layouts each night is played with.
const SEEDS: Array[int] = [0, 1, 2, 3, 4, 5]
## Fewer layouts for the mirrored nights, whose routes are the same shape on the other side,
## and for each weather.
const MIRROR_SEEDS: Array[int] = [0, 1, 2]
## How far beyond a smuggler's hull the careful keeper keeps the cone, as it turns the beam
## and moves the ships after choosing the lamp.
const RUNNER_MARGIN_PX: float = 30.0


## One ship at sea, with what the player knows about it.
class Sailing:
	var ship: Ship
	var type: ShipType
	var index: int
	var in_zone_s: float = 0.0


## The state of one simulated night.
class Run:
	var night: NightSchedule
	var obstacles: Array[RockData] = []
	var view: PackedVector2Array
	var at_sea: Array[Sailing] = []
	var spawned: Array[int] = []
	var target: Sailing
	var beam_angle: float = 0.0
	var lamp_on: bool = true
	## How far the beam reaches, as a share of the screen height: less in rain.
	var beam_range_ratio: float = 0.0
	var oil: float = 0.0
	var time_s: float = 0.0
	var lamp_used_s: float = 0.0
	var saved: int = 0
	## Ships that fled the beam, such as smugglers lit too long.
	var fled: int = 0
	## Index in the schedule of each wrecked ship, and when it ran aground.
	var wrecks: Dictionary = {}


## What a screen of this size shows, grown for tall ships sinking past its bottom edge.
func _screen(view_size: Vector2) -> PackedVector2Array:
	var camera: NightCamera = NightCamera.fit(view_size, NightRules.base_size(), BALANCE)
	return NightRules.view_with_rise(camera.view_polygon(), BALANCE.ship_rise_margin_px)


## Plays a night. dark_s is how the player treats the lamp: NEVER_OFF leaves it on, 0 lights
## it only while a ship is at risk, and above 0 keeps it off for that long at the start and
## then on for good. A weather shortens the beam and places the islands for it, as in the game.
func _play(
	night: NightSchedule,
	layout_seed: int,
	view_size: Vector2,
	dark_s: float,
	reaction_s: float,
	beam: Balance = BALANCE
) -> Run:
	var run: Run = Run.new()
	run.night = night
	run.obstacles = _obstacles(night, layout_seed, beam)
	run.beam_range_ratio = beam.beam_range_ratio
	run.view = _screen(view_size)
	run.oil = BALANCE.tank_size
	run.beam_angle = deg_to_rad(BALANCE.beam_start_angle_deg)
	var only_at_risk: bool = is_zero_approx(dark_s)
	run.lamp_on = dark_s < 0.0
	while true:
		run.time_s += DELTA
		_burn(run)
		_spawn_due(run)
		_step_ships(run)
		var all_spawned: bool = run.spawned.size() == night.ships.size()
		if NightRules.is_night_over(run.time_s, all_spawned, run.at_sea.size(), BALANCE):
			break
		_choose_target(run, reaction_s)
		var wanted: bool = run.target != null if only_at_risk else run.time_s >= dark_s
		# The careful keeper also keeps smugglers dark: the lamp waits while one is in the cone.
		if only_at_risk and _would_light_a_runner(run):
			wanted = false
		run.lamp_on = wanted and run.oil > 0.0
		_turn_beam(run)
		_move_ships(run)
	for sailing: Sailing in run.at_sea.duplicate():
		sailing.ship.count_as_saved()
	return run


## The islands of a night for a seed, placed for the beam of the given tuning as in the game.
func _obstacles(night: NightSchedule, layout_seed: int, beam: Balance = BALANCE) -> Array[RockData]:
	return HazardGenerator.generate(night, beam, layout_seed).obstacles()


func _burn(run: Run) -> void:
	if run.lamp_on:
		run.lamp_used_s += DELTA
	run.oil = NightRules.step_oil(run.oil, DELTA, run.lamp_on, BALANCE)
	if run.oil <= 0.0:
		run.lamp_on = false


func _spawn_due(run: Run) -> void:
	for i: int in run.night.ships.size():
		var spawn: ShipSpawn = run.night.ships[i]
		var due_s: float = BALANCE.first_ship_delay_s + spawn.delay_after_first_s
		if i in run.spawned or run.time_s < due_s:
			continue
		var path: Path2D = Path2D.new()
		path.curve = spawn.route
		add_child_autofree(path)
		var sailing: Sailing = Sailing.new()
		sailing.ship = SHIP_SCENE.instantiate()
		sailing.type = spawn.ship_type
		sailing.index = i
		path.add_child(sailing.ship)
		sailing.ship.setup(spawn.ship_type, BALANCE)
		sailing.ship.set_physics_process(false)
		sailing.ship.passed_safely.connect(func(_s: Ship, _r: int) -> void: run.saved += 1)
		sailing.ship.wrecked.connect(func(_s: Ship) -> void: run.wrecks[i] = run.time_s)
		sailing.ship.fled.connect(func(_s: Ship) -> void: run.fled += 1)
		sailing.ship.left_route.connect(func(_s: Ship) -> void: run.at_sea.erase(sailing))
		run.spawned.append(i)
		run.at_sea.append(sailing)


func _point_of(sailing: Sailing) -> Vector2:
	return sailing.ship.transform * (sailing.ship.get_node("Body") as Node2D).position


func _is_lit(run: Run, point: Vector2) -> bool:
	var lamp: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	var off_axis: float = absf(angle_difference(run.beam_angle, (point - lamp).angle()))
	var range_px: float = run.beam_range_ratio * NightRules.base_size().y
	var in_range: bool = lamp.distance_to(point) <= range_px
	return run.lamp_on and in_range and off_axis <= deg_to_rad(BALANCE.beam_angle_deg) * 0.5


## Whether the cone touches a ship that flees when lit, grown by margin_px. Any part of its
## hull counts, as in the game, so a circle round the whole hull stands for it.
func _touches_runner(run: Run, sailing: Sailing, margin_px: float) -> bool:
	var lamp: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	var radius: float = sailing.type.length_px * BALANCE.ship_size_scale * 0.5 + margin_px
	var range_px: float = run.beam_range_ratio * NightRules.base_size().y
	return LightRules.is_circle_in_cone(
		_point_of(sailing), radius, lamp, run.beam_angle, BALANCE.beam_angle_deg, range_px
	)


## A ship that flees is lit by any part of its hull; the others by their centre, as the
## model has always counted them.
func _is_ship_lit(run: Run, sailing: Sailing) -> bool:
	if sailing.type.flees_when_lit:
		return run.lamp_on and _touches_runner(run, sailing, 0.0)
	return _is_lit(run, _point_of(sailing))


## True when the beam is on, or about to be, a smuggler that has not fled yet.
func _would_light_a_runner(run: Run) -> bool:
	for sailing: Sailing in run.at_sea:
		if not sailing.type.flees_when_lit or sailing.ship.has_fled():
			continue
		if _touches_runner(run, sailing, RUNNER_MARGIN_PX):
			return true
	return false


func _step_ships(run: Run) -> void:
	for sailing: Sailing in run.at_sea:
		sailing.ship.step_night(DELTA, _is_ship_lit(run, sailing), run.obstacles)
	for sailing: Sailing in run.at_sea.duplicate():
		sailing.ship.step_view(run.view)


func _move_ships(run: Run) -> void:
	for sailing: Sailing in run.at_sea.duplicate():
		sailing.ship._physics_process(DELTA)
		sailing.ship.set_physics_process(false)


func _is_at_risk(run: Run, sailing: Sailing) -> bool:
	if sailing.ship.is_wrecked() or ShipRules.is_rock_immune(sailing.type):
		return false
	var rock: RockData = NightRules.find_near_rock(
		_point_of(sailing), run.obstacles, sailing.type.length_px, BALANCE
	)
	return rock != null


func _seconds_to_wreck(sailing: Sailing) -> float:
	var rise: float = BALANCE.danger_rise_per_s * sailing.type.danger_rate_multiplier
	return (NightRules.DANGER_MAX - sailing.ship.get_danger()) / rise


func _choose_target(run: Run, reaction_s: float) -> void:
	var urgent: Sailing = null
	var kept: bool = false
	for sailing: Sailing in run.at_sea:
		sailing.in_zone_s = sailing.in_zone_s + DELTA if _is_at_risk(run, sailing) else 0.0
		if sailing.in_zone_s <= reaction_s:
			continue
		kept = kept or sailing == run.target
		if urgent == null or _seconds_to_wreck(sailing) < _seconds_to_wreck(urgent):
			urgent = sailing
	if not kept or _seconds_to_wreck(urgent) < minf(URGENT_S, _seconds_to_wreck(run.target)):
		run.target = urgent


func _turn_beam(run: Run) -> void:
	if run.target == null:
		return
	var lamp: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	var aim: float = (_point_of(run.target) - lamp).angle()
	run.beam_angle = NightRules.step_beam_angle(run.beam_angle, aim, DELTA, BALANCE)


func _report(label: String, run: Run) -> void:
	(
		gut
		. p(
			(
				"%s: saved %d, wrecks %s, fled %d, lamp %.1f s, oil left %.0f%%, night %.1f s"
				% [
					label,
					run.saved,
					run.wrecks,
					run.fled,
					run.lamp_used_s,
					100.0 * run.oil / BALANCE.tank_size,
					run.time_s,
				]
			)
		)
	)


func test_harder_night_costs_a_boat_if_the_lamp_is_never_switched_off() -> void:
	for layout_seed: int in SEEDS:
		for view_size: Vector2 in VIEWS:
			var run: Run = _play(HARDER_NIGHT, layout_seed, view_size, NEVER_OFF, REACTION_S)
			_report("harder seed %d, never off, %s" % [layout_seed, view_size], run)
			assert_gte(run.wrecks.size(), 1)
			assert_eq(run.saved + run.wrecks.size(), HARDER_NIGHT.ships.size())
			for wrecked_at: float in run.wrecks.values():
				assert_gt(wrecked_at, BALANCE.tank_size, "Lost for want of oil, not of aim")


func test_harder_night_saves_every_ship_if_the_lamp_is_used_only_when_needed() -> void:
	for layout_seed: int in SEEDS:
		for view_size: Vector2 in VIEWS:
			for reaction_s: float in [0.0, REACTION_S, 1.0]:
				var run: Run = _play(HARDER_NIGHT, layout_seed, view_size, 0.0, reaction_s)
				var label: String = "harder seed %d, saves oil, %s, reacts %.1f s"
				_report(label % [layout_seed, view_size, reaction_s], run)
				assert_eq(run.wrecks.size(), 0)
				assert_eq(run.saved, HARDER_NIGHT.ships.size())


## A token switch-off is not enough: the lamp must stay dark for about 6 s in all. With random
## islands, a few seconds too little can cost more than one boat.
func test_harder_night_needs_more_than_a_few_seconds_of_dark() -> void:
	for layout_seed: int in SEEDS:
		var too_little: Run = _play(HARDER_NIGHT, layout_seed, VIEWS[0], 3.0, REACTION_S)
		_report("harder seed %d, 3 s dark" % layout_seed, too_little)
		assert_gte(too_little.wrecks.size(), 1)
		var enough: Run = _play(HARDER_NIGHT, layout_seed, VIEWS[0], 8.0, REACTION_S)
		_report("harder seed %d, 8 s dark" % layout_seed, enough)
		assert_eq(enough.wrecks.size(), 0)


## The first band's nights end before a lamp left on runs dry, so a new keeper loses no
## boat while learning to switch it off.
func test_first_band_nights_forgive_a_lamp_left_on() -> void:
	var nights: Array[NightSchedule] = _first_band_nights()
	assert_gte(nights.size(), 2, "the first days have nights to pick from")
	for night: NightSchedule in nights:
		for layout_seed: int in SEEDS:
			for view_size: Vector2 in VIEWS:
				var run: Run = _play(night, layout_seed, view_size, NEVER_OFF, REACTION_S)
				_report("%s seed %d, never off, %s" % [night.id, layout_seed, view_size], run)
				assert_eq(run.saved, night.ships.size(), night.id)


## Lit only while it is in a zone, every ship is eased clear with a few seconds of light in
## all, and is not pushed onto another island or rock. The route keeps carrying it back to
## the edge of the zone until it has moved far enough aside, so the light comes in spells.
func test_a_few_seconds_of_light_get_every_ship_past_its_island() -> void:
	for layout_seed: int in SEEDS:
		var obstacles: Array[RockData] = _obstacles(HARDER_NIGHT, layout_seed)
		for spawn: ShipSpawn in HARDER_NIGHT.ships:
			var run: Run = Run.new()
			run.night = HARDER_NIGHT
			run.obstacles = obstacles
			var path: Path2D = Path2D.new()
			path.curve = spawn.route
			add_child_autofree(path)
			var sailing: Sailing = Sailing.new()
			sailing.ship = SHIP_SCENE.instantiate()
			sailing.type = spawn.ship_type
			path.add_child(sailing.ship)
			sailing.ship.setup(spawn.ship_type, BALANCE)
			sailing.ship.set_physics_process(false)
			var lit_s: float = 0.0
			var closest: float = INF
			while not sailing.ship.is_queued_for_deletion():
				sailing.ship._physics_process(DELTA)
				var at_risk: bool = _is_at_risk(run, sailing)
				sailing.ship.step_night(DELTA, at_risk, obstacles)
				lit_s += DELTA if at_risk else 0.0
				for rock: RockData in obstacles:
					var gap: float = _point_of(sailing).distance_to(rock.position) - rock.radius
					closest = minf(closest, gap)
			var label: String = "seed %d %s" % [layout_seed, spawn.ship_type.id]
			gut.p("%s: past its island with %.1f s of light" % [label, lit_s])
			assert_between(lit_s, DELTA, MOST_LIGHT_S, label)
			assert_false(sailing.ship.is_wrecked(), label)
			assert_gt(closest, spawn.ship_type.width_px * BALANCE.ship_size_scale * 0.5, label)


## Every shipped night.
func _nights() -> Array[NightSchedule]:
	var found: Array[NightSchedule] = []
	for resource: Resource in ContentLoader.load_all(NIGHTS_DIR):
		if resource is NightSchedule:
			found.append(resource)
	return found


## The nights of the first difficulty band.
func _first_band_nights() -> Array[NightSchedule]:
	var found: Array[NightSchedule] = []
	for night: NightSchedule in _nights():
		if night.last_day != 0 and night.last_day <= FIRST_BAND_LAST_DAY:
			found.append(night)
	return found


## The nights that can be played on some day from first_day on, as the planner picks them.
func _nights_from(first_day: int) -> Array[NightSchedule]:
	var found: Array[NightSchedule] = []
	for night: NightSchedule in _nights():
		for day: int in range(first_day, BALANCE.difficulty_cap_day + 1):
			if night.covers_day(day) and not night in found:
				found.append(night)
	return found


## Fails unless the careful keeper saved every ship and kept every smuggler dark.
func _assert_all_saved_and_dark(run: Run, label: String) -> void:
	assert_eq(run.wrecks.size(), 0, label)
	assert_eq(run.saved, run.night.ships.size(), label)
	assert_eq(run.fled, 0, label + " lit a smuggler")


## More ships come later, smugglers among them, but a careful keeper with the base 75-unit
## tank and no upgrades saves them all and keeps every smuggler dark. The harder night has
## its own, closer test.
func test_every_night_saves_every_ship_if_the_lamp_is_used_only_when_needed() -> void:
	for night: NightSchedule in _nights():
		if night.id == HARDER_NIGHT.id:
			continue
		for layout_seed: int in SEEDS:
			var views: Array[Vector2] = [VIEWS[0]]
			if layout_seed == SEEDS[0]:
				views = VIEWS
			for view_size: Vector2 in views:
				var run: Run = _play(night, layout_seed, view_size, 0.0, REACTION_S)
				var label: String = "%s seed %d, saves oil, %s" % [night.id, layout_seed, view_size]
				_report(label, run)
				_assert_all_saved_and_dark(run, label)


## Every shortened beam a night can meet, as the tuning it is played with, by the first day
## it can come: each weather that shortens the beam, and from the day after the first storm,
## the shortest of them with every part that shortens it damaged too.
func _short_beams() -> Dictionary:
	var found: Dictionary = {}
	var shortest: Weather = null
	var damage_day: int = 0
	for resource: Resource in ContentLoader.load_all(WEATHER_DIR):
		var weather: Weather = resource as Weather
		if weather == null:
			continue
		if weather.damage_count.y > 0:
			damage_day = weather.first_day + 1
		if weather.beam_range_multiplier >= 1.0:
			continue
		found[WeatherRules.apply(BALANCE, weather)] = weather.first_day
		if shortest == null or weather.beam_range_multiplier < shortest.beam_range_multiplier:
			shortest = weather
	var parts: Array[RepairPart] = []
	var damaged: Array[String] = []
	for resource: Resource in ContentLoader.load_all(REPAIRS_DIR):
		var part: RepairPart = resource as RepairPart
		if part != null and part.stat == "beam_range_ratio":
			parts.append(part)
			damaged.append(part.id)
	if shortest != null and damage_day > 0 and not parts.is_empty():
		var weak: Balance = RepairRules.apply(BALANCE, parts, damaged)
		found[WeatherRules.apply(weak, shortest)] = maxi(damage_day, shortest.first_day)
	return found


## The shorter beam of a rainy or foggy night, even with a damaged lens, still lets a careful
## keeper save every ship, with the islands placed for it.
func test_rainy_nights_save_every_ship_if_the_lamp_is_used_only_when_needed() -> void:
	var beams: Dictionary = _short_beams()
	assert_gte(beams.size(), 3, "rain, fog, and fog with a damaged lens")
	for beam: Balance in beams:
		for night: NightSchedule in _nights_from(beams[beam]):
			for layout_seed: int in MIRROR_SEEDS:
				var run: Run = _play(night, layout_seed, VIEWS[0], 0.0, REACTION_S, beam)
				var label: String = (
					"%s with beam %.2f, seed %d" % [night.id, beam.beam_range_ratio, layout_seed]
				)
				_report(label, run)
				_assert_all_saved_and_dark(run, label)


## Every shipped night that may be played mirrored.
func _mirrored_nights() -> Array[NightSchedule]:
	var width_px: float = 2.0 * NightRules.lighthouse_position(BALANCE, NightRules.base_size()).x
	var found: Array[NightSchedule] = []
	for night: NightSchedule in _nights():
		if night.can_mirror:
			found.append(NightVariants.mirrored(night, width_px))
	return found


## Played mirrored, a night asks the same of the keeper: a careful one saves every ship.
func test_mirrored_nights_save_every_ship_if_the_lamp_is_used_only_when_needed() -> void:
	for night: NightSchedule in _mirrored_nights():
		for layout_seed: int in MIRROR_SEEDS:
			var run: Run = _play(night, layout_seed, VIEWS[0], 0.0, REACTION_S)
			var label: String = "%s seed %d, saves oil" % [night.id, layout_seed]
			_report(label, run)
			_assert_all_saved_and_dark(run, label)


func test_the_mirrored_harder_night_still_costs_a_boat_if_the_lamp_is_never_switched_off() -> void:
	for night: NightSchedule in _mirrored_nights():
		if not night.id.begins_with(HARDER_NIGHT.id):
			continue
		for layout_seed: int in MIRROR_SEEDS:
			var run: Run = _play(night, layout_seed, VIEWS[0], NEVER_OFF, REACTION_S)
			_report("%s seed %d, never off" % [night.id, layout_seed], run)
			assert_gte(run.wrecks.size(), 1, night.id)
