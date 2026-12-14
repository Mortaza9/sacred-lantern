class_name NightWorld
extends Node3D
## The 3D stage of the night: camera, sky light and sea.

const SEA_SHADER: Shader = preload("res://art/shaders/sea.gdshader")

var _projection: SeaProjection
var _camera: Camera3D
var _sea: MeshInstance3D


func setup(projection: SeaProjection) -> void:
	_projection = projection
	var look: Visuals = projection.visuals
	_add_camera(look)
	_add_sky_light(look)
	_add_sea(look)


## Frames the view like the 2D camera does, for a viewport of this size in world pixels.
func fit_view(view_size_px: Vector2) -> void:
	_camera.size = _projection.camera_size(view_size_px)


func _add_camera(look: Visuals) -> void:
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.far = _projection.units(look.camera_distance_px) * 3.0
	_camera.transform = _projection.camera_transform()
	add_child(_camera)
	_camera.make_current()


func _add_sky_light(look: Visuals) -> void:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = look.background_color
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = look.ambient_color
	environment.ambient_light_energy = look.ambient_energy
	var holder: WorldEnvironment = WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.light_color = look.moon_color
	moon.light_energy = look.moon_energy
	moon.rotation_degrees = look.moon_rotation_deg
	add_child(moon)


func _add_sea(look: Visuals) -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = look.sea_size_px
	plane.subdivide_width = look.sea_subdivisions.x
	plane.subdivide_depth = look.sea_subdivisions.y
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SEA_SHADER
	material.set_shader_parameter("deep_color", look.sea_color)
	material.set_shader_parameter("crest_color", look.sea_crest_color)
	material.set_shader_parameter("wave_height", look.wave_height_px)
	material.set_shader_parameter("wave_length", look.wave_length_px)
	material.set_shader_parameter("wave_speed", look.wave_speed)
	plane.material = material
	_sea = MeshInstance3D.new()
	_sea.mesh = plane
	var centre: Vector2 = NightRules.base_size() * 0.5
	_sea.transform = Transform3D(_projection.footprint_basis(), _projection.to_world(centre))
	add_child(_sea)
