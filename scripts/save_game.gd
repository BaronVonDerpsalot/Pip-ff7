class_name SaveGame
extends RefCounted
## Save slots and autosave (Later: Creatures and world, "Saves, done as an object in the world"). A save holds
## the screen Pip is on, where he stands and faces, and the run (GameState: flags, inventory, visited screens,
## woken villagers, time played), plus a small picture of the screen for the slot list.
##
## Slot 0 is the autosave, written each time Pip comes through an exit onto a screen. Slots 1 to SLOTS are the
## player's, written by the save toad or the pause menu (both through SaveMenu). Files live in `folder`.
##
## For a menu:
##   SaveMenu.open(get_tree(), SaveMenu.Mode.SAVE)  # or LOAD; await its `closed(slot)` (-1: backed out)
## Or straight:
##   SaveGame.save(slot, screen)   SaveGame.load_slot(slot)   SaveGame.slots()   SaveGame.latest()
##   SaveGame.autosave_now(get_tree())  # after a story moment, say
## How-to: docs/recipes/saves.md.

const AUTOSAVE := 0
## The player's slots, numbered 1 to SLOTS.
const SLOTS := 3
const VERSION := 1
## What each part of a saved run has to be (GameState.to_dict) for the file to be trusted.
const RUN_TYPES := {
	"flags": TYPE_DICTIONARY, "inventory": TYPE_DICTIONARY, "visited": TYPE_ARRAY, "woken": TYPE_ARRAY,
	"npcs": TYPE_DICTIONARY, "quests": TYPE_DICTIONARY, "play_seconds": TYPE_FLOAT, "pebbles": TYPE_INT,
	"party": TYPE_ARRAY, "party_stats": TYPE_DICTIONARY, "towns": TYPE_DICTIONARY,
}
## The single-slot save of the first save toad test; it becomes slot 1 the first time slots are read.
const OLD_PATH := "user://save.cfg"
const THUMB_SIZE := Vector2i(320, 180)

## Where the slots are kept. Tests point it elsewhere so they never touch the player's saves.
const PLAYER_FOLDER := "user://saves/"
## The first play of Tidesend keeps its own, so the Christmas save beside it is never touched (Release.first_play).
const FIRST_PLAY_FOLDER := "user://saves_first_play/"
static var folder: String = FIRST_PLAY_FOLDER if Release.first_play() else PLAYER_FOLDER
## Turn off to stop autosaves (a probe, or a scene that shouldn't leave one).
static var autosave_enabled := true
## The slot last saved to or loaded this run (-1: none), so a menu can start on it.
static var last_slot := -1

## Where Pip goes on the screen a load is heading to; Screen takes it as it arrives.
static var _arrival := {}


static func path(slot: int) -> String:
	return folder + ("autosave.cfg" if slot == AUTOSAVE else "slot_%d.cfg" % slot)


static func thumb_path(slot: int) -> String:
	return folder + ("autosave.png" if slot == AUTOSAVE else "slot_%d.png" % slot)


## Saves the run into `slot` with Pip where he stands on `screen`. `thumb` is the picture for the slot list
## (taken now when null: take it before a menu covers the screen). Returns whether the file was written.
## `screen` is a painted Screen or a 3D scene that can be saved on (see `spot_of`).
static func save(slot: int, screen: Node, thumb: Image = null) -> bool:
	var spot := spot_of(screen)
	if spot.is_empty() or slot < AUTOSAVE or slot > SLOTS:
		return false
	DirAccess.make_dir_recursive_absolute(folder)
	var before := info(slot)
	var cfg := ConfigFile.new()
	cfg.set_value("save", "version", VERSION)
	cfg.set_value("save", "screen", screen.scene_file_path)
	cfg.set_value("save", "place", place_name(screen.scene_file_path))
	cfg.set_value("save", "saved_at", Time.get_datetime_string_from_system(false, true))
	cfg.set_value("save", "unix", Time.get_unix_time_from_system())
	cfg.set_value("save", "saves", int(before.get("saves", 0)) + 1)
	cfg.set_value("pip", "position", spot["position"])
	cfg.set_value("pip", "heading", spot["heading"])
	var run := GameState.to_dict()
	cfg.set_value("save", "run_keys", run.size())  # a file cut short has fewer, and is not loaded
	for key: String in run:
		cfg.set_value("run", key, run[key])
	if not _write(cfg, path(slot)):
		return false
	if thumb == null:
		thumb = snapshot(screen.get_viewport())
	if thumb != null:
		if slot == AUTOSAVE:
			_write_thumb_later(thumb, thumb_path(slot))
		else:
			thumb.save_png(thumb_path(slot))
	if slot != AUTOSAVE:
		last_slot = slot
	AnswerPost.progress(place_name(screen.scene_file_path))
	return true


