class_name ShipLook
extends Resource
## How a ship type is built in 3D. "Along" values are fractions of half the hull length (bow
## is +1), "across" of half the width, and heights of the width.

## NONE is an open boat with nothing built on deck.
enum Cabin { WHEELHOUSE, BRIDGE, NONE }

@export_group("Hull")
## Outline as (along, across) points around the hull.
@export var hull_outline: PackedVector2Array = PackedVector2Array(
	[
		Vector2(1.0, 0.0),
		Vector2(0.65, -0.65),
		Vector2(0.2, -1.0),
		Vector2(-0.75, -0.95),
		Vector2(-1.0, -0.6),
		Vector2(-1.0, 0.6),
		Vector2(-0.75, 0.95),
		Vector2(0.2, 1.0),
		Vector2(0.65, 0.65),
	]
)
@export var hull_color: Color = Color(0.62, 0.2, 0.16)
@export var trim_color: Color = Color(0.94, 0.9, 0.82)
@export var deck_color: Color = Color(0.68, 0.52, 0.34)
## Height of the deck above the water.
@export var freeboard_ratio: float = 0.34

@export_group("Cabin")
@export var cabin: Cabin = Cabin.WHEELHOUSE
@export var cabin_along: float = -0.35
## Length as a fraction of the hull length, then height and width as fractions of the width.
@export var cabin_size_ratio: Vector3 = Vector3(0.28, 0.42, 0.6)
@export var cabin_color: Color = Color(0.92, 0.9, 0.85)
@export var roof_color: Color = Color(0.2, 0.42, 0.52)
@export var window_color: Color = Color(1.0, 0.82, 0.46)
## A passenger deck on top of a wheelhouse cabin, both with a long row of lit windows.
@export var upper_deck: bool = false
@export var has_funnel: bool = false
@export var funnel_color: Color = Color(0.86, 0.33, 0.2)

@export_group("Rigging")
@export var mast_along: PackedFloat32Array = PackedFloat32Array()
@export var mast_height_ratio: float = 1.3
@export var has_boom: bool = false
## Sails on each mast. With a boom, one sail runs fore and aft from the mast to the boom;
## without, this many square sails hang one above the other.
@export var sail_count: int = 0
@export var sail_color: Color = Color(0.92, 0.88, 0.78)

@export_group("Cargo")
## Containers along, across and high. Any zero means none.
@export var container_stack: Vector3i = Vector3i.ZERO
## Where the containers start and end, along the hull.
@export var container_span: Vector2 = Vector2(-0.3, 0.7)
@export var container_colors: PackedColorArray = PackedColorArray()
@export var crate_count: int = 0
@export var has_net: bool = false

@export_group("Lights")
## Lanterns as (along, height above the deck, across).
@export var lanterns: PackedVector3Array = PackedVector3Array([Vector3(-0.2, 0.6, 0.0)])
@export var has_nav_lights: bool = false
## Tints the lanterns and their halos. White keeps the night's lamp colour; a darker or more
## see-through tint makes a dimmer lantern.
@export var lantern_color: Color = Color.WHITE

@export_group("Spirit")
## Drawn pale and see-through, with tattered sails (art/shaders/ghost.gdshader).
@export var ghostly: bool = false
## Played once when the keeper sights this visitor in the beam. Null plays nothing.
@export var sighted_sound: AudioStream
