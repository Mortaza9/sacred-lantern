class_name BackGuard
extends Node
## Catches Android's Back button for an overlay while it is open: Back then emits
## back_requested instead of leaving the game. Put it as a child of the overlay.

signal back_requested

## The tree's Back behaviour from before it was turned on, put back when it is turned off.
var _quit_on_go_back_before: bool = true
var _active: bool = false


func set_active(on: bool) -> void:
	if on == _active or not is_inside_tree():
		return
	_active = on
	if on:
		_quit_on_go_back_before = get_tree().quit_on_go_back
		get_tree().quit_on_go_back = false
	else:
		get_tree().quit_on_go_back = _quit_on_go_back_before


func is_active() -> bool:
	return _active


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _active:
		back_requested.emit()


func _exit_tree() -> void:
	set_active(false)
