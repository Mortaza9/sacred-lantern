class_name DayHub
extends Control
## The island by day: the day number, coins, driftwood and oil, the activities and
## "Light the lamp". The island art grows with the ships saved, and carries the decorations
## earned and, once it has come, the cat.
## Holds no state: it reads GameState and follows its signals.

signal lamp_lit(night: NightSchedule)

## Where "Light the lamp" goes. Empty stays here.
@export_file("*.tscn") var night_scene: String = ""

@onready var _day: Label = $SafeArea/Layout/Day
@onready var _ration: Label = $SafeArea/Layout/Ration
@onready var _forecast_icon: TextureRect = $SafeArea/Layout/Forecast/Icon
@onready var _forecast_text: Label = $SafeArea/Layout/Forecast/Text
@onready var _coins: Label = $SafeArea/Layout/TopBar/Coins/Amount
@onready var _driftwood_box: Control = $SafeArea/Layout/TopBar/Driftwood
@onready var _driftwood: Label = $SafeArea/Layout/TopBar/Driftwood/Amount
@onready var _oil: OilGauge = $SafeArea/Layout/TopBar/Oil
@onready var _shop_button: Button = $SafeArea/Layout/Activities/Shop
@onready var _repairs_button: Button = $SafeArea/Layout/Activities/Repairs
@onready var _mailbox_button: Button = $SafeArea/Layout/Activities/Mailbox
@onready var _light_lamp: Button = $SafeArea/Layout/LightLamp
@onready var _shop: Shop = $Shop
@onready var _mailbox: Mailbox = $Mailbox
@onready var _repairs: Repairs = $Repairs
@onready var _settings_button: Button = $SafeArea/Layout/TopBar/Settings
@onready var _settings: SettingsScreen = $SettingsScreen
@onready var _event_card: EventCard = $EventCard
@onready var _island: TextureRect = $Island
@onready var _decorations: Control = $Island/Decorations
@onready var _cat: Cat = $Island/Cat
@onready var _island_grew: Label = $SafeArea/Layout/IslandInfo/Lines/Grew
@onready var _island_caption: Label = $SafeArea/Layout/IslandInfo/Lines/Caption


func _ready() -> void:
	_apply_texts()
	AudioManager.set_day_ambience(true)
	_shop.hide()
	_mailbox.hide()
	_repairs.hide()
	_settings.hide()
	_event_card.hide()
	_show_island()
	_settings_button.pressed.connect(_settings.open)
	_shop_button.pressed.connect(_shop.open)
	_mailbox_button.pressed.connect(_mailbox.open)
	_repairs_button.pressed.connect(_repairs.open)
	GameState.damage_changed.connect(_show_repairs_count)
	GameState.letter_read.connect(_show_mailbox_count.unbind(1))
	_light_lamp.pressed.connect(_on_light_lamp_pressed)
	_show_coins(GameState.coins)
	_show_driftwood(GameState.driftwood)
	_show_oil()
	GameState.coins_changed.connect(_show_coins)
	GameState.driftwood_changed.connect(_show_driftwood)
	GameState.oil_changed.connect(_show_oil.unbind(1))
	GameState.purchase_made.connect(_show_oil)
	# The tap that closed the results card must not light the lamp straight away.
	_light_lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_card.set_input_enabled(false)
	_show_event_card()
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
	_driftwood_box.tooltip_text = tr("DAY_DRIFTWOOD")
	_show_repairs_count()
	_show_mailbox_count()
	_light_lamp.text = tr("UI_LIGHT_THE_LAMP")
	_show_island_texts()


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


## The repairs button says how many parts wait to be fixed.
func _show_repairs_count() -> void:
	var damaged: int = GameState.damaged_repair_parts().size()
	_repairs_button.text = tr("UI_REPAIRS_COUNT") % damaged if damaged > 0 else tr("UI_REPAIRS")


## Tonight's weather, so the keeper knows what the night brings.
func _show_forecast() -> void:
	var weather: Weather = GameState.tonight_weather()
	_forecast_icon.texture = weather.icon if weather != null else null
	var weather_name: String = tr(weather.name_key) if weather != null else ""
	_forecast_text.text = tr("DAY_FORECAST") % weather_name


## The island at its stage, with the decorations earned and the cat once it has come.
func _show_island() -> void:
	var stage: IslandStage = GameState.island_stage()
	if stage != null and stage.texture != null:
		_island.texture = stage.texture
	for child: Node in _decorations.get_children():
		child.queue_free()
	for decoration: Decoration in GameState.owned_decorations():
		_decorations.add_child(_decoration_art(decoration))
	_cat.visible = GameState.pet_unlocked


## A decoration standing with the bottom middle of its art on its anchor.
func _decoration_art(decoration: Decoration) -> TextureRect:
	var art := TextureRect.new()
	art.name = decoration.id
	art.texture = decoration.texture
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_preset(Control.PRESET_TOP_LEFT)
	art.anchor_left = decoration.anchor.x
	art.anchor_right = decoration.anchor.x
	art.anchor_top = decoration.anchor.y
	art.anchor_bottom = decoration.anchor.y
	var art_size: Vector2 = (
		decoration.texture.get_size() if decoration.texture != null else Vector2.ZERO
	)
	art.offset_left = -art_size.x * 0.5
	art.offset_right = art_size.x * 0.5
	art.offset_top = -art_size.y
	art.offset_bottom = 0.0
	art.accessibility_name = tr(decoration.name_key)
	return art


## How far the island is from its next stage (or its stage at the top), and a line the day
## after a night that made it grow.
func _show_island_texts() -> void:
	var stage: IslandStage = GameState.island_stage()
	var ships_saved: int = GameState.ships_saved_total
	var next: IslandStage = IslandRules.next_stage(GameState.island_stages, ships_saved)
	if next != null:
		var ships: int = IslandRules.ships_to_next(GameState.island_stages, ships_saved)
		if ships == 1:
			_island_caption.text = tr("DAY_ISLAND_NEXT_ONE") % tr(next.name_key)
		else:
			_island_caption.text = tr("DAY_ISLAND_NEXT") % [ships, tr(next.name_key)]
	else:
		_island_caption.text = tr(stage.name_key) if stage != null else ""
	var grew: bool = stage != null and GameState.stage_grew_last_night()
	_island_grew.visible = grew
	_island_grew.text = tr("DAY_ISLAND_GREW") % tr(stage.name_key) if grew else ""


func _show_coins(coins: int) -> void:
	_coins.text = str(coins)


func _show_driftwood(driftwood: int) -> void:
	_driftwood.text = str(driftwood)


## Called again after a purchase, as a bigger tank changes how full it looks.
func _show_oil() -> void:
	_oil.setup(GameState.upgraded_balance())
	_oil.set_oil(GameState.oil)


func _accept_input() -> void:
	_light_lamp.mouse_filter = Control.MOUSE_FILTER_STOP
	_event_card.set_input_enabled(true)


## A day that starts with an event shows its card once, over everything else.
func _show_event_card() -> void:
	if not GameState.event_card_due():
		return
	_event_card.open(GameState.today_event())
	GameState.mark_event_card_shown()


func _on_light_lamp_pressed() -> void:
	var night: NightSchedule = GameState.tonight()
	GameState.selected_night = night
	GameState.selected_weather = GameState.tonight_weather()
	lamp_lit.emit(night)
	if not night_scene.is_empty():
		get_tree().change_scene_to_file(night_scene)
