class_name Visuals
extends Resource
## Look-only numbers of the 3D night. Nothing here changes how the game plays; gameplay
## numbers stay in Balance. Lengths are in play world pixels.

@export_group("Camera")
@export var world_units_per_px: float = 0.01

@export_group("Sea")
## Size of the sea, from the horizon down. It must cover everything any supported screen can
## show below the horizon.
@export var sea_size_px: Vector2 = Vector2(2400.0, 2400.0)
@export var sea_subdivisions: Vector2i = Vector2i(80, 80)
@export var sea_color: Color = Color(0.05, 0.22, 0.33)
@export var sea_crest_color: Color = Color(0.1, 0.34, 0.46)
@export var wave_height_px: float = 5.0
## Length of the main swell. Two smaller waves ride on it.
@export var wave_length_px: float = 330.0
## How fast the main swell's phase turns, in radians a second (TAU / speed is its period).
@export var wave_speed: float = 0.85
## Where the swell travels, in the play world (y down). The surf is strongest on the side
## of each rock that faces where it comes from.
@export var wave_direction: Vector2 = Vector2(0.3, 0.95)

@export_group("Sky")
## The sky stands on the horizon (Balance.horizon_px) and reaches past the top of any screen
## by this much.
@export var sky_margin_px: float = 400.0
@export var sky_top_color: Color = Color(0.07, 0.12, 0.3)
@export var sky_horizon_color: Color = Color(0.3, 0.31, 0.52)
@export var cloud_color: Color = Color(0.42, 0.44, 0.62)
## Share of the sky clouds cover, from 0 to 1.
@export var cloud_cover: float = 0.55
## How fast clouds drift sideways.
@export var cloud_speed: float = 0.012
## Share of sky cells that hold a star.
@export var star_amount: float = 0.08
## Where the moon shows: share of the sea's width, and px above the horizon.
@export var sky_moon_at: Vector2 = Vector2(0.62, 150.0)
@export var sky_moon_radius_px: float = 24.0
## Where the moon's dark side sits from its middle, in moon radii (y up). Its length sets how
## thin the crescent is; it points away from the lit side.
@export var sky_crescent_offset: Vector2 = Vector2(0.42, 0.22)
@export var sky_moon_color: Color = Color(0.98, 0.95, 0.82)

@export_group("Sky light")
@export var background_color: Color = Color(0.07, 0.12, 0.3)
@export var ambient_color: Color = Color(0.45, 0.52, 0.8)
@export var ambient_energy: float = 0.95
@export var moon_color: Color = Color(0.7, 0.8, 1.0)
@export var moon_energy: float = 1.0
@export var moon_rotation_deg: Vector3 = Vector3(-48.0, -35.0, 0.0)

@export_group("Beam")
@export var beam_color: Color = Color(1.0, 0.84, 0.52)
@export var beam_haze_alpha: float = 0.3
## Play world px before the horizon over which the haze fades out; none of it shows past the
## horizon, so the beam never climbs into the sky.
@export var beam_horizon_fade_px: float = 350.0
## Height of the spot light that lights the models in the beam.
@export var beam_light_height_px: float = 190.0
## Share of the range the spot light aims at.
@export var beam_light_aim_ratio: float = 0.55
@export var beam_light_energy: float = 7.0
## Spot half angle, compared with the half angle of the cone.
@export var beam_light_angle_ratio: float = 1.1

@export_group("Lighthouse")
## Height of the lamp above the sea.
@export var tower_height_px: float = 150.0
@export var tower_radius_px: Vector2 = Vector2(42.0, 25.0)
@export var tower_color: Color = Color(0.93, 0.9, 0.84)
@export var tower_stripe_color: Color = Color(0.76, 0.22, 0.18)
@export var island_color: Color = Color(0.36, 0.33, 0.31)
@export var island_top_color: Color = Color(0.3, 0.4, 0.26)
@export var island_height_px: float = 20.0
@export var lamp_color: Color = Color(1.0, 0.76, 0.4)
@export var lamp_glow_size_px: float = 210.0
@export var lamp_light_energy: float = 2.2
@export var lamp_light_range_px: float = 380.0

@export_group("Rocks")
@export var rock_color: Color = Color(0.55, 0.5, 0.44)
## Stone at the waterline, darkened by the sea.
@export var rock_wet_color: Color = Color(0.17, 0.16, 0.15)
## Height of a rock compared with its radius.
@export var rock_height_ratio: float = 1.15
## Height of the small wild islands' crags.
@export var wild_island_height_px: float = 42.0
@export var foam_color: Color = Color(0.8, 0.9, 0.95, 0.85)
## How far the surf reaches out, compared with the rock's size.
@export var foam_width_ratio: float = 0.5

@export_group("Ships")
@export var lantern_glow_size_px: float = 46.0
@export var bob_height_px: float = 2.0
@export var bob_hz: float = 0.45
@export var bob_roll_deg: float = 2.5
## How far a wreck goes under, and heels over, as it fades.
@export var wreck_sink_px: float = 90.0
@export var wreck_roll_deg: float = 28.0

@export_group("Ghost ship")
## The pale tint of ghostly models; its alpha is how solid they look when fully shown.
@export var ghost_color: Color = Color(0.74, 0.92, 0.96, 0.62)
## Seconds to fade fully in once lit, and out once the beam has left.
@export var ghost_reveal_in_s: float = 0.6
@export var ghost_reveal_out_s: float = 0.9

@export_group("Fog")
## Seconds a hidden island takes to show fully once the beam is on it, and to sink back into
## the fog once the beam has left.
@export var fog_reveal_in_s: float = 0.3
@export var fog_reveal_out_s: float = 0.8

@export_group("Danger ring")
@export var ring_fill_color: Color = Color(1.0, 0.62, 0.45)
@export var ring_track_color: Color = Color(1.0, 0.92, 0.8, 0.28)
