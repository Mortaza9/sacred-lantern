class_name Decoration
extends Resource
## A keepsake earned for the island (from an event or a sighting), shown on the day hub's
## island art. Create one .tres per decoration in data/decorations/; GameState.decorations
## holds the ids earned. Decorations are only for looks: they never change play.

@export var id: String = ""
@export var name_key: String = ""
## Smooth vector art, imported at the size it is shown.
@export var texture: Texture2D
## Where the bottom centre of the art stands, as a share of the island art's size, so
## (0.5, 1.0) is the middle of its bottom edge. Chosen to look right on every island stage.
@export var anchor: Vector2 = Vector2(0.5, 1.0)
