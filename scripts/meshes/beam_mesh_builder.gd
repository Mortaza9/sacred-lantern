class_name BeamMeshBuilder
extends RefCounted
## The flat wedge of hazy light, shaped like the cone the rules use. In play world pixels,
## tip at the origin, pointing along +x. UV.x runs from tip to end, UV.y from side to side.

const SEGMENTS: int = 24

## Wedges already built, by cone angle and range.
static var _cache: Dictionary = {}


static func fan(angle_deg: float, range_px: float) -> ArrayMesh:
	var key: Vector2 = Vector2(angle_deg, range_px)
	if not _cache.has(key):
		_cache[key] = _build(angle_deg, range_px)
	return _cache[key]


static func _build(angle_deg: float, range_px: float) -> ArrayMesh:
	var points: PackedVector2Array = NightRules.cone_polygon(angle_deg, range_px, SEGMENTS)
	var st: SurfaceTool = MeshKit.surface()
	for i: int in SEGMENTS:
		var across: float = float(i) / SEGMENTS
		var next: float = float(i + 1) / SEGMENTS
		_add(st, points[0], Vector2(0.0, (across + next) * 0.5))
		_add(st, points[i + 1], Vector2(1.0, across))
		_add(st, points[i + 2], Vector2(1.0, next))
	return st.commit()


static func _add(st: SurfaceTool, point: Vector2, uv: Vector2) -> void:
	st.set_uv(uv)
	st.set_normal(Vector3.UP)
	st.add_vertex(Vector3(point.x, 0.0, point.y))
