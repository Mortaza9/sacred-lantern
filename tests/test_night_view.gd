extends GutTest
## The 3D night shows what the 2D simulation is doing.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const SHIP_SCENE: PackedScene = preload("res://scenes/night/ship.tscn")
const GHOST_SHIP: ShipType = preload("res://tests/fixtures/ghost_ship.tres")
const FISHING_BOAT: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const FOG: Weather = preload("res://tests/fixtures/weather_fog.tres")
const CLEAR: Weather = preload("res://tests/fixtures/weather_clear.tres")
const STORM: Weather = preload("res://tests/fixtures/weather_storm.tres")
const ISLAND_RADIUS: float = 60.0
## How far from the lamp the test islands sit: well within the fog's shorter beam.
const ISLAND_DISTANCE_PX: float = 300.0

var _night: Node2D
## The game's own tuning, put back after each test. The night reads GameState.balance.
var _shipped_balance: Balance


func before_each() -> void:
	_shipped_balance = GameState.balance
	GameState.balance = BALANCE
	GameState.from_dict({})
	_night = NIGHT_SCENE.instantiate()
	add_child_autofree(_night)
	_night.set_physics_process(false)
	# Long enough for the first ship to appear.
	_night._physics_process(BALANCE.first_ship_delay_s)


func after_each() -> void:
	GameState.balance = _shipped_balance
	GameState.selected_night = null
	GameState.selected_weather = null
	GameState.night_layout = null
	GameState.last_night_result = null
	GameState.from_dict({})


func _ship() -> Ship:
	return _night.get_node("Routes").get_child(0).get_child(0)


func _of_type(parent: Node, type: Variant) -> Node:
	for child: Node in parent.get_children():
		if is_instance_of(child, type):
			return child
	return null


## A visible 2D shape would be drawn over the whole 3D world.
func test_nothing_in_the_play_world_draws_in_2d() -> void:
	for type: String in ["Polygon2D", "Sprite2D", "PointLight2D", "CanvasModulate"]:
		for node: Node in _night.find_children("*", type, true, false):
			var item: CanvasItem = node
			assert_false(item.is_visible_in_tree(), str(item.get_path()))


func test_a_ship_gets_a_model_that_follows_it() -> void:
	var ship: Ship = _ship()
	var body: Node2D = ship.get_node("Body")
	var view: ShipView = _of_type(body, ShipView)
	assert_not_null(view)
	view._process(0.0)
	var projection: SeaProjection = _night._projection
	var shown: Vector2 = projection.to_plane(view.position)
	assert_almost_eq(shown.distance_to(body.global_position), 0.0, 0.1)


func test_the_ring_on_the_water_follows_the_danger() -> void:
	var body: Node2D = _ship().get_node("Body")
	var ring: DangerRing = body.get_node("DangerRing")
	var view: DangerRingView = _of_type(body, DangerRingView)
	view._process(0.0)
	assert_false(view.visible, "No ring on a safe ship")
	ring.set_danger(NightRules.DANGER_MAX * 0.5)
	view._process(0.0)
	assert_true(view.visible)
	var material: ShaderMaterial = view.material_override
	assert_almost_eq(material.get_shader_parameter("fill"), 0.5, 0.001)


func test_switching_the_lamp_hides_the_beam() -> void:
	var lighthouse: Lighthouse = _night.get_node("Lighthouse")
	var beam: BeamView = _of_type(lighthouse.get_node("Beam"), BeamView)
	assert_true(beam.visible)
	lighthouse.set_lamp_on(false)
	assert_false(beam.visible)


func test_the_beam_haze_fades_out_before_the_horizon() -> void:
	var lighthouse: Lighthouse = _night.get_node("Lighthouse")
	var beam: BeamView = _of_type(lighthouse.get_node("Beam"), BeamView)
	var haze: MeshInstance3D = _of_type(beam, MeshInstance3D)
	var material: ShaderMaterial = haze.material_override
	var horizon_z: float = material.get_shader_parameter("horizon_z")
	var fade_start_z: float = material.get_shader_parameter("fade_start_z")
	assert_lt(horizon_z, fade_start_z, "The fade starts on the lamp's side of the horizon")


