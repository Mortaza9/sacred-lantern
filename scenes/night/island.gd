class_name Island
extends Node2D
## A small island with its ring of small rocks. The night leaves it as a faint shape until
## the beam's light falls on it. In fog it is hidden instead, and the night tells it when the
## beam touches it or one of its rocks, so its view can fade it in.

const POINT_COUNT: int = 14
## The closest an outline point comes to the centre, as a fraction of the radius.
const MIN_RADIUS_RATIO: float = 0.72
## How far a point can slide around the outline, as a fraction of the gap between points.
const ANGLE_JITTER_RATIO: float = 0.3

## The island and its rocks, kept so the night can test them every frame without a new list.
var _obstacles: Array[RockData] = []
var _lit: bool = false


## Places the island. Call after adding it to the tree. Without a projection nothing is drawn.
## hidden_in_dark (fog) keeps it out of sight until it is lit.
func setup(
	data: IslandData, projection: SeaProjection = null, hidden_in_dark: bool = false
) -> void:
	_obstacles = data.obstacles()
	position = data.land.position
	if projection != null:
		var view: IslandView = IslandView.new()
		add_child(view)
		view.setup(projection, data, self, hidden_in_dark)


## The island and its rocks, as the circles the danger rules use.
func get_obstacles() -> Array[RockData]:
	return _obstacles


## Whether the beam is on the island or one of its rocks. Only set on nights that hide them.
func set_lit(lit: bool) -> void:
	_lit = lit


func is_lit() -> bool:
	return _lit


## An irregular outline that stays within the radius. The same seed gives the same shape.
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


## The outline of each small rock around its own centre, in the island's order.
static func rock_outlines(data: IslandData) -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = []
	for n: int in data.rocks.size():
		outlines.append(outline(data.rocks[n].radius, data.shape_seed + n + 1))
	return outlines
