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
## How it looks and sounds. Null keeps the plain night of visuals.tres.
@export var look: WeatherLook
