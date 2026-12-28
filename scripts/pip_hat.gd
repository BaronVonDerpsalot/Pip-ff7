class_name PipHat
extends BoneAttachment3D
## Tamsin's hat on Pip's head (the yarn quest, hat_yarn in lines/quests.txt): the real hat, modelled from photos of the
## painted Pip figure and fitted to pip_live.glb's rest pose, so it rides his head bone through every clip. Every 3D Pip
## that gets a face gets one (PipFace.wake, PipLive3D); it shows while the run has the item and it isn't taken off
## (the pause menu's Items page). Things he has bought to wear go on with it, and one of those on his head takes its place (PipWear).

const MODEL := preload("res://assets/pip/hat/pip_hat.glb")
const ITEM := "funky_hat"
## The GameState flag that says he has the hat but has taken it off.
const OFF_FLAG := "funky_hat_off"


static func worn() -> bool:
	return GameState.has_item(ITEM) and not GameState.get_flag(OFF_FLAG, false) and PipWear.on("head") == ""


## Where the brim sits, in the model's units: a squashed hat keeps this height and pulls the tassel down to it.
const BRIM_Y := 4.2

var _lit := true


## Puts the hat (shown or not) on `model`, an instance of pip_live.glb. `squash` under 1 flattens the tassel, for a frame
## with no headroom (PipLive3D's 320px one, where the full tassel would be cut off at the top).
static func dress(model: Node3D, squash := 1.0) -> void:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skeleton := skeletons[0] as Skeleton3D
	var head := skeleton.find_bone("head")
	if head < 0 or skeleton.has_node(^"PipHat"):
		return
	var hat := PipHat.new()
	hat.name = "PipHat"
	hat.bone_name = "head"
	var mesh := MODEL.instantiate() as Node3D
	# The hat's vertices are in the model's own space; undo the way down to the head bone's rest.
	var to_model := Transform3D.IDENTITY
	var up: Node = skeleton
	while up != model and up is Node3D:
		to_model = (up as Node3D).transform * to_model
		up = up.get_parent()
	var flat := Transform3D(Basis.from_scale(Vector3(1, squash, 1)), Vector3(0, BRIM_Y * (1.0 - squash), 0))
	mesh.transform = (to_model * skeleton.get_bone_global_rest(head)).affine_inverse() * flat
	hat.add_child(mesh)
	hat.visible = worn()
	skeleton.add_child(hat)
	PipWear.dress(skeleton, to_model, squash)


func _process(_delta: float) -> void:
	visible = worn()
	if visible and _lit:
		_match_body()


## Pip drawn with his own toon shader is lit by the shader, often in a viewport with no lamps at all, where a lit hat
## would come out black. Then the hat is drawn unlit too. Looked at here because hosts paint him after adding him.
func _match_body() -> void:
	if unlit_like_him(self):
		_lit = false


## Does that to everything hung on `on`, a bone of his. True when it was needed.
static func unlit_like_him(on: BoneAttachment3D) -> bool:
	for body: MeshInstance3D in on.get_parent().find_children("*", "MeshInstance3D", false, false):
		var paint := body.get_active_material(0) as ShaderMaterial
		if paint == null or paint.shader == null or not paint.shader.resource_path.ends_with("pip_toon.gdshader"):
			continue
		for mi: MeshInstance3D in on.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(i).duplicate() as BaseMaterial3D
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mi.set_surface_override_material(i, mat)
		return true
	return false
