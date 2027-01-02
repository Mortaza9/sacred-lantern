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

@export_group("Fog")
## The colour far things fade into. Only used when fog_density is above 0.
@export var fog_color: Color = Color(0.32, 0.38, 0.48)
## How much of the view the fog takes at the horizon, from 0 (no fog) to 1. None at the
## bottom of the screen.
@export var fog_density: float = 0.0
## How the fog thickens between the bottom of the screen and the horizon: above 1 keeps the
## near sea clearer, below 1 brings the fog closer.
@export var fog_curve: float = 1.0
## How brightly the fog itself glows in the night's light.
@export var fog_light_energy: float = 1.0
## How far up the sky the fog hides it, in play world px above the horizon.
@export var fog_sky_px: float = 220.0

@export_group("Sea")
## Multiplies the waves' height (Visuals.wave_height_px): above 1 is a rougher sea.
@export var swell_scale: float = 1.0

@export_group("Lightning")
## Shortest and longest wait between two flashes, in seconds. Each flash is one soft glow
## that fades, never a strobe. Used only when lightning_energy is above 0.
@export var lightning_interval_s: Vector2 = Vector2(7.0, 14.0)
## How much a flash adds to the moon light at its peak, as a share of its own energy.
## 0 is no lightning.
@export var lightning_energy: float = 0.0
## How much a flash lightens the sky and its clouds at its peak, from 0 to 1.
@export var lightning_sky_amount: float = 0.35
@export var lightning_color: Color = Color(0.8, 0.85, 1.0)
## Seconds a flash takes to brighten, then to fade away.
@export var lightning_rise_s: float = 0.15
@export var lightning_fade_s: float = 1.4

@export_group("Sound")
## Looped under the waves all night. Null for none.
@export var ambience: AudioStream
## Played once with each lightning flash, such as far-off thunder. Null for none.
@export var thunder: AudioStream
