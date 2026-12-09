class_name SaveGame
extends RefCounted
## Saving and resuming a run (save toad test; Later: Creatures and world card "Saves, done as an object in the
## world"). There's no save menu: something in the world (the save toad) calls `save`. One save slot, in
## user://save.cfg: the screen, where Pip stands and the way he faces, the villagers woken so far, and when.

const PATH := "user://save.cfg"


## Saves the run on `screen` with Pip where he stands. Returns whether the file was written.
static func save(screen: Screen) -> bool:
	var cfg := ConfigFile.new()
	var count := 0
	if cfg.load(PATH) == OK:
		count = int(cfg.get_value("run", "saves", 0))
	cfg.set_value("run", "screen", screen.scene_file_path)
	cfg.set_value("run", "pip", screen.pip.position)
	cfg.set_value("run", "heading", screen.pip.heading)
	cfg.set_value("run", "woken", Villager._woken.keys())
	cfg.set_value("run", "saved_at", Time.get_datetime_string_from_system(false, true))
	cfg.set_value("run", "saves", count + 1)
	return cfg.save(PATH) == OK


static func has_save() -> bool:
	return FileAccess.file_exists(PATH)


## The saved run as a Dictionary (screen, pip, heading, woken, saved_at, saves), or empty with no save.
static func read() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return {}
	var out := {}
	for key in cfg.get_section_keys("run"):
		out[key] = cfg.get_value("run", key)
	return out


## Puts back what the save remembers before a screen's villagers are ready (call from _enter_tree): the
## villagers already woken. Returns the save, or empty.
static func restore_world() -> Dictionary:
	var data := read()
	for key: String in data.get("woken", []):
		Villager._woken[key] = true
	return data


## Forgets the save (a probe's clean start).
static func clear() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
