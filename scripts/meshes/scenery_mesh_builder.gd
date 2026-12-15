class_name SceneryMeshBuilder
extends RefCounted
## Builds the things that stay put, in play world pixels with y up.

const TOWER_SIDES: int = 12
const TOWER_STRIPES: int = 5
## Turns the cottage so a gable shows.
const COTTAGE_YAW: float = 0.55
## The rings of a crag above its waterline: (reach compared with the outline, height compared
## with the crag's, how much that height varies from point to point).
const CRAG_LEVELS: Array[Vector3] = [
	Vector3(0.92, 0.3, 0.35), Vector3(0.72, 0.6, 0.25), Vector3(0.42, 0.8, 0.15)
]
## How much each ring point's reach varies, so no ring is a neat copy of the outline.
const CRAG_JITTER: float = 0.1
## The least a ring point rises above the one below it, compared with the crag's height.
const CRAG_MIN_STEP: float = 0.08
## How flat a face must be (the up part of its normal) to grow grass.
const CRAG_GRASS_SLOPE: float = 0.8


## A craggy rock whose waterline is exactly the outline: the shape the rules use.
static func rock(
	outline: PackedVector2Array, height_px: float, shape_seed: int, look: Visuals
) -> ArrayMesh:
	var st: SurfaceTool = MeshKit.surface()
	_add_crag(st, outline, height_px, shape_seed, look, false)
	return MeshKit.commit([st], [NightMaterials.painted()])


## Uneven rings of stone that narrow as they rise, closed by jagged tops. The bottom ring is
## the outline, just under the water. With grass, the flatter faces up top are green.
static func _add_crag(
	st: SurfaceTool,
	outline: PackedVector2Array,
	height_px: float,
	shape_seed: int,
	look: Visuals,
	grass: bool
) -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = shape_seed
	var rings: Array[PackedVector3Array] = [PackedVector3Array()]
	for point: Vector2 in outline:
		rings[0].append(Vector3(point.x, -4.0, point.y))
	for level: Vector3 in CRAG_LEVELS:
		var ring: PackedVector3Array = PackedVector3Array()
		var below: PackedVector3Array = rings[rings.size() - 1]
		for i: int in outline.size():
			var reach: float = level.x * random.randf_range(1.0 - CRAG_JITTER, 1.0 + CRAG_JITTER)
			var up: float = height_px * level.y * random.randf_range(1.0 - level.z, 1.0 + level.z)
			# Always above the ring below, or a face would fold over and show its back.
			up = maxf(up, below[i].y + height_px * CRAG_MIN_STEP)
			ring.append(Vector3(outline[i].x * reach, up, outline[i].y * reach))
		rings.append(ring)
	# A few points of the top ring pushed up into peaks, before any face is built on them, so
	# the sides and the top meet.
	var last: PackedVector3Array = rings.pop_back()
	for n: int in random.randi_range(1, 3):
		var at: int = random.randi() % last.size()
		last[at].y = maxf(last[at].y, height_px * random.randf_range(0.85, 1.0))
	rings.append(last)
	for r: int in rings.size() - 1:
		for i: int in outline.size():
			var next: int = (i + 1) % outline.size()
			var a: Vector3 = rings[r][i]
			var b: Vector3 = rings[r][next]
			var c: Vector3 = rings[r + 1][next]
			var d: Vector3 = rings[r + 1][i]
			_add_stone(st, [a, b, c], _away(a, b, c), height_px, random, look, grass)
			_add_stone(st, [a, c, d], _away(a, c, d), height_px, random, look, grass)
	# The top: a summit off the middle, rather than one neat cone.
	var summit: Vector3 = last[random.randi() % last.size()] * 0.3
	summit.y = height_px * random.randf_range(0.9, 1.05)
	for i: int in last.size():
		var next: int = (i + 1) % last.size()
		_add_stone(st, [last[i], last[next], summit], Vector3.UP, height_px, random, look, grass)


