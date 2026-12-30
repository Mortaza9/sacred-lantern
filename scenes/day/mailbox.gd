class_name Mailbox
extends Control
## The mailbox over the day hub: the letters that have arrived, and one open to read.
## Which letters arrived and which were read lives in GameState; opening one saves the game
## through GameState.letter_read.

signal closed
signal letter_opened(letter: Letter)

## The envelope beside a letter still unread, and beside one already read.
@export var unread_icon: Texture2D
@export var read_icon: Texture2D

var _open_letter: Letter

@onready var _title: Label = $Center/Panel/Lines/Title
@onready var _empty: Label = $Center/Panel/Lines/Empty
@onready var _list: VBoxContainer = $Center/Panel/Lines/Scroll/Margin/List
@onready var _close: Button = $Center/Panel/Lines/Close
@onready var _reader: Control = $Reader
@onready var _sender: Label = $Reader/Center/Paper/Lines/Sender
@onready var _body: Label = $Reader/Center/Paper/Lines/Scroll/Body
@onready var _back: Button = $Reader/Center/Paper/Lines/Back
@onready var _back_guard: BackGuard = $BackGuard


func _ready() -> void:
	_apply_texts()
	_close.pressed.connect(close)
	_back.pressed.connect(close_letter)
	_back_guard.back_requested.connect(_on_back)
	_reader.hide()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()
		_fill_list()


## While the mailbox is open, Back closes the letter, then the mailbox, instead of leaving.
func open() -> void:
	_fill_list()
	_reader.hide()
	_back_guard.set_active(true)
	show()


func close() -> void:
	close_letter()
	_back_guard.set_active(false)
	hide()
	closed.emit()


func open_letter(letter: Letter) -> void:
	_open_letter = letter
	_sender.text = tr(letter.sender_key)
	_body.text = tr(letter.body_key)
	_reader.show()
	GameState.mark_letter_read(letter.id)
	AudioManager.play_letter_open()
	letter_opened.emit(letter)


func close_letter() -> void:
	_open_letter = null
	_reader.hide()
	_refresh_rows()


func is_reading() -> bool:
	return _reader.visible


func get_rows() -> Array[LetterRow]:
	var rows: Array[LetterRow] = []
	rows.assign(_list.get_children())
	return rows


func _apply_texts() -> void:
	_title.text = tr("UI_MAILBOX")
	_empty.text = tr("MAIL_EMPTY")
	_close.text = tr("UI_CLOSE")
	_back.text = tr("UI_BACK")
	if _open_letter != null:
		_sender.text = tr(_open_letter.sender_key)
		_body.text = tr(_open_letter.body_key)


## Newest first, so a letter that just came is at the top.
func _fill_list() -> void:
	for row: Node in _list.get_children():
		_list.remove_child(row)
		row.queue_free()
	var arrived: Array[Letter] = GameState.mailbox_letters()
	arrived.reverse()
	for letter: Letter in arrived:
		var row: LetterRow = LetterRow.new()
		row.unread_icon = unread_icon
		row.read_icon = read_icon
		_list.add_child(row)
		row.setup(letter, letter.id in GameState.letters_read)
		row.opened.connect(open_letter)
	_empty.visible = arrived.is_empty()


func _refresh_rows() -> void:
	for row: LetterRow in get_rows():
		row.show_state(row.letter.id in GameState.letters_read)


func _on_back() -> void:
	if is_reading():
		close_letter()
	else:
		close()