## Packing the picture as a PNG takes about 12 ms, a visible hitch when an autosave lands mid-walk (THE-266), so the
## autosave's is written on another thread.
static var _thumb_task := -1


static func _write_thumb_later(thumb: Image, file: String) -> void:
	_finish_thumb()
	_thumb_task = WorkerThreadPool.add_task(_write_thumb.bind(thumb, file))


static func _write_thumb(thumb: Image, file: String) -> void:
	if thumb.save_png(file + ".tmp") == OK:
		DirAccess.rename_absolute(file + ".tmp", file)


## For quitting: returns once anything still being written is on the disk.
static func finish_writing() -> void:
	_finish_thumb()


## Waits for a picture still being written, so nobody reads half a file.
static func _finish_thumb() -> void:
	if _thumb_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_thumb_task)
		_thumb_task = -1


## The autosave, after Pip has come onto `screen`. Waits for the screen to be drawn so the picture is of it.
static func autosave(screen: Node) -> bool:
	if not autosave_enabled or screen == null:
		return false
	if DisplayServer.get_name() == "headless":
		await screen.get_tree().process_frame  # nothing is ever drawn there
	else:
		await RenderingServer.frame_post_draw
	if not is_instance_valid(screen) or not screen.is_inside_tree():
		return false
	return save(AUTOSAVE, screen)


## Autosaves on whatever screen is showing (for scripts that aren't on the screen, after a story moment).
static func autosave_now(tree: SceneTree) -> bool:
	return await autosave(current_screen(tree))


## Loads `slot`: puts the run back and goes to its screen through ScreenChanger, Pip where he was saved.
## Unpauses the game (a pause menu may have paused it). Returns false when the slot is empty, its screen is
## gone, or a change is already under way.
static func load_slot(slot: int) -> bool:
	if ScreenChanger.busy:
		return false
	var screen_path := restore(slot)
	if screen_path == "":
		return false
	(Engine.get_main_loop() as SceneTree).paused = false
	ScreenChanger.go(screen_path, &"")
	return true


## The first half of a load, without changing screen: puts the run back and leaves where Pip stands for the
## saved screen to take as it arrives. Returns the saved screen's path, or "" when there's nothing to load.
static func restore(slot: int) -> String:
	var data := read(slot)
	if data.is_empty():
		return ""
	var screen_path: String = data["save"].get("screen", "")
	if not ResourceLoader.exists(screen_path):
		push_warning("Save slot %d is on %s, which no longer exists." % [slot, screen_path])
		return ""
	GameState.from_dict(data.get("run", {}))
	var pip: Dictionary = data.get("pip", {})
	_arrival = {
		"screen": screen_path,
		"position": pip.get("position", Vector2.ZERO),
		"heading": pip.get("heading", Vector2.DOWN),
	}
	if slot != AUTOSAVE:
		last_slot = slot
	return screen_path


## A fresh run: forgets flags, items, visited screens and woken villagers (the saves stay on disk).
static func new_game() -> void:
	GameState.reset()
	_arrival = {}
	last_slot = -1


## Has `screen_path` put Pip at `position` when it next loads, as a load does (ReviewList's jumps).
static func place_at(screen_path: String, position: Variant, heading: Variant) -> void:
	_arrival = {"screen": screen_path, "position": position, "heading": heading}


