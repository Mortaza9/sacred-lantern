extends GutTest
## Tests for ships sailing their routes and for spawning them on schedule.

const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const SHIP_SCENE: PackedScene = preload("res://scenes/night/ship.tscn")
const FISHING_BOAT: ShipType = preload("res://data/ships/fishing_boat.tres")
const STEP_S: float = 0.1


func after_each() -> void:
	GameState.selected_night = null


func _route(from: Vector2, to: Vector2) -> Curve2D:
	var curve: Curve2D = Curve2D.new()
	curve.add_point(from)
	curve.add_point(to)
	return curve


func _add_ship(route: Curve2D) -> Ship:
	var path: Path2D = Path2D.new()
	path.curve = route
	add_child_autofree(path)
	var ship: Ship = SHIP_SCENE.instantiate()
	path.add_child(ship)
	ship.setup(FISHING_BOAT, GameState.balance)
	return ship


func test_ship_sails_at_its_type_speed() -> void:
	var ship: Ship = _add_ship(_route(Vector2.ZERO, Vector2(500.0, 0.0)))
	ship._physics_process(1.0)
	assert_almost_eq(ship.position.x, FISHING_BOAT.speed, 0.1)


func test_ship_reports_leaving_and_is_freed_at_the_end() -> void:
	var ship: Ship = _add_ship(_route(Vector2.ZERO, Vector2(30.0, 0.0)))
	watch_signals(ship)
	ship._physics_process(1.0)
	assert_signal_emit_count(ship, "left_route", 1)
	assert_true(ship.is_queued_for_deletion())


func test_hit_box_is_lit_only_inside_the_beam() -> void:
	var lighthouse: Lighthouse = preload("res://scenes/night/lighthouse.tscn").instantiate()
	add_child_autofree(lighthouse)
	lighthouse.setup(GameState.balance)
	var ahead: Vector2 = Vector2.from_angle(deg_to_rad(GameState.balance.beam_start_angle_deg))
	var lit: Ship = _add_ship(_route(ahead * 400.0, ahead * 900.0))
	var dark: Ship = _add_ship(_route(ahead * -400.0, ahead * -900.0))
	await wait_physics_frames(3)
	assert_true(lighthouse.is_area_lit(lit.get_hit_box()))
	assert_false(lighthouse.is_area_lit(dark.get_hit_box()))


func test_night_spawns_ships_on_schedule_whatever_their_order() -> void:
	var schedule: NightSchedule = NightSchedule.new()
	for delay: float in [3.0, 0.0]:
		var spawn: ShipSpawn = ShipSpawn.new()
		spawn.ship_type = FISHING_BOAT
		spawn.delay_after_first_s = delay
		spawn.route = _route(Vector2(-300.0, delay), Vector2(1400.0, delay))
		schedule.ships.append(spawn)
	GameState.selected_night = schedule
	var night: Node2D = NIGHT_SCENE.instantiate()
	add_child_autofree(night)
	night.set_physics_process(false)
	var routes: Node2D = night.get_node("Routes")
	var first_s: float = GameState.balance.first_ship_delay_s
	var spawn_times: Array[float] = []
	var elapsed: float = 0.0
	while elapsed < first_s + 5.0:
		night._physics_process(STEP_S)
		elapsed += STEP_S
		if routes.get_child_count() > spawn_times.size():
			spawn_times.append(elapsed)
	assert_eq(spawn_times.size(), 2)
	assert_almost_eq(spawn_times[0], first_s, STEP_S)
	assert_almost_eq(spawn_times[1], first_s + 3.0, STEP_S)


## What looks lit must count as lit, so the beam detects the hull at the size it is drawn.
func test_beam_detects_the_hull_at_its_drawn_size() -> void:
	var bigger: Balance = GameState.balance.duplicate()
	bigger.ship_size_scale = 1.5
	var path: Path2D = Path2D.new()
	path.curve = _route(Vector2.ZERO, Vector2(500.0, 0.0))
	add_child_autofree(path)
	var ship: Ship = SHIP_SCENE.instantiate()
	path.add_child(ship)
	ship.setup(FISHING_BOAT, bigger)
	var shape: CollisionShape2D = ship.get_hit_box().get_node("Shape")
	var hull: CapsuleShape2D = shape.shape
	assert_almost_eq(hull.height, FISHING_BOAT.length_px * 1.5, 0.001)
	assert_almost_eq(hull.radius, FISHING_BOAT.width_px * 0.75, 0.001)
