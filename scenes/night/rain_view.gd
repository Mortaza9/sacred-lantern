class_name RainView
extends MeshInstance3D
## Rain falling in front of the night camera: one quad that fills the screen, painted by
## rain.gdshader. It draws over everything and lights nothing.

const RAIN_SHADER: Shader = preload("res://art/shaders/rain.gdshader")
## Drawn after the night's other see-through surfaces.
const DRAW_ORDER: int = 100

var _quad: QuadMesh
var _material: ShaderMaterial


func setup(look: WeatherLook) -> void:
	name = "RainView"
	_material = ShaderMaterial.new()
	_material.shader = RAIN_SHADER
	_material.render_priority = DRAW_ORDER
	_material.set_shader_parameter("color", look.rain_color)
	_material.set_shader_parameter("amount", look.rain_amount)
	_material.set_shader_parameter("speed", look.rain_speed)
	_material.set_shader_parameter("slant", tan(deg_to_rad(look.rain_slant_deg)))
	_material.set_shader_parameter("streak_length", look.rain_streak_length)
	_quad = QuadMesh.new()
	_quad.material = _material
	mesh = _quad
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Sizes the quad to fill a camera with this vertical field of view, just past its near plane.
func fit(fov_deg: float, aspect: float, near: float) -> void:
	var distance: float = near * 2.0
	var height: float = 2.0 * distance * tan(deg_to_rad(fov_deg) * 0.5)
	_quad.size = Vector2(height * aspect, height)
	position = Vector3(0.0, 0.0, -distance)
	_material.set_shader_parameter("aspect", aspect)
