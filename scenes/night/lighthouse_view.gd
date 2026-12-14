class_name LighthouseView
extends Node3D
## The lighthouse, its island and the glow of the lamp.

var _glass: MeshInstance3D
var _glow: MeshInstance3D
var _light: OmniLight3D


## lamp_px is where the lamp shows. island is its outline around the lamp.
func setup(projection: SeaProjection, lamp_px: Vector2, island: PackedVector2Array) -> void:
	var look: Visuals = projection.visuals
	var lamp_height: float = projection.height_for_rise_px(look.tower_rise_px)
	var foot: Vector2 = lamp_px + Vector2(0.0, look.tower_rise_px)
	var land: MeshInstance3D = _add_mesh(SceneryMeshBuilder.island(island, look))
	land.transform = Transform3D(projection.footprint_basis(), projection.to_world(lamp_px))
	var tower: MeshInstance3D = _add_mesh(SceneryMeshBuilder.tower(look, lamp_height))
	tower.transform = Transform3D(projection.model_basis(Vector2.RIGHT), projection.to_world(foot))
	_glass = _add_mesh(SceneryMeshBuilder.lamp_glass(look, lamp_height))
	_glass.transform = tower.transform
	# In front of the lamp room, so the glass does not hide the glow or block the light.
	var head: Vector3 = projection.to_world(foot, lamp_height)
	var towards_camera: Vector3 = projection.camera_transform().basis.z
	var front: Vector3 = head + towards_camera * projection.units(look.tower_radius_px.x * 1.5)
	_glow = NightMaterials.glow_quad(look.lamp_color, projection.units(look.lamp_glow_size_px))
	_glow.position = front
	add_child(_glow)
	_light = OmniLight3D.new()
	_light.light_color = look.lamp_color
	_light.light_energy = look.lamp_light_energy
	_light.omni_range = projection.units(look.lamp_light_range_px)
	_light.position = front
	add_child(_light)
	set_lamp_on(true)


func set_lamp_on(on: bool) -> void:
	_glow.visible = on
	_light.visible = on
	_glass.material_override = NightMaterials.glowing() if on else NightMaterials.painted()


func _add_mesh(mesh: ArrayMesh) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	add_child(instance)
	return instance
