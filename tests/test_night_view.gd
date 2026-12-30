extends GutTest
## The 3D night shows what the 2D simulation is doing.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")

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
