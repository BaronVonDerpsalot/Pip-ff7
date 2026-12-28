class_name RoadFight
extends Node
## A battle on top of the town (THE-276): the murk swirls in, the town stops and isn't drawn, TurnFight plays over it,
## and it closes back to the same step. Nothing is loaded again. `await RoadFight.open(...)` gives how it ended.

var battle: TurnFight


static func open(tree: SceneTree, group: String, first := "") -> String:
	if ScreenChanger.busy:
		return ""
	var fight := RoadFight.new()
	fight.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child(fight)
	var result: String = await fight._play(group, first)
	fight.queue_free()
	return result


func _play(group: String, first: String) -> String:
	var tree := get_tree()
	var scene := tree.current_scene
	Combat.group = group
	Combat.first = first
	Combat.return_to = ""
	Combat.lab = false
	Combat.on_top = true
	Combat.rumble(0.3, 0.6, 0.2)
	var hidden: Array[CanvasLayer] = []
	var had_music := is_instance_valid(Music._instance)
	var mood := Music._instance.target if had_music else 0.0
	var ended := [""]
	await ScreenChanger.swirl_through(func() -> void:
		tree.paused = true
		if scene != null:
			for layer: CanvasLayer in scene.find_children("*", "CanvasLayer", true, false):
				if layer.visible:
					layer.visible = false
					hidden.append(layer)
		tree.root.disable_3d = true   # the town is kept, not drawn; the fighters have viewports of their own
		var back := CanvasLayer.new()
		back.layer = -1
		var black := ColorRect.new()
		black.color = Color.BLACK
		black.set_anchors_preset(Control.PRESET_FULL_RECT)
		back.add_child(black)
		add_child(back)
		battle = (load(Combat.TURN_SCENE) as PackedScene).instantiate()
		battle.fight_over.connect(func(r: String) -> void: ended[0] = r)
		add_child(battle))
	while ended[0] == "":
		await tree.process_frame
	await tree.create_timer(0.3).timeout
	var result: String = ended[0]
	Combat.on_top = false
	Combat.first = ""
	await ScreenChanger.swirl_through(func() -> void:
		battle.free()
		tree.root.disable_3d = false
		for layer in hidden:
			if is_instance_valid(layer):
				layer.visible = true
		tree.paused = false
		if had_music:
			Music._instance.drive(mood)
		elif is_instance_valid(Music._instance):
			Music._instance.queue_free())
	if result == "lost":
		Combat.game_over()
	return result
