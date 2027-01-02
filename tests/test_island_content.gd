extends GutTest
## Checks the shipped island stages (data/island) and decorations (data/decorations) against
## the rules any of them must follow: ids matching their files, art that exists (every stage
## the same size, so the island does not jump when it grows), anchors on the art and
## translated names. Which ship counts the stages need is checked in test_spec_values.gd.

const ISLAND_DIR: String = "res://data/island"
const DECORATIONS_DIR: String = "res://data/decorations"
const SHIPS_DIR: String = "res://data/ships"
const EVENTS_DIR: String = "res://data/events"
const TRANSLATIONS_PATH: String = "res://localization/translations.csv"

var _stages: Array[IslandStage] = []
var _decorations: Array[Decoration] = []
## Translation key -> [en, fr].
var _texts: Dictionary = {}


func before_all() -> void:
	_stages.assign(ContentLoader.load_all(ISLAND_DIR))
	_decorations.assign(ContentLoader.load_all(DECORATIONS_DIR))
	var file: FileAccess = FileAccess.open(TRANSLATIONS_PATH, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			_texts[row[0]] = [row[1], row[2]]


func _assert_translated(owner: String, key: String) -> void:
	assert_true(_texts.has(key), "%s: missing key %s" % [owner, key])
	if _texts.has(key):
		assert_ne(String(_texts[key][0]).strip_edges(), "", "%s en" % key)
		assert_ne(String(_texts[key][1]).strip_edges(), "", "%s fr" % key)


func test_every_resource_is_a_stage_or_a_decoration() -> void:
	assert_false(_stages.is_empty())
	assert_false(_decorations.is_empty())
	for res: Resource in ContentLoader.load_all(ISLAND_DIR):
		assert_true(res is IslandStage, "%s is not an IslandStage" % res.resource_path)
	for res: Resource in ContentLoader.load_all(DECORATIONS_DIR):
		assert_true(res is Decoration, "%s is not a Decoration" % res.resource_path)


func test_ids_match_the_file_names() -> void:
	for stage: IslandStage in _stages:
		assert_eq(stage.id, stage.resource_path.get_file().get_basename(), stage.resource_path)
	for item: Decoration in _decorations:
		assert_eq(item.id, item.resource_path.get_file().get_basename(), item.resource_path)


func test_the_first_stage_needs_no_ships_and_no_two_stages_need_the_same() -> void:
	var needed: Array[int] = []
	for stage: IslandStage in _stages:
		assert_false(stage.ships_saved_needed in needed, "%s shares its count" % stage.id)
		needed.append(stage.ships_saved_needed)
	assert_has(needed, 0, "a new game's island has a stage")
	assert_eq(needed.min(), 0)


func test_every_stage_has_art_of_the_same_size() -> void:
	var first: Vector2 = (
		_stages[0].texture.get_size() if _stages[0].texture != null else Vector2.ZERO
	)
	assert_gt(first.x, 0.0)
	for stage: IslandStage in _stages:
		assert_not_null(stage.texture, stage.id)
		if stage.texture != null:
			assert_eq(stage.texture.get_size(), first, "%s keeps the framing" % stage.id)


func test_every_decoration_has_art_anchored_on_the_island() -> void:
	for item: Decoration in _decorations:
		assert_not_null(item.texture, item.id)
		assert_between(item.anchor.x, 0.0, 1.0, "%s anchor x" % item.id)
		assert_between(item.anchor.y, 0.0, 1.0, "%s anchor y" % item.id)


func test_every_name_is_translated_in_english_and_french() -> void:
	for stage: IslandStage in _stages:
		_assert_translated(stage.id, stage.name_key)
	for item: Decoration in _decorations:
		_assert_translated(item.id, item.name_key)


func test_every_decoration_a_ship_or_event_leaves_exists() -> void:
	var ids: Array[String] = []
	for item: Decoration in _decorations:
		ids.append(item.id)
	for res: Resource in ContentLoader.load_all(SHIPS_DIR):
		var ship: ShipType = res as ShipType
		if ship != null and not ship.sighting_decoration.is_empty():
			assert_has(ids, ship.sighting_decoration, ship.resource_path)
	for res: Resource in ContentLoader.load_all(EVENTS_DIR):
		var event: GameEvent = res as GameEvent
		if event != null and not event.decoration_id.is_empty():
			assert_has(ids, event.decoration_id, event.resource_path)


func test_game_state_loads_the_stages_in_order_and_every_decoration() -> void:
	assert_eq(GameState.island_stages.size(), _stages.size())
	for i: int in range(1, GameState.island_stages.size()):
		var before: IslandStage = GameState.island_stages[i - 1]
		assert_lt(before.ships_saved_needed, GameState.island_stages[i].ships_saved_needed)
	assert_eq(GameState.decoration_items.size(), _decorations.size())
