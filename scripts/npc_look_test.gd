extends Node3D
## NPC look trial (stage 1, THE de-CGI thread, 2026-12-15). Renders foreman, Fitchwell and Pip side by side on a
## painting once per look variant and saves a contact sheet. Run: godot --path . scenes/npc_look_test.tscn -- out=<dir>
## Pip always has his own fill; the NPCs take each variant's switches (npc_look.gdshader) and/or texture.

const LOOK := preload("res://scripts/npc_look.gdshader")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const PAINT := preload("res://scripts/crowd_paint.gdshader")
const GRAIN := preload("res://assets/pip/live3d/pip_paper_grain_320.png")
const PIP_GLB := preload("res://assets/pip/live3d/pip_live.glb")
const PIP_TEX := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const BACK := preload("res://assets/screens/market_test/market_test.jpg")
const SIZE := Vector2i(640, 400)

var variants: Array = []
var out_dir := "/tmp/w/out"
var tex_over := {}  # name -> Texture2D
var only := ""
var _lmap: ImageTexture
var close := false


func _ready() -> void:
	var armed := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.substr(4)
			armed = true
		if a == "close":
			close = true
		if a.begins_with("only="):
			only = a.substr(5)
	if not armed:
		return  # only render (and quit) when launched with out=<dir>, so tests/test_scenes.gd can load the scene without the run ending
	if DisplayServer.get_name() == "headless":
		return  # needs a real renderer to read pixels back; the smoke test only opens the scene
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = SIZE
	DirAccess.make_dir_recursive_absolute(out_dir)
	for n in ["foreman", "fitchwell"]:
		for tag in ["esrgan", "paint", "paint2"]:
			var p := "res://assets/creatures/%s/trial/%s_%s.png" % [n, n, tag]
			if FileAccess.file_exists(p):
				var img := Image.load_from_file(p)
				if img == null:
					continue
				img.generate_mipmaps()
				tex_over["%s_%s" % [n, tag]] = ImageTexture.create_from_image(img)
	_define()
	_run.call_deferred()


const BEST := {"steps": 3, "ambient_mix": 0.6, "ambient_tint": Vector3(0.86, 0.84, 0.74), "tone_dark": Vector3(0.62, 0.55, 0.66),
	"flatten": 0.4, "tex_soften": 1.5, "tex_levels": 6.0, "tex_sat": 0.92, "paint_noise": 0.12}
const BEST2 := {"steps": 3, "ambient_mix": 0.6, "ambient_tint": Vector3(0.86, 0.84, 0.74), "tone_dark": Vector3(0.62, 0.55, 0.66),
	"flatten": 0.4, "tex_levels": 7.0, "tex_sat": 0.92, "paint_noise": 0.12}


const REF := {"steps": 3, "ambient_mix": 0.3, "ambient_tint": Vector3(0.9, 0.88, 0.8), "flatten": 0.3, "tex_levels": 8.0, "tex_sat": 0.95}


func _define() -> void:
	var amb := Color(0.86, 0.84, 0.74)  # painting's light, warm
	variants = [
		{"name": "0 game now (pip_toon)", "game": true},
		{"name": "1 3-band flat, no spec", "p": {"steps": 3}},
		{"name": "2 two-band + rim", "p": {"steps": 2, "rim": 1.0}},
		{"name": "3 3-band + ambient tint", "p": {"steps": 3, "ambient_mix": 0.8, "ambient_tint": amb, "tone_dark": Vector3(0.62, 0.55, 0.66)}},
		{"name": "4 flatten normals 0.7", "p": {"steps": 3, "flatten": 0.7}},
		{"name": "5 soften tex + 5 levels", "p": {"steps": 3, "tex_soften": 2.0, "tex_levels": 5.0, "tex_sat": 0.9}},
		{"name": "6 paint noise dabs", "p": {"steps": 3, "paint_noise": 0.35}},
		{"name": "7 all of 2+3+4+5+6", "p": {"steps": 2, "rim": 0.8, "ambient_mix": 0.8, "ambient_tint": amb, "tone_dark": Vector3(0.62, 0.55, 0.66), "flatten": 0.6, "tex_soften": 2.0, "tex_levels": 5.0, "paint_noise": 0.3}},
		{"name": "8 ESRGAN tex", "p": {"steps": 3}, "tex": "esrgan"},
		{"name": "9 ESRGAN+Kuwahara tex", "p": {"steps": 3}, "tex": "paint"},
		{"name": "10 best: soft+flat+tint+outline", "p": BEST, "tex": "", "line": 1.6, "ink": Color(0.22, 0.13, 0.12)},
		{"name": "11 best + Kuwahara tex", "p": BEST2, "tex": "paint", "line": 1.6, "ink": Color(0.22, 0.13, 0.12)},
		{"name": "12 best + Kuwahara tex + finish", "p": BEST2, "tex": "paint", "line": 1.6, "ink": Color(0.22, 0.13, 0.12), "finish": true},
		{"name": "13 game toon + finish only", "game": true, "finish": true},
		{"name": "14 game toon + painting light + bounce + finish", "game": true, "lit": true, "finish": true},
		{"name": "15 REFINED: 3-band, Kuwahara tex, flatten, outline x1.25", "p": REF, "tex": "paint", "line": 1.25, "ink": Color(0.2, 0.12, 0.1)},
		{"name": "16 REFINED + finish", "p": REF, "tex": "paint", "line": 1.25, "ink": Color(0.2, 0.12, 0.1), "finish": true},
		{"name": "17 Kuwahara tex on game toon + finish", "game": true, "tex": "paint", "finish": true},
	]