## Away from the crag's middle at a side face's own centre, and a little up.
static func _away(a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var middle: Vector3 = (a + b + c) / 3.0
	return Vector3(middle.x, 0.0, middle.z).normalized() + Vector3.UP * 0.3


## One face of stone: dark and wet low down, lighter up high, a little different each time.
## Faces that look at the sky catch more light; with grass, the flattest are green.
static func _add_stone(
	st: SurfaceTool,
	corners: Array[Vector3],
	outward: Vector3,
	height_px: float,
	random: RandomNumberGenerator,
	look: Visuals,
	grass: bool
) -> void:
	var a: Vector3 = corners[0]
	var b: Vector3 = corners[1]
	var c: Vector3 = corners[2]
	var middle_y: float = (a.y + b.y + c.y) / 3.0
	var up: float = absf((c - a).cross(b - a).normalized().y)
	var shade: Color = look.rock_wet_color.lerp(
		look.rock_color, smoothstep(0.0, 0.45, middle_y / maxf(height_px, 1.0))
	)
	if grass and up > CRAG_GRASS_SLOPE and middle_y > height_px * 0.4:
		shade = look.island_top_color
	shade = shade.darkened(random.randf_range(0.0, 0.18)).lightened(up * 0.12)
	MeshKit.add_triangle(st, a, b, c, shade, outward)


## A flat band around an outline, for the foam. UV.x is 0 at the outline and 1 outside;
## UV2 is the outline point the vertex grows from, so the surf knows where its shore is.
static func band(outline: PackedVector2Array, width_ratio: float) -> ArrayMesh:
	var st: SurfaceTool = MeshKit.surface()
	for i: int in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var shore: Array[Vector2] = [a, b, b, a, b, a]
		var outer: Array[float] = [0.0, 0.0, 1.0, 0.0, 1.0, 1.0]
		for n: int in shore.size():
			var corner: Vector2 = shore[n] * (1.0 + width_ratio * outer[n])
			st.set_uv(Vector2(outer[n], 0.0))
			st.set_uv2(shore[n])
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(corner.x, 0.0, corner.y))
	return st.commit()


## Many bands in one mesh, each outline moved by its offset.
static func bands(
	outlines: Array[PackedVector2Array], offsets: PackedVector2Array, width_ratio: float
) -> ArrayMesh:
	var st: SurfaceTool = MeshKit.surface()
	for i: int in outlines.size():
		var shift: Transform3D = Transform3D(Basis.IDENTITY, _flat(offsets[i]))
		st.append_from(band(outlines[i], width_ratio), 0, shift)
	return st.commit()


## A small wild island, a craggy hill with grass on its flatter tops, and its rocks around
## it. outline is around the island's centre; each rock outline is around its own centre,
## moved by its offset.
static func wild_island(
	outline: PackedVector2Array,
	rock_outlines: Array[PackedVector2Array],
	rock_offsets: PackedVector2Array,
	shape_seed: int,
	look: Visuals
) -> ArrayMesh:
	var paint: SurfaceTool = MeshKit.surface()
	_add_crag(paint, outline, look.wild_island_height_px, shape_seed, look, true)
	for i: int in rock_outlines.size():
		var radius: float = 0.0
		for point: Vector2 in rock_outlines[i]:
			radius = maxf(radius, point.length())
		var height: float = radius * look.rock_height_ratio
		var stone: ArrayMesh = rock(rock_outlines[i], height, shape_seed + i + 1, look)
		paint.append_from(stone, 0, Transform3D(Basis.IDENTITY, _flat(rock_offsets[i])))
	return MeshKit.commit([paint], [NightMaterials.painted()])


## The average of an outline's points.
static func middle_of(outline: PackedVector2Array) -> Vector2:
	var middle: Vector2 = Vector2.ZERO
	for point: Vector2 in outline:
		middle += point / float(outline.size())
	return middle


## The outline moved so that its middle is at the origin.
static func around_middle(outline: PackedVector2Array) -> PackedVector2Array:
	var middle: Vector2 = middle_of(outline)
	var around: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in outline:
		around.append(point - middle)
	return around


## The island under the lighthouse, with the keeper's cottage. outline is around the lamp.
static func island(outline: PackedVector2Array, look: Visuals) -> ArrayMesh:
	var paint: SurfaceTool = MeshKit.surface()
	var glow: SurfaceTool = MeshKit.surface()
	var middle: Vector2 = middle_of(outline)
	var around: PackedVector2Array = around_middle(outline)
	var top: float = look.island_height_px
	var shift: Transform3D = Transform3D(Basis.IDENTITY, Vector3(middle.x, 0.0, middle.y))
	var land: SurfaceTool = MeshKit.surface()
	_add_land(land, around, look)
	paint.append_from(land.commit(), 0, shift)
	var house: SurfaceTool = MeshKit.surface()
	var windows: SurfaceTool = MeshKit.surface()
	_add_cottage(house, windows)
	var at: Vector3 = Vector3(middle.x - 108.0, top, middle.y + 14.0)
	var place: Transform3D = Transform3D(Basis(Vector3.UP, COTTAGE_YAW), at)
	paint.append_from(house.commit(), 0, place)
	glow.append_from(windows.commit(), 0, place)
	return MeshKit.commit([paint, glow], [NightMaterials.painted(), NightMaterials.glowing()])


