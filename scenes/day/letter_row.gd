class_name LetterRow
extends Button
## One letter in the mailbox list, drawn as an envelope: who sent it, and a sealed envelope
## and a mark while it is unread.

signal opened(letter: Letter)

var letter: Letter
var unread_icon: Texture2D
var read_icon: Texture2D


func _ready() -> void:
	custom_minimum_size = Vector2(0.0, 150.0)
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	theme_type_variation = &"LetterRow"
	# Opening a letter plays its rustle instead of the tap.
	add_to_group(AudioManager.QUIET_BUTTON_GROUP)
	# Long senders, in French above all, wrap onto a second line instead of overflowing.
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pressed.connect(func() -> void: opened.emit(letter))


func setup(shown: Letter, is_read: bool) -> void:
	letter = shown
	name = "Letter_%s" % shown.id
	show_state(is_read)


func show_state(is_read: bool) -> void:
	var sender: String = tr(letter.sender_key)
	text = sender if is_read else tr("MAIL_UNREAD") % sender
	icon = read_icon if is_read else unread_icon
