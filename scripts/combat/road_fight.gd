class_name RoadFight
extends Node
## A battle on top of the town (THE-276): the murk swirls in, the town stops, TurnFight plays in it or over it,
## and it closes back to the same step. Nothing is loaded again. `await RoadFight.open(...)` gives how it ended.

const UNEVEN := 0.35   ## metres up or down within five of him

var battle: TurnFight
var _held := false
static var _current: RoadFight


## With `place` ({"ground": Callable, "at": Vector2, "hide": Array[Node3D]}) it is fought there, in the town itself
## (BattleStage), with the town's own Pip and foes out of the way; without one, over a painting.
static func open(tree: SceneTree, group: String, first := "", place := {}) -> String:
	if ScreenChanger.busy:
		return ""
	var fight := RoadFight.new()
	fight.process_mode = Node.PROCESS_MODE_ALWAYS
	_current = fight
	tree.root.add_child(fight)
	var result: String = await fight._play(group, first, place)
	fight.queue_free()
	return result


## Stops the fight where it is, or lets it go on: it runs while the game is paused, so a menu over it has to say so. Without this a
## press meant for the review list could end the fight behind it (2026-12-30).
static func hold(on: bool) -> void:
	if is_instance_valid(_current):
		_current._held = on
		_current.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_ALWAYS


## Pip is leaving for somewhere else in the middle of it: gone, with nothing to come back to.
static func drop() -> void:
	if not is_instance_valid(_current) or _current.is_queued_for_deletion():
		return
	_current.get_tree().root.disable_3d = false
	_current.free()
	Combat.on_top = false
	Combat.first = ""
	Combat.place = {}


## A `place` right where Pip is standing in a town of the new game ("hide" is him alone), or {} anywhere else, and where the
## ground is too uneven for everybody to stand on.
static func here(scene: Node) -> Dictionary:
	var town := scene.get("here") as Node3D if scene != null else null
	if town == null or town.get("ground") == null or town.get("pip") == null:
		return {}
	var pip: Node3D = town.get("pip")
	var stand := func(at: Vector2) -> float: return town.get("ground").call("stand", at)
	var at := Vector2(pip.position.x, pip.position.z)
	for i in 24:
		var near := at + Vector2.from_angle(TAU * i / 12.0) * (2.5 if i < 12 else 5.0)
		if absf(float(stand.call(near)) - float(stand.call(at))) > UNEVEN:
			return {}
	var gone := [pip]
	if town.get("firefly") != null:   # the road's own: the fight brings one
		gone.append(town.get("firefly"))
	return {"ground": stand, "at": at, "hide": gone}


func _play(group: String, first: String, place: Dictionary) -> String:
	var tree := get_tree()
	var scene := tree.current_scene
	Combat.group = group
	Combat.first = first
	Combat.return_to = ""
	Combat.lab = false
	Combat.on_top = true
	Combat.rumble(0.3, 0.6, 0.2)
	Combat.place = place
	var hidden: Array[CanvasLayer] = []
	var away: Array[Node3D] = []
	var was_cam := tree.root.get_camera_3d()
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
		if place.is_empty():
			tree.root.disable_3d = true   # the town is kept, not drawn; the fighters have viewports of their own
			var back := CanvasLayer.new()
			back.layer = -1
			var black := ColorRect.new()
			black.color = Color.BLACK
			black.set_anchors_preset(Control.PRESET_FULL_RECT)
			back.add_child(black)
			add_child(back)
		var gone: Array = place.get("hide", []).duplicate()
		var next_door: Node3D = scene.call("out_of_a_fight") if scene != null and scene.has_method("out_of_a_fight") else null
		if next_door != null:
			gone.append(next_door)
		for thing: Node3D in gone:
			if thing.visible:
				thing.visible = false
				away.append(thing)
		battle = (load(Combat.TURN_SCENE) as PackedScene).instantiate()
		battle.fight_over.connect(func(r: String) -> void: ended[0] = r)
		add_child(battle)
		while not battle.fit_to_see:   # it draws everything once under the murk, so nothing stops it later
			await tree.process_frame)
	while ended[0] == "":
		await tree.process_frame
	await tree.create_timer(0.3).timeout
	while _held:
		await tree.process_frame
	var result: String = ended[0]
	Combat.on_top = false
	Combat.first = ""
	Combat.place = {}
	await ScreenChanger.swirl_through(func() -> void:
		battle.free()
		tree.root.disable_3d = false
		if is_instance_valid(was_cam):
			was_cam.make_current()
		for thing in away:
			if is_instance_valid(thing):
				thing.visible = true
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
