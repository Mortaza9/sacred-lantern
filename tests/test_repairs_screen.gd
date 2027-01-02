extends GutTest
## Tests for the repairs screen over the day hub and the results card's driftwood and storm
## damage lines.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const LENS: RepairPart = preload("res://tests/fixtures/repair_lens.tres")
const GEARS: RepairPart = preload("res://tests/fixtures/repair_gears.tres")
const REPAIRS_SCENE: PackedScene = preload("res://scenes/day/repairs.tscn")
const RESULTS_SCENE: PackedScene = preload("res://scenes/results/results.tscn")
const MIN_TOUCH_PX: float = 144.0

var _locale: String
var _shipped_balance: Balance
var _shipped_parts: Array[RepairPart] = []


func before_all() -> void:
	_locale = TranslationServer.get_locale()


func before_each() -> void:
	_shipped_balance = GameState.balance
	_shipped_parts = GameState.repair_parts.duplicate()
	GameState.balance = BALANCE
	GameState.repair_parts.assign([LENS, GEARS])
	GameState.from_dict({})
	TranslationServer.set_locale("en")


func after_each() -> void:
	TranslationServer.set_locale(_locale)
	GameState.balance = _shipped_balance
	GameState.repair_parts.assign(_shipped_parts)
	GameState.last_night_result = null
	GameState.from_dict({})


func _add_repairs() -> Repairs:
	var screen: Repairs = REPAIRS_SCENE.instantiate()
	add_child_autofree(screen)
	return screen


func _shown_rows(screen: Repairs) -> Array[RepairRow]:
	var shown: Array[RepairRow] = []
	for row: RepairRow in screen.get_rows():
		if row.visible:
			shown.append(row)
	return shown


func _none(screen: Repairs) -> Label:
	return screen.get_node("Center/Panel/Lines/None")


func test_nothing_damaged_says_so() -> void:
	var screen: Repairs = _add_repairs()
	screen.open()
	assert_eq(_shown_rows(screen).size(), 0)
	assert_true(_none(screen).visible)
	assert_eq(_none(screen).text, "Nothing to fix. The lighthouse is in good shape.")


func test_lists_only_the_damaged_parts_with_their_cost() -> void:
	GameState.from_dict({"damaged_parts": ["gears"], "coins": 100, "driftwood": 10})
	var screen: Repairs = _add_repairs()
	screen.open()
	var rows: Array[RepairRow] = _shown_rows(screen)
	assert_eq(rows.size(), 1)
	assert_same(rows[0].part, GEARS)
	assert_false(_none(screen).visible)
	var fix: Button = rows[0].get_fix_button()
	assert_eq(fix.text, "Fix · 30 + 4 wood")
	assert_false(fix.disabled)
	assert_gte(fix.custom_minimum_size.y, MIN_TOUCH_PX)
	TranslationServer.set_locale("fr")
	assert_eq(fix.text, "Réparer · 30 + 4 bois")


func test_fix_is_disabled_when_short_and_enables_when_driftwood_arrives() -> void:
	GameState.from_dict({"damaged_parts": ["lens"], "coins": 100, "driftwood": 1})
	var screen: Repairs = _add_repairs()
	screen.open()
	var fix: Button = _shown_rows(screen)[0].get_fix_button()
	assert_true(fix.disabled)
	GameState.add_driftwood(LENS.driftwood_cost)
	assert_false(fix.disabled)


func test_fixing_a_part_spends_and_hides_its_row() -> void:
	GameState.from_dict({"damaged_parts": ["lens"], "coins": 100, "driftwood": 10})
	var screen: Repairs = _add_repairs()
	screen.open()
	_shown_rows(screen)[0].get_fix_button().pressed.emit()
	assert_eq(GameState.damaged_parts.size(), 0)
	assert_eq(GameState.coins, 100 - LENS.coin_cost)
	assert_eq(GameState.driftwood, 10 - LENS.driftwood_cost)
	assert_eq(_shown_rows(screen).size(), 0)
	assert_true(_none(screen).visible)


func test_back_closes_the_screen_and_gives_back_back() -> void:
	var screen: Repairs = _add_repairs()
	var quit_before: bool = get_tree().quit_on_go_back
	watch_signals(screen)
	screen.open()
	assert_false(get_tree().quit_on_go_back)
	screen.get_node("BackGuard").notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false(screen.visible)
	assert_signal_emitted(screen, "closed")
	assert_eq(get_tree().quit_on_go_back, quit_before)


func test_close_button_is_large() -> void:
	var screen: Repairs = _add_repairs()
	var close: Button = screen.get_node("Center/Panel/Lines/Close")
	assert_gte(close.custom_minimum_size.y, MIN_TOUCH_PX)
	assert_eq(close.text, "Close")


func _add_card(result: NightResult) -> Results:
	GameState.last_night_result = result
	var card: Results = RESULTS_SCENE.instantiate()
	card.next_scene = ""
	add_child_autofree(card)
	return card


func _card_line(card: Results, line: String) -> Label:
	return card.get_node("Root/Center/Card/Lines/" + line)


func test_card_shows_the_driftwood_and_the_storm_damage() -> void:
	var result: NightResult = NightResult.new(3, 1, 28, 0.5)
	result.driftwood = 13
	result.damaged.assign(["lens", "gears"])
	var card: Results = _add_card(result)
	var wood: Label = _card_line(card, "Driftwood")
	var damage: Label = _card_line(card, "Damage")
	assert_true(wood.visible)
	assert_eq(wood.text, "Driftwood: 13")
	assert_true(damage.visible)
	assert_eq(damage.text, "Storm damage: Cracked lens\nStorm damage: Bent gears")


func test_card_shows_the_lines_in_french() -> void:
	TranslationServer.set_locale("fr")
	var result: NightResult = NightResult.new(3, 0, 28, 0.5)
	result.driftwood = 9
	result.damaged.assign(["gears"])
	var card: Results = _add_card(result)
	assert_eq(_card_line(card, "Driftwood").text, "Bois flotté : 9")
	assert_eq(_card_line(card, "Damage").text, "Dégâts de la tempête : Engrenages tordus")


func test_card_hides_the_lines_after_a_quiet_night() -> void:
	var card: Results = _add_card(NightResult.new(3, 0, 28, 0.5))
	assert_false(_card_line(card, "Driftwood").visible)
	assert_false(_card_line(card, "Damage").visible)
