extends Node
## Whoever is stood behind a window in Tidesend (docs/recipes/window-rooms.md), each seen from seven sides, as one picture for the game:
##   xvfb-run -a godot --path . --rendering-method gl_compatibility res://tools/window_people/people.tscn -- [--to=assets/houses/windows]
## A row a person, 20 degrees between the pictures, the middle one from straight in front.

const TILE := Vector2i(160, 240)
const TALL := 1.8            ## metres in a tile, feet at the bottom (window_rooms.gdshader, FOLK)
const VIEWS := 7
const STEP := 20.0
const SCALE := 1.15          ## as in the streets (TownCrowd)
## creature, skin, height in Pips, turn of its colour, clip
const WHO: Array[Array] = [["frog", "", 1.1, 0.0, "idle"], ["frog_granny", "", 1.0, 0.0, "idle"], ["otter", "", 1.2, 0.0, "idle_2"], ["hedgehog", "", 1.05, 0.0, "idle"],
		["squirrel_lady", "", 1.15, 0.0, "idle"], ["newt", "", 1.1, 0.0, "idle_2"], ["frog_slim", "", 1.2, 0.08, "idle"], ["goose", "", 1.0, 0.0, "own"]]


func _ready() -> void:
	var to := "assets/houses/windows"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--to="):
			to = a.trim_prefix("--to=")
	var view := SubViewport.new()
	view.size = TILE * 2
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.6, 0.5, 0)
	sun.light_energy = 0.62
	view.add_child(sun)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color.WHITE
	air.environment.ambient_light_energy = 0.44
	view.add_child(air)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = TALL
	cam.position = Vector3(0, TALL * 0.5 - 0.02, 5)
	view.add_child(cam)
	var sheet := Image.create_empty(TILE.x * VIEWS, TILE.y * WHO.size(), false, Image.FORMAT_RGBA8)
	for row in WHO.size():
		var who := WHO[row]
		var body := KitCreature.new()
		body.creature = who[0]
		body.skin = who[1]
		body.height = float(who[2]) * SCALE
		body.hue_turn = who[3]
		body.action = who[4]
		view.add_child(body)
		for i in 3:
			await get_tree().process_frame
		body.process_mode = Node.PROCESS_MODE_DISABLED
		for k in VIEWS:
			body.rotation.y = -deg_to_rad((k - VIEWS / 2) * STEP)
			for i in 2:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := view.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			img.fix_alpha_edges()
			img.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, TILE), Vector2i(k * TILE.x, row * TILE.y))
		body.free()
	sheet.save_webp(to.path_join("people.webp"), true, 0.92)
	sheet.save_png("/tmp/people.png")
	print("PEOPLE ", sheet.get_size())
	get_tree().quit()
