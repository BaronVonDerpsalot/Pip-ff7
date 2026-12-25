extends SceneTree
## Run by build_apk.sh on its throwaway copy of the project: an Android export needs ETC2/ASTC texture import.


func _init() -> void:
	ProjectSettings.set_setting("rendering/textures/vram_compression/import_etc2_astc", true)
	quit(ProjectSettings.save())
