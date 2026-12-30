extends SceneTree
## Where his right hand is, and which way the model's axes end up, in each clip.
func _init() -> void:
	var m := (load("res://assets/pip/live3d/pip_live.glb") as PackedScene).instantiate() as Node3D
	get_root().add_child(m)
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var to := Transform3D.IDENTITY
	var up: Node = sk
	while up != m and up is Node3D:
		to = (up as Node3D).transform * to
		up = up.get_parent()
	var ap := m.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	print(ap.get_animation_list())
	var i := sk.find_bone("hand.R")
	for clip in ap.get_animation_list():
		if not (String(clip).to_lower().contains("idle") or String(clip).to_lower().contains("run")): continue
		ap.play(clip)
		ap.seek(0.3, true)
		ap.advance(0.0)
		var move := (to * sk.get_bone_global_pose(i)) * (to * sk.get_bone_global_rest(i)).affine_inverse()
		var inv := move.basis.orthonormalized().inverse()
		print(clip, " hand at ", (to * sk.get_bone_global_pose(i)).origin, "  up is rest ", inv * Vector3.UP, "  fwd is rest ", inv * Vector3.BACK, " right(-x) is ", inv * Vector3.LEFT)
	quit()
