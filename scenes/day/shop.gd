class_name Shop
extends Control
## The shop over the day hub: buy oil and upgrades. Everything it shows and changes lives in
## GameState; buying saves the game through GameState.purchase_made.

signal closed

const UPGRADE_ROW_SCENE: PackedScene = preload("res://scenes/day/upgrade_row.tscn")

## The tree's Back behaviour from before the shop opened, put back when it closes.
var _quit_on_go_back_before: bool = true
var _holding_back: bool = false

@onready var _title: Label = $Center/Panel/Lines/Title
@onready var _oil_level: Label = $Center/Panel/Lines/OilLevel
@onready var _buy_step: Button = $Center/Panel/Lines/OilButtons/BuyStep
@onready var _fill_tank: Button = $Center/Panel/Lines/OilButtons/FillTank
@onready var _rows: VBoxContainer = $Center/Panel/Lines/Scroll/Margin/Upgrades
@onready var _close: Button = $Center/Panel/Lines/Close


func _ready() -> void:
	_apply_texts()
	_close.pressed.connect(close)
	_buy_step.pressed.connect(_on_buy_step_pressed)
	_fill_tank.pressed.connect(_on_fill_tank_pressed)
	for u: Upgrade in GameState.upgrades:
		var row: UpgradeRow = UPGRADE_ROW_SCENE.instantiate()
		_rows.add_child(row)
		row.setup(u)
		row.buy_pressed.connect(_on_buy_upgrade)
	GameState.coins_changed.connect(_refresh.unbind(1))
	GameState.oil_changed.connect(_refresh.unbind(1))
	GameState.driftwood_changed.connect(_refresh.unbind(1))
	GameState.purchase_made.connect(_refresh)
	GameState.purchase_made.connect(_on_purchase_made)
	_refresh()


## While the shop is open, Back closes it instead of leaving the game.
func open() -> void:
	_refresh()
	_hold_back(true)
	show()


func close() -> void:
	_hold_back(false)
	hide()
	closed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		close()
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()
		_refresh()


func _apply_texts() -> void:
	_title.text = tr("SHOP_TITLE")
	_close.text = tr("UI_CLOSE")


func _exit_tree() -> void:
	_hold_back(false)


## Turns Back-quits-the-game off while the shop is open, and back to how it was after.
func _hold_back(hold: bool) -> void:
	if hold == _holding_back:
		return
	_holding_back = hold
	if hold:
		_quit_on_go_back_before = get_tree().quit_on_go_back
		get_tree().quit_on_go_back = false
	else:
		get_tree().quit_on_go_back = _quit_on_go_back_before


func get_rows() -> Array[UpgradeRow]:
	var rows: Array[UpgradeRow] = []
	rows.assign(_rows.get_children())
	return rows


func _refresh() -> void:
	var tank: float = GameState.tank_size()
	_oil_level.text = tr("SHOP_OIL_LEVEL") % [floori(GameState.oil), roundi(tank)]
	var step: float = minf(GameState.balance.oil_buy_step_units, GameState.tank_space())
	var step_cost: int = EconomyRules.oil_cost(step, GameState.balance)
	var fill_cost: int = GameState.fill_tank_cost()
	var full: bool = GameState.tank_space() <= 0.0
	_buy_step.text = tr("SHOP_TANK_FULL") if full else tr("SHOP_BUY_OIL") % [ceili(step), step_cost]
	_buy_step.disabled = full or step_cost > GameState.coins
	_fill_tank.text = tr("SHOP_TANK_FULL") if full else tr("SHOP_FILL_TANK") % fill_cost
	_fill_tank.disabled = full or fill_cost > GameState.coins
	for row: UpgradeRow in get_rows():
		var level: int = GameState.get_upgrade_level(row.upgrade.id)
		var cost: int = GameState.upgrade_price(row.upgrade)
		var wood: int = EconomyRules.upgrade_driftwood_cost(row.upgrade, level)
		var affordable: bool = GameState.can_buy_upgrade(row.upgrade)
		row.show_state(level, cost, wood, affordable, GameState.sale_ratio(row.upgrade))


func _on_buy_step_pressed() -> void:
	GameState.buy_oil(GameState.balance.oil_buy_step_units)


func _on_fill_tank_pressed() -> void:
	GameState.buy_oil(GameState.tank_space())


func _on_buy_upgrade(u: Upgrade) -> void:
	GameState.buy_upgrade(u)


## Through the shop, so the connection goes when the shop does.
func _on_purchase_made() -> void:
	AudioManager.play_coin()
