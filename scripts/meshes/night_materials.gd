class_name NightMaterials
extends RefCounted
## The materials of the night, built once and shared.

const GLOW_SHADER: Shader = preload("res://art/shaders/glow.gdshader")
const FOAM_SHADER: Shader = preload("res://art/shaders/foam.gdshader")
const GHOST_SHADER: Shader = preload("res://art/shaders/ghost.gdshader")
const FOG_ISLAND_SHADER: Shader = preload("res://art/shaders/fog_island.gdshader")
## Ghosts draw after the beam haze, so the haze does not wash them out, and before the rain.
const GHOST_DRAW_ORDER: int = 1

static var _painted: StandardMaterial3D
static var _glowing: StandardMaterial3D
static var _foam: ShaderMaterial
static var _ghost: ShaderMaterial
static var _fog_island: ShaderMaterial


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


## The one see-through material of every ghostly model, both its surfaces. Each model fades
## itself through the instance uniform "reveal".
static func ghost() -> ShaderMaterial:
	if _ghost == null:
		_ghost = ShaderMaterial.new()
		_ghost.shader = GHOST_SHADER
		_ghost.render_priority = GHOST_DRAW_ORDER
	return _ghost


## Gives the ghost material the night's pale colour.
static func tint_ghost(look: Visuals) -> void:
	ghost().set_shader_parameter("color", look.ghost_color)


## The land of every island on a foggy night, in place of painted(). Each island sinks into
## the sea's colour through the instance uniform "reveal". Its settings are read once.
static func fog_island(projection: SeaProjection) -> ShaderMaterial:
	if _fog_island == null:
		_fog_island = ShaderMaterial.new()
		_fog_island.shader = FOG_ISLAND_SHADER
		_fog_island.set_shader_parameter("hidden_color", projection.visuals.sea_color)
	return _fog_island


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


## The surf around islands and rocks, shared by all of them. Its settings are read once.
static func foam(projection: SeaProjection) -> ShaderMaterial:
	if _foam == null:
		var look: Visuals = projection.visuals
		_foam = ShaderMaterial.new()
		_foam.shader = FOAM_SHADER
		_foam.set_shader_parameter("color", look.foam_color)
		_foam.set_shader_parameter("width_ratio", look.foam_width_ratio)
		set_swell(_foam, projection)
	return _foam


## Gives a sea or surf material the shared swell, so the surf breaks as the crests arrive.
static func set_swell(material: ShaderMaterial, projection: SeaProjection) -> void:
	var look: Visuals = projection.visuals
	material.set_shader_parameter("px_per_unit", projection.px_per_unit())
	material.set_shader_parameter("wave_direction", look.wave_direction.normalized())
	material.set_shader_parameter("wave_length", look.wave_length_px)
	material.set_shader_parameter("wave_speed", look.wave_speed)
