class_name Weather
extends Resource
## One kind of weather. Create one .tres per weather in data/weather/. Each night's weather is
## picked by WeatherRules.

@export var id: String = ""
@export var name_key: String = ""  ## Translation key, e.g. WEATHER_RAIN
## Shown with the day's forecast. An SVG imported at the size it is shown.
@export var icon: Texture2D
## First day this weather may come.
@export var first_day: int = 1
## The day it always comes, once, so every keeper meets it. 0 means never forced.
@export var guaranteed_day: int = 0
## Share of nights it takes once unlocked, from 0 to 1. The fallback's is only a record of
## what is left to it (SPEC); it takes every night the others do not.
@export var chance: float = 0.0
## The weather of every night no other weather takes (clear). Exactly one has it.
@export var is_fallback: bool = false
## The beam's range is multiplied by this: 0.9 is 10% shorter.
@export var beam_range_multiplier: float = 1.0
## Islands and their rocks stay hidden until the beam falls on them (fog).
@export var hides_hazards: bool = false
## Waves push ships to and fro across their routes, up to this far either side (storm).
## 0 is calm water.
@export var sway_px: float = 0.0
## Seconds for one full sway, there and back.
@export var sway_period_s: float = 0.0
## Fewest and most parts the lighthouse may lose to the weather by the next day (storm).
@export var damage_count: Vector2i = Vector2i.ZERO
## Fewest and most driftwood washed up by the next day (storm).
@export var driftwood_found: Vector2i = Vector2i.ZERO
## A ship that may visit on this weather's nights, such as the ghost ship in fog. It joins the
## night's own ships (WeatherRules.visitor_comes), so its delay must come before the last ship
## of every night it can join: a visitor still waiting when they have all left never shows.
## Null is a weather with no visitor.
@export var visitor: ShipSpawn
## Share of this weather's nights the visitor comes on, from 0 to 1.
@export var visitor_chance: float = 0.0
## First day the visitor may come.
@export var visitor_first_day: int = 1
## How it looks and sounds. Null keeps the plain night of visuals.tres.
@export var look: WeatherLook
