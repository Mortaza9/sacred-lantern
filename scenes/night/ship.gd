class_name Ship
extends PathFollow2D
## A ship sailing its route. The parent must be a Path2D. Body holds everything that is
## drawn or detected, so it can be moved sideways off the route: by easing away from
## rocks, and on stormy nights by the waves' sway on top, never past avoid_offset_max_px.
## Near rocks the water is sheltered and the sway dies away (ShipRules.sway_shelter), so it
## never carries a ship into danger or onto a rock.
## It is gone once it leaves the screen, or at the end of its route.

## Emitted when the ship is safe, with the coins it pays.
signal passed_safely(ship: Ship, reward: int)
## Emitted once, when the danger meter fills. The ship is lost and starts to sink there.
signal wrecked(ship: Ship)
## Emitted when the ship is gone, saved or wrecked, just before it is freed.
signal left_route(ship: Ship)
## Emitted once, when a ship that flees when lit has been in the beam long enough. It runs.
signal fled(ship: Ship)

var _type: ShipType
var _balance: Balance
var _route_length: float = 0.0
var _danger: float = 0.0
## The highest the danger meter has been, which decides the safe-exit bonus.
var _max_danger: float = 0.0
var _wrecked: bool = false
## True once the ship has been paid for, so it cannot be paid twice or wreck afterwards.
var _saved: bool = false
## How far from its centre anything the ship draws can reach. Its ring is the widest part.
var _reach_px: float = 0.0
## True once any of the ship has been in view, so one still on its way has not left.
var _seen: bool = false
## The rock the ship last eased away from, until that rock is behind it.
var _avoided_rock: RockData
## True if the beam was on the ship in the last step.
var _lit: bool = false
## Seconds the beam has been on the ship, added up over the night.
var _lit_time_s: float = 0.0
var _fled: bool = false
## Speed set from outside, such as by the fog horn. Fleeing multiplies it again.
var _speed_scale: float = 1.0
## How fast danger rises near rocks, set from outside, such as by the fog horn. 1 is as usual.
var _danger_scale: float = 1.0
## How far the ship has eased off its route away from rocks. Positive is to starboard.
var _avoid_offset: float = 0.0
## Where in the waves' sway the ship started, in whole sways, and seconds it has swayed.
var _sway_phase: float = 0.0
var _sway_time_s: float = 0.0
## How much of the sway reaches the ship where it is, from 0 near rocks to 1 in open water.
## None until the first night step has looked at the rocks.
var _shelter: float = 0.0

@onready var _body: Node2D = $Body
@onready var _hit_box: Area2D = $Body/HitBox
@onready var _hit_shape: CollisionShape2D = $Body/HitBox/Shape
@onready var _ring: DangerRing = $Body/DangerRing
@onready var _wreck_motion: WreckMotion = $WreckMotion


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if _wrecked:
		if _wreck_motion.step(delta):
			_leave()
		return
	progress += _current_speed() * delta
	if progress >= _route_length:
		count_as_saved()
		_leave()


## Sizes the ship and starts it sailing from the start of its route.
## Call after adding it to a Path2D in the tree. Without a projection nothing is drawn.
## sway_phase sets where in the waves' sway it starts (ShipRules.sway_phase).
func setup(
	type: ShipType, b: Balance, projection: SeaProjection = null, sway_phase: float = 0.0
) -> void:
	_type = type
	_balance = b
	_sway_phase = sway_phase
	_route_length = (get_parent() as Path2D).curve.get_baked_length()
	progress = 0.0
	_build_hit_shape()
	_reach_px = type.length_px * b.ship_size_scale * 0.5 + b.ring_padding_px
	_ring.setup(b)
	_place_body()
	if projection != null:
		_build_views(projection)
	set_physics_process(true)


## One physics step of danger, avoidance and sway. rocks holds every island and small rock,
## all circles. Positions are in the play world, which the parent Path2D shares. A wrecked
## ship can no longer be helped.
func step_night(delta: float, lit: bool, rocks: Array[RockData]) -> void:
	if _wrecked or _saved:
		return
	_sway_time_s += delta
	_step_lit(delta, lit)
	# Swayed first, so danger is checked where the ship now is.
	_step_shelter(rocks)
	_place_body()
	var point: Vector2 = transform * _body.position
	var rock: RockData = _near_rock(point, rocks)
	_step_danger(delta, lit, rock != null)
	if _danger >= NightRules.DANGER_MAX:
		_sink()
		return
	_step_avoidance(delta, lit, point, rock)
	_place_body()


## Saves and removes a ship that has been in view and has now wholly left it. view is what
## the screen shows of the play world. A wreck stays until it has faded.
func step_view(view: PackedVector2Array) -> void:
	if _wrecked or _saved:
		return
	if NightRules.is_in_view(transform * _body.position, _reach_px, view):
		_seen = true
	elif _seen:
		count_as_saved()
		_leave()