func test_the_night_stays_within_the_light_budget() -> void:
	var lights: Array[Node] = _night.find_children("*", "SpotLight3D", true, false)
	lights.append_array(_night.find_children("*", "OmniLight3D", true, false))
	assert_lte(lights.size(), 7, "Beam plus at most 6 small lights")


## A ship of type on a straight route, with its 3D view, outside the night.
func _lone_ship(type: ShipType) -> Ship:
	var route: Path2D = Path2D.new()
	route.curve = Curve2D.new()
	route.curve.add_point(Vector2(0.0, 600.0))
	route.curve.add_point(Vector2(1080.0, 600.0))
	add_child_autofree(route)
	var ship: Ship = SHIP_SCENE.instantiate()
	route.add_child(ship)
	var look: Visuals = Visuals.new()
	look.ghost_reveal_in_s = 0.5
	look.ghost_reveal_out_s = 1.0
	var projection: SeaProjection = SeaProjection.new(
		look, NightRules.base_size(), BALANCE.camera_depth_stretch
	)
	ship.setup(type, BALANCE, projection)
	ship.set_physics_process(false)
	return ship


func test_a_ghost_ship_shows_only_while_the_beam_is_on_it() -> void:
	var ship: Ship = _lone_ship(GHOST_SHIP)
	var view: ShipView = _of_type(ship.get_node("Body"), ShipView)
	var model: MeshInstance3D = _of_type(view, MeshInstance3D)
	var none: Array[RockData] = []
	view._process(0.1)
	assert_eq(view.get_reveal(), 0.0, "Hidden in the dark")
	assert_false(model.visible, "Not drawn at all while hidden")
	ship.step_night(0.1, true, none)
	view._process(0.25)
	assert_almost_eq(view.get_reveal(), 0.5, 0.001, "Fading in")
	assert_true(model.visible)
	assert_almost_eq(model.get_instance_shader_parameter("reveal"), 0.5, 0.001)
	view._process(0.5)
	assert_eq(view.get_reveal(), 1.0, "Fully shown")
	ship.step_night(0.1, false, none)
	view._process(0.5)
	assert_almost_eq(view.get_reveal(), 0.5, 0.001, "Fading out more slowly")
	view._process(0.5)
	assert_eq(view.get_reveal(), 0.0)
	assert_false(model.visible)


func test_other_ships_show_in_the_dark() -> void:
	var ship: Ship = _lone_ship(FISHING_BOAT)
	var view: ShipView = _of_type(ship.get_node("Body"), ShipView)
	view._process(0.1)
	assert_eq(view.get_reveal(), 1.0)
	assert_true((_of_type(view, MeshInstance3D) as MeshInstance3D).visible)


## A new night with two islands, one where the beam starts and one behind the lamp, under the
## given weather. Replaces the night of before_each.
func _night_with_islands(weather: Weather) -> Node2D:
	_night.free()
	var lamp: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	var ahead: Vector2 = Vector2.from_angle(deg_to_rad(BALANCE.beam_start_angle_deg))
	var layout: HazardLayout = HazardLayout.one_island(
		lamp + ahead * ISLAND_DISTANCE_PX, ISLAND_RADIUS
	)
	layout.islands.append(IslandData.new(lamp - ahead * ISLAND_DISTANCE_PX, ISLAND_RADIUS))
	GameState.night_layout = layout
	GameState.selected_weather = weather
	_night = NIGHT_SCENE.instantiate()
	add_child_autofree(_night)
	_night.set_physics_process(false)
	return _night


func _island_views(night: Node2D) -> Array[IslandView]:
	var views: Array[IslandView] = []
	for island: Node in night.get_node("Islands").get_children():
		views.append(_of_type(island, IslandView))
	return views


## Steps the night and the islands' views for about a second.
func _run_a_second(night: Node2D, views: Array[IslandView]) -> void:
	for i: int in 20:
		night._physics_process(0.05)
		for view: IslandView in views:
			view._process(0.05)


func test_in_fog_only_the_island_in_the_beam_shows() -> void:
	var night: Node2D = _night_with_islands(FOG)
	var views: Array[IslandView] = _island_views(night)
	assert_eq(views[0].get_reveal(), 0.0, "Hidden at first")
	assert_false((views[1].get_node("Land") as MeshInstance3D).visible, "Not drawn while hidden")
	_run_a_second(night, views)
	assert_eq(views[0].get_reveal(), 1.0, "Lit, so shown")
	assert_eq(views[1].get_reveal(), 0.0, "Behind the lamp, still hidden")
	var land: MeshInstance3D = views[0].get_node("Land")
	assert_true(land.visible)
	assert_almost_eq(land.get_instance_shader_parameter("reveal"), 1.0, 0.001)


