extends GutTest
## Tests for the island on the day hub: its art follows the stage, the caption says how far
## the next stage is, a line shows the day after it grew, the decorations earned stand on it
## and the cat sits there once it has come. Stages and decorations are made here, so tuning
## data/ changes nothing.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const HUB_SCENE: PackedScene = preload("res://scenes/day/day_hub.tscn")
const ISLAND_SIZE: Vector2 = Vector2(560.0, 800.0)

var _locale: String
var _shipped_balance: Balance
var _shipped_stages: Array[IslandStage] = []
var _shipped_decorations: Array[Decoration] = []
var _shipped_events: Array[GameEvent] = []
var _stages: Array[IslandStage] = []
var _lantern: Decoration
var _shell: Decoration


func before_all() -> void:
	_locale = TranslationServer.get_locale()


func before_each() -> void:
	_shipped_balance = GameState.balance
	_shipped_stages = GameState.island_stages.duplicate()
	_shipped_decorations = GameState.decoration_items.duplicate()
	_shipped_events = GameState.events.duplicate()
	GameState.balance = BALANCE
	GameState.events.assign([])
	(
		_stages
		. assign(
			[
				_stage("bare_rock", "ISLAND_STAGE_BARE_ROCK", 0),
				_stage("keepers_home", "ISLAND_STAGE_KEEPERS_HOME", 50),
				_stage("harbour_light", "ISLAND_STAGE_HARBOUR_LIGHT", 150),
			]
		)
	)
	GameState.island_stages.assign(_stages)
	_lantern = _decoration("ghost_lantern", "DECORATION_GHOST_LANTERN", Vector2(0.9, 0.7))
	_shell = _decoration("shell", "DECORATION_SHELL", Vector2(0.5, 0.85))
	GameState.decoration_items.assign([_lantern, _shell])
	GameState.last_night_result = null
	GameState.from_dict({})
	TranslationServer.set_locale("en")


func after_each() -> void:
	TranslationServer.set_locale(_locale)
	GameState.balance = _shipped_balance
	GameState.island_stages.assign(_shipped_stages)
	GameState.decoration_items.assign(_shipped_decorations)
	GameState.events.assign(_shipped_events)
	GameState.last_night_result = null
	GameState.from_dict({})


func _stage(id: String, key: String, needed: int) -> IslandStage:
	var stage: IslandStage = IslandStage.new()
	stage.id = id
	stage.name_key = key
	stage.ships_saved_needed = needed
	var art: PlaceholderTexture2D = PlaceholderTexture2D.new()
	art.size = ISLAND_SIZE
	stage.texture = art
	return stage


func _decoration(id: String, key: String, anchor: Vector2) -> Decoration:
	var decoration: Decoration = Decoration.new()
	decoration.id = id
	decoration.name_key = key
	decoration.anchor = anchor
	var art: PlaceholderTexture2D = PlaceholderTexture2D.new()
	art.size = Vector2(40.0, 60.0)
	decoration.texture = art
	return decoration


func _add_hub() -> DayHub:
	var hub: DayHub = HUB_SCENE.instantiate()
	hub.night_scene = ""
	add_child_autofree(hub)
	return hub


func _caption(hub: DayHub) -> String:
	return (hub.get_node("SafeArea/Layout/IslandInfo/Lines/Caption") as Label).text


func _grew_line(hub: DayHub) -> Label:
	return hub.get_node("SafeArea/Layout/IslandInfo/Lines/Grew") as Label


## A night that saved this many ships, played to its end.
func _play_night(saved: int) -> void:
	GameState.finish_night(NightResult.new(saved, 0, 0, 0.0))


func test_island_art_follows_the_stage() -> void:
	for i: int in _stages.size():
		GameState.from_dict({"ships_saved_total": _stages[i].ships_saved_needed})
		var hub: DayHub = _add_hub()
		assert_same((hub.get_node("Island") as TextureRect).texture, _stages[i].texture)


func test_caption_counts_the_ships_to_the_next_stage() -> void:
	GameState.from_dict({"ships_saved_total": 12})
	var hub: DayHub = _add_hub()
	assert_eq(_caption(hub), "38 more ships to Keeper's home")
	TranslationServer.set_locale("fr")
	assert_eq(_caption(hub), "Encore 38 navires avant : Maison du gardien")


func test_caption_says_one_ship_when_one_is_left() -> void:
	GameState.from_dict({"ships_saved_total": 149})
	var hub: DayHub = _add_hub()
	assert_eq(_caption(hub), "1 more ship to Harbour light")