## The tower from the water up to the roof, with its lamp room around lamp_height_px. The
## glass is a separate mesh, so it can go dark.
static func tower(look: Visuals, lamp_height_px: float) -> ArrayMesh:
	var st: SurfaceTool = MeshKit.surface()
	var radius: Vector2 = look.tower_radius_px
	var gallery_y: float = lamp_height_px - radius.y
	var step: float = gallery_y / float(TOWER_STRIPES)
	for i: int in TOWER_STRIPES:
		var color: Color = look.tower_stripe_color if i % 2 == 1 else look.tower_color
		var bottom: float = lerpf(radius.x, radius.y, float(i) / TOWER_STRIPES)
		var top: float = lerpf(radius.x, radius.y, float(i + 1) / TOWER_STRIPES)
		MeshKit.add_cylinder(st, Vector3(0, step * i, 0), bottom, top, step, TOWER_SIDES, color)
	var iron: Color = Color(0.16, 0.18, 0.22)
	var deck: Vector3 = Vector3(0.0, gallery_y, 0.0)
	MeshKit.add_cylinder(st, deck, radius.y * 1.45, radius.y * 1.45, 6.0, TOWER_SIDES, iron)
	for i: int in TOWER_SIDES:
		var out: Vector3 = Vector3(cos(TAU * i / TOWER_SIDES), 0.0, sin(TAU * i / TOWER_SIDES))
		var foot: Vector3 = deck + out * radius.y * 1.35
		MeshKit.add_rod(st, foot, foot + Vector3(0.0, 16.0, 0.0), 2.5, iron)
	var roof: Vector3 = Vector3(0.0, lamp_height_px + radius.y * 0.75, 0.0)
	MeshKit.add_cylinder(st, roof, radius.y * 1.1, 0.0, radius.y * 1.1, TOWER_SIDES, iron)
	return MeshKit.commit([st], [NightMaterials.painted()])


static func lamp_glass(look: Visuals, lamp_height_px: float) -> ArrayMesh:
	var st: SurfaceTool = MeshKit.surface()
	var radius: float = look.tower_radius_px.y * 0.82
	var base: Vector3 = Vector3(0.0, lamp_height_px - look.tower_radius_px.y, 0.0)
	var height: float = look.tower_radius_px.y * 1.75
	MeshKit.add_cylinder(st, base, radius, radius, height, TOWER_SIDES, Color.WHITE)
	return st.commit()


## Sloping shore walls and a grassy top over an outline around the origin.
static func _add_land(st: SurfaceTool, outline: PackedVector2Array, look: Visuals) -> void:
	var top: float = look.island_height_px
	MeshKit.add_walls(st, outline, -4.0, 1.0, top, 0.86, look.island_color)
	var lawn: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in outline:
		lawn.append(point * 0.86)
	MeshKit.add_cap(st, lawn, top, look.island_top_color)


static func _flat(point: Vector2) -> Vector3:
	return Vector3(point.x, 0.0, point.y)


## Built around the origin, which is the middle of its floor.
static func _add_cottage(paint: SurfaceTool, glow: SurfaceTool) -> void:
	var at: Vector3 = Vector3.ZERO
	var walls: Color = Color(0.88, 0.82, 0.72)
	var roof: Color = Color(0.55, 0.24, 0.2)
	_add_block(paint, at + Vector3(0, 17, 0), Vector3(62, 34, 44), walls)
	var ridge_a: Vector3 = at + Vector3(-34, 56, 0)
	var ridge_b: Vector3 = at + Vector3(34, 56, 0)
	for side: float in [-1.0, 1.0]:
		var eave_a: Vector3 = at + Vector3(-34, 32, side * 27)
		var eave_b: Vector3 = at + Vector3(34, 32, side * 27)
		MeshKit.add_quad(paint, eave_a, eave_b, ridge_b, ridge_a, roof, Vector3(0, 1, side))
	for end: float in [-31.0, 31.0]:
		MeshKit.add_triangle(
			paint,
			at + Vector3(end, 34, -22),
			at + Vector3(end, 34, 22),
			at + Vector3(end, 54, 0),
			walls,
			Vector3(end, 0, 0)
		)
	_add_block(paint, at + Vector3(20, 50, -10), Vector3(9, 26, 9), Color(0.35, 0.3, 0.3))
	for x: float in [-18.0, 14.0]:
		_add_block(glow, at + Vector3(x, 18, 22.4), Vector3(11, 12, 1), Color(1.0, 0.78, 0.4))


static func _add_block(st: SurfaceTool, centre: Vector3, size: Vector3, color: Color) -> void:
	MeshKit.add_box(st, Transform3D(Basis.IDENTITY, centre), size, color)
