class_name Letter
extends Resource
## One letter from a sailor. Create one .tres per letter in data/letters/.

@export var id: String = ""
@export var sender_key: String = ""
@export var body_key: String = ""  ## Translation key; text lives in translations.csv
@export var thread: String = ""  ## fisherman, captain, previous_keeper, wreck
@export var unlock_condition: String = ""  ## e.g. ships_saved:10, first_fog, day:40
