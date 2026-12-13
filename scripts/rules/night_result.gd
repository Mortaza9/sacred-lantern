class_name NightResult
extends RefCounted
## How one night went, for the results card. Not saved.

var saved: int
var wrecked: int
## Coins earned in this night only.
var coins: int
## Oil left as a share of the tank, from 0 to 1.
var oil_left_ratio: float


func _init(
	saved_ships: int = 0, wrecked_ships: int = 0, night_coins: int = 0, oil_ratio: float = 0.0
) -> void:
	saved = saved_ships
	wrecked = wrecked_ships
	coins = night_coins
	oil_left_ratio = oil_ratio
