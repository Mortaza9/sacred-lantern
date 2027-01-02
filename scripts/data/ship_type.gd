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
## 0.7 = danger rises 30% slower. 0 means the ship does not fear rocks: it never gains
## danger, never shows a ring, and its route needs no island (ShipRules.is_rock_immune).
@export var danger_rate_multiplier: float = 1.0
@export var turn_rate: float = 1.0
@export var texture: Texture2D
## How the ship is built in 3D.
@export var look: ShipLook
## Lighting it scares it off: it runs after Balance.flee_after_lit_s in the beam.
@export var flees_when_lit: bool = false
## Coins the ship pays instead of its reward once it has fled. May be negative.
@export var lit_reward: int = 0
## False when the ship never earns the safe-exit bonus.
@export var pays_safe_bonus: bool = true
## A visitor is never counted as saved or wrecked and pays no coins.
@export var is_visitor: bool = false
## Drawn only while the beam is on it.
@export var hidden_in_dark: bool = false
## Id of the decoration a visitor leaves on the island the first time it is sighted
## (ShipRules.is_sighted). Empty leaves none.
@export var sighting_decoration: String = ""
## Driftwood paid for guiding the ship home.
@export var driftwood_reward: int = 0
