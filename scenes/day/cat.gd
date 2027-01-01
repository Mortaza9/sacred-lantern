class_name Cat
extends Control
## The stray cat that came to stay, sitting on the day hub's island. A cut-out figure (body,
## head, eyes, tail) with a gentle idle loop. Tapping it pets it: a happy hop, a purr and a
## light vibration. Only for fun: petting never changes any game state.
## Like the fog horn button it answers a touch from any finger.

## The cat was petted.
signal petted

const IDLE: StringName = &"idle"
const PET: StringName = &"pet"

## The purr played when it is petted.
@export var purr: AudioStream

@onready var _animation: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_translate()
	_animation.animation_finished.connect(_on_animation_finished)
	_update_idle()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_translate()
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		_update_idle()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			pet()
		accept_event()
	elif event is InputEventMouseButton:
		# Where touches come from the mouse, or the mouse from touches, the touch has it.
		var mouse_only: bool = (
			not Input.is_emulating_touch_from_mouse() and not Input.is_emulating_mouse_from_touch()
		)
		var button: InputEventMouseButton = event as InputEventMouseButton
		if mouse_only and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			pet()
		accept_event()


## Pets the cat: it closes its eyes, hops and purrs, then goes back to sitting.
func pet() -> void:
	_animation.stop()
	_animation.play(PET)
	AudioManager.play_sfx(purr)
	AudioManager.vibrate(GameState.balance.vibrate_safe_ms)
	petted.emit()


func is_being_petted() -> bool:
	return _animation.current_animation == PET


func is_idling() -> bool:
	return _animation.is_playing() and _animation.current_animation == IDLE


func _on_animation_finished(animation: StringName) -> void:
	if animation == PET:
		_update_idle()


## The idle loop plays only while the cat shows, so a hidden cat costs nothing each frame.
func _update_idle() -> void:
	if not is_visible_in_tree():
		_animation.stop()
	elif not _animation.is_playing():
		_animation.play(IDLE)


func _translate() -> void:
	tooltip_text = tr("CAT_PET")
	accessibility_name = tr("CAT_PET")
