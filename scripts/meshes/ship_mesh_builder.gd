class_name ShipMeshBuilder
extends RefCounted
## Builds a ship from its ShipLook, in play world pixels: +x is the bow, +y up, the water at
## y 0. Surface 0 is painted and surface 1 glows; a ghostly look draws both see-through.

## How far the hull goes under the water, compared with the deck height, and how much
## narrower its keel is than its deck.
const DRAUGHT_RATIO: float = 0.6
const KEEL_SCALE: float = 0.82
## Height of the light stripe under the gunwale, compared with the deck height.
const TRIM_RATIO: float = 0.28
const ROD_PX: float = 3.0
const CONTAINER_GAP_PX: float = 1.5
## Container height compared with the hull width.
const CONTAINER_HEIGHT_RATIO: float = 0.2
## A passenger deck compared with the cabin under it.
const UPPER_DECK_SCALE: Vector3 = Vector3(0.8, 0.82, 0.88)
## Space between windows in a long row, compared with the hull width.
const WINDOW_PITCH_RATIO: float = 0.2
const LANTERN_COLOR: Color = Color(1.0, 0.86, 0.55)

static var _cache: Dictionary = {}


## The same mesh for every ship of one look and size.
static func cached(look: ShipLook, length_px: float, width_px: float) -> ArrayMesh:
	var key: Array = [look, length_px, width_px]
	if not _cache.has(key):
		_cache[key] = build(look, length_px, width_px)
	return _cache[key]


static func build(look: ShipLook, length_px: float, width_px: float) -> ArrayMesh:
	var half: Vector2 = Vector2(length_px, width_px) * 0.5
	var deck: float = width_px * look.freeboard_ratio
	var paint: SurfaceTool = MeshKit.surface()
	var glow: SurfaceTool = MeshKit.surface()
	_add_hull(paint, look, half, deck)
	_add_cabin(paint, glow, look, half, deck)
	_add_containers(paint, look, half, deck)
	_add_rigging(paint, look, half, deck)
	_add_clutter(paint, look, half, deck)
	_add_lights(paint, glow, look, half, deck)
	var materials: Array[Material] = [NightMaterials.painted(), NightMaterials.glowing()]
	if look.ghostly:
		materials = [NightMaterials.ghost(), NightMaterials.ghost()]
	return MeshKit.commit([paint, glow], materials)


static func lantern_points(look: ShipLook, length_px: float, width_px: float) -> PackedVector3Array:
	var deck: float = width_px * look.freeboard_ratio
	var points: PackedVector3Array = PackedVector3Array()
	for at: Vector3 in look.lanterns:
		points.append(
			Vector3(at.x * length_px * 0.5, deck + at.y * width_px, at.z * width_px * 0.5)
		)
	return points


static func _add_hull(st: SurfaceTool, look: ShipLook, half: Vector2, deck: float) -> void:
	var outline: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in look.hull_outline:
		outline.append(point * half)
	var keel: float = -deck * DRAUGHT_RATIO
	var stripe: float = deck * (1.0 - TRIM_RATIO)
	MeshKit.add_walls(st, outline, keel, KEEL_SCALE, stripe, 0.98, look.hull_color)
	MeshKit.add_walls(st, outline, stripe, 0.98, deck, 1.0, look.trim_color)
	MeshKit.add_cap(st, outline, deck, look.deck_color)