## Reports the safe exit and its reward: on leaving the screen or the route, or when the night
## ends with the ship still afloat. Does nothing for a wreck, or a second time.
func count_as_saved() -> void:
	if _wrecked or _saved:
		return
	_saved = true
	passed_safely.emit(self, ShipRules.exit_reward(_type, _max_danger, _fled, _balance))


## Multiplies the ship's sailing speed, on top of fleeing. 1 is its own speed.
func set_speed_scale(scale: float) -> void:
	_speed_scale = scale


## Multiplies how fast danger rises near rocks, on top of the ship type's own rate. It
## falls inside the beam as fast as ever.
func set_danger_scale(scale: float) -> void:
	_danger_scale = scale


func get_danger() -> float:
	return _danger


func get_type() -> ShipType:
	return _type


## True if the beam was on the ship in the last night step.
func is_lit() -> bool:
	return _lit


## Seconds the beam has been on the ship so far, added up.
func get_lit_time_s() -> float:
	return _lit_time_s


func has_fled() -> bool:
	return _fled


func is_wrecked() -> bool:
	return _wrecked


## How far the ship has eased off its route away from rocks, leaving out the sway.
## Positive is to starboard.
func get_avoid_offset() -> float:
	return _avoid_offset


## How far the ship is off its route: easing aside and the sway together. Positive is to
## starboard.
func get_side_offset() -> float:
	return _body.position.y


func get_hit_box() -> Area2D:
	return _hit_box


func _current_speed() -> float:
	var flee: float = _balance.flee_speed_ratio if _fled else 1.0
	return _type.speed * _speed_scale * flee


func _step_lit(delta: float, lit: bool) -> void:
	_lit = lit
	if lit:
		_lit_time_s += delta
	if not _fled and ShipRules.should_flee(_type, _lit_time_s, _balance):
		_fled = true
		fled.emit(self)


## The rock the ship is in danger from, or null. A ship that does not fear rocks has none.
func _near_rock(point: Vector2, rocks: Array[RockData]) -> RockData:
	if ShipRules.is_rock_immune(_type):
		return null
	return NightRules.find_near_rock(point, rocks, _type.length_px, _balance)


func _step_danger(delta: float, lit: bool, near_rock: bool) -> void:
	var rise_mult: float = _type.danger_rate_multiplier * _danger_scale
	_danger = NightRules.step_danger(_danger, delta, lit, near_rock, rise_mult, _balance)
	_max_danger = maxf(_max_danger, _danger)
	_ring.set_danger(_danger)


func _sink() -> void:
	_wrecked = true
	_wreck_motion.start(_body, _ring, _type.speed, _balance)
	wrecked.emit(self)


func _leave() -> void:
	set_physics_process(false)
	left_route.emit(self)
	queue_free()


func _step_avoidance(delta: float, lit: bool, point: Vector2, near_rock: RockData) -> void:
	var push: float = 0.0
	if lit and near_rock != null:
		_avoided_rock = near_rock
		push = NightRules.avoid_side(point, near_rock.position, transform.y, _body.position.y)
	elif _avoided_rock != null:
		var length_px: float = _type.length_px
		if NightRules.is_rock_behind(point, transform.x, _avoided_rock, length_px, _balance):
			_avoided_rock = null
	_avoid_offset = NightRules.step_avoid_offset(
		_avoid_offset, delta, push, _avoided_rock != null, _type.turn_rate, _balance
	)


## How much sway the water lets through where the ship would be without it.
func _step_shelter(rocks: Array[RockData]) -> void:
	if _balance.ship_sway_px <= 0.0:
		return
	var unswayed: Vector2 = transform * Vector2(0.0, _avoid_offset)
	var gap: float = INF
	for rock: RockData in rocks:
		gap = minf(gap, unswayed.distance_to(rock.position) - rock.radius)
	_shelter = ShipRules.sway_shelter(gap, _type.length_px, _balance)


## Moves the body to the eased offset plus the sway, never past the most a ship eases aside.
func _place_body() -> void:
	var sway: float = ShipRules.sway_offset(_sway_time_s, _sway_phase, _balance) * _shelter
	var most: float = _balance.avoid_offset_max_px
	_body.position.y = clampf(_avoid_offset + sway, -most, most)


func _build_views(projection: SeaProjection) -> void:
	var model: ShipView = ShipView.new()
	_body.add_child(model)
	model.setup(projection, self, _body, _balance.ship_size_scale)
	if ShipRules.is_rock_immune(_type):
		return
	var ring: DangerRingView = DangerRingView.new()
	_body.add_child(ring)
	ring.setup(projection, _ring, _body, _reach_px, _balance)


## A capsule lying along the hull. Each ship gets its own shape, as sizes differ.
func _build_hit_shape() -> void:
	var capsule: CapsuleShape2D = CapsuleShape2D.new()
	capsule.radius = _type.width_px * _balance.ship_size_scale * 0.5
	capsule.height = _type.length_px * _balance.ship_size_scale
	_hit_shape.shape = capsule
