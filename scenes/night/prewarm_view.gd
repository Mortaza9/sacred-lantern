class_name PrewarmView
extends Node3D
## Draws a model for a few frames, far too small to see and fully faded (its instance uniform
## "reveal" at 0), then frees itself. For a material that is first drawn mid-night, such as a
## ghost ship's or a fogged island's: drawing it at the start of the night gets its shader
## and pipeline ready then, so the frame it first really shows does not stall.

## Enough frames for the renderer to draw it at least once.
const FRAMES: int = 3
## A ship of 100 play world pixels shows well under one pixel at this scale.
const MODEL_SCALE: float = 0.0001

var _frames_left: int = FRAMES


## material overrides the mesh's own surface materials when given.
func setup(mesh: Mesh, material: Material = null) -> void:
	var model: MeshInstance3D = MeshInstance3D.new()
	model.name = "Model"
	model.mesh = mesh
	model.material_override = material
	model.scale = Vector3.ONE * MODEL_SCALE
	model.set_instance_shader_parameter("reveal", 0.0)
	add_child(model)


func _process(_delta: float) -> void:
	_frames_left -= 1
	if _frames_left <= 0:
		queue_free()
