extends GutTest
## Tests for the fog horn on its own: its charges, how long a blast lasts, the scales it gives
## the ships and its signals. How the night uses it is in test_night_end.gd.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const EPSILON: float = 0.001
const DELTA: float = 1.0 / 60.0

var _horn: FogHorn


func before_each() -> void:
	_horn = FogHorn.new()
	add_child_autofree(_horn)
	watch_signals(_horn)


## The fixture's tuning with the horn bought.
func _bought(charges: float = 1.0) -> Balance:
	var b: Balance = BALANCE.duplicate()
	b.fog_horn_charges = charges
	return b


func _step(seconds: float) -> void:
	for i: int in roundi(seconds / DELTA):
		_horn.step(DELTA)


func test_one_charge_sounds_once_a_night() -> void:
	_horn.setup(_bought())
	assert_eq(_horn.charges_left(), 1)
	assert_true(_horn.sound())
	assert_eq(_horn.charges_left(), 0)
	_step(BALANCE.fog_horn_duration_s + 1.0)
	assert_false(_horn.sound(), "No charge left")
	assert_signal_emit_count(_horn, "horn_sounded", 1)


func test_without_the_horn_it_never_sounds() -> void:
	_horn.setup(BALANCE)
	assert_eq(_horn.charges_left(), 0)
	assert_false(_horn.sound())
	assert_false(_horn.is_sounding())
	assert_eq(_horn.speed_scale(), 1.0)
	assert_eq(_horn.danger_scale(), 1.0)
	assert_signal_not_emitted(_horn, "horn_sounded")


func test_a_horn_never_set_up_never_sounds() -> void:
	assert_false(_horn.sound())
	assert_eq(_horn.speed_scale(), 1.0)


func test_a_second_blast_does_not_cut_into_the_first() -> void:
	_horn.setup(_bought(2.0))
	assert_true(_horn.sound())
	_step(1.0)
	assert_false(_horn.sound(), "Still sounding")
	assert_eq(_horn.charges_left(), 1, "The refused blast keeps its charge")


func test_scales_are_halved_for_five_seconds_then_back_to_one() -> void:
	var duration: float = BALANCE.fog_horn_duration_s
	_horn.setup(_bought())
	assert_eq(_horn.speed_scale(), 1.0)
	assert_eq(_horn.danger_scale(), 1.0)
	_horn.sound()
	_horn.step(BALANCE.fog_horn_ease_s)
	assert_almost_eq(_horn.speed_scale(), 0.5, EPSILON, "Eased down")
	assert_almost_eq(_horn.danger_scale(), 0.5, EPSILON)
	_horn.step(duration * 0.5 - BALANCE.fog_horn_ease_s)
	assert_almost_eq(_horn.speed_scale(), 0.5, EPSILON)
	assert_almost_eq(_horn.danger_scale(), 0.5, EPSILON)
	_horn.step(duration * 0.5 - DELTA)
	assert_true(_horn.is_sounding())
	assert_almost_eq(_horn.danger_scale(), 0.5, EPSILON, "Danger stays slowed to the end")
	assert_signal_not_emitted(_horn, "horn_faded")
	_horn.step(2.0 * DELTA)
	assert_false(_horn.is_sounding())
	assert_eq(_horn.speed_scale(), 1.0)
	assert_eq(_horn.danger_scale(), 1.0)
	assert_signal_emit_count(_horn, "horn_faded", 1)


func test_ships_ease_into_the_slow_speed_and_out_of_it() -> void:
	_horn.setup(_bought())
	_horn.sound()
	var easing: Array[float] = []
	for i: int in 3:
		_horn.step(BALANCE.fog_horn_ease_s / 4.0)
		easing.append(_horn.speed_scale())
	assert_lt(easing[0], 1.0)
	assert_gt(easing[0], easing[1], "Slower and slower")
	assert_gt(easing[1], easing[2])
	assert_gt(easing[2], 0.5)
	# Three quarters of the easing in, then on to halfway through the easing out.
	_horn.step(BALANCE.fog_horn_duration_s - BALANCE.fog_horn_ease_s * 1.25)
	var leaving: float = _horn.speed_scale()
	assert_gt(leaving, 0.5, "Speeding up before the end")
	assert_lt(leaving, 1.0)


func test_the_horn_fades_once_per_blast_and_quietly_after() -> void:
	_horn.setup(_bought())
	_horn.sound()
	_step(BALANCE.fog_horn_duration_s + 2.0)
	assert_signal_emit_count(_horn, "horn_faded", 1)


func test_setup_quiets_the_horn_and_gives_back_the_nights_charges() -> void:
	_horn.setup(_bought())
	_horn.sound()
	_horn.setup(_bought())
	assert_false(_horn.is_sounding())
	assert_eq(_horn.charges_left(), 1)
