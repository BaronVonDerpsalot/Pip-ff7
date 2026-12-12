class_name RendererRelaunch
## Opens one scene in the Forward+ renderer while the rest of the game stays on Compatibility (THE-104).
##
## Godot picks its renderer once, when the program starts, so a scene can't switch it. Instead the game quits and
## starts itself again with `--rendering-method forward_plus` and asks for the scene with a user arg after `--`;
## ScreenChanger opens it as soon as the restarted game boots. project.godot and the export presets don't change.
## Web and phone builds can only run Compatibility, so there the scene just opens where it is, in that renderer.
## If a PC can't start Forward+, Godot falls back to Compatibility by itself, and the scene still opens.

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


## The scene a relaunch asked for, or "" on a normal start.
static func pending_scene() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(SCENE_ARG):
			return arg.trim_prefix(SCENE_ARG)
	return ""
