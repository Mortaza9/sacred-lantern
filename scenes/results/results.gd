class_name Results
extends CanvasLayer
## The results card shown over the night that just ended, filled from
## GameState.last_night_result. It runs while the night behind it is frozen.

signal play_again_chosen

## Where "Play again" goes. Empty stays on the card.
@export_file("*.tscn") var play_again_scene: String = ""

@onready var _title: Label = $Root/Center/Card/Lines/Title
@onready var _saved: Label = $Root/Center/Card/Lines/Saved
@onready var _wrecked: Label = $Root/Center/Card/Lines/Wrecked
@onready var _coins: Label = $Root/Center/Card/Lines/Coins
@onready var _oil: Label = $Root/Center/Card/Lines/Oil
@onready var _play_again: Button = $Root/Center/Card/Lines/PlayAgain


func _ready() -> void:
	_title.text = tr("RESULTS_TITLE")
	_play_again.text = tr("UI_PLAY_AGAIN")
	if GameState.last_night_result != null:
		_show_result(GameState.last_night_result)
	_play_again.pressed.connect(_on_play_again_pressed)
	# A button only fires for a press it received, so a finger already down cannot press it.
	# This also turns away a tap that starts just as the card appears.
	_play_again.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var delay_s: float = GameState.balance.results_input_delay_s
	get_tree().create_timer(delay_s).timeout.connect(_accept_input)


func _show_result(result: NightResult) -> void:
	_saved.text = tr("RESULTS_SAVED") % result.saved
	_wrecked.text = tr("RESULTS_WRECKED") % result.wrecked
	_coins.text = tr("RESULTS_COINS") % result.coins
	_oil.text = tr("RESULTS_OIL_LEFT") % roundi(result.oil_left_ratio * 100.0)


func _accept_input() -> void:
	_play_again.mouse_filter = Control.MOUSE_FILTER_STOP


func _on_play_again_pressed() -> void:
	play_again_chosen.emit()
	if not play_again_scene.is_empty():
		get_tree().change_scene_to_file(play_again_scene)
