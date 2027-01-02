extends GutTest
## Tests for IslandRules: which stage the island is at, how many ships to the next one, and
## what comes next. The stages are made here (0, 50 and 150 ships), in a shuffled order, so
## tuning data/island changes nothing. The night's islands are tested in test_islands.gd.

var _bare: IslandStage
var _home: IslandStage
var _harbour: IslandStage
var _stages: Array[IslandStage] = []


func _stage(id: String, needed: int) -> IslandStage:
	var stage: IslandStage = IslandStage.new()
	stage.id = id
	stage.ships_saved_needed = needed
	return stage


func before_each() -> void:
	_bare = _stage("bare_rock", 0)
	_home = _stage("keepers_home", 50)
	_harbour = _stage("harbour_light", 150)
	_stages.assign([_home, _harbour, _bare])


func test_stage_for_follows_the_ships_saved() -> void:
	var expected: Dictionary = {
		0: _bare, 49: _bare, 50: _home, 149: _home, 150: _harbour, 10000: _harbour
	}
	for ships: int in expected:
		assert_same(IslandRules.stage_for(_stages, ships), expected[ships], "%d ships" % ships)


func test_stage_for_is_null_without_stages() -> void:
	var none: Array[IslandStage] = []
	assert_null(IslandRules.stage_for(none, 20))


func test_next_stage_is_the_one_after_the_current_stage() -> void:
	var expected: Dictionary = {0: _home, 49: _home, 50: _harbour, 149: _harbour}
	for ships: int in expected:
		assert_same(IslandRules.next_stage(_stages, ships), expected[ships], "%d ships" % ships)


func test_there_is_no_next_stage_at_the_top() -> void:
	assert_null(IslandRules.next_stage(_stages, 150))
	assert_null(IslandRules.next_stage(_stages, 10000))


func test_ships_to_next_counts_down_to_each_stage() -> void:
	var expected: Dictionary = {0: 50, 49: 1, 50: 100, 149: 1}
	for ships: int in expected:
		assert_eq(IslandRules.ships_to_next(_stages, ships), expected[ships], "%d ships" % ships)


func test_ships_to_next_is_zero_at_the_top_stage() -> void:
	assert_eq(IslandRules.ships_to_next(_stages, 150), 0)
	assert_eq(IslandRules.ships_to_next(_stages, 10000), 0)
