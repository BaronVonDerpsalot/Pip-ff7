extends Node
## Once anyone has spoken in The Divide, do the camera stick and his turning still work? (The hint line once reset both every frame.)
## godot --headless --fixed-fps 60 --path . res://scratch/toll_stuck/probe.tscn

func _ready() -> void:
	var tide: Node = (load("res://scenes/grey/tidesend.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(tide)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = tide
	while tide.here == null or not tide.here.built:
		await get_tree().process_frame
	run(tide.here)

func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func press(action: String, secs: float) -> void:
	Input.action_press(action)
	await wait(int(secs * 60))
	Input.action_release(action)
	await wait(2)

func run(town: Node) -> void:
	await wait(10)
	town.folk._arrived = true
	town.folk.heard["dv_tolliver"] = 1
	town.folk.heard["dv_tolliver_bribe"] = 1
	await wait(10)
	var yaw: float = town._yaw
	await press("camera_left", 0.7)
	var turned := absf(angle_difference(yaw, town._yaw))
	print("%s camera stick turned it %.2f rad (near='%s')" % ["PASS" if turned > 1.0 else "FAIL", turned, town._near()])
	var faced: float = town.pip.look.rotation.y
	await press("move_down", 0.7)
	var went: float = absf(angle_difference(faced, town.pip.look.rotation.y))
	print("%s walking back turned him %.2f rad" % ["PASS" if went > 1.0 else "FAIL", went])
	get_tree().quit()
