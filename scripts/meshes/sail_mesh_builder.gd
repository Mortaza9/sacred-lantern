class_name SailMeshBuilder
extends RefCounted
## Sails and their spars for ShipMeshBuilder, in the same space: +x is the bow, +y up.
## Sails are faceted cloth seen from both sides, puffed out by the wind.

const SPAR_COLOR: Color = Color(0.32, 0.22, 0.16)
const SPAR_PX: float = 2.4
## Square sails fill the mast from this share of its height to that one.
const SQUARE_SPAN: Vector2 = Vector2(0.3, 0.94)
## Half width of a square sail at its yard and at its foot, as shares of half the hull width.
const SQUARE_HALF_WIDTH: Vector2 = Vector2(0.78, 0.92)
## Square yards are turned this far off square, so their sails show from every side.
const BRACE_DEG: float = 32.0
## How far the cloth puffs out, compared with the sail's height.
const BILLOW_RATIO: float = 0.16
## A tattered sail loses up to this share of its height along its foot.
const TATTER_RATIO: float = 0.4
## Height of a fore-and-aft boom up the mast, and how far aft it reaches (shares of half the
## hull length).
const BOOM_HEIGHT_RATIO: float = 0.16
const BOOM_REACH: float = 0.62
## Where a headsail meets the deck, along the hull.
const JIB_TACK_ALONG: float = 0.92
const COLUMNS: int = 3
const ROWS: int = 2


## sail_count square sails stacked on the mast at foot, each under its own yard.
static func add_square_sails(
	st: SurfaceTool, look: ShipLook, half: Vector2, foot: Vector3, height: float
) -> void:
	var count: int = look.sail_count
	var step: float = (SQUARE_SPAN.y - SQUARE_SPAN.x) * height / float(count)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash(foot)
	var brace: Transform3D = Transform3D(
		Basis(Vector3.UP, deg_to_rad(BRACE_DEG)), Vector3(foot.x, 0.0, 0.0)
	)
	for i: int in count:
		var bottom: float = foot.y + SQUARE_SPAN.x * height + step * i
		var top: float = bottom + step * 0.92
		var yard: Vector3 = Vector3(0.0, top, half.y * SQUARE_HALF_WIDTH.x * 1.08)
		var yard_end: Vector3 = Vector3(yard.x, yard.y, -yard.z)
		MeshKit.add_rod(st, brace * yard_end, brace * yard, SPAR_PX, SPAR_COLOR)
		var widths: Vector2 = SQUARE_HALF_WIDTH * half.y
		var drops: PackedFloat32Array = _tatters(random, look.ghostly, top - bottom)
		_add_square(st, brace, Vector2(bottom, top), widths, drops, look.sail_color)


## A boom low on the mast with a mainsail above it, and with two sails a headsail to the bow.
static func add_fore_and_aft_sails(
	st: SurfaceTool, look: ShipLook, half: Vector2, foot: Vector3, height: float
) -> void:
	var tack: Vector3 = foot + Vector3(0.0, height * BOOM_HEIGHT_RATIO, 0.0)
	var clew: Vector3 = Vector3(foot.x - half.x * BOOM_REACH, tack.y, 0.0)
	MeshKit.add_rod(st, tack, clew, SPAR_PX, SPAR_COLOR)
	var head: Vector3 = foot + Vector3(0.0, height * 0.96, 0.0)
	var billow: float = height * BILLOW_RATIO * 0.5
	_add_triangle_sail(st, head, tack, clew, billow, look.sail_color)
	if look.sail_count > 1:
		var bow: Vector3 = Vector3(half.x * JIB_TACK_ALONG, foot.y + SPAR_PX, 0.0)
		var low: Vector3 = foot + Vector3(0.0, height * 0.22, 0.0)
		_add_triangle_sail(
			st, head + Vector3(0.0, -height * 0.08, 0.0), bow, low, billow, look.sail_color
		)


## How far each corner of the sail's foot is torn up, from 0 (whole) to TATTER_RATIO.
static func _tatters(
	random: RandomNumberGenerator, tattered: bool, sail_height: float
) -> PackedFloat32Array:
	var drops: PackedFloat32Array = PackedFloat32Array()
	for column: int in COLUMNS + 1:
		var torn: float = random.randf_range(0.1, 1.0) if tattered else 0.0
		drops.append(torn * TATTER_RATIO * sail_height)
	return drops


## A square sail hung across the ship just ahead of the mast at brace, from bottom to top,
## as a grid of cells puffed forward. drops lifts the corners of its foot, for a torn sail.
static func _add_square(
	st: SurfaceTool,
	brace: Transform3D,
	span: Vector2,
	half_widths: Vector2,
	drops: PackedFloat32Array,
	color: Color
) -> void:
	var billow: float = (span.y - span.x) * BILLOW_RATIO
	var grid: Array[PackedVector3Array] = []
	for row: int in ROWS + 1:
		var v: float = float(row) / float(ROWS)
		var points: PackedVector3Array = PackedVector3Array()
		for column: int in COLUMNS + 1:
			var u: float = float(column) / float(COLUMNS)
			var y: float = lerpf(span.x + drops[column], span.y, v)
			var z: float = lerpf(-1.0, 1.0, u) * lerpf(half_widths.y, half_widths.x, v)
			# Fixed to the yard at the top, fullest in the middle of the foot.
			var puff: float = billow * sin(PI * u) * (1.0 - v * 0.8)
			points.append(brace * Vector3(SPAR_PX + puff, y, z))
		grid.append(points)
	for row: int in ROWS:
		for column: int in COLUMNS:
			var a: Vector3 = grid[row][column]
			var b: Vector3 = grid[row][column + 1]
			var c: Vector3 = grid[row + 1][column + 1]
			var d: Vector3 = grid[row + 1][column]
			_add_cloth(st, [a, b, c, d], color, brace.basis * Vector3.RIGHT)


## A three-cornered sail along the ship, split in four facets with its middle puffed to
## starboard.
static func _add_triangle_sail(
	st: SurfaceTool, head: Vector3, tack: Vector3, clew: Vector3, billow: float, color: Color
) -> void:
	var puff: Vector3 = Vector3(0.0, 0.0, billow)
	var luff: Vector3 = (head + tack) * 0.5
	var foot: Vector3 = (tack + clew) * 0.5 + puff
	var leech: Vector3 = (head + clew) * 0.5 + puff * 0.6
	_add_cloth(st, [head, luff, leech], color, Vector3.BACK)
	_add_cloth(st, [luff, tack, foot], color, Vector3.BACK)
	_add_cloth(st, [luff, foot, leech], color, Vector3.BACK)
	_add_cloth(st, [leech, foot, clew], color, Vector3.BACK)


## A flat piece of cloth (a triangle or a quad), drawn on both sides. facing is roughly the
## way one side looks.
static func _add_cloth(st: SurfaceTool, corners: Array, color: Color, facing: Vector3) -> void:
	for side: Vector3 in [facing, -facing]:
		MeshKit.add_triangle(st, corners[0], corners[1], corners[2], color, side)
		if corners.size() == 4:
			MeshKit.add_triangle(st, corners[0], corners[2], corners[3], color, side)
