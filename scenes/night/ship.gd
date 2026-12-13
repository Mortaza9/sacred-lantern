class_name Ship
extends PathFollow2D
## A ship sailing its route. The parent must be a Path2D. Body holds everything that is
## drawn or detected, so it can be moved sideways off the route. It is gone once it leaves
## the screen, or at the end of its route.

## Emitted when the ship is safe, with the coins it pays.
signal passed_safely(ship: Ship, reward: int)
## Emitted once, when the danger meter fills. The ship is lost from that moment.
signal wrecked(ship: Ship)
## Emitted once, when a wrecking ship reaches its rock, after it has swung there.
signal struck_rock(ship: Ship)
## Emitted when the ship is gone, saved or wrecked, just before it is freed.
signal left_route(ship: Ship)

## Hull outline as fractions of half the length (x, bow is +x) and half the width (y).
const HULL_SHAPE: PackedVector2Array = [
	Vector2(1.0, 0.0),
	Vector2(0.65, -0.65),
	Vector2(0.2, -1.0),
	Vector2(-0.75, -0.95),
	Vector2(-1.0, -0.6),
	Vector2(-1.0, 0.6),
	Vector2(-0.75, 0.95),
	Vector2(0.2, 1.0),
	Vector2(0.65, 0.65),
]
## Where the lantern hangs along the hull, as a fraction of the length. Negative is aft.
const LANTERN_POS_RATIO: float = -0.2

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

@onready var _body: Node2D = $Body
@onready var _hull: Polygon2D = $Body/Hull
@onready var _lantern: Sprite2D = $Body/Lantern
@onready var _hit_box: Area2D = $Body/HitBox
@onready var _hit_shape: CollisionShape2D = $Body/HitBox/Shape
@onready var _ring: DangerRing = $Body/DangerRing
@onready var _wreck_motion: WreckMotion = $WreckMotion


func _ready() -> void:
	set_physics_process(false)
	_wreck_motion.struck.connect(func() -> void: struck_rock.emit(self))


func _physics_process(delta: float) -> void:
	if _wrecked:
		if _wreck_motion.step(delta):
			_leave()
		return
	progress += _type.speed * delta
	if progress >= _route_length:
		count_as_saved()
		_leave()


## Sizes the ship and starts it sailing from the start of its route.
## Call after adding it to a Path2D in the tree.
func setup(type: ShipType, b: Balance) -> void:
	_type = type
	_balance = b
	_route_length = (get_parent() as Path2D).curve.get_baked_length()
	progress = 0.0
	_build_hull()
	_build_hit_shape()
	_lantern.position = Vector2(type.length_px * LANTERN_POS_RATIO, 0.0)
	_reach_px = type.length_px * 0.5 + b.ring_padding_px
	_ring.setup(_reach_px, b)
	set_physics_process(true)


## One physics step of danger and rock avoidance. Positions are in the play world, which
## the parent Path2D shares. A wrecked ship can no longer be helped.
func step_night(delta: float, lit: bool, rocks: Array[RockData]) -> void:
	if _wrecked or _saved:
		return
	var point: Vector2 = transform * _body.position
	var rock: RockData = NightRules.find_near_rock(point, rocks, _type.length_px, _balance)
	_step_danger(delta, lit, rock != null)
	# The meter only rises near a rock, so there is one to run onto when it fills.
	if _danger >= NightRules.DANGER_MAX:
		_run_aground(rock)
		return
	_step_avoidance(delta, lit, point, rock)


## Saves and removes a ship that has been in view and has now wholly left it. view is what
## the screen shows of the play world. A wreck stays until it has faded.
func step_view(view: Rect2) -> void:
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
	passed_safely.emit(self, NightRules.ship_reward(_type.reward, _max_danger, _balance))


func get_danger() -> float:
	return _danger


func is_wrecked() -> bool:
	return _wrecked


## How far the ship is off its route. Positive is to starboard.
func get_avoid_offset() -> float:
	return _body.position.y


func get_hit_box() -> Area2D:
	return _hit_box


func _step_danger(delta: float, lit: bool, near_rock: bool) -> void:
	_danger = NightRules.step_danger(
		_danger, delta, lit, near_rock, _type.danger_rate_multiplier, _balance
	)
	_max_danger = maxf(_max_danger, _danger)
	_ring.set_danger(_danger)


func _run_aground(rock: RockData) -> void:
	_wrecked = true
	_wreck_motion.start(self, _body, _ring, rock, _type, _balance)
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
	_body.position.y = NightRules.step_avoid_offset(
		_body.position.y, delta, push, _avoided_rock != null, _type.turn_rate, _balance
	)


func _build_hull() -> void:
	var half: Vector2 = Vector2(_type.length_px, _type.width_px) * 0.5
	var points: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in HULL_SHAPE:
		points.append(point * half)
	_hull.polygon = points


## A capsule lying along the hull. Each ship gets its own shape, as sizes differ.
func _build_hit_shape() -> void:
	var capsule: CapsuleShape2D = CapsuleShape2D.new()
	capsule.radius = _type.width_px * 0.5
	capsule.height = _type.length_px
	_hit_shape.shape = capsule