static func _add_cabin(
	paint: SurfaceTool, glow: SurfaceTool, look: ShipLook, half: Vector2, deck: float
) -> void:
	if look.cabin == ShipLook.Cabin.NONE:
		return
	var width: float = half.y * 2.0
	var size: Vector3 = Vector3(
		look.cabin_size_ratio.x * half.x * 2.0,
		look.cabin_size_ratio.y * width,
		look.cabin_size_ratio.z * width
	)
	var x: float = look.cabin_along * half.x
	var top: float = deck + size.y
	_add_block(paint, Vector3(x, deck + size.y * 0.5, 0.0), size, look.cabin_color)
	if look.cabin == ShipLook.Cabin.BRIDGE:
		# A wider wheelhouse over two decks of cabins.
		var upper: Vector3 = Vector3(size.x * 0.7, size.y * 0.45, size.z * 1.25)
		_add_block(paint, Vector3(x, top + upper.y * 0.5, 0.0), upper, look.cabin_color)
		_add_windows(glow, Vector3(x, deck + size.y * 0.3, 0.0), size, 3, look.window_color)
		_add_windows(glow, Vector3(x, deck + size.y * 0.7, 0.0), size, 3, look.window_color)
		_add_windows(glow, Vector3(x, top + upper.y * 0.55, 0.0), upper, 2, look.window_color)
		top += upper.y
		size = upper
	elif look.upper_deck:
		var upper: Vector3 = size * UPPER_DECK_SCALE
		_add_block(paint, Vector3(x, top + upper.y * 0.5, 0.0), upper, look.cabin_color)
		_add_window_row(glow, Vector3(x, deck + size.y * 0.55, 0.0), size, width, look)
		_add_window_row(glow, Vector3(x, top + upper.y * 0.55, 0.0), upper, width, look)
		top += upper.y
		size = upper
	else:
		_add_windows(glow, Vector3(x, deck + size.y * 0.62, 0.0), size, 2, look.window_color)
	var roof: Vector3 = Vector3(size.x * 1.14, ROD_PX, size.z * 1.14)
	_add_block(paint, Vector3(x, top + roof.y * 0.5, 0.0), roof, look.roof_color)
	if look.has_funnel:
		var base: Vector3 = Vector3(x - size.x * 0.32, top, 0.0)
		var radius: float = width * 0.11
		MeshKit.add_cylinder(paint, base, radius, radius, width * 0.34, 8, look.funnel_color)
		var cap_base: Vector3 = base + Vector3(0.0, width * 0.34, 0.0)
		MeshKit.add_cylinder(
			paint, cap_base, radius * 1.05, radius * 1.05, width * 0.08, 8, Color(0.1, 0.1, 0.12)
		)


## A row of lit panes on each side and on the front of a block centred at centre.
static func _add_windows(
	st: SurfaceTool, centre: Vector3, size: Vector3, count: int, color: Color
) -> void:
	var pane: float = size.x / float(count) * 0.55
	var height: float = maxf(size.y * 0.2, 2.5)
	for i: int in count:
		var x: float = centre.x + size.x * ((i + 0.5) / float(count) - 0.5)
		for side: float in [-1.0, 1.0]:
			var at: Vector3 = Vector3(x, centre.y, side * (size.z * 0.5 + 0.3))
			_add_block(st, at, Vector3(pane, height, 0.8), color)
	var front: Vector3 = Vector3(centre.x + size.x * 0.5 + 0.3, centre.y, 0.0)
	_add_block(st, front, Vector3(0.8, height, size.z * 0.7), color)


## A long row of windows, one every WINDOW_PITCH_RATIO of the hull width.
static func _add_window_row(
	st: SurfaceTool, centre: Vector3, size: Vector3, width: float, look: ShipLook
) -> void:
	var count: int = maxi(2, roundi(size.x / (width * WINDOW_PITCH_RATIO)))
	_add_windows(st, centre, size, count, look.window_color)


static func _add_containers(st: SurfaceTool, look: ShipLook, half: Vector2, deck: float) -> void:
	var stack: Vector3i = look.container_stack
	if stack.x <= 0 or stack.y <= 0 or stack.z <= 0 or look.container_colors.is_empty():
		return
	var from: float = look.container_span.x * half.x
	var long: float = (look.container_span.y * half.x - from) / float(stack.x)
	var across: float = half.y * 1.6 / float(stack.y)
	var high: float = half.y * 2.0 * CONTAINER_HEIGHT_RATIO
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash(look.container_colors)
	for bay: int in stack.x:
		for row: int in stack.y:
			# Uneven stacks, never empty, the same every night.
			var levels: int = random.randi_range(maxi(stack.z - 1, 1), stack.z)
			for level: int in levels:
				var centre: Vector3 = Vector3(
					from + long * (bay + 0.5),
					deck + high * (level + 0.5),
					across * (row - (stack.y - 1) * 0.5)
				)
				var size: Vector3 = Vector3(long, high, across) - Vector3.ONE * CONTAINER_GAP_PX
				var pick: int = random.randi_range(0, look.container_colors.size() - 1)
				_add_block(st, centre, size, look.container_colors[pick])


