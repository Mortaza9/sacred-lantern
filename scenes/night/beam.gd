class_name Beam
extends Node2D
## The turning beam: a cone that detects ships and a light with the same shape.
## This node's rotation is the beam's current angle.

## Points along the arc of the cone polygon.
const CONE_SEGMENTS: int = 12
## Width of the wedge texture in texels. The light is soft, so it can be scaled up.
const TEXTURE_WIDTH_PX: int = 512
## Empty texels around the wedge so the light fades out before the texture border.
const TEXTURE_PADDING_PX: int = 2
## Share of the half angle, and of the range, over which the light fades out.
const SIDE_SOFT_RATIO: float = 0.3
const END_SOFT_RATIO: float = 0.15
## Narrowest side fade in texels, which keeps the tip of the wedge smooth.
const MIN_SOFT_PX: float = 1.5
## Brightness left at the far end, compared with the tip.
const END_BRIGHTNESS: float = 0.65

## Wedge textures already built, by half angle in radians: the only value that shapes one and
## is not a constant. Building one is too slow to repeat at every night start.
static var _wedge_cache: Dictionary[float, ImageTexture] = {}

var _balance: Balance
var _target_angle: float = 0.0

@onready var _cone: Area2D = $Cone
@onready var _cone_shape: CollisionPolygon2D = $Cone/Shape
@onready var _light: PointLight2D = $Light


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	rotation = NightRules.step_beam_angle(rotation, _target_angle, delta, _balance)


## Builds the cone and its light from the balance values and starts turning.
func setup(b: Balance) -> void:
	_balance = b
	_target_angle = deg_to_rad(b.beam_start_angle_deg)
	rotation = _target_angle
	var range_px: float = b.beam_range_ratio * NightRules.base_size().y
	_cone_shape.polygon = NightRules.cone_polygon(b.beam_angle_deg, range_px, CONE_SEGMENTS)
	_build_light(deg_to_rad(b.beam_angle_deg) * 0.5, range_px)
	set_physics_process(true)


func set_target_angle(rad: float) -> void:
	_target_angle = rad


func set_light_on(is_on: bool) -> void:
	_light.enabled = is_on


## True when any part of the area touches the cone, whether or not the light is on.
func is_area_lit(area: Area2D) -> bool:
	return _cone.overlaps_area(area)


func _build_light(half_angle: float, range_px: float) -> void:
	var texel_range: float = float(TEXTURE_WIDTH_PX - 2 * TEXTURE_PADDING_PX)
	var half_height: int = ceili(texel_range * sin(half_angle)) + TEXTURE_PADDING_PX
	var size: Vector2i = Vector2i(TEXTURE_WIDTH_PX, half_height * 2)
	if not _wedge_cache.has(half_angle):
		_wedge_cache[half_angle] = _make_wedge_texture(size, half_angle, texel_range)
	_light.texture = _wedge_cache[half_angle]
	_light.texture_scale = range_px / texel_range
	# The offset is in world pixels. It moves the tip of the wedge onto this node's origin.
	var tip_to_centre: float = float(TEXTURE_WIDTH_PX) * 0.5 - float(TEXTURE_PADDING_PX)
	_light.offset = Vector2(tip_to_centre * _light.texture_scale, 0.0)


## A white wedge pointing right, with soft edges kept inside the cone's outline.
func _make_wedge_texture(size: Vector2i, half_angle: float, texel_range: float) -> ImageTexture:
	var data: PackedByteArray = PackedByteArray()
	data.resize(size.x * size.y * 4)
	data.fill(255)
	var tip: Vector2 = Vector2(float(TEXTURE_PADDING_PX), float(size.y) * 0.5)
	for y: int in size.y:
		for x: int in size.x:
			var point: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5) - tip
			var strength: float = _wedge_strength(point, half_angle, texel_range)
			data[(y * size.x + x) * 4 + 3] = roundi(strength * 255.0)
	var image: Image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, data)
	return ImageTexture.create_from_image(image)


## Light strength from 0 to 1 at a texel position measured from the tip of the wedge.
func _wedge_strength(point: Vector2, half_angle: float, texel_range: float) -> float:
	var distance: float = point.length()
	var inside_angle: float = half_angle - absf(point.angle())
	if inside_angle <= 0.0 or distance >= texel_range:
		return 0.0
	var side_soft: float = maxf(distance * sin(half_angle * SIDE_SOFT_RATIO), MIN_SOFT_PX)
	var side: float = smoothstep(0.0, side_soft, distance * sin(inside_angle))
	var end: float = smoothstep(0.0, texel_range * END_SOFT_RATIO, texel_range - distance)
	return side * end * lerpf(1.0, END_BRIGHTNESS, distance / texel_range)
