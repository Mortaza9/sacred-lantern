class_name GameEvent
extends Resource
## Something small that happens on a day, at most one a day. Create one .tres per event in
## data/events/; EventRules picks the day's event at dawn and GameState gives what it brings.

@export var id: String = ""
## Translation keys of the card the day hub shows when the day starts with it.
@export var title_key: String = ""
@export var body_key: String = ""
## Smooth vector art for the card.
@export var icon: Texture2D
## First day it can happen. Balance.event_first_day comes first for every event.
@export var first_day: int = 1
## How often it is picked against the other events that can happen that day.
@export var weight: float = 1.0
## Happens at most once in a game.
@export var once: bool = false
## If it has not happened by this day, it happens on this day (or the first day after it that
## brings no other such event). 0 is never sure to happen.
@export var guaranteed_by_day: int = 0

@export_group("What it brings")
@export var coins: int = 0
@export var driftwood: int = 0
## Fills the oil tank to the top for free.
@export var fill_tank: bool = false
## Share taken off the coin price of one upgrade not yet at its top level, for the day.
## 0 is no sale.
@export var sale_ratio: float = 0.0
## An extra ship that sails that night. It trails a lane of the night, the same route and
## hazard window as one of its own ships, delay_after_first_s after it
## (NightVariants.with_follower), so it passes an island the night was laid out for; its own
## route is not used. Null adds none.
@export var night_spawn: ShipSpawn
## The keeper can pet the island's cat from now on.
@export var unlocks_pet: bool = false
## Id of a decoration it leaves on the island the first time. Empty leaves none.
@export var decoration_id: String = ""
