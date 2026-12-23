extends Node
## Christine's updates (THE-268, docs/recipes/updates.md). The gift build looks for a newer patch, downloads it in
## the background and uses it from the next start. A patch is a pack of only the changed files, laid over the game's
## own. Saves are in user://saves/ and are never written here (they are only copied aside before a new patch).
##
## Rules this file keeps:
## - Nothing here ever makes the start wait on the network, and every failure just leaves the game as it is.
## - It is the first autoload, so a patch is in place before anything else is loaded. It names no other class of
##   the game, or that class would be loaded from the old files.
## - A patch never changes this file in the running game (it is already loaded), so a bad patch can't stop the next.
## - A new patch is on trial until the game has stood up for a few seconds with it. If it doesn't, twice, it is
##   dropped and the last good one (or the game as it was given) comes back.
##
## Off everywhere except a gift build that the build scripts stamped with res://update_base.json.
##
## The title tells her about updates (title_screen.gd, which a patch can change). This file can't change once she has the
## game, so the title may only lean on what is here now: `changed`, `note`, `version` and `told()`.

signal changed           ## `note` has something new to say

enum Note { NOTHING, WAITING, ARRIVED }   ## WAITING: downloaded, there from the next start. ARRIVED: in the game, not told yet

const BASE_FILE := "res://update_base.json"
const FOLDER := "user://updates/"
const STATE := FOLDER + "state.cfg"
const SAVES := "user://saves/"
const URL_ARG := "--update-url="    # tests point it at a local server
const MAX_TRIES := 2
const TRIAL_SECONDS := 6.0
const KEEP_RENDERER := "--keep-renderer"   # RendererRelaunch.NO_CHOICE_ARG, which can't be named here
const MAX_BYTES := 1500 * 1024 * 1024

var note := Note.NOTHING
var version := 0         ## the update laid over the game now (its UTC time, yymmddHHMM), 0 for the game as it was given
var _base := ""          # which gift build this is; a patch is only ever for one
var _url := ""           # the manifest
var _state := ConfigFile.new()
var _on_trial := false
var _watch: Watch


## Listens for script errors while a patch is on trial. A script that doesn't parse leaves its node standing with no
## script at all, so looking at the nodes can't see it.
class Watch extends Logger:
	var broke := false

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			broke = true


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.has_feature("gift") or not FileAccess.file_exists(BASE_FILE):
		return
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(BASE_FILE))
	if not info is Dictionary:
		return
	_base = str(info.get("base", ""))
	_url = str(info.get("manifest", ""))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(URL_ARG):
			_url = arg.trim_prefix(URL_ARG)
	if _base == "" or DirAccess.make_dir_recursive_absolute(FOLDER) != OK:
		_base = ""
		return
	_apply()


func _ready() -> void:
	if _base == "":
		return
	await get_tree().create_timer(TRIAL_SECONDS, true, false, true).timeout
	if _on_trial and not _judge():
		return
	if version > 0 and int(_state.get_value("updates", "told", 0)) != version:
		note = Note.ARRIVED
		changed.emit()
	await _fetch()


## Lays the newest usable patch over the game: the one on trial, else the last good one.
func _apply() -> void:
	if _state.load(STATE) != OK or str(_state.get_value("updates", "base", "")) != _base:
		_state = ConfigFile.new()      # first start, or she was given a new full build: old patches don't fit it
		_state.set_value("updates", "base", _base)
		_save()
		_tidy()
		return
	var trial: Dictionary = _state.get_value("updates", "trial", {})
	var tries := int(_state.get_value("updates", "tries", 0))
	if not trial.is_empty() and tries >= MAX_TRIES:
		_drop_trial()
		trial = {}
	if not trial.is_empty() and _usable(trial):
		if tries == 0:
			_copy_saves(int(trial.version))
		# Counted before loading, so a patch that crashes the game is still counted.
		_state.set_value("updates", "tries", tries + 1)
		_watch = Watch.new()
		OS.add_logger(_watch)
		if _save() and _load(trial):
			_on_trial = true
			return
	var good: Dictionary = _state.get_value("updates", "good", {})
	if not good.is_empty() and _usable(good):
		_load(good)


func _usable(patch: Dictionary) -> bool:
	var f := FileAccess.open(FOLDER + str(patch.get("file", "")), FileAccess.READ)
	return f != null and f.get_length() == int(patch.get("size", -1))


func _load(patch: Dictionary) -> bool:
	if not ProjectSettings.load_resource_pack(FOLDER + str(patch.file), true):
		push_warning("Updater: couldn't open %s" % patch.file)
		return false
	version = int(patch.version)
	print("Updater: running update %d" % version)
	return true


## True once the trial patch is kept. Otherwise it is dropped and the game starts again without it.
func _judge() -> bool:
	OS.remove_logger(_watch)
	if not _watch.broke and _stands_up():
		_state.set_value("updates", "good", _state.get_value("updates", "trial", {}))
		_state.set_value("updates", "trial", {})
		_state.set_value("updates", "tries", 0)
		_save()
		_on_trial = false
		print("Updater: kept update %d" % version)
		return true
	push_warning("Updater: update %d broke the start, dropping it" % version)
	_on_trial = false
	_drop_trial()
	var args := PackedStringArray(["--"])
	for arg in OS.get_cmdline_user_args():
		if arg != KEEP_RENDERER:   # kept, Simple graphics would come back up in Forward+ and stay there
			args.append(arg)
	OS.set_restart_on_exit(true, args)
	get_tree().quit()
	return false


