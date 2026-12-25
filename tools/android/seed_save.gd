extends Node
## Only in an APK built with a save folder (build_apk.sh --gift, fourth argument): brings a run over from another
## machine on the first start. build_apk.sh copies this into its throwaway project as an autoload.
## Nothing already on the phone is written over: an autosave that would clash goes into an empty slot.

const FROM := "res://seed_save/"
const DONE := "user://seed_save_done"


func _init() -> void:
	if FileAccess.file_exists(DONE) or not FileAccess.file_exists(FROM + "autosave.cfg") \
			and not FileAccess.file_exists(FROM + "slot_1.cfg"):
		return
	DirAccess.make_dir_recursive_absolute(SaveGame.folder)
	for slot in SaveGame.SLOTS + 1:
		var name := "autosave" if slot == SaveGame.AUTOSAVE else "slot_%d" % slot
		var to := name
		if FileAccess.file_exists(SaveGame.folder + to + ".cfg"):
			to = _empty_slot()
		if to != "":
			_copy(name, to)
	FileAccess.open(DONE, FileAccess.WRITE).store_line("done")


func _empty_slot() -> String:
	for slot in range(SaveGame.SLOTS, 0, -1):
		if not FileAccess.file_exists(SaveGame.folder + "slot_%d.cfg" % slot) \
				and not FileAccess.file_exists(FROM + "slot_%d.cfg" % slot):
			return "slot_%d" % slot
	return ""


func _copy(from: String, to: String) -> void:
	for ext: String in [".cfg", ".png.bytes"]:
		if FileAccess.file_exists(FROM + from + ext):
			var out := FileAccess.open(SaveGame.folder + to + ext.trim_suffix(".bytes"), FileAccess.WRITE)
			out.store_buffer(FileAccess.get_file_as_bytes(FROM + from + ext))
