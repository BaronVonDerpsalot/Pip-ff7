extends Node3D
# Throwaway probe: the mega lolly in the kit's toon look, beside Pip, the ox, the fruit stack and the hand-held lolly.
const ITEMS := [
	["res://assets/pip/live3d/pip_live.glb", 0.9],
	["res://assets/creatures/ox/ox_live.glb", 0.55],
	["res://assets/creatures/props/fruit_stack.glb", 0.6],
	["res://assets/creatures/props/ice_lolly.glb", 0.3],
	["res://assets/creatures/props/mega_lolly.glb", 1.2],
]
func _ready() -> void:
	var x := 0.0
	for it in ITEMS:
		var k := KitCreature.new()
		k.model_override = load(it[0])
		k.height = it[1]
		k.position = Vector3(x, 0, 0)
		add_child(k)
		x += 1.0
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.4
	add_child(cam)
	cam.position = Vector3(2.0, 1.2, 6.0)
	cam.look_at(Vector3(2.0, 0.55, 0.0))
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-45, 30, 0)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.82, 0.88, 0.78)
	add_child(we)
	for i in 8:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	get_tree().quit()
