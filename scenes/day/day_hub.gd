class_name DayHub
extends Control
## The island by day: the day number, coins and oil, the activities and "Light the lamp".
## Holds no state: it reads GameState and follows its signals.

signal lamp_lit(night: NightSchedule)

## Where "Light the lamp" goes. Empty stays here.
@export_file("*.tscn") var night_scene: String = ""

@onready var _day: Label = $SafeArea/Layout/Day
@onready var _ration: Label = $SafeArea/Layout/Ration
@onready var _forecast_icon: TextureRect = $SafeArea/Layout/Forecast/Icon
@onready var _forecast_text: Label = $SafeArea/Layout/Forecast/Text
@onready var _coins: Label = $SafeArea/Layout/TopBar/Coins/Amount
@onready var _oil: OilGauge = $SafeArea/Layout/TopBar/Oil
@onready var _shop_button: Button = $SafeArea/Layout/Activities/Shop
@onready var _repairs_button: Button = $SafeArea/Layout/Activities/Repairs
@onready var _mailbox_button: Button = $SafeArea/Layout/Activities/Mailbox
@onready var _light_lamp: Button = $SafeArea/Layout/LightLamp
@onready var _shop: Shop = $Shop
@onready var _mailbox: Mailbox = $Mailbox
@onready var _settings_button: Button = $SafeArea/Layout/TopBar/Settings
@onready var _settings: SettingsScreen = $SettingsScreen


func _ready() -> void:
	_apply_texts()
	AudioManager.set_day_ambience(true)
	# Repairs open in a later milestone.
	_repairs_button.disabled = true
	_shop.hide()
	_mailbox.hide()
	_settings.hide()
	_settings_button.pressed.connect(_settings.open)
	_shop_button.pressed.connect(_shop.open)
	_mailbox_button.pressed.connect(_mailbox.open)
	GameState.letter_read.connect(_show_mailbox_count.unbind(1))
	_light_lamp.pressed.connect(_on_light_lamp_pressed)
	_show_coins(GameState.coins)
	_show_oil()
	GameState.coins_changed.connect(_show_coins)
	GameState.oil_changed.connect(_show_oil.unbind(1))
	GameState.purchase_made.connect(_show_oil)
	# The tap that closed the results card must not light the lamp straight away.
	_light_lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var delay_s: float = GameState.balance.results_input_delay_s
	get_tree().create_timer(delay_s).timeout.connect(_accept_input)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()


func _apply_texts() -> void:
	_day.text = tr("DAY_TITLE") % GameState.day
	_ration.text = _ration_text()
	_show_forecast()
	_shop_button.text = tr("UI_SHOP")
	_repairs_button.text = tr("UI_REPAIRS")
	_show_mailbox_count()
	_light_lamp.text = tr("UI_LIGHT_THE_LAMP")


func _ration_text() -> String:
	if GameState.last_ration > 0.0:
		return tr("DAY_RATION") % roundi(GameState.last_ration)
	if GameState.tank_space() <= 0.0:
		return tr("DAY_NO_RATION")
	return ""


## The mailbox button says how many letters wait unread.
func _show_mailbox_count() -> void:
	var unread: int = GameState.mailbox_letters(true).size()
	_mailbox_button.text = tr("UI_MAILBOX_NEW") % unread if unread > 0 else tr("UI_MAILBOX")


## Tonight's weather, so the keeper knows what the night brings.
func _show_forecast() -> void:
	var weather: Weather = GameState.tonight_weather()
	_forecast_icon.texture = weather.icon if weather != null else null
	var weather_name: String = tr(weather.name_key) if weather != null else ""
	_forecast_text.text = tr("DAY_FORECAST") % weather_name


func _show_coins(coins: int) -> void:
	_coins.text = str(coins)


## Called again after a purchase, as a bigger tank changes how full it looks.
func _show_oil() -> void:
	_oil.setup(GameState.upgraded_balance())
	_oil.set_oil(GameState.oil)


func _accept_input() -> void:
	_light_lamp.mouse_filter = Control.MOUSE_FILTER_STOP


func _on_light_lamp_pressed() -> void:
	var night: NightSchedule = GameState.tonight()
	GameState.selected_night = night
	GameState.selected_weather = GameState.tonight_weather()
	lamp_lit.emit(night)
	if not night_scene.is_empty():
		get_tree().change_scene_to_file(night_scene)
