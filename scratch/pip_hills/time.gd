extends Node
func _ready() -> void:
	var t := Time.get_ticks_usec()
	PipLoops._library = PipLoops._make()
	print("make ms ", (Time.get_ticks_usec() - t) / 1000.0, " clips ", PipLoops._library.get_animation_list().size())
	get_tree().quit()
