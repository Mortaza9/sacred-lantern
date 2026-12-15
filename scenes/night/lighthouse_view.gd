class_name LighthouseView
extends Node3D
## The lighthouse, its island with surf around it, and the glow of the lamp.

var _projection: SeaProjection
var _lamp_px: Vector2
var _tower: MeshInstance3D
var _glass: MeshInstance3D
var _glow: MeshInstance3D
var _light: OmniLight3D


## lamp_px is where the lamp shows. island is its outline around the lamp. The tower and lamp
## are placed by fit(), once the camera is known.
func setup(projection: SeaProjection, lamp_px: Vector2, island: PackedVector2Array) -> void:
	_projection = projection
	_lamp_px = lamp_px
	var look: Visuals = projection.visuals
	var land: MeshInstance3D = _add_mesh(SceneryMeshBuilder.island(island, look))
	land.transform = Transform3D(projection.footprint_basis(), projection.to_world(lamp_px))
	_add_surf(projection, lamp_px, island)
	_tower = _add_mesh(SceneryMeshBuilder.tower(look, look.tower_height_px))
	_glass = _add_mesh(SceneryMeshBuilder.lamp_glass(look, look.tower_height_px))
	_glow = NightMaterials.glow_quad(look.lamp_color, projection.units(look.lamp_glow_size_px))
	add_child(_glow)
	_light = OmniLight3D.new()
	_light.light_color = look.lamp_color
	_light.light_energy = look.lamp_light_energy
	_light.omni_range = projection.units(look.lamp_light_range_px)
	add_child(_light)
	set_lamp_on(true)


## Stands the tower where its lamp shows over the lamp's point, seen by this camera. Its foot
## is a little nearer the camera than the lamp's point, as the lamp is up high.
func fit(camera: NightCamera) -> void:
	var look: Visuals = _projection.visuals
	var height: float = look.tower_height_px
	var foot: Vector2 = camera.foot_under(_lamp_px, height)
	_tower.transform = Transform3D(
		_projection.model_basis(Vector2.RIGHT), _projection.to_world(foot)
	)
	_glass.transform = _tower.transform
	# In front of the lamp room, so the glass does not hide the glow or block the light.
	var head: Vector3 = _projection.to_world(foot, height)
	var towards_camera: Vector3 = camera.basis().z
	var front: Vector3 = head + towards_camera * _projection.units(look.tower_radius_px.x * 1.5)
	_glow.position = front
	_light.position = front


func set_lamp_on(on: bool) -> void:
	_glow.visible = on
	_light.visible = on
	_glass.material_override = NightMaterials.glowing() if on else NightMaterials.painted()


## The surf grows out from the island's middle, so its outline is centred there first.
func _add_surf(projection: SeaProjection, lamp_px: Vector2, island: PackedVector2Array) -> void:
	var look: Visuals = projection.visuals
	var outlines: Array[PackedVector2Array] = [SceneryMeshBuilder.around_middle(island)]
	var middle: PackedVector2Array = PackedVector2Array([SceneryMeshBuilder.middle_of(island)])
	var foam: MeshInstance3D = _add_mesh(
		SceneryMeshBuilder.bands(outlines, middle, look.foam_width_ratio)
	)
	foam.name = "Foam"
	foam.material_override = NightMaterials.foam(projection)
	foam.transform = Transform3D(
		projection.footprint_basis(), projection.to_world(lamp_px, look.wave_height_px * 1.5)
	)


func _add_mesh(mesh: ArrayMesh) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	add_child(instance)
	return instance