func test_in_fog_an_island_sinks_back_once_the_lamp_is_off() -> void:
	var night: Node2D = _night_with_islands(FOG)
	var views: Array[IslandView] = _island_views(night)
	_run_a_second(night, views)
	(night.get_node("Lighthouse") as Lighthouse).set_lamp_on(false)
	night._physics_process(0.05)
	views[0]._process(0.4)
	assert_between(views[0].get_reveal(), 0.01, 0.99, "Fading out")
	views[0]._process(1.0)
	assert_eq(views[0].get_reveal(), 0.0)
	assert_false((views[0].get_node("Foam") as MeshInstance3D).visible)


func test_on_a_clear_night_islands_always_show() -> void:
	var night: Node2D = _night_with_islands(CLEAR)
	var views: Array[IslandView] = _island_views(night)
	_run_a_second(night, views)
	for view: IslandView in views:
		assert_eq(view.get_reveal(), 1.0)
		assert_true((view.get_node("Land") as MeshInstance3D).visible)


func test_a_foggy_night_turns_on_depth_fog_and_a_clear_one_does_not() -> void:
	var clear: Environment = _environment(_night)
	assert_false(clear.fog_enabled)
	var foggy_weather: Weather = FOG.duplicate() as Weather
	foggy_weather.look = WeatherLook.new()
	foggy_weather.look.fog_density = 0.8
	var night: Node2D = _night_with_islands(foggy_weather)
	var foggy: Environment = _environment(night)
	assert_true(foggy.fog_enabled)
	assert_eq(foggy.fog_mode, Environment.FOG_MODE_DEPTH)
	assert_gt(foggy.fog_depth_begin, 0.0, "None at the bottom of the screen")
	assert_lt(foggy.fog_depth_begin, foggy.fog_depth_end, "Thickest at the horizon")


func _environment(night: Node2D) -> Environment:
	var holders: Array[Node] = night.find_children("*", "WorldEnvironment", true, false)
	return (holders[0] as WorldEnvironment).environment


# --- Storm ---


## A storm with its look: rough sea, rain and lightning.
func _storm() -> Weather:
	var storm: Weather = STORM.duplicate() as Weather
	storm.look = WeatherLook.new()
	storm.look.rain_amount = 0.8
	storm.look.swell_scale = 1.6
	storm.look.lightning_energy = 1.2
	storm.look.lightning_interval_s = Vector2(6.0, 9.0)
	return storm


func _world(night: Node2D) -> NightWorld:
	return night.get_node("World")


func _moon(night: Node2D) -> DirectionalLight3D:
	return _of_type(_world(night), DirectionalLight3D)


func test_a_flash_rises_softly_then_fades_away() -> void:
	assert_eq(LightningView.flash_level(-0.1, 0.15, 1.4), 0.0)
	assert_eq(LightningView.flash_level(0.0, 0.15, 1.4), 0.0)
	assert_almost_eq(LightningView.flash_level(0.15, 0.15, 1.4), 1.0, 0.001)
	var last: float = 1.0
	for i: int in range(1, 15):
		var level: float = LightningView.flash_level(0.15 + i * 0.1, 0.15, 1.4)
		assert_lt(level, last, "it only fades once it has peaked")
		last = level
	assert_eq(LightningView.flash_level(1.6, 0.15, 1.4), 0.0)


func test_a_storm_brings_rain_a_rougher_sea_and_lightning_but_no_new_light() -> void:
	var calm_sea: float = _sea_wave_height(_night)
	assert_null(_world(_night).get_lightning())
	var night: Node2D = _night_with_islands(_storm())
	assert_not_null(_world(night).get_rain())
	assert_not_null(_world(night).get_lightning())
	assert_almost_eq(_sea_wave_height(night), calm_sea * 1.6, 0.001)
	var lights: Array[Node] = night.find_children("*", "Light3D", true, false)
	var calm_lights: Array[Node] = _night.find_children("*", "Light3D", true, false)
	assert_eq(lights.size(), calm_lights.size(), "a flash lights the moon, not a light of its own")


