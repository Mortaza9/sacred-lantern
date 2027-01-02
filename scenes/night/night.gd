extends Node2D
## Night shift screen. The play world has a fixed size (the base resolution) on every
## phone. A perspective camera behind the lighthouse shows it out to the horizon, with sky
## above (see NightCamera); a taller or wider screen shows more around the same middle.

## The coins earned this night changed. GameState gets them when the night ends.
signal night_coins_changed(coins: int)

const ISLAND_SCENE: PackedScene = preload("res://scenes/night/island.tscn")
const SHIP_SCENE: PackedScene = preload("res://scenes/night/ship.tscn")
const RESULTS_SCENE: PackedScene = preload("res://scenes/results/results.tscn")

## Look-only numbers of the 3D night.
@export var visuals: Visuals = preload("res://data/visuals.tres")
## Played when no night has been selected, such as when the game is run straight into this scene.
@export var default_night: NightSchedule

## Seconds since the night started.
var _elapsed_s: float = 0.0
## Ships still to appear, latest first, so the next one is at the back.
var _pending: Array[ShipSpawn] = []
## Ships now on their routes.
var _ships: Array[Ship] = []
## Every island and small rock of this night, as circles.
var _obstacles: Array[RockData] = []
## Tonight's islands. On a night that hides them (fog) each is told when the beam is on it.
var _island_nodes: Array[Island] = []
var _hides_hazards: bool = false
## This night's results so far.
var _saved_count: int = 0
var _wrecked_count: int = 0
var _coins: int = 0
## Coins the rowboat's rescued crews paid this night, part of _coins.
var _rescued_coins: int = 0
## Driftwood paid by the ships guided home this night, such as a lost rowboat.
var _guided_driftwood: int = 0
## The visitor sighted in the beam this night, such as the ghost ship. Null until one is.
var _sighted_visitor: ShipType
## True while a visitor sails tonight and has not been sighted yet.
var _watching_for_visitor: bool = false
var _over: bool = false
## What the screen shows of the play world, as a polygon. Ships that leave it are gone.
var _view: PackedVector2Array
var _projection: SeaProjection
## The tuning with the keeper's upgrades and the weather: the beam, the lamp, the tank and the
## ships use it. Islands use the base tuning with the weather, so every night is laid out the
## same with or without upgrades; no upgrade changes how ships sail or sway.
var _upgraded: Balance
## Each ship's place in the night's list, which sets where in the waves' sway it starts.
var _spawn_index: Dictionary = {}
## The tree's Back button behaviour from before this screen, put back on leaving.
var _quit_on_go_back_before: bool = true

@onready var _world: NightWorld = $World
@onready var _islands: Node2D = $Islands
@onready var _routes: Node2D = $Routes
@onready var _lighthouse: Lighthouse = $Lighthouse
@onready var _hud: NightHud = $Hud
@onready var _fog_horn: FogHorn = $FogHorn


func _ready() -> void:
	var base_size: Vector2 = NightRules.base_size()
	_lighthouse.position = NightRules.lighthouse_position(GameState.balance, base_size)
	_projection = SeaProjection.new(visuals, base_size, GameState.balance.camera_depth_stretch)
	var night: NightSchedule = _current_night()
	# The tank holds what the day left in it: no refill. Picks the weather too.
	GameState.begin_night(night)
	var look: WeatherLook = _weather_look()
	_world.setup(_projection, GameState.balance.horizon_px, look)
	_world.lightning_flashed.connect(_on_lightning_flashed.bind(look))
	_upgraded = GameState.night_balance()
	_lighthouse.setup(_upgraded, _projection)
	_lighthouse.lamp_toggled.connect(_on_lamp_toggled)
	_lighthouse.lamp_locked_off.connect(AudioManager.play_oil_empty)
	_setup_fog_horn()
	_build_islands(GameState.night_layout)
	_queue_ships(night)
	_build_ship_meshes()
	night_coins_changed.connect(_hud.set_coins)
	get_viewport().size_changed.connect(_update_view)
	_update_view()
	AudioManager.set_day_ambience(false)
	AudioManager.start_waves()
	AudioManager.start_weather(look.ambience if look != null else null)


## Android's Back button, and the edge swipe that stands for it, must not close the game here.
func _enter_tree() -> void:
	_quit_on_go_back_before = get_tree().quit_on_go_back
	get_tree().quit_on_go_back = false


## Stops the waves however the night is left. They play on under the results card until then.
## Drops the islands, so the next night gets new ones.
func _exit_tree() -> void:
	get_tree().quit_on_go_back = _quit_on_go_back_before
	AudioManager.stop_waves()
	AudioManager.stop_weather()
	GameState.night_layout = null


