class_name RendererRelaunch
## Starting the game again in the other renderer. The game runs in Forward+ (THE-240). A graphics card that can't start it
## gets Compatibility from Godot by itself (rendering_device/fallback_to_opengl3); a card that starts it but runs badly
## can be put on Compatibility with Options > Simple graphics, which is kept and applied at each start (`apply_choice`).
##
## It also opens one scene in Forward+ when the run is in Compatibility (THE-104, the ending trial). Godot picks its renderer once, when the program starts, so a scene can't switch it. Instead the game quits and
## starts itself again with `--rendering-method forward_plus` and asks for the scene with a user arg after `--`;
## ScreenChanger opens it as soon as the restarted game boots. project.godot and the export presets don't change.
## Web and phone builds can only run Compatibility, so there the scene just opens where it is, in that renderer.
## If a PC can't start Forward+, Godot falls back to Compatibility by itself, and the scene still opens.
##
## On Windows, Forward+ talks to the card through Vulkan, or through Direct3D 12 (tools/play/). Vulkan
## was clearly faster on the user's NVIDIA card (24 Dec 2026), and Intel's built-in graphics lose the picture on
## Direct3D 12 while the title loads. A card that loses the picture on one is put on the other, then on Compatibility.

const CHOICE_PATH := "user://renderer.cfg"
const NO_CHOICE_ARG := "--keep-renderer"   # this start was already a restart (or a probe): don't restart again
const REVIEW_ARG := "--review"   ## ReviewList.ARG: the Review launcher's, and a player is behind it
const SCENE_ARG := "--open-scene="
const CARD_CHECK_SECONDS := 4.0


# --- The phone's Vulkan try-out (THE-389) ---
# A phone runs Compatibility (OpenGL). This starts the same app once in Godot's Mobile renderer, on Vulkan, through the
# engine's arguments, so nothing is kept: opened from its icon, the game is on OpenGL again, with the same saves. Mobile,
# not Forward+: it is the Vulkan renderer made for phone chips, with the same light and colour and far less to carry.

const PHONE_VULKAN_ARGS: Array[String] = ["--rendering-method", "mobile", "--rendering-driver", "vulkan"]
const TRIAL_PATH := "user://vulkan_trial.cfg"
const TRIAL_SECONDS := 15.0   ## up this long on Vulkan, and it counts as having started


static func on_vulkan() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"


## The row in Options > Picture: across to the other renderer. A phone that can't start Vulkan gets OpenGL from Godot
## itself (rendering_device/fallback_to_opengl3).
static func swap_phone_renderer() -> void:
	var to_vulkan := not on_vulkan()
	_mark("asked" if to_vulkan else "")
	OS.create_instance(PackedStringArray(PHONE_VULKAN_ARGS) if to_vulkan else PackedStringArray())


## What a start makes of the mark left behind: {"back": go back to OpenGL now, "mark": what to leave, "failed": Vulkan
## was asked for and didn't come}. Android can start the app again with the old arguments (from the recent apps list), so
## a Vulkan start that never got as far as TRIAL_SECONDS isn't tried twice.
static func trial_step(mark: String, vulkan: bool) -> Dictionary:
	if not vulkan:
		return {"back": false, "mark": "failed" if mark in ["asked", "starting", "failed"] else "", "failed": mark in ["asked", "starting", "failed"]}
	if mark == "starting":
		return {"back": true, "mark": "failed", "failed": true}
	return {"back": false, "mark": "starting", "failed": false}


static func phone_vulkan_failed() -> bool:
	return _trial_mark() == "failed"


static func _trial_mark() -> String:
	var cfg := ConfigFile.new()
	return String(cfg.get_value("trial", "mark", "")) if cfg.load(TRIAL_PATH) == OK else ""


static func _mark(mark: String) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("trial", "mark", mark)
	if cfg.save(TRIAL_PATH) != OK:
		push_warning("RendererRelaunch: couldn't save %s" % TRIAL_PATH)


static func _guard_phone(tree: SceneTree) -> bool:
	var step := trial_step(_trial_mark(), on_vulkan())
	_mark(step["mark"])
	if step["back"]:
		OS.create_instance(PackedStringArray())
		return true
	if on_vulkan():
		tree.create_timer(TRIAL_SECONDS, true, false, true).timeout.connect(_mark.bind(""))
	return false


## True when a relaunch would change anything: a desktop build not already in Forward+.
static func can_relaunch() -> bool:
	if OS.has_feature("web") or OS.has_feature("mobile"):
		return false
	return RenderingServer.get_current_rendering_method() != "forward_plus"


## Opens scene_path in Forward+: restarts the game into it, or just changes scene where a restart can't help.
static func open_in_forward_plus(tree: SceneTree, scene_path: String) -> void:
	if not can_relaunch():
		tree.change_scene_to_file(scene_path)
		return
	var args := PackedStringArray(["--rendering-method", "forward_plus"])
	if OS.has_feature("editor"):
		# Run from the editor binary, the restart needs the project path; an exported game knows its own.
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--", SCENE_ARG + scene_path])
	OS.set_restart_on_exit(true, args)
	tree.quit()


## Somebody is playing (or the playthrough bot is), the Review copy included: not a probe or a screenshot run, which are started with arguments of
## their own. The restart into simple graphics adds one too, and that is still somebody playing.
static func players_run(args := OS.get_cmdline_user_args()) -> bool:
	return args.has("--bot") or Array(args).all(func(a: String) -> bool: return a == NO_CHOICE_ARG or a == REVIEW_ARG or a == Release.FIRST_PLAY_ARG)


