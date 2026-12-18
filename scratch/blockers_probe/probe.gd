extends Node3D
# Throwaway probe: ox, goose, wheelbarrow and the quest props side by side in the kit's toon look.
const ITEMS := [
	["res://assets/creatures/ox/ox_live.glb", 0.55],
	["res://assets/creatures/goose/goose_live.glb", 0.7],
	["res://assets/creatures/wheelbarrow/wheelbarrow_live.glb", 0.5],
	["res://assets/creatures/props/factory_valve.glb", 0.55],
	["res://assets/creatures/props/bunting_strip.glb", 0.3],
	["res://assets/creatures/props/drum_skin.glb", 0.5],
	["res://assets/creatures/props/fruit_stack.glb", 0.6],
	["res://assets/creatures/props/ice_cream_tub.glb", 0.4],
	["res://assets/creatures/props/band_string.glb", 0.2],
	["res://assets/creatures/props/acorn_trinket.glb", 0.3],
]
func _ready() -> void:
	var x := 0.0
	for it in ITEMS:
		var k := KitCreature.new()
		k.model_override = load(it[0])
		k.height = it[1]
		k.position = Vector3(x, 0, 0)
		if x > 3.7:
			k.position = Vector3(x - 4.5, 1.6, 0)
		add_child(k)
		x += 0.9
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.4
	add_child(cam)
	cam.position = Vector3(2.0, 3.2, 6.0)
	cam.look_at(Vector3(2.0, 0.9, 0.0))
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
	get_viewport().get_texture().get_image().save_png("/home/user/scratch/probe.png")
	get_tree().quit()