## H sounds the fog horn, like its button.
func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.keycode == KEY_H and key.pressed and not key.echo:
		_sound_horn()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if _over:
		return
	_elapsed_s += delta
	_burn_oil(delta)
	_fog_horn.step(delta)
	while not _pending.is_empty() and _elapsed_s >= _spawn_time_s(_pending.back()):
		_spawn_ship(_pending.pop_back())
	# Every step, so ships that appear while the horn sounds are slowed too.
	var speed_scale: float = _fog_horn.speed_scale()
	var danger_scale: float = _fog_horn.danger_scale()
	for ship: Ship in _ships:
		ship.set_speed_scale(speed_scale)
		ship.set_danger_scale(danger_scale)
		ship.step_night(delta, _lighthouse.is_area_lit(ship.get_hit_box()), _obstacles)
	if _hides_hazards:
		_light_islands()
	if _watching_for_visitor:
		_look_for_visitors()
	_drop_ships_out_of_view()
	# Visitors neither keep the night going nor wait to appear.
	var all_spawned: bool = _counted_pending() == 0
	if NightRules.is_night_over(_elapsed_s, all_spawned, _counted_sailing(), GameState.balance):
		_end_night()


## The screen sets this itself, again whenever its size changes.
func set_view(view: PackedVector2Array) -> void:
	_view = view


func get_saved_count() -> int:
	return _saved_count


func get_wrecked_count() -> int:
	return _wrecked_count


func get_night_coins() -> int:
	return _coins


func _current_night() -> NightSchedule:
	return GameState.selected_night if GameState.selected_night != null else default_night


func _weather_look() -> WeatherLook:
	var weather: Weather = GameState.selected_weather
	return weather.look if weather != null else null


func _update_view() -> void:
	var view_size: Vector2 = get_viewport().get_visible_rect().size
	var camera: NightCamera = NightCamera.fit(view_size, NightRules.base_size(), GameState.balance)
	_world.fit_view(camera)
	_lighthouse.set_camera(camera)
	var rise: float = GameState.balance.ship_rise_margin_px
	set_view(NightRules.view_with_rise(camera.view_polygon(), rise))


## Backwards, as a ship that leaves is erased from the list.
func _drop_ships_out_of_view() -> void:
	for i: int in range(_ships.size() - 1, -1, -1):
		_ships[i].step_view(_view)


## The keeper's click. Running dry plays its own sound instead (lamp_locked_off).
func _on_lamp_toggled(_is_on: bool) -> void:
	if not _lighthouse.is_locked_off():
		AudioManager.play_lamp_click()


## Runs before the ships are checked, so an empty tank leaves them unlit from this step.
func _burn_oil(delta: float) -> void:
	var lamp_on: bool = _lighthouse.is_lamp_on()
	GameState.set_oil(NightRules.step_oil(GameState.oil, delta, lamp_on, _upgraded))
	if GameState.oil <= 0.0:
		_lighthouse.lock_off()


## Pays the ships still afloat, hands the night's results to GameState, which starts the next
## day, freezes the night where it is and shows the results over it.
func _end_night() -> void:
	_over = true
	for ship: Ship in _ships:
		ship.count_as_saved()
	var oil_left: float = GameState.oil / _upgraded.tank_size
	var result: NightResult = NightResult.new(_saved_count, _wrecked_count, _coins, oil_left)
	result.rescued_coins = _rescued_coins
	result.guided_driftwood = _guided_driftwood
	result.sighted_visitor = _sighted_visitor
	GameState.finish_night(result)
	# Releases sent from now on are not seen, so no finger may stay claimed.
	_lighthouse.release_fingers()
	# Stops ships, beam, gauge and touches. The results card keeps running by its own mode.
	process_mode = Node.PROCESS_MODE_DISABLED
	add_child(RESULTS_SCENE.instantiate())


func _build_islands(layout: HazardLayout) -> void:
	var weather: Weather = GameState.selected_weather
	_hides_hazards = weather != null and weather.hides_hazards
	_obstacles = layout.obstacles()
	_island_nodes.clear()
	for data: IslandData in layout.islands:
		var island: Island = ISLAND_SCENE.instantiate()
		_islands.add_child(island)
		island.setup(data, _projection, _hides_hazards)
		_island_nodes.append(island)


## An island is lit while the beam touches it or any of its rocks.
func _light_islands() -> void:
	for island: Island in _island_nodes:
		var lit: bool = false
		for obstacle: RockData in island.get_obstacles():
			if _lighthouse.is_circle_lit(obstacle.position, obstacle.radius):
				lit = true
				break
		island.set_lit(lit)


func _queue_ships(night: NightSchedule) -> void:
	_spawn_index.clear()
	for index: int in night.ships.size():
		_spawn_index[night.ships[index]] = index
	_watching_for_visitor = false
	for spawn: ShipSpawn in night.ships:
		if spawn.ship_type.is_visitor:
			_watching_for_visitor = true
	_pending = night.ships.duplicate()
	_pending.sort_custom(
		func(a: ShipSpawn, b: ShipSpawn) -> bool:
			return a.delay_after_first_s > b.delay_after_first_s
	)


