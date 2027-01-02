extends GutTest
## Tests for the cat on the island: it idles, a tap pets it (happy animation, petted signal)
## and petting never changes the game.

const CAT_SCENE: PackedScene = preload("res://scenes/day/cat.tscn")


func _add_cat() -> Cat:
	var cat: Cat = CAT_SCENE.instantiate()
	add_child_autofree(cat)
	return cat


func _animation(cat: Cat) -> AnimationPlayer:
	return cat.get_node("AnimationPlayer") as AnimationPlayer


func test_the_cat_idles_at_first() -> void:
	var cat: Cat = _add_cat()
	assert_eq(_animation(cat).current_animation, String(Cat.IDLE))
	assert_true(_animation(cat).get_animation(Cat.IDLE).loop_mode != Animation.LOOP_NONE)
	assert_false(cat.is_being_petted())


func test_petting_emits_petted_and_plays_the_happy_animation() -> void:
	var cat: Cat = _add_cat()
	watch_signals(cat)
	cat.pet()
	assert_signal_emitted(cat, "petted")
	assert_true(cat.is_being_petted())


func test_the_cat_goes_back_to_idling_after_petting() -> void:
	var cat: Cat = _add_cat()
	cat.pet()
	var length: float = _animation(cat).get_animation(Cat.PET).length
	await wait_seconds(length + 0.2)
	assert_eq(_animation(cat).current_animation, String(Cat.IDLE))
	assert_true((cat.get_node("Figure/Head/Eyes") as Sprite2D).visible, "eyes open again")


func test_a_touch_pets_the_cat() -> void:
	var screen: SubViewport = SubViewport.new()
	screen.size = Vector2i(300, 300)
	add_child_autofree(screen)
	var cat: Cat = CAT_SCENE.instantiate()
	screen.add_child(cat)
	watch_signals(cat)
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = cat.get_global_rect().get_center()
	touch.pressed = true
	screen.push_input(touch, true)
	assert_signal_emit_count(cat, "petted", 1)
	touch.pressed = false
	screen.push_input(touch, true)
	assert_signal_emit_count(cat, "petted", 1, "lifting the finger does not pet again")


func test_petting_changes_no_game_state() -> void:
	GameState.from_dict({"day": 9, "coins": 40, "pet_unlocked": true})
	var before: Dictionary = GameState.to_dict()
	var cat: Cat = _add_cat()
	cat.pet()
	cat.pet()
	assert_eq(GameState.to_dict(), before)
	GameState.from_dict({})


func test_the_cat_has_a_purr_and_an_accessible_name() -> void:
	var cat: Cat = _add_cat()
	assert_not_null(cat.purr)
	assert_ne(cat.accessibility_name, "")
	assert_ne(cat.accessibility_name, "CAT_PET")


func test_a_hidden_cat_does_not_idle_until_it_shows() -> void:
	var cat: Cat = CAT_SCENE.instantiate()
	cat.visible = false
	add_child_autofree(cat)
	assert_false(cat.is_idling(), "Hidden at first, as on the day hub before the cat comes")
	cat.visible = true
	assert_true(cat.is_idling())
	cat.visible = false
	assert_false(cat.is_idling())
	assert_false(_animation(cat).is_playing())
