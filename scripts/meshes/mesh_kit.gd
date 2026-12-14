class_name MeshKit
extends RefCounted
## Faceted building blocks for meshes made in code. Parts are added to a SurfaceTool
## with their colour in the vertices. Faces are turned outwards automatically.


static func surface() -> SurfaceTool:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## A flat triangle facing towards outward.
static func add_triangle(
	st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, outward: Vector3
) -> void:
	# Godot's front faces wind clockwise.
	var normal: Vector3 = (c - a).cross(b - a)
	var corners: Array[Vector3] = [a, b, c]
	if normal.dot(outward) < 0.0:
		corners = [a, c, b]
		normal = -normal
	normal = normal.normalized()
	for corner: Vector3 in corners:
		st.set_color(color)
		st.set_normal(normal)
		st.add_vertex(corner)


static func add_quad(
	st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, outward: Vector3
) -> void:
	add_triangle(st, a, b, c, color, outward)
	add_triangle(st, a, c, d, color, outward)


## A box of the given size, centred on and turned by at.
static func add_box(st: SurfaceTool, at: Transform3D, size: Vector3, color: Color) -> void:
	var half: Vector3 = size * 0.5
	for axis: int in 3:
		for side: float in [-1.0, 1.0]:
			var normal: Vector3 = Vector3.ZERO
			normal[axis] = side
			var u: Vector3 = Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v: Vector3 = Vector3.ZERO
			v[(axis + 2) % 3] = 1.0
			var centre: Vector3 = normal * half
			var du: Vector3 = u * half
			var dv: Vector3 = v * half
			add_quad(
				st,
				at * (centre - du - dv),
				at * (centre + du - dv),
				at * (centre + du + dv),
				at * (centre - du + dv),
				color,
				at.basis * normal
			)


## A box as thick as given running from one point to another, for masts and booms.
static func add_rod(
	st: SurfaceTool, from: Vector3, to: Vector3, thickness: float, color: Color
) -> void:
	var direction: Vector3 = to - from
	var side: Vector3 = Vector3.FORWARD if absf(direction.normalized().y) > 0.99 else Vector3.UP
	var x: Vector3 = direction.normalized()
	var z: Vector3 = x.cross(side).normalized()
	var at: Transform3D = Transform3D(Basis(x, z.cross(x), z), (from + to) * 0.5)
	add_box(st, at, Vector3(direction.length(), thickness, thickness), color)


## An upright cylinder or cone with a closed top.
static func add_cylinder(
	st: SurfaceTool,
	base: Vector3,
	radius_bottom: float,
	radius_top: float,
	height: float,
	sides: int,
	color: Color
) -> void:
	var top: Vector3 = base + Vector3(0.0, height, 0.0)
	for i: int in sides:
		var from: Vector3 = Vector3(cos(TAU * i / sides), 0.0, sin(TAU * i / sides))
		var to: Vector3 = Vector3(cos(TAU * (i + 1) / sides), 0.0, sin(TAU * (i + 1) / sides))
		add_quad(
			st,
			base + from * radius_bottom,
			base + to * radius_bottom,
			top + to * radius_top,
			top + from * radius_top,
			color,
			from + to
		)
		if radius_top > 0.0:
			add_triangle(st, top, top + from * radius_top, top + to * radius_top, color, Vector3.UP)


## Walls between two copies of an outline of (x, z) points, one scaled about the origin.
static func add_walls(
	st: SurfaceTool,
	outline: PackedVector2Array,
	bottom_y: float,
	bottom_scale: float,
	top_y: float,
	top_scale: float,
	color: Color
) -> void:
	for i: int in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var middle: Vector2 = (a + b) * 0.5
		add_quad(
			st,
			_lift(a * bottom_scale, bottom_y),
			_lift(b * bottom_scale, bottom_y),
			_lift(b * top_scale, top_y),
			_lift(a * top_scale, top_y),
			color,
			Vector3(middle.x, 0.0, middle.y)
		)


## A flat lid over an outline that the origin can see all of.
static func add_cap(st: SurfaceTool, outline: PackedVector2Array, y: float, color: Color) -> void:
	for i: int in outline.size():
		var next: Vector2 = outline[(i + 1) % outline.size()]
		add_triangle(
			st, Vector3(0.0, y, 0.0), _lift(outline[i], y), _lift(next, y), color, Vector3.UP
		)


## One mesh with a surface per tool, each with its own material.
static func commit(tools: Array[SurfaceTool], materials: Array[Material]) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	for i: int in tools.size():
		tools[i].commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, materials[i])
	return mesh


static func _lift(point: Vector2, y: float) -> Vector3:
	return Vector3(point.x, y, point.y)
