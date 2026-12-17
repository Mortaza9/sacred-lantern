class_name GameSettings
extends Resource
## The player's settings. They belong to the phone, not to a game: SaveManager keeps them in a
## file of their own, and starting a new game leaves them alone. The defaults are
## data/default_settings.tres. Every setter emits `changed` when the value really changes.

## Volumes, from 0 (silent) to 1.
@export_range(0.0, 1.0) var music_volume: float = 0.8
@export_range(0.0, 1.0) var effects_volume: float = 1.0
@export var haptics: bool = true
## A locale the game is translated into, such as "fr". Empty follows the phone's language.
@export var locale: String = ""


func set_music_volume(value: float) -> void:
	_set_if_changed("music_volume", clampf(value, 0.0, 1.0))


func set_effects_volume(value: float) -> void:
	_set_if_changed("effects_volume", clampf(value, 0.0, 1.0))


func set_haptics(on: bool) -> void:
	_set_if_changed("haptics", on)


func set_locale(code: String) -> void:
	_set_if_changed("locale", code)


func to_dict() -> Dictionary:
	return {
		"music_volume": music_volume,
		"effects_volume": effects_volume,
		"haptics": haptics,
		"locale": locale,
	}


## Reads saved values over the current ones. Missing values, and values of the wrong type,
## keep the current ones, so a damaged file never stops the game. Emits `changed` once.
func from_dict(data: Dictionary) -> void:
	music_volume = clampf(_number(data, "music_volume", music_volume), 0.0, 1.0)
	effects_volume = clampf(_number(data, "effects_volume", effects_volume), 0.0, 1.0)
	var saved_haptics: Variant = data.get("haptics", haptics)
	haptics = saved_haptics if saved_haptics is bool else haptics
	var saved_locale: Variant = data.get("locale", locale)
	locale = saved_locale if saved_locale is String else locale
	emit_changed()


func _set_if_changed(property: String, value: Variant) -> void:
	if get(property) == value:
		return
	set(property, value)
	emit_changed()


func _number(data: Dictionary, key: String, fallback: float) -> float:
	var value: Variant = data.get(key, fallback)
	return float(value) if value is float or value is int else fallback
