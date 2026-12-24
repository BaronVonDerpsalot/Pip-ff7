extends SceneTree
## Writes each character's bone poses in every shared clip and its own walk, for stretch.py to skin and measure.
## `godot --headless --path . -s res://tools/mangle_check/dump_poses.gd -- --who=frog,squirrel --out=/tmp/m/poses`

const MOMENTS := 6


func _initialize() -> void:
	await process_frame
	var who: PackedStringArray = []
	var out := "/tmp/m/poses"
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="):
			who = a.trim_prefix("--who=").split(",")
		elif a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--clips="):
			only = a.trim_prefix("--clips=").split(",")
	DirAccess.make_dir_recursive_absolute(out)
	var clips: PackedStringArray = ["own"]
	for f in KitCreature.CLIP_FILES.size():
		clips.append_array(KitCreature._open_clips(KitCreature.CLIP_FILES[f], f == 0)[1].get_animation_list())
	if not only.is_empty():
		clips = only
	for w in who:
		var body := (load("res://assets/creatures/%s/%s_live.glb" % [w, w]) as PackedScene).instantiate() as Node3D
		root.add_child(body)
		var skel := body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var anims := body.find_children("*", "AnimationPlayer", true, false)
		if anims.is_empty():
			continue
		var anim := anims[0] as AnimationPlayer
		var names: Array[String] = []
		for i in skel.get_bone_count():
			names.append(skel.get_bone_name(i))
		var poses := {}
		for c in clips:
			var full := String(anim.get_animation_list()[0]) if c == "own" else SharedClips.ensure(body, anim, c)
			if full == "":
				continue
			var frames := []
			for m in MOMENTS:
				skel.reset_bone_poses()
				anim.play(full)
				anim.seek(anim.get_animation(full).length * (0.05 + 0.18 * m), true)
				var row := []
				for i in skel.get_bone_count():
					var t := skel.get_bone_global_pose(i)
					row.append([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y,
							t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z])
				frames.append(row)
			poses[c] = frames
		var file := FileAccess.open("%s/%s.json" % [out, w], FileAccess.WRITE)
		file.store_string(JSON.stringify({"bones": names, "poses": poses}))
		file.close()
		body.free()
	quit()
