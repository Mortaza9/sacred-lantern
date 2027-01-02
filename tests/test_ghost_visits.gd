extends GutTest
## Tests for the ghost ship's visits: which nights it joins, sighting it in the beam, and the
## sightings and decorations GameState keeps and saves.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const FISHING_BOAT: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const GHOST_SHIP: ShipType = preload("res://tests/fixtures/ghost_ship.tres")
const FOG_GHOST: Weather = preload("res://tests/fixtures/weather_fog_ghost.tres")
const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const DELTA: float = 1.0 / 60.0
const CLEAR_START: Vector2 = Vector2(0.0, 1500.0)
## Straight up the beam from the lamp, well within its reach.
const GHOST_START: Vector2 = Vector2(540.0, 900.0)
## Wide enough that no ship here leaves it.
const ENDLESS_VIEW: Rect2 = Rect2(-10000.0, -10000.0, 20000.0, 20000.0)
const FIRST_VISIT_DAY: int = 21
const RUN_SEEDS: int = 40

var _shipped_balance: Balance
var _shipped_nights: Array[NightSchedule] = []
var _shipped_weathers: Array[Weather] = []


func before_each() -> void:
	_shipped_balance = GameState.balance
	_shipped_nights.assign(GameState.nights)
	_shipped_weathers.assign(GameState.weathers)
	GameState.balance = BALANCE
	GameState.nights.assign([_schedule()])
	GameState.weathers.assign([_always_foggy()])
	GameState.from_dict({})
	GameState.last_night_result = null
	SaveManager.delete_save()


func after_each() -> void:
	SaveManager.delete_save()
	GameState.balance = _shipped_balance
	GameState.nights.assign(_shipped_nights)
	GameState.weathers.assign(_shipped_weathers)
	GameState.selected_night = null
	GameState.selected_weather = null
	GameState.night_layout = null
	GameState.last_night_result = null
	GameState.from_dict({})


## Fog on every night, with the fixture's ghost.
func _always_foggy() -> Weather:
	var fog: Weather = FOG_GHOST.duplicate() as Weather
	fog.first_day = 1
	fog.guaranteed_day = 0
	fog.is_fallback = true
	return fog


func _route(from: Vector2, to: Vector2) -> Curve2D:
	var curve: Curve2D = Curve2D.new()
	curve.add_point(from)
	curve.add_point(to)
	return curve


## One fishing boat that leaves quickly, on every day.
func _schedule() -> NightSchedule:
	var spawn: ShipSpawn = ShipSpawn.new()
	spawn.ship_type = FISHING_BOAT
	spawn.route = _route(CLEAR_START, CLEAR_START + Vector2(FISHING_BOAT.speed * 3.0, 0.0))
	var schedule: NightSchedule = NightSchedule.new()
	schedule.id = "test_night"
	schedule.ships = [spawn]
	return schedule


func _ghosts_in(night: NightSchedule) -> Array[ShipSpawn]:
	var found: Array[ShipSpawn] = []
	for spawn: ShipSpawn in night.ships:
		if spawn.ship_type.is_visitor:
			found.append(spawn)
	return found


func _finish_night(sighted: ShipType) -> NightResult:
	var result: NightResult = NightResult.new(2, 1, 30, 0.5)
	result.sighted_visitor = sighted
	GameState.finish_night(result)
	return result


func test_tonight_has_the_ghost_exactly_when_it_comes() -> void:
	var fog: Weather = GameState.weathers[0]
	var visits: int = 0
	for run_seed: int in RUN_SEEDS:
		GameState.run_seed = run_seed
		for day: int in range(FIRST_VISIT_DAY - 2, FIRST_VISIT_DAY + 8):
			GameState.day = day
			var comes: bool = WeatherRules.visitor_comes(fog, day, run_seed)
			var ghosts: Array[ShipSpawn] = _ghosts_in(GameState.tonight())
			var label: String = "seed %d day %d" % [run_seed, day]
			assert_eq(ghosts.size(), 1 if comes else 0, label)
			assert_eq(GameState.tonight().ships.size(), 1 + ghosts.size(), label)
			visits += ghosts.size()
	assert_gt(visits, 0, "the ghost came on some nights")


