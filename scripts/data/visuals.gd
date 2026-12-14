class_name Visuals
extends Resource
## Look-only numbers of the 3D night. Nothing here changes how the game plays; gameplay
## numbers stay in Balance. Lengths are in play world pixels.

@export_group("Camera")
## Angle of the camera below the horizon.
@export var tilt_deg: float = 55.0
@export var world_units_per_px: float = 0.01
@export var camera_distance_px: float = 4000.0

@export_group("Sea")
## Size of the sea, which must cover everything any supported screen can show.
@export var sea_size_px: Vector2 = Vector2(1900.0, 3000.0)
@export var sea_subdivisions: Vector2i = Vector2i(64, 100)
@export var sea_color: Color = Color(0.03, 0.16, 0.25)
@export var sea_crest_color: Color = Color(0.06, 0.26, 0.37)
@export var wave_height_px: float = 6.0
@export var wave_length_px: float = 190.0
@export var wave_speed: float = 1.1

@export_group("Sky light")
@export var background_color: Color = Color(0.02, 0.04, 0.09)
@export var ambient_color: Color = Color(0.36, 0.47, 0.75)
@export var ambient_energy: float = 0.75
@export var moon_color: Color = Color(0.62, 0.74, 1.0)
@export var moon_energy: float = 0.8
@export var moon_rotation_deg: Vector3 = Vector3(-48.0, -35.0, 0.0)

@export_group("Beam")
@export var beam_color: Color = Color(1.0, 0.84, 0.52)
@export var beam_haze_alpha: float = 0.3
## Height of the spot light that lights the models in the beam.
@export var beam_light_height_px: float = 190.0
## Share of the range the spot light aims at.
@export var beam_light_aim_ratio: float = 0.55
@export var beam_light_energy: float = 7.0
## Spot half angle, compared with the half angle of the cone.
@export var beam_light_angle_ratio: float = 1.1

@export_group("Lighthouse")
## How far up the screen the lamp stands above the foot of the tower.
@export var tower_rise_px: float = 118.0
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
@export var rock_color: Color = Color(0.45, 0.44, 0.47)
## Height of a rock compared with its radius.
@export var rock_height_ratio: float = 0.75
@export var foam_color: Color = Color(0.72, 0.86, 0.92, 0.4)
@export var foam_width_ratio: float = 0.22

@export_group("Ships")
@export var lantern_glow_size_px: float = 46.0
@export var bob_height_px: float = 2.0
@export var bob_hz: float = 0.45
@export var bob_roll_deg: float = 2.5
## How far a wreck goes under, and heels over, as it fades.
@export var wreck_sink_px: float = 90.0
@export var wreck_roll_deg: float = 28.0

@export_group("Danger ring")
@export var ring_fill_color: Color = Color(1.0, 0.62, 0.45)
@export var ring_track_color: Color = Color(1.0, 0.92, 0.8, 0.28)
