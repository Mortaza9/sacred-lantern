class_name TitleScreen
extends Control
## The start screen: Continue the saved game, or start a new one. Starting over when a save
## exists asks first.

signal game_started

## Where the game goes from here. Empty stays here.
@export_file("*.tscn") var day_scene: String = ""

## The tree's Back behaviour from before the question showed, put back when it goes.
var _quit_on_go_back_before: bool = true

@onready var _name: Label = $Center/Lines/GameName
@onready var _continue: Button = $Center/Lines/Continue
@onready var _new_game: Button = $Center/Lines/NewGame
@onready var _confirm: Control = $Confirm
@onready var _question: Label = $Confirm/Center/Panel/Lines/Question
@onready var _yes: Button = $Confirm/Center/Panel/Lines/Buttons/Yes
@onready var _no: Button = $Confirm/Center/Panel/Lines/Buttons/No
@onready var _settings_button: Button = $Center/Lines/Settings
@onready var _settings: SettingsScreen = $SettingsScreen
@onready var _version: Label = $Version


func _ready() -> void:
	_apply_texts()
	AudioManager.set_day_ambience(true)
	# The build number, so playtest feedback can be matched to a build.
	_version.text = "v%s" % ProjectSettings.get_setting("application/config/version", "")
	_settings.hide()
	_settings_button.pressed.connect(_settings.open)
	_continue.visible = SaveManager.has_save()
	_confirm.hide()
	_continue.pressed.connect(_go_to_day)
	_new_game.pressed.connect(_on_new_game_pressed)
	_yes.pressed.connect(_start_new_game)
	_no.pressed.connect(_hide_confirm)


func _apply_texts() -> void:
	_name.text = tr("TITLE_GAME_NAME")
	_continue.text = tr("UI_CONTINUE")
	_new_game.text = tr("UI_NEW_GAME")
	_settings_button.text = tr("UI_SETTINGS")
	_question.text = tr("TITLE_CONFIRM_NEW_GAME")
	_yes.text = tr("UI_YES")
	_no.text = tr("UI_NO")


func _on_new_game_pressed() -> void:
	if SaveManager.has_save():
		_show_confirm()
	else:
		_start_new_game()


## While the question shows, Back answers No instead of leaving the game.
func _show_confirm() -> void:
	if not _confirm.visible:
		_quit_on_go_back_before = get_tree().quit_on_go_back
		get_tree().quit_on_go_back = false
	_confirm.show()


func _hide_confirm() -> void:
	if _confirm.visible:
		get_tree().quit_on_go_back = _quit_on_go_back_before
	_confirm.hide()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready() and _confirm.visible:
		_hide_confirm()


func _exit_tree() -> void:
	_hide_confirm()


func _start_new_game() -> void:
	_hide_confirm()
	GameState.new_game()
	_go_to_day()


func _go_to_day() -> void:
	game_started.emit()
	if not day_scene.is_empty():
		get_tree().change_scene_to_file(day_scene)
