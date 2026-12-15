class_name ShipSpawn
extends Resource
## One ship of a night schedule.

@export var ship_type: ShipType
## Seconds after the first ship. The ship appears at
## Balance.first_ship_delay_s + delay_after_first_s.
@export var delay_after_first_s: float = 0.0
## Fixed route in the play world, starting at a screen edge.
@export var route: Curve2D
## The only stretch of the route, as fractions of its length from the start, where this ship
## may be in danger. Its island is placed beside it, and no island may put the ship in danger
## anywhere else, so the window sets when in the night the ship needs the beam.
@export var hazard_window: Vector2 = Vector2(0.2, 0.8)
