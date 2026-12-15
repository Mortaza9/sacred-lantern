class_name RockData
extends Resource
## A circle the danger rules use: an island or one of the small rocks around it.

## Centre of the rock in the play world (1080 x 1920 base resolution).
@export var position: Vector2 = Vector2.ZERO
## Distance from the centre to the rock's outermost points, in pixels.
@export var radius: float = 70.0
