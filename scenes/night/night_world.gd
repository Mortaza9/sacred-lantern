class_name NightWorld
extends Node3D
## The 3D stage of the night: camera, sky light, sea and the sky above the horizon, and the
## weather's rain and lightning.

## A lightning flash has started (stormy nights only).
signal lightning_flashed

const SEA_SHADER: Shader = preload("res://art/shaders/sea.gdshader")
const SKY_SHADER: Shader = preload("res://art/shaders/sky.gdshader")

var _projection: SeaProjection
var _camera: Camera3D
var _sea: MeshInstance3D
var _sky: MeshInstance3D
var _sky_mesh: QuadMesh
var _sky_material: ShaderMaterial
var _horizon_px: float = 0.0
## Tonight's weather look. Null is the plain night of visuals.tres.
var _weather: WeatherLook
## Only on rainy nights.
var _rain: RainView
## Only on foggy nights: the fog is fitted to each screen.
var _fog_environment: Environment
var _moon: DirectionalLight3D
## Only on stormy nights.
var _lightning: LightningView


## horizon_px is the play world y where the sea ends and the sky stands. weather changes the
## sky and light of the plain night, and brings rain; null keeps the plain night.
func setup(projection: SeaProjection, horizon_px: float, weather: WeatherLook = null) -> void:
	_projection = projection
	_horizon_px = horizon_px
	_weather = weather
	var look: Visuals = projection.visuals
	_add_camera()
	_add_sky_light(look)
	_add_sea(look)
	_add_sky(look)
	if weather != null and weather.rain_amount > 0.0:
		_rain = RainView.new()
		_rain.setup(weather)
		_camera.add_child(_rain)
	if weather != null and weather.lightning_energy > 0.0:
		_lightning = LightningView.new()
		_lightning.setup(_moon, _sky_material, weather)
		_lightning.flashed.connect(lightning_flashed.emit)
		add_child(_lightning)


## The rain in front of the camera, or null on a dry night.
func get_rain() -> RainView:
	return _rain


## The lightning, or null on a night without it.
func get_lightning() -> LightningView:
	return _lightning


## Puts the 3D camera where camera says, and makes the sky tall enough for this screen.
func fit_view(camera: NightCamera) -> void:
	_camera.fov = camera.fov_deg()
	_camera.transform = _projection.camera_transform(camera)
	var reach: float = _projection.units(camera.eye_ground_px.y * camera.depth_stretch)
	_camera.near = _projection.units(camera.eye_height_px * 0.25)
	_camera.far = reach * 4.0
	_fit_sky(camera.sky_height_px() + _projection.visuals.sky_margin_px)
	if _fog_environment != null:
		_fit_fog(camera)
	if _rain != null:
		var size: Vector2 = get_viewport().get_visible_rect().size
		_rain.fit(_camera.fov, size.x / maxf(size.y, 1.0), _camera.near)


func _add_camera() -> void:
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(_camera)
	_camera.make_current()


func _add_sky_light(look: Visuals) -> void:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = look.background_color
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = look.ambient_color
	environment.ambient_light_energy = (
		look.ambient_energy * (_weather.ambient_energy_scale if _weather != null else 1.0)
	)
	if _weather != null and _weather.fog_density > 0.0:
		_add_fog(environment, _weather)
	var holder: WorldEnvironment = WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)
	_moon = DirectionalLight3D.new()
	_moon.light_color = look.moon_color
	_moon.light_energy = (
		look.moon_energy * (_weather.moon_energy_scale if _weather != null else 1.0)
	)
	_moon.rotation_degrees = look.moon_rotation_deg
	add_child(_moon)


## Depth fog, from none at the bottom of the screen to its full amount at the horizon: cheap
## on the Mobile renderer, with no screen-wide quad. The sky, the halos, the beam and the
## danger rings ignore it (fog_disabled), so lanterns shine through and the sky fades into it
## by its own haze. fit_view sets where it starts and ends for each screen.
func _add_fog(environment: Environment, weather: WeatherLook) -> void:
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = weather.fog_color
	environment.fog_light_energy = weather.fog_light_energy
	environment.fog_density = weather.fog_density
	environment.fog_depth_curve = weather.fog_curve
	environment.fog_sun_scatter = 0.0
	environment.fog_aerial_perspective = 0.0
	environment.fog_sky_affect = 1.0
	_fog_environment = environment