func test_the_same_day_gives_the_same_ghost_after_saving_and_loading() -> void:
	for run_seed: int in RUN_SEEDS:
		GameState.run_seed = run_seed
		for day: int in range(FIRST_VISIT_DAY, FIRST_VISIT_DAY + 6):
			GameState.day = day
			var tonight: NightSchedule = GameState.tonight()
			var ghosts: int = _ghosts_in(tonight).size()
			assert_same(GameState.tonight(), tonight, "asking again gives the same night")
			var saved: String = JSON.stringify(GameState.to_save_dict())
			GameState.from_dict(JSON.parse_string(saved))
			var again: NightSchedule = GameState.tonight()
			assert_eq(_ghosts_in(again).size(), ghosts, "seed %d day %d" % [run_seed, day])
			assert_eq(again.id, tonight.id, "seed %d day %d" % [run_seed, day])


func test_a_mirrored_night_sails_the_ghost_mirrored() -> void:
	var width_px: float = GameState.mirror_width_px()
	var start: Vector2 = FOG_GHOST.visitor.route.get_point_position(0)
	var checked: int = 0
	for run_seed: int in RUN_SEEDS:
		GameState.run_seed = run_seed
		for day: int in range(FIRST_VISIT_DAY, FIRST_VISIT_DAY + 10):
			GameState.day = day
			var ghosts: Array[ShipSpawn] = _ghosts_in(GameState.tonight())
			if ghosts.is_empty():
				continue
			var mirrored: bool = NightVariants.is_mirrored(day, run_seed, BALANCE)
			var expected_x: float = width_px - start.x if mirrored else start.x
			var x: float = ghosts[0].route.get_point_position(0).x
			assert_almost_eq(x, expected_x, 0.01, "seed %d day %d" % [run_seed, day])
			checked += 1
	assert_gt(checked, 0)


func test_adding_the_ghost_leaves_the_written_night_untouched() -> void:
	var written: NightSchedule = GameState.nights[0]
	for run_seed: int in RUN_SEEDS:
		GameState.run_seed = run_seed
		GameState.day = FIRST_VISIT_DAY
		GameState.tonight()
	assert_eq(written.ships.size(), 1)


func test_a_sighting_is_counted_and_leaves_its_decoration_once() -> void:
	_finish_night(GHOST_SHIP)
	assert_eq(GameState.ghost_sightings, 1)
	assert_eq(GameState.decorations, ["ghost_lantern"] as Array[String])
	_finish_night(GHOST_SHIP)
	assert_eq(GameState.ghost_sightings, 2)
	assert_eq(GameState.decorations, ["ghost_lantern"] as Array[String], "never twice")


func test_a_night_without_a_sighting_changes_neither() -> void:
	_finish_night(null)
	assert_eq(GameState.ghost_sightings, 0)
	assert_eq(GameState.decorations.size(), 0)


func test_sightings_and_decorations_survive_a_save_and_load() -> void:
	_finish_night(GHOST_SHIP)
	assert_true(SaveManager.save_game())
	GameState.from_dict({})
	assert_eq(GameState.ghost_sightings, 0)
	assert_true(SaveManager.load_game())
	assert_eq(GameState.ghost_sightings, 1)
	assert_eq(GameState.decorations, ["ghost_lantern"] as Array[String])


func test_a_save_from_before_ghost_visits_loads_none() -> void:
	GameState.ghost_sightings = 3
	GameState.decorations.assign(["ghost_lantern"])
	var old: Dictionary = GameState.to_dict()
	old.erase("ghost_sightings")
	old.erase("decorations")
	old["version"] = 2
	GameState.from_dict(old)
	assert_eq(GameState.ghost_sightings, 0)
	assert_eq(GameState.decorations.size(), 0)


