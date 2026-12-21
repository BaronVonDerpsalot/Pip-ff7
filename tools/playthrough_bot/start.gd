extends Node
## Puts the playthrough bot on the root, where it outlives scene changes, and opens the title screen (or `--from=`).


func _ready() -> void:
	var bot: Node = (load("res://tools/playthrough_bot/bot.gd") as GDScript).new()
	bot.name = "PlaythroughBot"
	get_tree().root.add_child.call_deferred(bot)
