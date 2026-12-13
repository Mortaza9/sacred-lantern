extends Node
## Wraps the store billing plugins (Google Play Billing, Apple StoreKit).
## Placeholder until Milestone 5: on desktop and in the editor the game counts as unlocked.

signal unlock_changed(unlocked: bool)

const FREE_DAYS: int = 7


func _ready() -> void:
	if not OS.has_feature("mobile"):
		GameState.full_game_unlocked = true


func is_day_playable(day: int) -> bool:
	return GameState.full_game_unlocked or day <= FREE_DAYS


func buy_full_game() -> void:
	# TODO Milestone 5: call the store plugin, then set_unlocked(true) on success.
	push_warning("Purchases: store plugin not connected yet")


func restore_purchases() -> void:
	# TODO Milestone 5: ask the store for past purchases.
	pass


func set_unlocked(value: bool) -> void:
	GameState.full_game_unlocked = value
	unlock_changed.emit(value)