func test_damaged_sighting_values_are_dropped() -> void:
	GameState.from_dict({"ghost_sightings": "many", "decorations": "ghost_lantern"})
	assert_eq(GameState.ghost_sightings, 0)
	assert_eq(GameState.decorations.size(), 0)
	var junk: Array = [4, "", "ghost_lantern", null, "ghost_lantern", "shell"]
	GameState.from_dict({"ghost_sightings": -2, "decorations": junk})
	assert_eq(GameState.ghost_sightings, 0)
	assert_eq(GameState.decorations, ["ghost_lantern", "shell"] as Array[String])


# --- In the night ---


## A night with the fishing boat and, at the same moment, the ghost straight up the beam. The
## lamp is off and the night only steps when the test says so.
func _add_night() -> Node2D:
	GameState.night_layout = HazardLayout.one_island(Vector2(900.0, 300.0), 40.0)
	var ghost: ShipSpawn = ShipSpawn.new()
	ghost.ship_type = GHOST_SHIP
	ghost.route = _route(GHOST_START, GHOST_START + Vector2(0.0, -600.0))
	var schedule: NightSchedule = _schedule()
	schedule.ships.append(ghost)
	GameState.selected_night = schedule
	var night: Node2D = NIGHT_SCENE.instantiate()
	add_child_autofree(night)
	night.set_physics_process(false)
	night.set_view(NightRules.rect_view(ENDLESS_VIEW))
	night.get_node("Lighthouse").set_lamp_on(false)
	night._elapsed_s = BALANCE.first_ship_delay_s
	night._physics_process(0.0)
	return night


func _run_night(night: Node2D, seconds: float) -> void:
	for i: int in roundi(seconds / DELTA):
		night._physics_process(DELTA)
		for route: Node in night.get_node("Routes").get_children():
			for ship: Ship in route.get_children():
				ship.set_physics_process(false)
				if not ship.is_queued_for_deletion() and ship.can_process():
					ship._physics_process(DELTA)


## Lights the ghost for this long, then runs the night dark to its end.
func _light_ghost_for(seconds: float) -> Node2D:
	var night: Node2D = _add_night()
	# The ghost's hit box joins the physics world before the beam can find it.
	await wait_physics_frames(3)
	var lamp: Lighthouse = night.get_node("Lighthouse")
	lamp.set_lamp_on(true)
	_run_night(night, seconds)
	lamp.set_lamp_on(false)
	_run_night(night, 5.0)
	return night


func test_a_ghost_in_the_beam_for_a_second_is_sighted() -> void:
	var night: Node2D = await _light_ghost_for(BALANCE.visitor_sighted_after_lit_s + 0.2)
	assert_not_null(night.get_node_or_null("Results"), "the night ended")
	var result: NightResult = GameState.last_night_result
	assert_eq(result.sighted_visitor, GHOST_SHIP)
	assert_eq(GameState.ghost_sightings, 1)
	assert_eq(GameState.decorations, ["ghost_lantern"] as Array[String])
	var line: Label = night.get_node("Results/Root/Center/Card/Lines/Ghost")
	assert_true(line.visible, "the results card tells of the ghost")


func test_a_ghost_lit_for_less_than_a_second_is_not_sighted() -> void:
	var night: Node2D = await _light_ghost_for(BALANCE.visitor_sighted_after_lit_s - 0.3)
	assert_not_null(night.get_node_or_null("Results"), "the night ended")
	assert_null(GameState.last_night_result.sighted_visitor)
	assert_eq(GameState.ghost_sightings, 0)
	assert_eq(GameState.decorations.size(), 0)
	var line: Label = night.get_node("Results/Root/Center/Card/Lines/Ghost")
	assert_false(line.visible)


func test_the_ghost_changes_no_count_and_no_coins() -> void:
	await _light_ghost_for(BALANCE.visitor_sighted_after_lit_s + 0.2)
	var result: NightResult = GameState.last_night_result
	assert_eq(result.saved, 1, "only the fishing boat")
	assert_eq(result.wrecked, 0)
	assert_eq(result.coins, NightRules.ship_reward(FISHING_BOAT.reward, 0.0, BALANCE))
	assert_eq(GameState.ships_saved_total, 1)
