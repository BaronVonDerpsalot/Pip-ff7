class_name FakeoutPeel
extends CanvasLayer
## The end of the fakeout (THE-241): the last pixelly picture, frozen, peels off the screen tile by tile like old
## wallpaper, starting where Pip's fart went off, with the real game already running behind it. It lives on the tree's
## root, so it outlasts the change of scene: `cover()`, then `follow_on(scene)`.

const COLS := 32
const ROWS := 18
## Seconds from the first tile letting go to the last, and how long each takes to fall.
const SPREAD := 1.9
const FALL := 1.1

signal finished

var _sheet: Control
var _image: Texture2D
var _origin := Vector2.ZERO
var _t := -1.0
var _rng := RandomNumberGenerator.new()
var _late := PackedFloat32Array()
var _spin := PackedFloat32Array()


## Lays `image` over everything; `origin` (0..1 of the screen) is where the peeling starts.
static func cover(tree: SceneTree, image: Texture2D, origin := Vector2(0.5, 0.5)) -> FakeoutPeel:
	var peel := FakeoutPeel.new()
	peel._image = image
	peel._origin = origin
	peel.name = "FakeoutPeel"
	tree.root.add_child(peel)
	return peel


func _ready() -> void:
	layer = 90  # over the game and its dialogue, under ScreenChanger's veil
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 2
	for i in COLS * ROWS:
		_late.append(_rng.randf_range(0.0, 0.35))
		_spin.append(_rng.randf_range(-2.6, 2.6))
	_sheet = Control.new()
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)


## Changes to `path` under cover, gives it a few frames to draw itself, then peels. ScreenChanger counts as busy until
## the first tiles have gone, so nobody starts talking behind the wallpaper.
func follow_on(path: String) -> void:
	if ScreenChanger.busy:
		return
	ScreenChanger.busy = true
	await get_tree().process_frame
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	for i in 6:
		await get_tree().process_frame
	peel()
	await finished
	ScreenChanger.busy = false
	ScreenChanger.arrived.emit()


func peel() -> void:
	_t = 0.0


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += minf(delta, 0.05)  # a loading hitch must not skip the show
	_sheet.queue_redraw()
	if _t > SPREAD + FALL + 0.4:
		set_process(false)
		finished.emit()
		queue_free()


func _draw_sheet() -> void:
	var view := _sheet.size
	var cell := Vector2(view.x / COLS, view.y / ROWS)
	var src := _image.get_size() / Vector2(COLS, ROWS)
	var from := _origin * view
	var far := view.length() * 0.6
	# The tiles still stuck down first, then the falling ones over them.
	for n in COLS * ROWS * 2:
		var falling := n >= COLS * ROWS
		var i := n % (COLS * ROWS)
		var x := i % COLS
		var y := i / COLS
		var home := Vector2(x, y) * cell
		var middle := home + cell * 0.5
		var region := Rect2(Vector2(x, y) * src, src)
		var start := middle.distance_to(from) / far * (SPREAD - 0.35) + _late[i]
		var k := clampf((_t - start) / FALL, 0.0, 1.0) if _t >= 0.0 else 0.0
		if k >= 1.0 or falling != (k > 0.0):
			continue
		if not falling:
			_sheet.draw_texture_rect_region(_image, Rect2(home, cell + Vector2.ONE), region)
			continue
		# It curls (narrows and tips), swings out from the middle, then drops.
		var out := (middle - from).normalized() * 90.0 * sin(k * PI * 0.5)
		var at := middle + out + Vector2(sin(k * 5.0 + _spin[i]) * 26.0, 1100.0 * k * k - 60.0 * sin(k * PI))
		var tilt := Vector2(cos(k * 5.5 + _spin[i] * 0.2), 1.0 - 0.35 * k)
		_sheet.draw_set_transform(at, _spin[i] * k, tilt)
		var shade := 1.0 - 0.35 * absf(sin(k * 5.5))
		_sheet.draw_texture_rect_region(_image, Rect2(-cell * 0.5, cell), region, Color(shade, shade, shade, 1.0 - k * k))
	_sheet.draw_set_transform(Vector2.ZERO)
