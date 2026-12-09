extends SmokeTest
## Each screen loads, runs a moment with no errors, starts Pip on walkable ground, and every exit leads to
## a screen that exists and an entry point it has.

const SCREENS := "res://scenes/screens/"


func test_each_screen_runs() -> void:
	for file in DirAccess.get_files_at(SCREENS):
		if not file.ends_with(".tscn"):
			continue
		var screen := (load(SCREENS + file) as PackedScene).instantiate()
		add_child(screen)
		await frames(20)
		check(screen is Screen, "%s isn't a Screen" % file)
		if screen is Screen:
			var pip := screen.get_node_or_null("World/Pip") as Node2D
			check(pip != null, "%s has no World/Pip" % file)
			if pip != null:
				var feet := (screen as Screen).to_local(pip.global_position)
				check((screen as Screen).is_walkable(feet), "%s: Pip starts off the walk area at %s" % [file, feet])
		screen.queue_free()
		await frames(2)


func test_exits_lead_somewhere() -> void:
	for file in DirAccess.get_files_at(SCREENS):
		if not file.ends_with(".tscn"):
			continue
		var state := (load(SCREENS + file) as PackedScene).get_state()
		for i in state.get_node_count():
			var to_screen := ""
			var to_entry := ""
			for p in state.get_node_property_count(i):
				match state.get_node_property_name(i, p):
					&"to_screen":
						to_screen = state.get_node_property_value(i, p)
					&"to_entry":
						to_entry = str(state.get_node_property_value(i, p))
			if to_screen == "":
				continue
			var where := "%s exit %s" % [file, state.get_node_name(i)]
			if not ResourceLoader.exists(to_screen):
				fail("%s leads to missing %s" % [where, to_screen])
				continue
			if to_entry != "":
				var target := (load(to_screen) as PackedScene).instantiate()
				check(target.get_node_or_null("Entries/" + to_entry) != null,
					"%s leads to %s, which has no entry %s" % [where, to_screen, to_entry])
				target.free()
