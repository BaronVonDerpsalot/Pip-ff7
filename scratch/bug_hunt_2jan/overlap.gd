extends Node
## Plays The Divide with the playthrough bot and watches Pip and Firefly's chats: is one ever up at the same time as a talk, a scene, a stranger's line or a game?
##   godot --headless --fixed-fps 60 --path . res://scratch/bug_hunt_2jan/overlap.tscn -- [the bot's own flags]

var _seen := {}
var _chats := 0
var _up := ""


func _ready() -> void:
	process_priority = 1000
	var bot: Node = (load("res://tools/playthrough_bot/divide.tscn") as PackedScene).instantiate()
	get_parent().add_child.call_deferred(bot)
	reparent.call_deferred(get_tree().root)


func _process(_delta: float) -> void:
	var chat: RoadChat = RoadChat._up if is_instance_valid(RoadChat._up) else null
	if chat == null or not chat.talking() or not chat._label.visible:
		_up = ""
		return
	var words := "%s: %s" % [chat._chat["id"], chat._label.text]
	if words != _up:
		_up = words
		_chats += 1
		print("CHAT ", words)
	var tide: Node3D = (chat.get_parent() as TideChat)._place
	var town: Node3D = tide.get("here")
	var folk := TideChat.folk_of(town)
	var wrong: Array[String] = []
	if not get_tree().get_nodes_in_group(&"dialogue_box").is_empty():
		wrong.append("a talk")
	if folk != null and folk._line.visible:
		wrong.append("a stranger: " + folk._line.text)
	if folk != null and (folk.cinematic or folk.talking or folk.away or not folk.film.is_empty()):
		wrong.append("a scene")
	if bool(town.get("held")) or bool(town.get("_riding")):
		wrong.append("a game or a ride")
	if get_tree().get_first_node_in_group(ShopView.GROUP) != null:
		wrong.append("a shop")
	if not String(town.get("_said").text).is_empty() and String(town.get("_said").text).contains("Firefly:"):
		wrong.append("a line of hers along the bottom")
	for w in wrong:
		var key: String = String(chat._chat["id"]) + w
		_seen[key] = int(_seen.get(key, 0)) + 1
		if _seen[key] == 3:   # for more than a frame or two
			print("OVERLAP  %s  over  %s" % [words, w])
