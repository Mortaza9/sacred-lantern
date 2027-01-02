class_name NightSchedule
extends Resource
## One hand-written night. Create one .tres per night in data/nights/. Each day plays one of
## the nights whose day range covers it (see NightPlanner).

@export var id: String = ""
@export var name_key: String = ""  ## Translation key, e.g. NIGHT_DAY1
## First and last day this night may be played. last_day 0 means every day from first_day on.
@export var first_day: int = 1
@export var last_day: int = 0
## Fewest and most islands. Each is placed at random every night, beside the routes; a
## night gets more than the least when it needs them to put an island on every route.
## (0, 0) is a night with no islands.
@export var island_count: Vector2i = Vector2i.ZERO
## A seed known to give this night a good layout, used if random ones keep failing. When the
## night may be mirrored it must work on both sides. tests/test_night_schedules.gd checks it.
@export var fallback_seed: int = 1
@export var ships: Array[ShipSpawn] = []
## Whether a day may play this night mirrored left to right (see NightVariants). Turn it off
## for a night whose routes only work on one side.
@export var can_mirror: bool = true


## True when this night may be played on the given day.
func covers_day(day: int) -> bool:
	return day >= first_day and (last_day == 0 or day <= last_day)
