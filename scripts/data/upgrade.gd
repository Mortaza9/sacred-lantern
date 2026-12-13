class_name Upgrade
extends Resource
## One upgrade. Create one .tres per upgrade in data/upgrades/.

@export var id: String = ""
@export var name_key: String = ""
@export var description_key: String = ""
@export var max_level: int = 1
@export var coin_costs: Array[int] = []  ## One entry per level
@export var driftwood_costs: Array[int] = []  ## Optional, one entry per level
@export var stat: String = ""  ## Which Balance stat it changes, e.g. beam_angle_deg
@export var value_per_level: float = 0.0
