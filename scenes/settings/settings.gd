class_name SettingsScreen
extends Control
## The settings over the title or the day hub: music and effects volume, vibration and
## language. The values live in GameState.settings; SaveManager writes them on each change.

signal closed

@onready var _title: Label = $Center/Panel/Lines/Title
@onready var _music_label: Label = $Center/Panel/Lines/Music/Label
@onready var _music: HSlider = $Center/Panel/Lines/Music/Slider
@onready var _effects_label: Label = $Center/Panel/Lines/Effects/Label
@onready var _effects: HSlider = $Center/Panel/Lines/Effects/Slider
@onready var _haptics_label: Label = $Center/Panel/Lines/Haptics/Label
@onready var _haptics: Button = $Center/Panel/Lines/Haptics/Toggle
@onready var _language_label: Label = $Center/Panel/Lines/LanguageLabel
@onready var _languages: HBoxContainer = $Center/Panel/Lines/Languages
@onready var _close: Button = $Center/Panel/Lines/Close
@onready var _back_guard: BackGuard = $BackGuard


func _ready() -> void:
	_build_language_buttons()
	_apply_texts()
	_show_values()
	_music.value_changed.connect(GameState.settings.set_music_volume)
	_effects.value_changed.connect(GameState.settings.set_effects_volume)
	_effects.drag_ended.connect(_on_effects_drag_ended)
	_haptics.toggled.connect(_on_haptics_toggled)
	_close.pressed.connect(close)
	_back_guard.back_requested.connect(close)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()


## While the settings are open, Back closes them instead of leaving the game.
func open() -> void:
	_show_values()
	_back_guard.set_active(true)
	show()


func close() -> void:
	_back_guard.set_active(false)
	hide()
	closed.emit()


func get_language_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	buttons.assign(_languages.get_children())
	return buttons


## One button for each language the game is translated into, named in that language, so
## adding a language needs no code.
func _build_language_buttons() -> void:
	var group: ButtonGroup = ButtonGroup.new()
	var locales: PackedStringArray = TranslationServer.get_loaded_locales()
	locales.sort()
	for code: String in locales:
		var button: Button = Button.new()
		button.name = "Language_%s" % code
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(0.0, 144.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.text = _language_name(code)
		button.set_meta("locale", code)
		button.pressed.connect(GameState.settings.set_locale.bind(code))
		_languages.add_child(button)


func _language_name(code: String) -> String:
	var translation: Translation = TranslationServer.get_translation_object(code)
	if translation == null:
		return code
	var shown: String = translation.get_message("LANGUAGE_NAME")
	return shown if not shown.is_empty() else code


func _apply_texts() -> void:
	_title.text = tr("UI_SETTINGS")
	_music_label.text = tr("SETTINGS_MUSIC")
	_effects_label.text = tr("SETTINGS_EFFECTS")
	_haptics_label.text = tr("SETTINGS_HAPTICS")
	_language_label.text = tr("SETTINGS_LANGUAGE")
	_close.text = tr("UI_CLOSE")
	_haptics.text = tr("UI_ON") if _haptics.button_pressed else tr("UI_OFF")


## Shows the settings as they are, without sending them back as changes.
func _show_values() -> void:
	var s: GameSettings = GameState.settings
	_music.set_value_no_signal(s.music_volume)
	_effects.set_value_no_signal(s.effects_volume)
	_haptics.set_pressed_no_signal(s.haptics)
	_haptics.text = tr("UI_ON") if s.haptics else tr("UI_OFF")
	var current: String = TranslationServer.get_locale()
	for button: Button in get_language_buttons():
		var code: String = button.get_meta("locale")
		button.set_pressed_no_signal(current == code or current.begins_with(code + "_"))


## A chime at the new volume, so the player hears what they chose.
func _on_effects_drag_ended(_changed: bool) -> void:
	AudioManager.play_safe_exit_sound()


## A short buzz when vibration is turned on, so the player feels it works.
func _on_haptics_toggled(on: bool) -> void:
	GameState.settings.set_haptics(on)
	_haptics.text = tr("UI_ON") if on else tr("UI_OFF")
	if on:
		AudioManager.vibrate(GameState.balance.vibrate_safe_ms)
