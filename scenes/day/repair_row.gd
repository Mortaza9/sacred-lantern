class_name RepairRow
extends HBoxContainer
## One damaged part on the repairs screen: its name, what the damage does and a fix button
## with its price in coins and driftwood.

signal repair_pressed(part: RepairPart)

var part: RepairPart

@onready var _name: Label = $Texts/Name
@onready var _effect: Label = $Texts/Effect
@onready var _fix: Button = $Fix


func _ready() -> void:
	_fix.pressed.connect(func() -> void: repair_pressed.emit(part))


func setup(p: RepairPart) -> void:
	part = p
	_apply_texts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and part != null:
		_apply_texts()


func _apply_texts() -> void:
	_name.text = tr(part.name_key)
	_effect.text = tr(part.description_key)
	_fix.text = tr("REPAIR_FIX") % [part.coin_cost, part.driftwood_cost]


func show_state(affordable: bool) -> void:
	_fix.disabled = not affordable


func get_fix_button() -> Button:
	return _fix
