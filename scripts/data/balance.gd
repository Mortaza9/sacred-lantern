class_name Balance
extends Resource
## Every tuning number in the game. Edit data/balance.tres in the inspector, not code.
## Values match docs/SPEC.md starting values.

@export_group("Layout")
## Lighthouse position as a fraction of the screen (x, y).
@export var lighthouse_pos_ratio: Vector2 = Vector2(0.5, 0.65)
## How much bigger than its type's length and width a ship is drawn, and how much bigger the
## hull the beam detects. Danger zones still use the type's length, so they do not grow.
@export var ship_size_scale: float = 1.0
## How far up the screen the tallest part of any ship is drawn. A ship has only left through
## the bottom edge once its mast has too.
@export var ship_rise_margin_px: float = 50.0

@export_group("Night camera")
## The night is seen by a perspective camera behind the lighthouse (see NightCamera). These set
## what each screen shows, so when ships leave it: they are gameplay numbers.
## How far the camera looks down from level.
@export var camera_pitch_deg: float = 37.0
## Vertical field of view on a base-size screen.
@export var camera_fov_deg: float = 16.0
## How much deeper the 3D sea is than the play world, so a low camera can still frame it.
@export var camera_depth_stretch: float = 1.6
## Play world y of the horizon. Beyond it is sky: nothing there shows, so even the highest
## rock, its surf and every route must stay below it (tests/test_night_schedules.gd).
@export var horizon_px: float = 75.0

@export_group("Night")
@export var night_duration_s: float = 90.0
@export var first_ship_delay_s: float = 5.0

@export_group("Beam")
@export var beam_angle_deg: float = 30.0
@export var beam_range_ratio: float = 0.6
@export var beam_rotation_deg_s: float = 180.0
## Angle from the target at which the beam starts to slow down.
@export var beam_ease_deg: float = 25.0
## Slowest turn speed while easing, as a fraction of the rotation speed, so the beam settles.
@export var beam_ease_min_ratio: float = 0.2
## Where the beam points when the night starts. 0 is right, -90 is up.
@export var beam_start_angle_deg: float = -90.0
@export var oil_use_per_s: float = 1.0
@export var tank_size: float = 75.0

@export_group("Input")
@export var lamp_tap_radius_px: float = 160.0
@export var tap_max_duration_s: float = 0.3
@export var tap_max_move_px: float = 30.0

@export_group("Danger")
@export var danger_rise_per_s: float = 25.0
@export var danger_fall_per_s: float = 40.0
@export var danger_radius_ship_lengths: float = 1.5
@export var safe_bonus_threshold: float = 50.0
@export var safe_bonus_ratio: float = 0.2
@export var danger_wobble_threshold: float = 50.0
@export var avoid_offset_max_px: float = 120.0
@export var avoid_speed_px_s: float = 60.0
@export var return_speed_px_s: float = 30.0

@export_group("Wreck")
## Time a wrecked ship takes to heel over, go under and fade away. The night waits for it.
@export var wreck_sink_duration_s: float = 2.4
## Speed a wrecked ship keeps along its own heading as it starts to sink, as a fraction of
## its sailing speed. It slows to a stop by the time it is gone.
@export var wreck_drift_speed_ratio: float = 0.5
## How far the danger ring spreads once the ship is lost, compared with its own size.
@export var wreck_splash_scale: float = 2.4
## Time the ring takes to spread and fade, from the moment the meter fills.
@export var wreck_burst_duration_s: float = 0.5

@export_group("Hazards")
## Each night's islands are placed at random beside the routes; see HazardGenerator.
## Smallest and largest island radius.
@export var island_radius_px: Vector2 = Vector2(45.0, 70.0)
## Fewest and most small rocks around one island.
@export var rocks_per_island: Vector2i = Vector2i(1, 6)
## Smallest and largest small rock radius.
@export var rock_radius_px: Vector2 = Vector2(14.0, 24.0)
## Smallest and largest gap between the island's edge and a rock's edge.
@export var rock_gap_px: Vector2 = Vector2(8.0, 50.0)
## Smallest gap between two rocks of one island.
@export var rock_spacing_px: float = 6.0
## First guess at the gap between a passing hull and the nearest edge, smallest and largest.
@export var hazard_pass_gap_px: Vector2 = Vector2(6.0, 30.0)
## The least room a hull on its route must keep from any island or rock.
@export var hazard_hull_margin_px: float = 2.0
## The least room between the lamp and any island or rock edge.
@export var hazard_lighthouse_clearance_px: float = 300.0
## The least room between the farthest rocks of two islands.
@export var hazard_island_gap_px: float = 40.0
## Where island centres may go in the play world, clear of the HUD at the top and bottom.
@export var hazard_area_px: Rect2 = Rect2(80.0, 300.0, 920.0, 1450.0)
## How much longer than it needs an unlit ship must spend in danger, so it surely wrecks.
@export var hazard_danger_margin_s: float = 0.5
## Tries at placing one island before giving up on it.
@export var hazard_attempts_per_island: int = 40
## Fresh starts with a new seed before the night's fallback layout is used.
@export var hazard_layout_restarts: int = 10

@export_group("Feedback")
@export var ring_pulse_hz: float = 1.5
@export var ring_wobble_deg: float = 8.0
## How fast the ring swings and ripples while it wobbles.
@export var ring_wobble_hz: float = 4.0
## How much the ring grows and shrinks on each pulse, as a fraction of its size.
@export var ring_pulse_scale: float = 0.08
## Gap between the bow or stern and the ring.
@export var ring_padding_px: float = 22.0
## Line width of the filled part of the ring, and of the faint full circle behind it.
@export var ring_fill_width_px: float = 10.0
@export var ring_track_width_px: float = 3.0
## Height and number of the ripples on the ring while it wobbles.
@export var ring_wave_px: float = 5.0
@export var ring_wave_count: int = 7
## Light vibration when a ship exits safely.
@export var vibrate_safe_ms: int = 30
@export var vibrate_wreck_ms: int = 150
## Share of the tank at or under which the oil gauge starts to pulse.
@export var oil_low_ratio: float = 0.1
@export var oil_low_pulse_hz: float = 2.0
## How much the oil gauge grows on each pulse, as a fraction of its size.
@export var oil_low_pulse_scale: float = 0.1

@export_group("Results")
## Time the results card ignores "Continue", so a tap meant for the night cannot press it.
@export var results_input_delay_s: float = 0.6

@export_group("Settings")
## Settings are written this long after the last change, so dragging a slider writes once.
@export var settings_save_delay_s: float = 0.5

@export_group("Economy")
@export var oil_price_per_10_units: int = 10
## Oil the supply boat brings free each dawn, up to the (upgraded) tank size.
@export var oil_ration_per_day: float = 50.0
## Coins a new game starts with.
@export var starting_coins: int = 0
## Units of oil one press of the shop's buy button adds.
@export var oil_buy_step_units: float = 10.0
@export var lens_damage_range_penalty: float = 0.15
@export var difficulty_cap_day: int = 25
