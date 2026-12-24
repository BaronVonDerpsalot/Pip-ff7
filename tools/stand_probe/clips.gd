extends Node3D
## The shared standing clips on every biped of the kit: how far the soles are off the floor (0), in cm for somebody 1.2 m tall.
##   godot --headless --path . res://tools/stand_probe/clips.tscn [-- --only=frog,otter]

const Probe := preload("res://tools/stand_probe/probe.gd")


func _ready() -> void:
	var clips: Array[String] = KitCreature.STANDING.duplicate()
	clips.append_array(SharedClips.DANCES.keys())
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	var bad := 0
	for who in DirAccess.get_directories_at(KitCreature.DIR):
		var file := KitCreature.DIR + who + "/" + who + "_live.glb"
		if not ResourceLoader.exists(file) or (not only.is_empty() and not who in only):
			continue
		var body := (load(file) as PackedScene).instantiate() as Node3D
		add_child(body)
		var anim := body.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim == null or SharedClips.ensure(body, anim, "idle_2") == "":
			body.free()
			continue
		var tall := 0.0
		for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			tall = maxf(tall, mi.get_aabb().size.y)
		var said := ""
		for clip in clips:
			var full := SharedClips.ensure(body, anim, clip)
			anim.play(full)
			var gaps: Array[float] = []
			for m in 9:
				anim.seek(anim.get_animation(full).length * m / 9.0, true)
				await get_tree().process_frame
				gaps.append(Probe.lowest(body) / tall * 120.0)
			gaps.sort()
			said += " %s %.1f" % [clip, gaps[4]]
			bad += int(absf(gaps[4]) > 4.0)
		print("%-16s%s" % [who, said])
		body.free()
	print("CLIPS done, %d further than 4 cm off" % bad)
	get_tree().quit()
