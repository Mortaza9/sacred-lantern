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
## This night's results so far.
var _saved_count: int = 0
var _wrecked_count: int = 0
var _coins: int = 0
var _over: bool = false
## What the screen shows of the play world, as a polygon. Ships that leave it are gone.
var _view: PackedVector2Array
var _projection: SeaProjection
## The tuning with the keeper's upgrades and the weather: the beam, the lamp and the tank use
## it. Ships use the base tuning, and islands the base tuning with the weather, so every night
## is laid out the same with or without upgrades.
var _upgraded: Balance
## The tree's Back button behaviour from before this screen, put back on leaving.
var _quit_on_go_back_before: bool = true

@onready var _world: NightWorld = $World
@onready var _islands: Node2D = $Islands
@onready var _routes: Node2D = $Routes
@onready var _lighthouse: Lighthouse = $Lighthouse
@onready var _hud: NightHud = $Hud


func _ready() -> void:
	var base_size: Vector2 = NightRules.base_size()
	_lighthouse.position = NightRules.lighthouse_position(GameState.balance, base_size)
	_projection = SeaProjection.new(visuals, base_size, GameState.balance.camera_depth_stretch)
	var night: NightSchedule = _current_night()
	# The tank holds what the day left in it: no refill. Picks the weather too.
	GameState.begin_night(night)
	var look: WeatherLook = _weather_look()
	_world.setup(_projection, GameState.balance.horizon_px, look)
	_upgraded = GameState.night_balance()
	_lighthouse.setup(_upgraded, _projection)
	_lighthouse.lamp_toggled.connect(_on_lamp_toggled)
	_lighthouse.lamp_locked_off.connect(AudioManager.play_oil_empty)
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


func _physics_process(delta: float) -> void:
	if _over:
		return
	_elapsed_s += delta
	_burn_oil(delta)
	while not _pending.is_empty() and _elapsed_s >= _spawn_time_s(_pending.back()):
		_spawn_ship(_pending.pop_back())
	for ship: Ship in _ships:
		ship.step_night(delta, _lighthouse.is_area_lit(ship.get_hit_box()), _obstacles)
	_drop_ships_out_of_view()
	var all_spawned: bool = _pending.is_empty()
	if NightRules.is_night_over(_elapsed_s, all_spawned, _ships.size(), GameState.balance):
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
	GameState.finish_night(NightResult.new(_saved_count, _wrecked_count, _coins, oil_left))
	# Releases sent from now on are not seen, so no finger may stay claimed.
	_lighthouse.release_fingers()
	# Stops ships, beam, gauge and touches. The results card keeps running by its own mode.
	process_mode = Node.PROCESS_MODE_DISABLED
	add_child(RESULTS_SCENE.instantiate())


func _build_islands(layout: HazardLayout) -> void:
	_obstacles = layout.obstacles()
	for data: IslandData in layout.islands:
		var island: Island = ISLAND_SCENE.instantiate()
		_islands.add_child(island)
		island.setup(data, _projection)


func _queue_ships(night: NightSchedule) -> void:
	_pending = night.ships.duplicate()
	_pending.sort_custom(
		func(a: ShipSpawn, b: ShipSpawn) -> bool:
			return a.delay_after_first_s > b.delay_after_first_s
	)


## Built ahead, so a ship appearing does not stall a frame.
func _build_ship_meshes() -> void:
	for spawn: ShipSpawn in _pending:
		var type: ShipType = spawn.ship_type
		ShipMeshBuilder.cached(type.look, type.length_px, type.width_px)


func _spawn_time_s(spawn: ShipSpawn) -> float:
	return GameState.balance.first_ship_delay_s + spawn.delay_after_first_s


func _spawn_ship(spawn: ShipSpawn) -> void:
	var route: Path2D = Path2D.new()
	route.curve = spawn.route
	_routes.add_child(route)
	var ship: Ship = SHIP_SCENE.instantiate()
	route.add_child(ship)
	ship.setup(spawn.ship_type, GameState.balance, _projection)
	ship.passed_safely.connect(_on_ship_passed_safely)
	ship.wrecked.connect(_on_ship_wrecked)
	ship.left_route.connect(_on_ship_left_route)
	_ships.append(ship)


func _on_ship_passed_safely(_ship: Ship, reward: int) -> void:
	_saved_count += 1
	_coins += reward
	night_coins_changed.emit(_coins)
	AudioManager.play_safe_exit()


## The thud and the vibration come as the ship starts to sink.
func _on_ship_wrecked(_ship: Ship) -> void:
	_wrecked_count += 1
	AudioManager.play_wreck_hit()


func _on_ship_left_route(ship: Ship) -> void:
	_ships.erase(ship)
