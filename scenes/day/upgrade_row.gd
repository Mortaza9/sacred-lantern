class_name UpgradeRow
extends HBoxContainer
## One upgrade in the shop: its name, what it does, its level and a buy button with its price
## in coins, and driftwood for the upgrades that need some.

signal buy_pressed(upgrade: Upgrade)

var upgrade: Upgrade

@onready var _name: Label = $Texts/Name
@onready var _effect: Label = $Texts/Effect
@onready var _level: Label = $Texts/Level
@onready var _sale: Control = $Texts/Sale
@onready var _sale_text: Label = $Texts/Sale/Text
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


## cost is -1 at the top level. wood_cost is the driftwood the next level needs, 0 for none.
## sale_ratio is the share today's sale takes off cost, which is already the sale price; 0
## hides the sale badge.
func show_state(
	level: int, cost: int, wood_cost: int, affordable: bool, sale_ratio: float = 0.0
) -> void:
	_level.text = tr("SHOP_LEVEL") % [level, upgrade.max_level]
	_sale.visible = sale_ratio > 0.0 and cost >= 0
	_sale_text.text = tr("SHOP_SALE") % roundi(sale_ratio * 100.0)
	if cost < 0:
		_buy.text = tr("SHOP_MAXED")
		_buy.disabled = true
		return
	if wood_cost > 0:
		_buy.text = tr("SHOP_BUY_WITH_WOOD") % [cost, wood_cost]
	else:
		_buy.text = tr("SHOP_BUY") % cost
	_buy.disabled = not affordable


func get_buy_button() -> Button:
	return _buy


func is_sale_shown() -> bool:
	return _sale.visible
