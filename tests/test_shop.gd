extends GutTest
## Tests for the shop: buying oil and upgrades, and buttons that refuse what cannot be bought.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const SHOP_SCENE: PackedScene = preload("res://scenes/day/shop.tscn")

var _locale: String
var _shipped_balance: Balance
var _shipped_upgrades: Array[Upgrade] = []


func before_all() -> void:
	_locale = TranslationServer.get_locale()


func before_each() -> void:
	_shipped_balance = GameState.balance
	_shipped_upgrades = GameState.upgrades.duplicate()
	GameState.balance = BALANCE
	GameState.upgrades.assign([_upgrade("lens", "beam_angle_deg", [80, 200]) as Upgrade])
	GameState.from_dict({})


func after_each() -> void:
	TranslationServer.set_locale(_locale)
	GameState.balance = _shipped_balance
	GameState.upgrades.assign(_shipped_upgrades)
	GameState.from_dict({})


func _upgrade(id: String, stat: String, costs: Array[int]) -> Upgrade:
	var u: Upgrade = Upgrade.new()
	u.id = id
	u.name_key = "UPGRADE_WIDER_LENS"
	u.description_key = "UPGRADE_WIDER_LENS_DESC"
	u.max_level = costs.size()
	u.coin_costs = costs
	u.stat = stat
	u.value_per_level = 7.0
	return u


func _add_shop() -> Shop:
	var shop: Shop = SHOP_SCENE.instantiate()
	add_child_autofree(shop)
	return shop


func _button(shop: Shop, name: String) -> Button:
	return shop.get_node("Center/Panel/Lines/OilButtons/" + name)


func test_one_row_per_upgrade() -> void:
	var shop: Shop = _add_shop()
	assert_eq(shop.get_rows().size(), 1)
	assert_same(shop.get_rows()[0].upgrade, GameState.upgrades[0])


func test_a_full_tank_cannot_be_topped_up() -> void:
	TranslationServer.set_locale("en")
	var shop: Shop = _add_shop()
	assert_true(_button(shop, "BuyStep").disabled)
	assert_true(_button(shop, "FillTank").disabled)
	assert_eq(_button(shop, "BuyStep").text, "Tank full")


func test_buying_oil_spends_coins_and_refreshes() -> void:
	TranslationServer.set_locale("en")
	GameState.from_dict({"coins": 100, "oil": 40.0})
	var shop: Shop = _add_shop()
	assert_eq(_button(shop, "BuyStep").text, "+10 oil · 10 coins")
	assert_eq(_button(shop, "FillTank").text, "Fill the tank · 35 coins")
	_button(shop, "BuyStep").pressed.emit()
	assert_eq(GameState.oil, 50.0)
	assert_eq(GameState.coins, 90)
	assert_eq((shop.get_node("Center/Panel/Lines/OilLevel") as Label).text, "Oil: 50 / 75")
	_button(shop, "FillTank").pressed.emit()
	assert_eq(GameState.oil, BALANCE.tank_size)
	assert_eq(GameState.coins, 65)
	assert_true(_button(shop, "FillTank").disabled)


func test_oil_buttons_refuse_when_too_poor() -> void:
	GameState.from_dict({"coins": 5, "oil": 10.0})
	var shop: Shop = _add_shop()
	assert_true(_button(shop, "BuyStep").disabled)
	assert_true(_button(shop, "FillTank").disabled)


func test_upgrade_row_buys_levels_until_maxed() -> void:
	TranslationServer.set_locale("en")
	GameState.from_dict({"coins": 300})
	var shop: Shop = _add_shop()
	var row: UpgradeRow = shop.get_rows()[0]
	var buy: Button = row.get_buy_button()
	assert_eq(buy.text, "Buy · 80")
	assert_gte(buy.custom_minimum_size.y, 144.0)
	buy.pressed.emit()
	assert_eq(GameState.get_upgrade_level("lens"), 1)
	assert_eq(GameState.coins, 220)
	assert_eq(buy.text, "Buy · 200")
	buy.pressed.emit()
	assert_eq(GameState.get_upgrade_level("lens"), 2)
	assert_eq(buy.text, "Maxed")
	assert_true(buy.disabled)


func test_upgrade_row_refuses_when_too_poor() -> void:
	GameState.from_dict({"coins": 79})
	var shop: Shop = _add_shop()
	assert_true(shop.get_rows()[0].get_buy_button().disabled)


func test_texts_are_translated() -> void:
	TranslationServer.set_locale("fr")
	var shop: Shop = _add_shop()
	assert_eq((shop.get_node("Center/Panel/Lines/Title") as Label).text, "Boutique")
	assert_eq((shop.get_node("Center/Panel/Lines/Close") as Button).text, "Fermer")
	assert_eq((shop.get_rows()[0].get_node("Texts/Name") as Label).text, "Lentille plus large")


func test_back_closes_the_open_shop_instead_of_quitting() -> void:
	var before: bool = get_tree().quit_on_go_back
	get_tree().quit_on_go_back = true
	var shop: Shop = _add_shop()
	shop.hide()
	shop.open()
	assert_false(get_tree().quit_on_go_back)
	shop._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false(shop.visible)
	assert_true(get_tree().quit_on_go_back)
	get_tree().quit_on_go_back = before


func test_buying_the_last_sliver_never_leaves_free_oil() -> void:
	GameState.from_dict({"coins": 100, "oil": 75.0 - 0.003})
	assert_eq(GameState.tank_space(), 0.0)
	var shop: Shop = _add_shop()
	assert_true(_button(shop, "BuyStep").disabled)
	assert_false(GameState.buy_oil(10.0))
	assert_eq(GameState.coins, 100)
