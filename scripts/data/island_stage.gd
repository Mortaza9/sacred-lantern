class_name IslandStage
extends Resource
## One stage of the keeper's island, reached by saving ships over the whole game. Create one
## .tres per stage in data/island/; the day hub shows the art of the highest stage reached.

@export var id: String = ""
@export var name_key: String = ""
## Total ships saved (over the whole game) the island needs to reach this stage.
@export var ships_saved_needed: int = 0
## The island as the day hub shows it. Every stage's art has the same size and framing, so
## the island does not jump when it grows, and decorations and the cat sit in the same place.
@export var texture: Texture2D
