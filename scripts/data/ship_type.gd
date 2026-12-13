class_name ShipType
extends Resource
## One ship type. Create one .tres per type in data/ships/.

enum Size { SMALL, MEDIUM, LARGE }

@export var id: String = ""
@export var name_key: String = ""  ## Translation key, e.g. SHIP_FISHING
@export var first_day: int = 1
@export var speed: float = 80.0  ## Pixels per second at base resolution
@export var size: Size = Size.SMALL
@export var reward: int = 8
@export var danger_rate_multiplier: float = 1.0  ## 0.7 = danger rises 30% slower
@export var turn_rate: float = 1.0
@export var texture: Texture2D