func test_lightning_flashes_the_moon_light_and_sky_then_fades_seconds_later() -> void:
	var night: Node2D = _night_with_islands(_storm())
	var lightning: LightningView = _world(night).get_lightning()
	var moon: DirectionalLight3D = _moon(night)
	var calm: float = moon.light_energy
	watch_signals(lightning)
	var brightest: float = calm
	var flash_times: Array[float] = []
	var was: float = 0.0
	for i: int in 400:
		lightning._process(0.05)
		brightest = maxf(brightest, moon.light_energy)
		if lightning.get_level() > 0.0 and was == 0.0:
			flash_times.append(i * 0.05)
		was = lightning.get_level()
	assert_gt(brightest, calm, "the moon light brightens")
	assert_lte(brightest, calm * (1.0 + 1.2) + 0.001)
	assert_gte(flash_times.size(), 2, "it flashes more than once in 20 s")
	for n: int in range(1, flash_times.size()):
		assert_gte(flash_times[n] - flash_times[n - 1], 6.0, "seconds apart, never a strobe")
	assert_signal_emit_count(lightning, "flashed", flash_times.size())


func test_ships_on_a_stormy_night_sway_off_their_routes() -> void:
	var night: Node2D = _night_with_islands(_storm())
	night._physics_process(BALANCE.first_ship_delay_s)
	var ship: Ship = night.get_node("Routes").get_child(0).get_child(0)
	var widest: float = 0.0
	for i: int in 120:
		night._physics_process(0.05)
		widest = maxf(widest, absf(ship.get_side_offset()))
	assert_gt(widest, 1.0)


func _sea_wave_height(night: Node2D) -> float:
	for child: Node in _world(night).get_children():
		var mesh: MeshInstance3D = child as MeshInstance3D
		if mesh != null and mesh.mesh is PlaneMesh:
			var material: ShaderMaterial = (mesh.mesh as PlaneMesh).material
			return material.get_shader_parameter("wave_height")
	return 0.0


## A schedule with one ship of the given type, for the night built next.
func _select_ship(type: ShipType) -> void:
	var spawn: ShipSpawn = ShipSpawn.new()
	spawn.ship_type = type
	spawn.route = Curve2D.new()
	spawn.route.add_point(Vector2(0.0, 1500.0))
	spawn.route.add_point(Vector2(8000.0, 1500.0))
	var schedule: NightSchedule = NightSchedule.new()
	schedule.ships = [spawn] as Array[ShipSpawn]
	GameState.selected_night = schedule


## Materials first drawn mid-night are drawn once, unseen, as the night starts, then dropped.
func test_ghost_and_fogged_island_shaders_are_warmed_up_at_the_start() -> void:
	_select_ship(GHOST_SHIP)
	var night: Node2D = _night_with_islands(FOG)
	var ghost: PrewarmView = night.get_node_or_null("World/GhostPrewarm")
	assert_not_null(ghost, "Before the ghost sails")
	var model: MeshInstance3D = ghost.get_node("Model")
	var type: ShipType = GHOST_SHIP
	assert_eq(model.mesh, ShipMeshBuilder.cached(type.look, type.length_px, type.width_px))
	assert_eq(model.get_instance_shader_parameter("reveal"), 0.0, "Fully faded")
	assert_true(model.visible)
	for view: IslandView in _island_views(night):
		var land: MeshInstance3D = view.get_node("FogPrewarm/Model")
		assert_eq(land.material_override, NightMaterials.fog_island(night._projection))
		assert_eq(land.get_instance_shader_parameter("reveal"), 0.0, "The sea's colour")
	await wait_process_frames(PrewarmView.FRAMES + 1)
	assert_null(night.get_node_or_null("World/GhostPrewarm"), "Gone after a few frames")
	for view: IslandView in _island_views(night):
		assert_null(view.get_node_or_null("FogPrewarm"))


func test_a_clear_night_without_a_ghost_warms_nothing_up() -> void:
	_select_ship(FISHING_BOAT)
	var night: Node2D = _night_with_islands(CLEAR)
	assert_eq(night.find_children("*", "PrewarmView", true, false).size(), 0)
