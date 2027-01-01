class_name NightResult
extends RefCounted
## How one night went, for the results card. Not saved.

var saved: int
var wrecked: int
## Coins earned in this night only, rescued crews' coins included.
var coins: int
## Coins the rowboat's rescued crews paid this night, part of coins.
var rescued_coins: int = 0
## Oil left as a share of the tank, from 0 to 1.
var oil_left_ratio: float
## Driftwood paid by ships guided home this night, such as a lost rowboat.
var guided_driftwood: int = 0
## All the driftwood the night brought: washed up by dawn, and guided_driftwood. GameState
## fills it in when the night is finished.
var driftwood: int = 0
## The visitor the keeper sighted in the beam, such as the ghost ship. Null when none was.
var sighted_visitor: ShipType
## Ids of the parts the night's storm damaged that were whole before. GameState fills it in.
var damaged: Array[String] = []


func _init(
	saved_ships: int = 0, wrecked_ships: int = 0, night_coins: int = 0, oil_ratio: float = 0.0
) -> void:
	saved = saved_ships
	wrecked = wrecked_ships
	coins = night_coins
	oil_left_ratio = oil_ratio
