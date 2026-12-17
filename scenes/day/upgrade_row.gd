class_name UpgradeRow
extends HBoxContainer
## One upgrade in the shop: its name, what it does, its level and a buy button.

signal buy_pressed(upgrade: Upgrade)

var upgrade: Upgrade

@onready var _name: Label = $Texts/Name
@onready var _effect: Label = $Texts/Effect
@onready var _level: Label = $Texts/Level
@onready var _buy: Button = $Buy


func _ready() -> void:
	_buy.pressed.connect(func() -> void: buy_pressed.emit(upgrade))


func setup(u: Upgrade) -> void:
	upgrade = u
	_apply_texts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and upgrade != null:
		_apply_texts()


func _apply_texts() -> void:
	_name.text = tr(upgrade.name_key)
	_effect.text = tr(upgrade.description_key)


## cost is -1 at the top level.
func show_state(level: int, cost: int, affordable: bool) -> void:
	_level.text = tr("SHOP_LEVEL") % [level, upgrade.max_level]
	if cost < 0:
		_buy.text = tr("SHOP_MAXED")
		_buy.disabled = true
	else:
		_buy.text = tr("SHOP_BUY") % cost
		_buy.disabled = not affordable


func get_buy_button() -> Button:
	return _buy
