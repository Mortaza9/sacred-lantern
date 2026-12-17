class_name Letter
extends Resource
## One letter from a sailor. Create one .tres per letter in data/letters/.

@export var id: String = ""
@export var sender_key: String = ""
@export var body_key: String = ""  ## Translation key; text lives in translations.csv
@export var thread: String = ""  ## fisherman, captain, previous_keeper, wreck
## "<counter>:<N>": arrives once the counter reaches N. Counters: day, ships_saved, wrecks
## (see LetterRules).
@export var unlock_condition: String = ""
## Where the mailbox lists it among arrived letters: lowest first.
@export var sort_order: int = 0
