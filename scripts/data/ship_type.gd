class_name ShipType
extends Resource
## One ship type. Create one .tres per type in data/ships/.

enum Size { SMALL, MEDIUM, LARGE }

@export var id: String = ""
@export var name_key: String = ""  ## Translation key, e.g. SHIP_FISHING
@export var first_day: int = 1
@export var speed: float = 80.0  ## Pixels per second at base resolution
@export var size: Size = Size.SMALL
## Hull length and width in pixels at base resolution. The danger radius scales with length.
@export var length_px: float = 70.0
@export var width_px: float = 28.0
@export var reward: int = 8
@export var danger_rate_multiplier: float = 1.0  ## 0.7 = danger rises 30% slower
@export var turn_rate: float = 1.0
@export var texture: Texture2D
## How the ship is built in 3D.
@export var look: ShipLook