func _fit_fog(camera: NightCamera) -> void:
	var view: PackedVector2Array = camera.view_polygon()
	var bottom: Vector2 = (view[2] + view[3]) * 0.5
	var horizon: Vector2 = Vector2(NightRules.base_size().x * 0.5, _horizon_px)
	var eye: Vector3 = _camera.transform.origin
	_fog_environment.fog_depth_begin = eye.distance_to(_projection.to_world(bottom))
	_fog_environment.fog_depth_end = eye.distance_to(_projection.to_world(horizon))


func _add_sea(look: Visuals) -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = look.sea_size_px
	plane.subdivide_width = look.sea_subdivisions.x
	plane.subdivide_depth = look.sea_subdivisions.y
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SEA_SHADER
	material.set_shader_parameter("deep_color", look.sea_color)
	material.set_shader_parameter("crest_color", look.sea_crest_color)
	var swell: float = _weather.swell_scale if _weather != null else 1.0
	material.set_shader_parameter("wave_height", look.wave_height_px * swell)
	NightMaterials.set_swell(material, _projection)
	plane.material = material
	_sea = MeshInstance3D.new()
	_sea.mesh = plane
	# The sea starts at the horizon: the sky hides anything past it.
	var centre: Vector2 = Vector2(
		NightRules.base_size().x * 0.5, _horizon_px + look.sea_size_px.y * 0.5
	)
	_sea.transform = Transform3D(_projection.footprint_basis(), _projection.to_world(centre))
	add_child(_sea)


## A wall standing on the horizon, painted with the sky. Unshaded, so the beam never lights it.
## Its height is set for each screen by fit_view.
func _add_sky(look: Visuals) -> void:
	_sky_mesh = QuadMesh.new()
	_sky_material = ShaderMaterial.new()
	_sky_material.shader = SKY_SHADER
	_sky_material.set_shader_parameter("top_color", look.sky_top_color)
	_sky_material.set_shader_parameter("horizon_color", look.sky_horizon_color)
	var clouds: Color = _weather.cloud_color if _weather != null else look.cloud_color
	_sky_material.set_shader_parameter("cloud_color", clouds)
	_sky_material.set_shader_parameter("moon_color", look.sky_moon_color)
	_sky_material.set_shader_parameter("moon_at", look.sky_moon_at)
	_sky_material.set_shader_parameter("moon_radius_px", look.sky_moon_radius_px)
	_sky_material.set_shader_parameter("crescent_offset", look.sky_crescent_offset)
	_sky_material.set_shader_parameter("cloud_speed", look.cloud_speed)
	var cover: float = _weather.cloud_cover if _weather != null else look.cloud_cover
	_sky_material.set_shader_parameter("cloud_cover", cover)
	_sky_material.set_shader_parameter(
		"star_amount", look.star_amount * (_weather.star_scale if _weather != null else 1.0)
	)
	_sky_material.set_shader_parameter(
		"moon_alpha", _weather.moon_alpha if _weather != null else 1.0
	)
	var foggy: bool = _weather != null and _weather.fog_density > 0.0
	_sky_material.set_shader_parameter("fog_color", _weather.fog_color if foggy else Color.BLACK)
	_sky_material.set_shader_parameter("fog_height_px", _weather.fog_sky_px if foggy else 0.0)
	_sky_material.set_shader_parameter("fog_amount", _weather.fog_density if foggy else 0.0)
	_sky_mesh.material = _sky_material
	_sky = MeshInstance3D.new()
	_sky.name = "Sky"
	_sky.mesh = _sky_mesh
	add_child(_sky)


func _fit_sky(height_px: float) -> void:
	var look: Visuals = _projection.visuals
	_sky_mesh.size = Vector2(_projection.units(look.sea_size_px.x), _projection.units(height_px))
	_sky_material.set_shader_parameter("size_px", Vector2(look.sea_size_px.x, height_px))
	# Its foot a little under the waves, so no gap shows between sea and sky.
	var foot: Vector2 = Vector2(NightRules.base_size().x * 0.5, _horizon_px)
	_sky.position = _projection.to_world(foot, height_px * 0.5 - look.wave_height_px * 2.0)
