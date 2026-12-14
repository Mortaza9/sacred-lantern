class_name NightMaterials
extends RefCounted
## The materials of the night, built once and shared.

const GLOW_SHADER: Shader = preload("res://art/shaders/glow.gdshader")

static var _painted: StandardMaterial3D
static var _glowing: StandardMaterial3D


## Lit surface coloured by its vertices.
static func painted() -> StandardMaterial3D:
	if _painted == null:
		_painted = StandardMaterial3D.new()
		_painted.vertex_color_use_as_albedo = true
		_painted.vertex_color_is_srgb = true
		_painted.roughness = 0.82
	return _painted


## Windows and lanterns: their vertex colour, whatever the light.
static func glowing() -> StandardMaterial3D:
	if _glowing == null:
		_glowing = StandardMaterial3D.new()
		_glowing.vertex_color_use_as_albedo = true
		_glowing.vertex_color_is_srgb = true
		_glowing.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _glowing


## A soft additive halo that faces the camera. Each caller owns its copy, to fade it.
static func glow(color: Color) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = GLOW_SHADER
	material.set_shader_parameter("color", color)
	return material


## A halo quad of the given size in 3D units.
static func glow_quad(color: Color, size: float) -> MeshInstance3D:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = glow(color)
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = quad
	return instance
