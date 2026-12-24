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

const CHOICE_PATH := "user://renderer.cfg"
const NO_CHOICE_ARG := "--keep-renderer"   # this start was already a restart (or a probe): don't restart again
const SCENE_ARG := "--open-scene="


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


## Somebody is playing (or the playthrough bot is): not a probe or a screenshot run, which are started with arguments of
## their own. The restart into simple graphics adds one too, and that is still somebody playing.
static func players_run(args := OS.get_cmdline_user_args()) -> bool:
	return args.has("--bot") or Array(args).all(func(a: String) -> bool: return a == NO_CHOICE_ARG)


## The scene a relaunch asked for, or "" on a normal start.
static func pending_scene() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(SCENE_ARG):
			return arg.trim_prefix(SCENE_ARG)
	return ""


## Is "Simple graphics" chosen on this machine?
static func simple_chosen() -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(CHOICE_PATH) == OK and bool(cfg.get_value("graphics", "simple", false))


## Options > Simple graphics: kept, and used from the next start.
static func choose_simple(on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "simple", on)
	if cfg.save(CHOICE_PATH) != OK:
		push_warning("RendererRelaunch: couldn't save %s" % CHOICE_PATH)


## At the game's start: if this machine is on simple graphics but the game came up in Forward+, start again in
## Compatibility. True when it is restarting. The extra argument makes sure it can only happen once.
static func apply_choice(tree: SceneTree) -> bool:
	if DisplayServer.get_name() == "headless" or OS.has_feature("web") or OS.has_feature("mobile"):
		return false
	var user_args := OS.get_cmdline_user_args()
	if user_args.has(NO_CHOICE_ARG) or not simple_chosen() or RenderingServer.get_current_rendering_method() != "forward_plus":
		return false
	var args := PackedStringArray(["--rendering-method", "gl_compatibility"])
	if OS.has_feature("editor"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append("--")
	args.append_array(user_args)
	args.append(NO_CHOICE_ARG)
	OS.set_restart_on_exit(true, args)
	tree.quit()
	return true