func test_caption_names_the_stage_at_the_top() -> void:
	GameState.from_dict({"ships_saved_total": 400})
	var hub: DayHub = _add_hub()
	assert_eq(_caption(hub), "Harbour light")


func test_a_line_shows_the_day_after_the_island_grew() -> void:
	GameState.from_dict({"ships_saved_total": 47})
	_play_night(4)
	assert_true(GameState.stage_grew_last_night())
	var hub: DayHub = _add_hub()
	assert_true(_grew_line(hub).visible)
	assert_eq(_grew_line(hub).text, "Your island grew: Keeper's home!")
	TranslationServer.set_locale("fr")
	assert_eq(_grew_line(hub).text, "Votre île a grandi : Maison du gardien !")


func test_no_line_when_the_island_did_not_grow() -> void:
	GameState.from_dict({"ships_saved_total": 20})
	_play_night(4)
	assert_false(GameState.stage_grew_last_night())
	assert_false(_grew_line(_add_hub()).visible)


func test_the_grew_line_is_not_shown_after_a_reload() -> void:
	GameState.from_dict({"ships_saved_total": 47})
	_play_night(4)
	var saved: Dictionary = GameState.to_save_dict()
	GameState.last_night_result = null
	GameState.from_dict(saved)
	assert_false(GameState.stage_grew_last_night())
	assert_false(_grew_line(_add_hub()).visible)


func test_the_cat_sits_on_the_island_only_once_it_has_come() -> void:
	var hub: DayHub = _add_hub()
	assert_false((hub.get_node("Island/Cat") as Cat).visible)
	GameState.from_dict({"pet_unlocked": true})
	var again: DayHub = _add_hub()
	assert_true((again.get_node("Island/Cat") as Cat).visible)


func test_the_cat_is_a_large_enough_touch_target() -> void:
	var cat: Cat = _add_hub().get_node("Island/Cat")
	assert_gte(cat.size.x, 144.0)
	assert_gte(cat.size.y, 144.0)


func test_a_tap_on_the_island_cat_pets_it() -> void:
	GameState.from_dict({"pet_unlocked": true})
	var screen: SubViewport = SubViewport.new()
	screen.size = Vector2i(NightRules.base_size())
	add_child_autofree(screen)
	var hub: DayHub = HUB_SCENE.instantiate()
	hub.night_scene = ""
	screen.add_child(hub)
	var cat: Cat = hub.get_node("Island/Cat")
	watch_signals(cat)
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = cat.get_global_rect().get_center()
	touch.pressed = true
	screen.push_input(touch, true)
	assert_signal_emitted(cat, "petted", "nothing on the hub covers the cat")


func test_only_the_decorations_earned_stand_on_the_island() -> void:
	var hub: DayHub = _add_hub()
	assert_eq(hub.get_node("Island/Decorations").get_child_count(), 0)
	GameState.from_dict({"decorations": ["shell"]})
	var again: DayHub = _add_hub()
	var shown: Node = again.get_node("Island/Decorations")
	assert_eq(shown.get_child_count(), 1)
	var art: TextureRect = shown.get_child(0)
	assert_same(art.texture, _shell.texture)
	assert_eq(art.accessibility_name, "Shell")


func test_a_decoration_stands_on_its_anchor() -> void:
	GameState.from_dict({"decorations": ["ghost_lantern", "shell"]})
	var hub: DayHub = _add_hub()
	var island: TextureRect = hub.get_node("Island")
	for art: TextureRect in hub.get_node("Island/Decorations").get_children():
		var decoration: Decoration = _lantern if art.texture == _lantern.texture else _shell
		var foot: Vector2 = Vector2(art.position.x + art.size.x * 0.5, art.position.y + art.size.y)
		assert_almost_eq(foot, decoration.anchor * island.size, Vector2.ONE * 0.5, decoration.id)


func test_unknown_decoration_ids_are_dropped_on_load() -> void:
	GameState.from_dict({"decorations": ["shell", "statue", "shell", 3, "ghost_lantern"]})
	assert_eq(GameState.decorations, ["shell", "ghost_lantern"] as Array[String])
	assert_eq(GameState.owned_decorations(), [_shell, _lantern] as Array[Decoration])


func test_island_stage_follows_the_ships_saved() -> void:
	assert_same(GameState.island_stage(), _stages[0])
	_play_night(50)
	assert_same(GameState.island_stage(), _stages[1])
