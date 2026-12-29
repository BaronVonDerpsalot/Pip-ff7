extends Node
## Jumps to review items as the list does, and says who is where, what the guide marks and what the strip says. With a picture each if there is a screen.
##   xvfb-run -a godot --path . res://scratch/town_guide/probe.tscn -- tad_voice evening_music [--shots] [--notes]

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	tree.current_scene = null
	get_parent().remove_child(self)
	tree.root.add_child(self)
	ReviewList.show_parked = true
	ReviewList.store = "/tmp/probe_review"
	SaveGame.folder = "user://probe_saves/"
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	var args := OS.get_cmdline_user_args()
	for id: String in args:
		if id.begins_with("--"):
			continue
		var found := ReviewList.items(true).filter(func(i: Dictionary) -> bool: return i["id"] == id)
		await list.jump(found[0])
		for i in 3000:
			await get_tree().process_frame
			var s := get_tree().current_scene
			if s != null and s.get("here") != null and s.get("here").get("built") and s.get("here").get("guide") != null:
				break
		await get_tree().create_timer(4.0).timeout
		var town: Node3D = get_tree().current_scene.get("here")
		var folk: DivideFolk = town.get("folk")
		var guide: TownGuide = town.get("guide")
		var pip: Node3D = town.get("pip")
		print("== ", id, " pip ", pip.position)
		for who: String in ["tad", "archduke", "duchess"]:
			var n := folk.who(who)
			print("  ", who, " ", n["pos"], " gone" if n.has("gone") else "")
		print("  strip: ", (town.get("quest") as DivideQuest).next_step(), " | ", guide.words())
		print("  targets: ", guide.markers.map(func(m: Dictionary) -> String: return "%s@%s" % [m["target"], m["pos"]]))
		var f: Firefly3D = folk.firefly if folk != null else null
		if "--hunt" in args:
			var q: DivideQuest = town.get("quest")
			q.done = false
			q.held = false
			q.flooded = false
			q.has_hold = false
			q.put_drain = true
			q.put_flood = true
			q.drained = true
			for near: float in [30.0, 14.0, 8.0, 2.5]:
				town.call("put_pip", DivideQuest.MUD_SPOT + Vector2(near, 0))
				await get_tree().create_timer(1.5).timeout
				print("  from ", near, " m: heat ", snappedf(guide.heat, 0.01), " '", guide.words(), "' marks ", guide.markers.size(), " firefly ", f.heat, " glow ", snappedf(f.glow, 0.01))
				await _shot("%s_%d" % [id, near])
		if "--map" in args:
			var hud: Node = town.find_children("*", "TownMapHud", true, false)[0]
			var panel: WorldMapPanel = hud.call("open_full")
			await get_tree().create_timer(1.0).timeout
			await _shot(id + "_map")
			panel.close()
			await get_tree().create_timer(0.5).timeout
		print("  people: ", guide.people.map(func(m: Dictionary) -> String: return m["name"]))
		await _shot(id)
		if "--list" in args:
			list._show_prompt()
			await get_tree().create_timer(1.0).timeout
			await _shot(id + "_card")
			await list._toggle()
			await get_tree().create_timer(1.0).timeout
			await _shot(id + "_list")
			list._close()
	get_tree().quit()


func _shot(name_: String) -> void:
	if "--shots" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(960, 540)
		img.save_png("/tmp/probe_%s.png" % name_)
