class_name NightSchedule
extends Resource
## One hand-written night. Create one .tres per night in data/nights/.

@export var id: String = ""
@export var name_key: String = ""  ## Translation key, e.g. NIGHT_DAY1
## Fewest and most islands. Each is placed at random every night, beside the routes; a
## night gets more than the least when it needs them to put an island on every route.
## (0, 0) is a night with no islands.
@export var island_count: Vector2i = Vector2i.ZERO
## A seed known to give this night a good layout, used if random ones keep failing.
## tests/test_night_schedules.gd checks it.
@export var fallback_seed: int = 1
@export var ships: Array[ShipSpawn] = []
