class_name LightningView
extends Node
## Lightning far off on a stormy night: every few seconds one soft flash brightens the moon
## light and the sky, then fades. It adds no light of its own. Kept gentle for players
## sensitive to flashing light: one slow glow at a time, seconds apart, never a strobe.
## Look only: nothing in the game depends on it.

## A flash has started.
signal flashed

const FLASH_PARAM: StringName = &"flash"
## The same storm flashes at the same moments each time, as nothing in play depends on it.
const RNG_SEED: int = 9

var _moon: DirectionalLight3D
var _sky: ShaderMaterial
var _look: WeatherLook
var _moon_energy: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _time_s: float = 0.0
var _next_flash_s: float = 0.0
## When the last flash started. Before the first, none is showing.
var _flash_s: float = -INF
var _level: float = 0.0


## How bright a flash is since_s after it started, from 0 to 1: a soft rise over rise_s,
## then a slow fade over fade_s. 0 before it starts and once it has faded.
static func flash_level(since_s: float, rise_s: float, fade_s: float) -> float:
	if since_s < 0.0:
		return 0.0
	if since_s < rise_s:
		return smoothstep(0.0, rise_s, since_s)
	var faded: float = (since_s - rise_s) / maxf(fade_s, 0.001)
	if faded >= 1.0:
		return 0.0
	return (1.0 - faded) * (1.0 - faded)


## moon is the night's one sky light; sky is the sky's material, which has a flash uniform.
func setup(moon: DirectionalLight3D, sky: ShaderMaterial, look: WeatherLook) -> void:
	name = "LightningView"
	_moon = moon
	_sky = sky
	_look = look
	_moon_energy = moon.light_energy
	_rng.seed = RNG_SEED
	_sky.set_shader_parameter("flash_color", look.lightning_color)
	# The first comes sooner, so a short night still sees one.
	_next_flash_s = _wait_s() * 0.5
	# Carries on under the results card, so a flash never stops half way.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_time_s += delta
	if _time_s >= _next_flash_s:
		_flash_s = _time_s
		_next_flash_s = _time_s + _look.lightning_rise_s + _look.lightning_fade_s + _wait_s()
		flashed.emit()
	var level: float = flash_level(
		_time_s - _flash_s, _look.lightning_rise_s, _look.lightning_fade_s
	)
	if level == _level:
		return
	_level = level
	_moon.light_energy = _moon_energy * (1.0 + _look.lightning_energy * level)
	_sky.set_shader_parameter(FLASH_PARAM, level * _look.lightning_sky_amount)


## How bright the flash showing now is, from 0 to 1.
func get_level() -> float:
	return _level


func _wait_s() -> float:
	var wait: Vector2 = _look.lightning_interval_s
	return _rng.randf_range(wait.x, maxf(wait.x, wait.y))
