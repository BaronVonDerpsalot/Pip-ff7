extends SceneTree
## godot --headless --path . -s scratch/cave/bot.gd : the bot through each dig, with and without farts.
func _init() -> void:
	for i in DigRules.DIGS.size():
		print("dig %d farting %s | holding it in %s" % [i, DigRules.bot(i), DigRules.bot(i, false)])
	quit()
