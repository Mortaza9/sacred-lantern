extends GutTest
## Tests for which night a day plays, and for the day range a night covers.

const CAP_DAY: int = 25
const SEED: int = 12345


func _night(id: String, first_day: int, last_day: int) -> NightSchedule:
	var n: NightSchedule = NightSchedule.new()
	n.id = id
	n.first_day = first_day
	n.last_day = last_day
	return n


func _ids(nights: Array[NightSchedule]) -> Array[String]:
	var ids: Array[String] = []
	for n: NightSchedule in nights:
		ids.append(n.id)
	return ids


func _early_and_late() -> Array[NightSchedule]:
	return [_night("early", 1, 3), _night("mid", 4, 10), _night("late", 11, 0)]


func _two_everyday_nights() -> Array[NightSchedule]:
	return [_night("a", 1, 0), _night("b", 1, 0)]


func test_a_night_covers_days_from_first_to_last() -> void:
	var n: NightSchedule = _night("n", 4, 10)
	assert_false(n.covers_day(3))
	assert_true(n.covers_day(4))
	assert_true(n.covers_day(10))
	assert_false(n.covers_day(11))


func test_last_day_zero_covers_every_day_from_first_on() -> void:
	var n: NightSchedule = _night("n", 11, 0)
	assert_false(n.covers_day(10))
	assert_true(n.covers_day(11))
	assert_true(n.covers_day(5000))


func test_nights_for_day_lists_only_nights_covering_the_day() -> void:
	var nights: Array[NightSchedule] = _early_and_late()
	assert_eq(_ids(NightPlanner.nights_for_day(nights, 2, CAP_DAY)), ["early"])
	assert_eq(_ids(NightPlanner.nights_for_day(nights, 4, CAP_DAY)), ["mid"])
	assert_eq(_ids(NightPlanner.nights_for_day(nights, 12, CAP_DAY)), ["late"])


func test_nights_for_day_lists_every_overlapping_night() -> void:
	var nights: Array[NightSchedule] = [_night("a", 1, 5), _night("b", 3, 0), _night("c", 6, 0)]
	assert_eq(_ids(NightPlanner.nights_for_day(nights, 4, CAP_DAY)), ["a", "b"])


func test_pick_gives_a_night_covering_the_day() -> void:
	var nights: Array[NightSchedule] = _early_and_late()
	for day: int in range(1, 30):
		var picked: NightSchedule = NightPlanner.pick(nights, day, SEED, CAP_DAY)
		assert_true(picked.covers_day(mini(day, CAP_DAY)), "day %d" % day)


func test_the_same_day_and_seed_give_the_same_night() -> void:
	var nights: Array[NightSchedule] = _two_everyday_nights()
	for day: int in range(1, 20):
		var first: NightSchedule = NightPlanner.pick(nights, day, SEED, CAP_DAY)
		var again: NightSchedule = NightPlanner.pick(nights, day, SEED, CAP_DAY)
		assert_eq(first, again, "day %d" % day)


func test_different_days_can_play_different_nights() -> void:
	var nights: Array[NightSchedule] = _two_everyday_nights()
	var seen: Dictionary = {}
	for day: int in range(1, 40):
		seen[NightPlanner.pick(nights, day, SEED, CAP_DAY).id] = true
	assert_eq(seen.size(), 2)


func test_different_seeds_can_play_different_nights_on_one_day() -> void:
	var nights: Array[NightSchedule] = _two_everyday_nights()
	var seen: Dictionary = {}
	for run_seed: int in range(1, 40):
		seen[NightPlanner.pick(nights, 5, run_seed, CAP_DAY).id] = true
	assert_eq(seen.size(), 2)


func test_days_past_the_cap_play_the_cap_days_nights() -> void:
	var nights: Array[NightSchedule] = [
		_night("before", 1, 24), _night("cap", 25, 25), _night("after", 26, 0)
	]
	assert_eq(NightPlanner.pick(nights, 25, SEED, CAP_DAY).id, "cap")
	assert_eq(NightPlanner.pick(nights, 40, SEED, CAP_DAY).id, "cap")
	assert_eq(NightPlanner.pick(nights, 400, SEED, CAP_DAY).id, "cap")
	assert_eq(
		_ids(NightPlanner.nights_for_day(nights, 40, CAP_DAY)),
		_ids(NightPlanner.nights_for_day(nights, 25, CAP_DAY))
	)


func test_a_gap_falls_back_to_the_latest_night_that_has_started() -> void:
	var nights: Array[NightSchedule] = [_night("a", 1, 3), _night("b", 4, 6), _night("c", 20, 0)]
	assert_eq(NightPlanner.pick(nights, 9, SEED, CAP_DAY).id, "b")
	assert_eq(NightPlanner.pick(nights, 15, SEED, CAP_DAY).id, "b")


func test_a_day_after_every_night_ended_plays_the_latest_one() -> void:
	var nights: Array[NightSchedule] = [_night("a", 1, 3), _night("b", 4, 6)]
	assert_eq(NightPlanner.pick(nights, 50, SEED, CAP_DAY).id, "b")


func test_a_day_before_every_night_starts_plays_the_first_listed() -> void:
	var nights: Array[NightSchedule] = [_night("a", 5, 0), _night("b", 8, 0)]
	assert_eq(NightPlanner.pick(nights, 1, SEED, CAP_DAY).id, "a")


func test_no_nights_gives_null() -> void:
	var nights: Array[NightSchedule] = []
	assert_null(NightPlanner.pick(nights, 3, SEED, CAP_DAY))
	assert_true(NightPlanner.nights_for_day(nights, 3, CAP_DAY).is_empty())
