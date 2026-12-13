class_name NightSchedule
extends Resource
## One hand-written night. Create one .tres per night in data/nights/.

@export var id: String = ""
@export var name_key: String = ""  ## Translation key, e.g. NIGHT_DAY1
@export var rocks: Array[RockData] = []
@export var ships: Array[ShipSpawn] = []
