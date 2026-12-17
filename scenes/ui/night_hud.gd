class_name NightHud
extends CanvasLayer
## The night screen's overlay: the oil gauge at the top left and this night's coins at the top
## right, inside the safe area. No control here takes input, so every touch reaches the lighthouse.

@onready var _amount: Label = $Root/SafeArea/Coins/Amount
@onready var _oil: OilGauge = $Root/SafeArea/Oil


func _ready() -> void:
	_oil.setup(GameState.upgraded_balance())
	_oil.set_oil(GameState.oil)
	GameState.oil_changed.connect(_oil.set_oil)
	GameState.phase_changed.connect(_on_phase_changed)


func set_coins(coins: int) -> void:
	_amount.text = str(coins)


## Once the night is over the gauge keeps what the night left, under the results card, and
## does not fill with the next dawn's oil.
func _on_phase_changed(phase: GameState.Phase) -> void:
	if phase == GameState.Phase.DAY and GameState.oil_changed.is_connected(_oil.set_oil):
		GameState.oil_changed.disconnect(_oil.set_oil)
