class_name Results
extends CanvasLayer
## The results card shown over the night that just ended, filled from
## GameState.last_night_result. It runs while the night behind it is frozen.

signal continue_chosen

## Where "Continue" goes: the next day. Empty stays on the card.
@export_file("*.tscn") var next_scene: String = ""

@onready var _title: Label = $Root/Center/Card/Lines/Title
@onready var _saved: Label = $Root/Center/Card/Lines/Saved
@onready var _wrecked: Label = $Root/Center/Card/Lines/Wrecked
@onready var _rescued: Label = $Root/Center/Card/Lines/Rescued
@onready var _coins: Label = $Root/Center/Card/Lines/Coins
@onready var _oil: Label = $Root/Center/Card/Lines/Oil
@onready var _driftwood: Label = $Root/Center/Card/Lines/Driftwood
@onready var _damage: Label = $Root/Center/Card/Lines/Damage
@onready var _ghost: Label = $Root/Center/Card/Lines/Ghost
@onready var _continue: Button = $Root/Center/Card/Lines/Continue


func _ready() -> void:
	_title.text = tr("RESULTS_TITLE")
	_continue.text = tr("UI_CONTINUE")
	if GameState.last_night_result != null:
		_show_result(GameState.last_night_result)
	_continue.pressed.connect(_on_continue_pressed)
	# A button only fires for a press it received, so a finger already down cannot press it.
	# This also turns away a tap that starts just as the card appears.
	_continue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var delay_s: float = GameState.balance.results_input_delay_s
	get_tree().create_timer(delay_s).timeout.connect(_accept_input)


func _show_result(result: NightResult) -> void:
	_saved.text = tr("RESULTS_SAVED") % result.saved
	_wrecked.text = tr("RESULTS_WRECKED") % result.wrecked
	_rescued.text = tr("RESULTS_RESCUED") % result.rescued_coins
	_rescued.visible = result.rescued_coins > 0
	_coins.text = tr("RESULTS_COINS") % result.coins
	_oil.text = tr("RESULTS_OIL_LEFT") % roundi(result.oil_left_ratio * 100.0)
	_driftwood.text = tr("RESULTS_DRIFTWOOD") % result.driftwood
	_driftwood.visible = result.driftwood > 0
	_damage.text = _damage_text(result.damaged)
	_damage.visible = not result.damaged.is_empty()
	_ghost.text = tr("RESULTS_GHOST")
	_ghost.visible = result.sighted_visitor != null
	if result.coins > 0:
		AudioManager.play_coin()


## One line for each part the storm damaged, by its name.
func _damage_text(damaged: Array[String]) -> String:
	var lines: PackedStringArray = []
	for part: RepairPart in RepairRules.damaged_parts(GameState.repair_parts, damaged):
		lines.append(tr("RESULTS_DAMAGE") % tr(part.name_key))
	return "\n".join(lines)


func _accept_input() -> void:
	_continue.mouse_filter = Control.MOUSE_FILTER_STOP


func _on_continue_pressed() -> void:
	continue_chosen.emit()
	if not next_scene.is_empty():
		get_tree().change_scene_to_file(next_scene)
