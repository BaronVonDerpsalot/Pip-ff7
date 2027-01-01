extends Node
## Measures how well Pip's feet meet the ground in each loop (THE-297): the lowest point of each foot's skin through a step.
## 0 is the ground. On the ground it should stay within about 0.03; below that he sinks in.
## Run: xvfb-run -a godot --path . --rendering-method gl_compatibility tools/pip_loops/feet.tscn -- go

const MODEL := preload("res://assets/pip/live3d/pip_live.glb")
const N := 16


func _ready() -> void:
	if not OS.get_cmdline_user_args().has("go"):
		return
	var pip := MODEL.instantiate() as Node3D
	add_child(pip)
	var anim := pip.get_node("AnimationPlayer") as AnimationPlayer
	PipLoops.learn(anim, false)
	var sk := pip.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var body: MeshInstance3D
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.skin != null and (body == null or mi.get_aabb().size.y > body.get_aabb().size.y):
			body = mi
	for clip: String in ["pip_idle", "pip_walk", "pip_trot", "pip_run", "pip_sprint", "pip_creep"] + PipLoops._hills.keys():
		anim.play(clip)
		var grade: float = PipLoops.numbers(clip).get("grade", 0.0)   # measured from the hill
		var row := {".L": "", ".R": ""}
		for i in N:
			anim.seek(anim.current_animation_length * i / N, true)
			await get_tree().process_frame
			await get_tree().process_frame
			var baked := body.bake_mesh_from_current_skeleton_pose()
			var verts: PackedVector3Array = baked.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for side: String in row:
				var foot := sk.get_bone_global_pose(sk.find_bone("foot" + side)).origin
				var low := 9.0
				for v in verts:
					if v.distance_to(foot) < 0.5:
						low = minf(low, v.y - v.z * grade)
				row[side] += "%6.2f" % low
		print("%-18s L%s" % [clip, row[".L"]])
		print("%-18s R%s" % ["", row[".R"]])
	get_tree().quit()
