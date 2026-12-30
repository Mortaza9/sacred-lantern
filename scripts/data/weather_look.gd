class_name WeatherLook
extends Resource
## How a weather looks and sounds at night. Nothing here changes how the game plays.
## Scales multiply the plain night's numbers in visuals.tres.

@export_group("Sky")
## Share of the sky clouds cover, from 0 to 1, in place of the plain night's.
@export var cloud_cover: float = 0.55
@export var star_scale: float = 1.0
## How much of the moon shows through, from 0 to 1.
@export var moon_alpha: float = 1.0
@export var cloud_color: Color = Color(0.42, 0.44, 0.62)

@export_group("Sky light")
@export var ambient_energy_scale: float = 1.0
@export var moon_energy_scale: float = 1.0

@export_group("Rain")
## Share of rain streaks drawn, from 0 (no rain) to 1.
@export var rain_amount: float = 0.0
@export var rain_color: Color = Color(0.75, 0.82, 0.95, 0.35)
## How fast streaks fall, in screen heights a second.
@export var rain_speed: float = 1.6
## Lean of the streaks from straight down, in degrees.
@export var rain_slant_deg: float = 12.0
## Streak length, as a share of the screen height.
@export var rain_streak_length: float = 0.05

@export_group("Sound")
## Looped under the waves all night. Null for none.
@export var ambience: AudioStream