func _run() -> void:
	var tiles: Array[Image] = []
	for v in variants:
		if only != "" and not (" " + only + " ").contains(" " + str(v["name"]).get_slice(" ", 0) + " "):
			continue
		tiles.append(await _render(v))
	var cols := 2
	var rows := ceili(tiles.size() / float(cols))
	var sheet := Image.create(SIZE.x * cols, SIZE.y * rows, false, Image.FORMAT_RGB8)
	for i in tiles.size():
		sheet.blit_rect(tiles[i], Rect2i(Vector2i.ZERO, SIZE), Vector2i((i % cols) * SIZE.x, (i / cols) * SIZE.y))
	sheet.save_png(out_dir + "/sheet.png")
	print("SHEET SAVED ", tiles.size())
	get_tree().quit()


func _render(v: Dictionary) -> Image:
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 19.0
	vp.add_child(cam)
	cam.current = true
	cam.look_at_from_position(Vector3(0, 1.1, 6.4), Vector3(0, 0.66, 0), Vector3.UP)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cast := [["foreman", -1.0, 1.35], ["fitchwell", 0.0, 1.1], ["pip", 1.05, 1.0]]
	if close:
		cast = [["foreman", -0.62, 1.35], ["pip", 0.62, 1.0]]
		cam.fov = 14.0
	for c in cast:
		var k := KitCreature.new()
		if c[0] == "pip":
			k.model_override = PIP_GLB
		else:
			k.creature = c[0]
		k.height = c[2]
		k.position = Vector3(c[1] * (1.15 if not close else 1.0), 0, 0)
		k.rotation.y = deg_to_rad(-18.0 if c[1] < 0 else (0.0 if c[1] == 0 else 18.0))
		vp.add_child(k)
		k.set_meta("who", c[0])
	await get_tree().process_frame
	await get_tree().process_frame
	for k in vp.get_children():
		if k is KitCreature:
			_restyle(k, v)
	# background painting under the 3D layer
	var back := TextureRect.new()
	back.texture = BACK
	back.size = Vector2(SIZE)
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(back)
	var front := TextureRect.new()
	front.texture = vp.get_texture()
	front.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	front.stretch_mode = TextureRect.STRETCH_SCALE
	front.size = Vector2(SIZE)
	if v.get("finish", false):
		var m := ShaderMaterial.new()
		m.shader = PAINT
		m.set_shader_parameter("light_map", ImageTexture.create_from_image(Pip.make_light_map(BACK.get_image())))
		m.set_shader_parameter("painterly", 1)
		m.set_shader_parameter("grain_tex", GRAIN)
		m.set_shader_parameter("grain_strength", 0.12)
		m.set_shader_parameter("grain_tiles", Vector2(2.0, 1.25))
		m.set_shader_parameter("blotch_scale", 4.0)
		front.material = m
	add_child(front)
	for i in 6:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	# label
	var out := img.get_region(Rect2i(Vector2i.ZERO, SIZE))
	print("rendered ", v["name"], " vp ", vp.get_texture().get_size(), " front ", front.size, " win ", get_viewport().size)
	back.queue_free()
	front.queue_free()
	vp.queue_free()
	_stamp(out, v["name"])
	return out


func _light(m: ShaderMaterial) -> void:
	if _lmap == null:
		_lmap = ImageTexture.create_from_image(Pip.make_light_map(BACK.get_image()))
	m.set_shader_parameter("light_map", _lmap)
	m.set_shader_parameter("light_strength", 1.0)
	m.set_shader_parameter("feet_uv", Vector2(0.5, 0.8))
	m.set_shader_parameter("bounce", 0.5)


func _stamp(img: Image, text: String) -> void:
	pass


func _restyle(k: KitCreature, v: Dictionary) -> void:
	var who: String = k.get_meta("who")
	var hull_ink := Color(0.16, 0.10, 0.09)
	for mi: MeshInstance3D in k.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var cur := mi.get_surface_override_material(i) as ShaderMaterial
			if cur == null:
				continue
			if who == "pip":
				cur.set_shader_parameter("base_tex", PIP_TEX)
				if v.get("lit", false):
					_light(cur)
				continue
			if v.get("game", false):
				if v.get("lit", false):
					_light(cur)
				var key := "%s_%s" % [who, v.get("tex", "")]
				if tex_over.has(key):
					cur.set_shader_parameter("base_tex", tex_over[key])
				continue
			var base: Texture2D = cur.get_shader_parameter("base_tex")
			var key2 := "%s_%s" % [who, v.get("tex", "")]
			if v.has("tex") and tex_over.has(key2):
				base = tex_over[key2]
			var m := ShaderMaterial.new()
			m.shader = LOOK
			m.set_shader_parameter("base_tex", base)
			for pk in v.get("p", {}):
				var val = v["p"][pk]
				if val is Color:
					val = Vector3(val.r, val.g, val.b)
				m.set_shader_parameter(pk, val)
			var mm := mi.get_surface_override_material(i) as ShaderMaterial
			var hull := (mm.next_pass as ShaderMaterial).duplicate() as ShaderMaterial
			if v.has("line"):
				hull.set_shader_parameter("thickness", float(hull.get_shader_parameter("thickness")) * v["line"])
			if v.has("ink"):
				var ic: Color = v["ink"]
				hull.set_shader_parameter("ink", ic)
			m.next_pass = hull
			mi.set_surface_override_material(i, m)