## Built ahead, so a ship appearing does not stall a frame.
## Builds every model tonight needs before the first ship sails. A ghostly model is drawn
## once now, unseen, so its see-through shader does not stall the frame the ghost appears.
func _build_ship_meshes() -> void:
	var ghost_ready: bool = false
	for spawn: ShipSpawn in _pending:
		var type: ShipType = spawn.ship_type
		var mesh: ArrayMesh = ShipMeshBuilder.cached(type.look, type.length_px, type.width_px)
		if type.look.ghostly and not ghost_ready:
			ghost_ready = true
			NightMaterials.tint_ghost(_projection.visuals)
			var prewarm: PrewarmView = PrewarmView.new()
			prewarm.name = "GhostPrewarm"
			prewarm.position = _projection.to_world(_lighthouse.position)
			_world.add_child(prewarm)
			prewarm.setup(mesh)


func _spawn_time_s(spawn: ShipSpawn) -> float:
	return GameState.balance.first_ship_delay_s + spawn.delay_after_first_s


func _spawn_ship(spawn: ShipSpawn) -> void:
	var route: Path2D = Path2D.new()
	route.curve = spawn.route
	_routes.add_child(route)
	var ship: Ship = SHIP_SCENE.instantiate()
	route.add_child(ship)
	var phase: float = ShipRules.sway_phase(_spawn_index.get(spawn, 0))
	ship.setup(spawn.ship_type, _upgraded, _projection, phase)
	ship.passed_safely.connect(_on_ship_passed_safely)
	ship.wrecked.connect(_on_ship_wrecked)
	ship.left_route.connect(_on_ship_left_route)
	_ships.append(ship)


## A visitor counts as sighted once the beam has been on it long enough, with its soft sound.
## Checked before ships leave, as a ship that leaves is freed.
func _look_for_visitors() -> void:
	for ship: Ship in _ships:
		if ShipRules.is_sighted(ship.get_type(), ship.get_lit_time_s(), _upgraded):
			_sighted_visitor = ship.get_type()
			_watching_for_visitor = false
			var look: ShipLook = _sighted_visitor.look
			AudioManager.play_sfx(look.sighted_sound if look != null else null)
			return


## Ships still to appear that count towards the night: visitors do not.
func _counted_pending() -> int:
	var count: int = 0
	for spawn: ShipSpawn in _pending:
		if ShipRules.counts_for_night(spawn.ship_type):
			count += 1
	return count


## Ships on their routes that count towards the night: visitors do not.
func _counted_sailing() -> int:
	var count: int = 0
	for ship: Ship in _ships:
		if ShipRules.counts_for_night(ship.get_type()):
			count += 1
	return count


## A visitor is neither saved nor paid for. A ship guided home may pay driftwood too.
## A ship that costs coins as it leaves, such as a smuggler scared off, leaves quietly.
func _on_ship_passed_safely(ship: Ship, reward: int) -> void:
	if not ShipRules.counts_for_night(ship.get_type()):
		return
	_saved_count += 1
	_coins += reward
	_guided_driftwood += maxi(ship.get_type().driftwood_reward, 0)
	night_coins_changed.emit(_coins)
	if reward >= 0:
		AudioManager.play_safe_exit()


## The thud and the vibration come as the ship starts to sink. With the rowboat the crew is
## rescued and pays part of the ship's reward; it still counts as a wreck.
func _on_ship_wrecked(ship: Ship) -> void:
	if not ShipRules.counts_for_night(ship.get_type()):
		return
	_wrecked_count += 1
	AudioManager.play_wreck_hit()
	var rescue: int = ShipRules.rescue_reward(ship.get_type().reward, _upgraded)
	if rescue > 0:
		_rescued_coins += rescue
		_coins += rescue
		night_coins_changed.emit(_coins)


## The horn's button shows only once it is bought.
func _setup_fog_horn() -> void:
	_fog_horn.setup(_upgraded)
	_fog_horn.horn_sounded.connect(_on_horn_sounded)
	_hud.show_horn(_fog_horn.charges_left() > 0)
	_hud.horn_pressed.connect(_sound_horn)


func _sound_horn() -> void:
	if not _over:
		_fog_horn.sound()


## The blast and a light vibration. The button dims once no blast is left tonight.
func _on_horn_sounded() -> void:
	AudioManager.play_sfx(_fog_horn.blast)
	AudioManager.vibrate(GameState.balance.vibrate_horn_ms)
	_hud.set_horn_spent(_fog_horn.charges_left() == 0)


## Far-off thunder rolls after each flash.
func _on_lightning_flashed(look: WeatherLook) -> void:
	AudioManager.play_sfx(look.thunder)


func _on_ship_left_route(ship: Ship) -> void:
	_ships.erase(ship)
