class_name NightPicker
extends Control
## The start screen: one button for each night.

signal night_chosen(night: NightSchedule)

## Well above the 48 dp smallest touch target.
const BUTTON_SIZE_PX: Vector2 = Vector2(720.0, 200.0)

## The nights on offer, in the order of their buttons.
@export var nights: Array[NightSchedule] = []
## Where the chosen night is played. Empty stays here.
@export_file("*.tscn") var night_scene: String = ""

@onready var _buttons: VBoxContainer = $Center/Buttons


func _ready() -> void:
	for night: NightSchedule in nights:
		_add_button(night)


func _add_button(night: NightSchedule) -> void:
	var button: Button = Button.new()
	button.text = tr(night.name_key)
	button.custom_minimum_size = BUTTON_SIZE_PX
	button.pressed.connect(_choose.bind(night))
	_buttons.add_child(button)


func _choose(night: NightSchedule) -> void:
	GameState.selected_night = night
	night_chosen.emit(night)
	if not night_scene.is_empty():
		get_tree().change_scene_to_file(night_scene)
