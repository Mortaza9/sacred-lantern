class_name NightHud
extends CanvasLayer
## The night screen's overlay: the oil gauge at the top left, this night's coins at the top
## right and, once bought, the fog horn button at the bottom right, inside the safe area.
## Only the horn button takes input, so every other touch reaches the lighthouse.

## The keeper pressed the fog horn button, with any finger.
signal horn_pressed

@onready var _amount: Label = $Root/SafeArea/Coins/Amount
@onready var _oil: OilGauge = $Root/SafeArea/Oil
@onready var _horn: HornButton = $Root/SafeArea/Horn


func _ready() -> void:
	_oil.setup(GameState.upgraded_balance())
	_oil.set_oil(GameState.oil)
	GameState.oil_changed.connect(_oil.set_oil)
	GameState.phase_changed.connect(_on_phase_changed)
	_horn.visible = false
	_horn.pressed.connect(horn_pressed.emit)


func set_coins(coins: int) -> void:
	_amount.text = str(coins)


## Shows the horn button only while the keeper has the horn: it is hidden until bought.
func show_horn(owned: bool) -> void:
	_horn.visible = owned


## Dims the horn button once tonight's blasts are used up.
func set_horn_spent(spent: bool) -> void:
	_horn.set_spent(spent)


## Once the night is over the gauge keeps what the night left, under the results card, and
## does not fill with the next dawn's oil.
func _on_phase_changed(phase: GameState.Phase) -> void:
	if phase == GameState.Phase.DAY and GameState.oil_changed.is_connected(_oil.set_oil):
		GameState.oil_changed.disconnect(_oil.set_oil)