## Closing the game inside the trial says nothing against the patch, so the try is given back. (A restart into the simpler
## renderer closes it too.) A crash or a kill never gets here, and a script error still counts.
func _exit_tree() -> void:
	if not _on_trial or _watch.broke:
		return
	_on_trial = false
	_state.set_value("updates", "tries", maxi(int(_state.get_value("updates", "tries", 1)) - 1, 0))
	_save()


## The title has shown her that the update arrived: once is enough.
func told() -> void:
	if note == Note.ARRIVED:
		note = Note.NOTHING
		_state.set_value("updates", "told", version)
		_save()


## Is there a screen up, with every autoload in place?
func _stands_up() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	for setting in ProjectSettings.get_property_list():
		var key := str(setting.name)
		if key.begins_with("autoload/") and not get_tree().root.has_node(NodePath(key.trim_prefix("autoload/"))):
			return false
	return true


func _drop_trial() -> void:
	var trial: Dictionary = _state.get_value("updates", "trial", {})
	var bad: Array = _state.get_value("updates", "bad", [])
	if not trial.is_empty():
		bad.append(int(trial.version))
	_state.set_value("updates", "bad", bad)
	_state.set_value("updates", "trial", {})
	_state.set_value("updates", "tries", 0)
	_save()


## Asks for the manifest and, if it names a newer patch for this build, downloads it for the next start.
func _fetch() -> void:
	if _url == "":
		return
	var request := HTTPRequest.new()
	request.timeout = 30.0
	add_child(request)
	if request.request(_url) != OK:
		request.queue_free()
		return
	var reply: Array = await request.request_completed
	request.queue_free()
	if reply[0] != HTTPRequest.RESULT_SUCCESS or reply[1] != 200:
		return      # offline, or nothing published yet
	var json := JSON.new()
	if json.parse((reply[3] as PackedByteArray).get_string_from_utf8()) != OK or not json.data is Dictionary:
		return
	var offer: Dictionary = json.data
	var offered := int(offer.get("version", 0))
	var size := int(offer.get("size", 0))
	var bad: Array = _state.get_value("updates", "bad", [])
	var have := version
	for slot in ["trial", "good"]:
		have = maxi(have, int((_state.get_value("updates", slot, {}) as Dictionary).get("version", 0)))
	if str(offer.get("base", "")) != _base or offered <= have or bad.has(offered) or size <= 0 or size > MAX_BYTES:
		return
	var from := str(offer.get("url", ""))
	if not from.begins_with("http"):
		from = _url.get_base_dir().path_join(from)
	var patch := {"version": offered, "file": "update-%d.pck" % offered, "size": size}
	var part := FOLDER + str(patch.file) + ".part"
	var download := HTTPRequest.new()
	download.download_file = part
	add_child(download)
	if download.request(from) != OK:
		download.queue_free()
		return
	reply = await download.request_completed
	download.queue_free()
	if reply[0] != HTTPRequest.RESULT_SUCCESS or reply[1] != 200 \
			or await _sha256(part) != str(offer.get("sha256", "")).to_lower() \
			or DirAccess.rename_absolute(part, FOLDER + str(patch.file)) != OK:
		DirAccess.remove_absolute(part)
		return
	if not _usable(patch):
		return
	_state.set_value("updates", "trial", patch)
	_state.set_value("updates", "tries", 0)
	if _save():
		print("Updater: update %d is ready for the next start" % offered)
		_tidy()
		note = Note.WAITING
		changed.emit()


## Read a megabyte a frame, so a big patch doesn't stall the game.
func _sha256(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var hash_context := HashingContext.new()
	hash_context.start(HashingContext.HASH_SHA256)
	while f.get_position() < f.get_length():
		hash_context.update(f.get_buffer(1024 * 1024))
		await get_tree().process_frame
		if not is_inside_tree():
			return ""  # the game is closing
	# By hand: whoever awaits this carries on before `f` is let go, and Windows won't rename or delete an open file.
	f.close()
	return hash_context.finish().hex_encode()


func _save() -> bool:
	return _state.save(STATE) == OK


## Removes patches and half downloads that nothing points at. The one in use is never removed.
func _tidy() -> void:
	var keep := ["state.cfg", "update-%d.pck" % version]
	for slot in ["trial", "good"]:
		keep.append(str((_state.get_value("updates", slot, {}) as Dictionary).get("file", "")))
	for file in DirAccess.get_files_at(FOLDER):
		if not keep.has(file):
			DirAccess.remove_absolute(FOLDER + file)


## A copy of the saves from before a patch first runs, in case one ever needs putting back by hand.
func _copy_saves(before: int) -> void:
	var to := "user://saves_before_%d/" % before
	if not DirAccess.dir_exists_absolute(SAVES) or DirAccess.make_dir_recursive_absolute(to) != OK:
		return
	for file in DirAccess.get_files_at(SAVES):
		DirAccess.copy_absolute(SAVES + file, to + file)
