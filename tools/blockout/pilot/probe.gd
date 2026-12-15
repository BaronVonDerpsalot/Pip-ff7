extends Node
## Pilot probe (tools/blockout/pilot): runs screen scenes with Pip at given spots and writes a sheet, one column per scene
## and one row per spot, each crop with Pip in the middle. Args after "--": spots.json out.png scene1 scene2 ...
## Column 0 of the sheet is the first scene with its DepthOcc hidden (what he looks like with no occlusion).
const CW := 360
const CH := 360
var _scenes: Array = []
var _spots: Array = []
var _out := ""
var _screen: Node = null
var _si := 0
var _pi := 0
var _col := 0
var _wait := 0
var _sheet: Image = null

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_spots = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	_out = a[1]
	for i in range(2, a.size()):
		_scenes.append(a[i])
	_sheet = Image.create(CW * (_scenes.size() + 1), CH * _spots.size(), false, Image.FORMAT_RGBA8)
	_load()

func _load() -> void:
	if _screen != null:
		_screen.queue_free()
	var scene_i := 0 if _col == 0 else _col - 1
	var parts: PackedStringArray = String(_scenes[scene_i]).split("@")  # "res://scene.tscn@0.03@0.2" overrides tolerance and ground percentile
	_screen = load(parts[0]).instantiate()
	add_child(_screen)
	await get_tree().process_frame
	if parts.size() > 1:
		var occ := _screen.get_node("Overhead/DepthOcc")
		occ.tolerance = float(parts[1])
		occ._mat.set_shader_parameter("tolerance", float(parts[1]))
		if parts.size() > 2:
			occ.ground_percentile = float(parts[2])
	if _col == 0:
		_screen.get_node("Overhead/DepthOcc").visible = false
		_screen.get_node("Overhead/DepthOcc").process_mode = Node.PROCESS_MODE_DISABLED
	_place()

func _place() -> void:
	var p: Array = _spots[_pi]["pos"]
	_screen.get_node("World/Pip").arrive_at(Vector2(p[0], p[1]), Vector2.DOWN)
	_wait = 25

func _process(_d: float) -> void:
	if _screen == null or _wait <= 0:
		return
	_wait -= 1
	if _wait > 0:
		return
	var img := get_viewport().get_texture().get_image()
	img.resize(1920, 1080)
	var p: Array = _spots[_pi]["pos"]
	var r := Rect2i(int(p[0]) - CW / 2, int(p[1]) - CH + 60, CW, CH)
	r.position.x = clampi(r.position.x, 0, 1920 - CW)
	r.position.y = clampi(r.position.y, 0, 1080 - CH)
	_sheet.blit_rect(img, r, Vector2i(CW * _col, CH * _pi))
	if _pi == 0 and _col == 0:
		img.save_png(_out.replace(".png", "_full0.png"))
	_pi += 1
	if _pi >= _spots.size():
		_pi = 0
		_col += 1
		if _col > _scenes.size():
			_sheet.save_png(_out)
			print("probe sheet written ", _out)
			get_tree().quit()
			return
		_load()
		return
	_place()
