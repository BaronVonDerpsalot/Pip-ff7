extends Node
## Probe for tools/blockout/paint_test: puts Pip at each spot and measures how much of him the accepted shapes hide.
## Args after "--": spots.json out_prefix scene.tscn. Writes <out_prefix>.json (hidden share per spot) and <out_prefix>.png
## (one row per spot: shapes on | shapes off). Hidden share = 1 - (Pip pixels visible with shapes on) / (Pip pixels with shapes off),
## where Pip pixels are those that differ from the same frame with Pip hidden.
const CW := 340
const CH := 340
var _spots: Array = []
var _out := ""
var _screen: Node = null
var _pi := 0
var _step := 0
var _wait := 0
var _sheet: Image = null
var _a: Image
var _b: Image
var _res: Array = []

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_spots = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	_out = a[1]
	_screen = load(a[2]).instantiate()
	add_child(_screen)
	_sheet = Image.create(CW * 2, CH * maxi(1, _spots.size()), false, Image.FORMAT_RGBA8)
	await get_tree().process_frame
	_place()

func _place() -> void:
	var p: Array = _spots[_pi]["pos"]
	_screen.get_node("World/Pip").arrive_at(Vector2(p[0], p[1]), Vector2.DOWN)
	_step = 0
	_set_mode()
	_wait = 25

func _set_mode() -> void:
	# step 0: shapes on, Pip shown (A); 1: shapes on, Pip hidden (B); 2: shapes off, Pip shown (C)
	_screen.get_node("World/Pip").visible = _step != 1
	_screen.get_node("Overhead").visible = _step != 2

func _crop() -> Image:
	var img := get_viewport().get_texture().get_image()
	img.resize(1920, 1080)
	var p: Array = _spots[_pi]["pos"]
	var r := Rect2i(int(p[0]) - CW / 2, int(p[1]) - CH + 60, CW, CH)
	r.position.x = clampi(r.position.x, 0, 1920 - CW)
	r.position.y = clampi(r.position.y, 0, 1080 - CH)
	return img.get_region(r)

func _diff(x: Image, y: Image) -> int:
	var n := 0
	for j in range(0, CH):
		for i in range(0, CW):
			var c := x.get_pixel(i, j)
			var d := y.get_pixel(i, j)
			if absf(c.r - d.r) + absf(c.g - d.g) + absf(c.b - d.b) > 0.12:
				n += 1
	return n

func _process(_d: float) -> void:
	if _screen == null or _wait <= 0 or _pi >= _spots.size():
		return
	_wait -= 1
	if _wait > 0:
		return
	var c := _crop()
	if _step == 0:
		_a = c
		_sheet.blit_rect(c, Rect2i(0, 0, CW, CH), Vector2i(0, CH * _pi))
	elif _step == 1:
		_b = c
	else:
		_sheet.blit_rect(c, Rect2i(0, 0, CW, CH), Vector2i(CW, CH * _pi))
		var full := _diff(c, _b)
		var vis := _diff(_a, _b)
		var s: Dictionary = _spots[_pi].duplicate()
		s["pip_px"] = full
		s["visible_px"] = vis
		s["hidden_share"] = snappedf(1.0 - float(vis) / maxf(1.0, float(full)), 0.01)
		_res.append(s)
	_step += 1
	if _step <= 2:
		_set_mode()
		_wait = 8
		return
	_pi += 1
	if _pi >= _spots.size():
		_sheet.save_png(_out + ".png")
		var f := FileAccess.open(_out + ".json", FileAccess.WRITE)
		f.store_string(JSON.stringify(_res))
		f.close()
		print("probe done ", _out)
		get_tree().quit()
		return
	_place()