## The scene a relaunch asked for, or "" on a normal start.
static func pending_scene() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(SCENE_ARG):
			return arg.trim_prefix(SCENE_ARG)
	return ""


## Is "Simple graphics" chosen on this machine?
static func simple_chosen() -> bool:
	return bool(_kept("simple", false))


## Options > Simple graphics: kept, and used from the next start.
static func choose_simple(on: bool) -> void:
	_keep("simple", on)


static func _keep(key: String, value: Variant) -> void:
	var cfg := ConfigFile.new()
	cfg.load(CHOICE_PATH)   # not there yet is fine
	cfg.set_value("graphics", key, value)
	if cfg.save(CHOICE_PATH) != OK:
		push_warning("RendererRelaunch: couldn't save %s" % CHOICE_PATH)


static func _kept(key: String, otherwise: Variant) -> Variant:
	var cfg := ConfigFile.new()
	return cfg.get_value("graphics", key, otherwise) if cfg.load(CHOICE_PATH) == OK else otherwise


## The driver to draw with on this card: "vulkan" or "d3d12", or "" when both have lost the picture (then Compatibility).
static func driver_for(card: String, lost: Array) -> String:
	for driver: String in ["vulkan", "d3d12"]:
		if not lost.has(driver) and not (driver == "d3d12" and card.to_lower().contains("intel")):
			return driver
	return ""


## At the game's start: if this machine is on simple graphics but the game came up in Forward+, start again in
## Compatibility; if it came up on the wrong driver, start again on the right one. True when it is restarting. The extra
## argument makes sure it can only happen once.
static func apply_choice(tree: SceneTree) -> bool:
	if OS.has_feature("android"):
		return _guard_phone(tree)
	if DisplayServer.get_name() == "headless" or OS.has_feature("web") or OS.has_feature("mobile"):
		return false
	if RenderingServer.get_current_rendering_method() != "forward_plus":
		return false
	var user_args := OS.get_cmdline_user_args()
	var restarted := user_args.has(NO_CHOICE_ARG)
	if simple_chosen() and not restarted:
		_restart(tree, ["--rendering-method", "gl_compatibility"])
		return true
	var driver := RenderingServer.get_current_rendering_driver_name()
	if not players_run() or not driver in ["vulkan", "d3d12"] or not OS.has_feature("windows"):
		return false
	var card := RenderingServer.get_video_adapter_name()
	var lost: Array = _kept("lost", [])
	var right := driver_for(card, lost)
	# On Direct3D 12 with nothing against it: Vulkan couldn't start here, or Direct3D 12 was asked for. Stay on it.
	var stay := driver == "d3d12" and driver_for(card, lost + ["vulkan"]) == "d3d12"
	if not restarted and right != "" and right != driver and not stay:
		_restart(tree, ["--rendering-driver", right])
		return true
	if OS.has_feature("editor"):
		return false
	var check := Timer.new()
	check.wait_time = CARD_CHECK_SECONDS
	check.autostart = true
	check.process_mode = Node.PROCESS_MODE_ALWAYS
	check.timeout.connect(_ask_card)
	tree.root.add_child.call_deferred(check)
	OS.add_logger(LostCard.new(driver, card, lost))
	return false


static func _restart_args(engine_args: Array[String]) -> PackedStringArray:
	var args := PackedStringArray(engine_args)
	if OS.has_feature("editor"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append("--")
	args.append_array(OS.get_cmdline_user_args())
	if not args.has(NO_CHOICE_ARG):
		args.append(NO_CHOICE_ARG)
	return args


static func _restart(tree: SceneTree, engine_args: Array[String]) -> void:
	OS.set_restart_on_exit(true, _restart_args(engine_args))
	tree.quit()


## A lost card can leave the title standing frozen with nothing said. Asking it for a few bytes makes Godot say so, and
## LostCard hears it.
static func _ask_card() -> void:
	var card := RenderingServer.get_rendering_device()
	if card == null:
		return
	var bytes := card.storage_buffer_create(16)
	if bytes.is_valid():
		card.free_rid(bytes)


## Hears the graphics driver say the card is gone (DXGI device removed, hung or reset; Vulkan device lost). Nothing is
## drawn after that, so it remembers a safer way and starts the game again with it. Called from any thread.
class LostCard extends Logger:
	const SIGNS: Array[String] = ["0x887a0005", "0x887a0006", "0x887a0007", "VK_ERROR_DEVICE_LOST"]
	var _next: String   # the driver to go to, "" for Compatibility
	var _lost: Array
	var _lock := Mutex.new()
	var _heard := false

	func _init(driver: String, card: String, lost: Array) -> void:
		_lost = lost + [driver]
		_next = RendererRelaunch.driver_for(card, _lost)

	func _log_message(message: String, _error: bool) -> void:
		_listen(message)

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_listen(code + rationale)

	func _listen(said: String) -> void:
		if not SIGNS.any(func(sign_: String) -> bool: return said.contains(sign_)):
			return
		_lock.lock()
		var first := not _heard
		_heard = true
		_lock.unlock()
		if not first:
			return
		RendererRelaunch._keep("lost", _lost)   # at once: the game may crash before the next line
		if _next == "":
			RendererRelaunch._keep("simple", true)
		RendererRelaunch._start_again.call_deferred(_next)


## A game whose card is gone can't close cleanly, so the new one is started first and this one is stopped.
static func _start_again(driver: String) -> void:
	var engine_args: Array[String] = ["--rendering-driver", driver]
	if driver == "":
		engine_args = ["--rendering-method", "gl_compatibility"]
	if OS.create_process(OS.get_executable_path(), _restart_args(engine_args)) > 0:
		OS.kill(OS.get_process_id())
