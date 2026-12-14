class_name Rock
extends Node2D
## A rock in the sea. The night leaves it as a faint shape until the beam's light falls on it.

const POINT_COUNT: int = 14
## The closest an outline point comes to the centre, as a fraction of the radius.
const MIN_RADIUS_RATIO: float = 0.72
## How far a point can slide around the outline, as a fraction of the gap between points.
const ANGLE_JITTER_RATIO: float = 0.3


## Places the rock. Call after adding it to the tree. Without a projection nothing is drawn.
func setup(data: RockData, projection: SeaProjection = null) -> void:
	position = data.position
	if projection != null:
		var view: RockView = RockView.new()
		add_child(view)
		view.setup(projection, data, outline(data.radius, hash(data.position)))


## An irregular outline that stays within the radius. The same seed gives the same shape,
## so a rock looks identical every night.
static func outline(radius: float, shape_seed: int) -> PackedVector2Array:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = shape_seed
	var step: float = TAU / float(POINT_COUNT)
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in POINT_COUNT:
		var jitter: float = random.randf_range(-ANGLE_JITTER_RATIO, ANGLE_JITTER_RATIO)
		var reach: float = radius * random.randf_range(MIN_RADIUS_RATIO, 1.0)
		points.append(Vector2.from_angle(step * (float(i) + jitter)) * reach)
	return points