static func _add_rigging(st: SurfaceTool, look: ShipLook, half: Vector2, deck: float) -> void:
	var height: float = half.y * 2.0 * look.mast_height_ratio
	var color: Color = SailMeshBuilder.SPAR_COLOR
	for along: float in look.mast_along:
		var foot: Vector3 = Vector3(along * half.x, deck, 0.0)
		var head: Vector3 = foot + Vector3(0.0, height, 0.0)
		MeshKit.add_rod(st, foot, head, ROD_PX, color)
		if look.sail_count > 0 and look.has_boom:
			SailMeshBuilder.add_fore_and_aft_sails(st, look, half, foot, height)
			continue
		if look.sail_count > 0:
			SailMeshBuilder.add_square_sails(st, look, half, foot, height)
			continue
		var yard: Vector3 = Vector3(0.0, 0.0, half.y * 0.55)
		var cross: Vector3 = foot + Vector3(0.0, height * 0.8, 0.0)
		MeshKit.add_rod(st, cross - yard, cross + yard, ROD_PX * 0.8, color)
		if look.has_boom:
			var low: Vector3 = foot + Vector3(0.0, height * 0.28, 0.0)
			var tip: Vector3 = Vector3(foot.x - half.x * 0.6, deck + height * 0.55, 0.0)
			MeshKit.add_rod(st, low, tip, ROD_PX * 0.8, color)


static func _add_clutter(st: SurfaceTool, look: ShipLook, half: Vector2, deck: float) -> void:
	var box: float = half.y * 0.38
	for i: int in look.crate_count:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var at: Vector3 = Vector3(half.x * 0.34 + box * (i / 2), deck + box * 0.4, side * box)
		var turn: Basis = Basis(Vector3.UP, 0.35 * side)
		var size: Vector3 = Vector3(box, box * 0.8, box)
		MeshKit.add_box(st, Transform3D(turn, at), size, Color(0.62, 0.44, 0.24))
	if look.has_net:
		var at: Vector3 = Vector3(-half.x * 0.78, deck, 0.0)
		var radius: float = half.y * 0.55
		MeshKit.add_cylinder(st, at, radius, radius * 0.35, half.y * 0.3, 7, Color(0.28, 0.45, 0.4))


static func _add_lights(
	paint: SurfaceTool, glow: SurfaceTool, look: ShipLook, half: Vector2, deck: float
) -> void:
	var lantern: Color = LANTERN_COLOR * look.lantern_color
	for at: Vector3 in lantern_points(look, half.x * 2.0, half.y * 2.0):
		MeshKit.add_rod(paint, Vector3(at.x, deck, at.z), at, ROD_PX * 0.7, Color(0.2, 0.18, 0.16))
		_add_block(glow, at, Vector3.ONE * 5.0, lantern)
	if look.has_nav_lights:
		# Red to port, green to starboard.
		var y: float = deck + 4.0
		_add_block(
			glow, Vector3(half.x * 0.3, y, -half.y * 0.9), Vector3.ONE * 4.0, Color(1, 0.2, 0.15)
		)
		_add_block(
			glow, Vector3(half.x * 0.3, y, half.y * 0.9), Vector3.ONE * 4.0, Color(0.2, 1, 0.45)
		)


static func _add_block(st: SurfaceTool, centre: Vector3, size: Vector3, color: Color) -> void:
	MeshKit.add_box(st, Transform3D(Basis.IDENTITY, centre), size, color)
