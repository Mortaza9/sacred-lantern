class_name ShipSpawn
extends Resource
## One ship of a night schedule.

@export var ship_type: ShipType
## Seconds after the first ship. The ship appears at
## Balance.first_ship_delay_s + delay_after_first_s.
@export var delay_after_first_s: float = 0.0
## Fixed route in the play world, starting at a screen edge.
@export var route: Curve2D
