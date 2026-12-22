extends Node
## Puts the playthrough bot on the root, where it outlives scene changes, and opens the title screen (or `--from=`).
## With `--stress` it is the Prologue's rough player instead (marsh_stress.gd).


func _ready() -> void:
	var path := "res://tools/playthrough_bot/%s.gd" % ("marsh_stress" if OS.get_cmdline_user_args().has("--stress") else "bot")
	var bot: Node = (load(path) as GDScript).new()
	bot.name = "PlaythroughBot"
	get_tree().root.add_child.call_deferred(bot)
