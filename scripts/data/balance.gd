class_name Balance
extends Resource
## Every tuning number in the game. Edit data/balance.tres in the inspector, not code.
## Values match docs/SPEC.md starting values.

@export_group("Night")
@export var night_duration_s: float = 90.0
@export var first_ship_delay_s: float = 5.0

@export_group("Beam")
@export var beam_angle_deg: float = 30.0
@export var beam_range_ratio: float = 0.6
@export var beam_rotation_deg_s: float = 180.0
@export var oil_use_per_s: float = 1.0
@export var tank_size: float = 60.0

@export_group("Danger")
@export var danger_rise_per_s: float = 25.0
@export var danger_fall_per_s: float = 40.0
@export var danger_radius_ship_lengths: float = 1.5
@export var safe_bonus_threshold: float = 50.0
@export var safe_bonus_ratio: float = 0.2

@export_group("Economy")
@export var oil_price_per_10_units: int = 10
@export var lens_damage_range_penalty: float = 0.15
@export var difficulty_cap_day: int = 25
