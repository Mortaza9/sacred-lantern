class_name Upgrade
extends Resource
## One upgrade. Create one .tres per upgrade in data/upgrades/; the shop lists them all.

@export var id: String = ""
@export var name_key: String = ""
@export var description_key: String = ""
## Where the shop lists it: lowest first.
@export var sort_order: int = 0
@export var max_level: int = 1
@export var coin_costs: Array[int] = []  ## One entry per level
@export var driftwood_costs: Array[int] = []  ## Optional, one entry per level
## The float property of Balance it changes, e.g. beam_angle_deg.
@export var stat: String = ""
## Added to the stat for each level bought. Negative lowers it.
@export var value_per_level: float = 0.0