## Remembers where Pip stands on `scene`, for a detour that comes straight back to it without a save (the credits from the
## Options menu): the scene takes it as it loads again, as it would after a load.
static func hold_place(scene: Node) -> void:
	var spot := spot_of(scene)
	if not spot.is_empty():
		_arrival = {"screen": scene.scene_file_path, "position": spot["position"], "heading": spot["heading"]}


## Called by a Screen as it loads: where Pip stands if a load brought him here ({} otherwise), once.
static func take_arrival(screen_path: String) -> Dictionary:
	if _arrival.get("screen", "") != screen_path:
		return {}
	var out := _arrival
	_arrival = {}
	return out


## The whole save file as sections of keys ({"save": {...}, "pip": {...}, "run": {...}}), or {} when empty.
## A damaged or half-written file counts as empty, and the save it replaced (".bak") is read instead.
static func read(slot: int) -> Dictionary:
	_migrate_old_save()
	var out := _read_file(path(slot))
	return out if not out.is_empty() else _read_file(path(slot) + ".bak")


static func _read_file(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	# Looked at as text first: a file zeroed by a power cut has nothing in it to parse.
	var bytes := FileAccess.get_file_as_bytes(file)
	if bytes.is_empty() or bytes.has(0):
		return {}
	var cfg := ConfigFile.new()
	if cfg.parse(bytes.get_string_from_utf8()) != OK:
		return {}
	var out := {}
	for section in cfg.get_sections():
		var keys := {}
		for key in cfg.get_section_keys(section):
			keys[key] = cfg.get_value(section, key)
		out[section] = keys
	return out if _is_whole(out) else {}


## Whether a parsed file has everything a load needs, each part the right kind of thing.
static func _is_whole(data: Dictionary) -> bool:
	if not (data.has("save") and data.has("run")):
		return false
	var head: Dictionary = data["save"]
	var run: Dictionary = data["run"]
	if not head.get("screen") is String or run.size() < int(head.get("run_keys", 0)):
		return false
	var pip: Dictionary = data.get("pip", {})
	if pip.has("position") and not (pip["position"] is Vector2 or pip["position"] is Vector3):
		return false
	if pip.has("heading") and not (pip["heading"] is Vector2 or pip["heading"] is float):
		return false
	for key: String in RUN_TYPES:
		if run.has(key) and typeof(run[key]) != RUN_TYPES[key]:
			return false
	for key: String in ["visited", "woken", "party"]:
		for item: Variant in run.get(key, []):
			if not item is String:
				return false
	return true


## Writes beside the file first and then swaps it in, so a crash or a power cut never leaves half a save in its
## place. The save that was there is kept as ".bak".
static func _write(cfg: ConfigFile, file: String) -> bool:
	if cfg.save(file + ".tmp") != OK or _read_file(file + ".tmp").is_empty():
		return false
	if not _read_file(file).is_empty():
		DirAccess.rename_absolute(file, file + ".bak")
	return DirAccess.rename_absolute(file + ".tmp", file) == OK


## What a slot list shows: slot, place, screen, saved_at, unix, saves, play_seconds and thumb (an
## ImageTexture or null). Just {"slot": n, "empty": true} for an empty slot.
static func info(slot: int) -> Dictionary:
	var data := read(slot)
	if data.is_empty():
		return {"slot": slot, "empty": true}
	var out: Dictionary = (data["save"] as Dictionary).duplicate()
	out["slot"] = slot
	out["empty"] = false
	out["play_seconds"] = float(data.get("run", {}).get("play_seconds", 0.0))
	out["thumb"] = null
	_finish_thumb()
	if FileAccess.file_exists(thumb_path(slot)):
		var image := Image.load_from_file(ProjectSettings.globalize_path(thumb_path(slot)))
		if image != null:
			out["thumb"] = ImageTexture.create_from_image(image)
	return out


## Every slot's info, autosave first.
static func slots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot in range(AUTOSAVE, SLOTS + 1):
		out.append(info(slot))
	return out


static func has_save(slot: int) -> bool:
	_migrate_old_save()
	return not read(slot).is_empty()


## Whether any slot, the autosave included, holds a save.
static func has_any() -> bool:
	return latest() >= 0


## The slot saved most recently (the title screen's Continue), or -1 with no saves.
static func latest() -> int:
	var best := -1
	var best_time := -1.0
	for slot in range(AUTOSAVE, SLOTS + 1):
		var data := read(slot)
		# a save on a scene that has since gone can't be loaded, so Continue passes it over
		if data.is_empty() or not ResourceLoader.exists(String(data["save"]["screen"])):
			continue
		var t := float(data["save"].get("unix", 0.0))
		if t > best_time:
			best_time = t
			best = slot
	return best


## Empties a slot.
static func delete(slot: int) -> void:
	_finish_thumb()
	for file in [path(slot), path(slot) + ".bak", path(slot) + ".tmp", thumb_path(slot)]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))


