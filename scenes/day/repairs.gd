class_name Repairs
extends Control
## The repairs screen over the day hub: the parts storms damaged, each with a fix button.
## Which parts are damaged lives in GameState; fixing one saves the game through
## GameState.purchase_made, and its row goes.

signal closed

const REPAIR_ROW_SCENE: PackedScene = preload("res://scenes/day/repair_row.tscn")

@onready var _title: Label = $Center/Panel/Lines/Title
@onready var _none: Label = $Center/Panel/Lines/None
@onready var _rows: VBoxContainer = $Center/Panel/Lines/Scroll/Margin/Parts
@onready var _close: Button = $Center/Panel/Lines/Close
@onready var _back_guard: BackGuard = $BackGuard


func _ready() -> void:
	_apply_texts()
	_close.pressed.connect(close)
	_back_guard.back_requested.connect(close)
	_add_rows()
	GameState.coins_changed.connect(_refresh.unbind(1))
	GameState.driftwood_changed.connect(_refresh.unbind(1))
	GameState.damage_changed.connect(_refresh)
	_refresh()


## While the screen is open, Back closes it instead of leaving the game.
func open() -> void:
	_refresh()
	_back_guard.set_active(true)
	show()


func close() -> void:
	_back_guard.set_active(false)
	hide()
	closed.emit()


func get_rows() -> Array[RepairRow]:
	var rows: Array[RepairRow] = []
	rows.assign(_rows.get_children())
	return rows


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()


func _apply_texts() -> void:
	_title.text = tr("REPAIRS_TITLE")
	_none.text = tr("REPAIRS_NONE")
	_close.text = tr("UI_CLOSE")


## One row for every part, made once, so a row never goes while its button is pressed.
func _add_rows() -> void:
	for part: RepairPart in GameState.repair_parts:
		var row: RepairRow = REPAIR_ROW_SCENE.instantiate()
		_rows.add_child(row)
		row.setup(part)
		row.repair_pressed.connect(_on_repair_pressed)


## Only the damaged parts are shown, each with its fix button on when it can be paid for.
func _refresh() -> void:
	var any: bool = false
	for row: RepairRow in get_rows():
		var damaged: bool = row.part.id in GameState.damaged_parts
		row.visible = damaged
		row.show_state(GameState.can_repair(row.part))
		any = any or damaged
	_none.visible = not any


func _on_repair_pressed(part: RepairPart) -> void:
	GameState.repair(part)
