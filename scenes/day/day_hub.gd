class_name DayHub
extends Control
## The island by day: the day number, coins and oil, the activities and "Light the lamp".
## Holds no state: it reads GameState and follows its signals.

signal lamp_lit(night: NightSchedule)

## Where "Light the lamp" goes. Empty stays here.
@export_file("*.tscn") var night_scene: String = ""

@onready var _day: Label = $SafeArea/Layout/Day
@onready var _ration: Label = $SafeArea/Layout/Ration
@onready var _coins: Label = $SafeArea/Layout/TopBar/Coins/Amount
@onready var _oil: OilGauge = $SafeArea/Layout/TopBar/Oil
@onready var _shop_button: Button = $SafeArea/Layout/Activities/Shop
@onready var _repairs_button: Button = $SafeArea/Layout/Activities/Repairs
@onready var _mailbox_button: Button = $SafeArea/Layout/Activities/Mailbox
@onready var _light_lamp: Button = $SafeArea/Layout/LightLamp
@onready var _shop: Shop = $Shop


func _ready() -> void:
	_day.text = tr("DAY_TITLE") % GameState.day
	_ration.text = _ration_text()
	_shop_button.text = tr("UI_SHOP")
	_repairs_button.text = tr("UI_REPAIRS")
	_mailbox_button.text = tr("UI_MAILBOX")
	_light_lamp.text = tr("UI_LIGHT_THE_LAMP")
	# Repairs and the mailbox open in later milestones.
	_repairs_button.disabled = true
	_mailbox_button.disabled = true
	_shop.hide()
	_shop_button.pressed.connect(_shop.open)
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


func _ration_text() -> String:
	if GameState.last_ration > 0.0:
		return tr("DAY_RATION") % roundi(GameState.last_ration)
	if GameState.tank_space() <= 0.0:
		return tr("DAY_NO_RATION")
	return ""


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
	lamp_lit.emit(night)
	if not night_scene.is_empty():
		get_tree().change_scene_to_file(night_scene)
