class_name EventCard
extends Control
## The card over the day hub that tells what today's event brought: its picture, title and a
## line or two. Holds no state: GameState has already given what the event brings.

signal closed

var _event: GameEvent

@onready var _icon: TextureRect = $Center/Panel/Lines/Icon
@onready var _title: Label = $Center/Panel/Lines/Title
@onready var _body: Label = $Center/Panel/Lines/Body
@onready var _ok: Button = $Center/Panel/Lines/Ok
@onready var _back_guard: BackGuard = $BackGuard


func _ready() -> void:
	_ok.pressed.connect(close)
	_back_guard.back_requested.connect(close)
	_apply_texts()


## Shows the event. While the card is open, Back closes it instead of leaving the game.
func open(event: GameEvent) -> void:
	_event = event
	_apply_texts()
	_back_guard.set_active(true)
	show()


func close() -> void:
	_back_guard.set_active(false)
	hide()
	closed.emit()


## Off while the tap that closed the results card may still land here.
func set_input_enabled(on: bool) -> void:
	_ok.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE


func get_event() -> GameEvent:
	return _event


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()


func _apply_texts() -> void:
	_ok.text = tr("UI_OK")
	if _event == null:
		return
	_icon.texture = _event.icon
	_title.text = tr(_event.title_key)
	_body.text = tr(_event.body_key)
