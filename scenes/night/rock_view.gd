class_name RockView
extends Node3D
## A rock standing out of the sea, with surf around it.

const FOAM_SHADER: Shader = preload("res://art/shaders/foam.gdshader")


func setup(projection: SeaProjection, data: RockData, outline: PackedVector2Array) -> void:
	var look: Visuals = projection.visuals
	transform = Transform3D(projection.footprint_basis(), projection.to_world(data.position))
	var stone: MeshInstance3D = MeshInstance3D.new()
	stone.mesh = SceneryMeshBuilder.rock(
		outline, data.radius * look.rock_height_ratio, hash(data.position), look.rock_color
	)
	add_child(stone)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = FOAM_SHADER
	material.set_shader_parameter("color", look.foam_color)
	var foam: MeshInstance3D = MeshInstance3D.new()
	foam.mesh = SceneryMeshBuilder.band(outline, look.foam_width_ratio)
	foam.material_override = material
	foam.position.y = look.wave_height_px * 1.5
	add_child(foam)