## Empties every slot (a probe's clean start).
static func clear_all() -> void:
	for slot in range(AUTOSAVE, SLOTS + 1):
		delete(slot)


## The scene being played if a run can be saved on it, or null (the title screen, a minigame).
static func current_screen(tree: SceneTree) -> Node:
	if tree == null or tree.current_scene == null:
		return null
	return tree.current_scene if tree.current_scene is Screen or tree.current_scene.has_method("save_spot") else null


## Where Pip stands on `scene`, to save: {"position", "heading"}, or {} when it can't be saved on. A painted Screen gives
## Vector2s; a 3D scene has a `save_spot()` that gives a Vector3 and a yaw, and takes them back with `take_arrival`.
static func spot_of(scene: Node) -> Dictionary:
	if scene is Screen:
		var pip := (scene as Screen).pip
		return {} if pip == null else {"position": pip.position, "heading": pip.heading}
	if scene != null and scene.has_method("save_spot"):
		return scene.call("save_spot")
	return {}


## A small picture of what the viewport shows now, for a slot.
static func snapshot(viewport: Viewport) -> Image:
	if viewport == null or DisplayServer.get_name() == "headless":
		return null
	var image := viewport.get_texture().get_image()
	if image == null or image.is_empty():
		return null
	image.resize(THUMB_SIZE.x, THUMB_SIZE.y, Image.INTERPOLATE_BILINEAR)
	return image


## "res://scenes/screens/marsh_wide.tscn" -> "Marsh Wide".
static func place_name(screen_path: String) -> String:
	var base := screen_path.get_file().get_basename().replace("_", " ")
	return base.capitalize() if base.length() > 0 else "Somewhere"


## 754.0 -> "12:34", 4000.0 -> "1:06:40".
static func format_time(seconds: float) -> String:
	var s := int(seconds)
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]


## The first save toad test wrote one save to user://save.cfg; it becomes slot 1 so it isn't lost.
static func _migrate_old_save() -> void:
	if folder != PLAYER_FOLDER or not FileAccess.file_exists(OLD_PATH) or FileAccess.file_exists(path(1)):
		return
	var old := ConfigFile.new()
	if old.load(OLD_PATH) != OK:
		return
	DirAccess.make_dir_recursive_absolute(folder)
	var cfg := ConfigFile.new()
	var screen_path: String = old.get_value("run", "screen", "")
	cfg.set_value("save", "version", VERSION)
	cfg.set_value("save", "screen", screen_path)
	cfg.set_value("save", "place", place_name(screen_path))
	cfg.set_value("save", "saved_at", old.get_value("run", "saved_at", ""))
	cfg.set_value("save", "unix", 0.0)
	cfg.set_value("save", "saves", old.get_value("run", "saves", 1))
	cfg.set_value("pip", "position", old.get_value("run", "pip", Vector2.ZERO))
	cfg.set_value("pip", "heading", old.get_value("run", "heading", Vector2.DOWN))
	cfg.set_value("run", "woken", old.get_value("run", "woken", []))
	if cfg.save(path(1)) == OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(OLD_PATH))
