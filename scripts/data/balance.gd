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
## Time the ship takes to swing onto the rock once its danger meter fills.
@export var wreck_veer_duration_s: float = 1.5
## Time it then takes to shudder, settle and fade away.
@export var wreck_fade_duration_s: float = 1.2
## Share of the hull length that ends up over the rock.
@export var wreck_beach_overlap_ratio: float = 0.35
## Swing and speed of the shudder when the ship strikes.
@export var wreck_jolt_deg: float = 14.0
@export var wreck_jolt_hz: float = 5.0
## Size of the ship, compared with afloat, by the time it has faded.
@export var wreck_sink_scale: float = 0.7
## How far the danger ring spreads once the ship is lost, compared with its own size.
@export var wreck_splash_scale: float = 2.4
## Time the ring takes to spread and fade, from the moment the meter fills.
@export var wreck_burst_duration_s: float = 0.5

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
## Time the results card ignores "Play again", so a tap meant for the night cannot press it.
@export var results_input_delay_s: float = 0.6

@export_group("Economy")
@export var oil_price_per_10_units: int = 10
@export var lens_damage_range_penalty: float = 0.15
@export var difficulty_cap_day: int = 25
