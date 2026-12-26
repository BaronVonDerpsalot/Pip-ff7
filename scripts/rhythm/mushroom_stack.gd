extends Node3D
## Mushroom stacking (THE-16). Mushrooms in the seven four-cell shapes fall into a basket ten wide; fill a row and it
## flies into Pip. WIN_LINES rows fill him up and win it, and then he may carry on for an encore with no end but a full
## basket. The rules are StackBoard, the mushrooms StackForms, the village behind a LiveSet; this is the play, the
## picture and the noise.
## The music is one track in three strengths, all playing at once and faded between: rows close together bring up the
## fuller ones (`_heat`). A second, quicker track takes over at level SECOND_TRACK_LEVEL.
## Controls, by the input actions. Left and right move, down hurries, `fart` (X, Q) turns it back. On a pad `talk` (A)
## turns it and D-pad up drops it, as pads do; on keys up turns it and `talk` (Space) drops it, as keyboards do.
## Keeping a piece for later is Y or a bumper, or C or Shift. ui_cancel leaves from the cards (held, at any time).

const WIN_LINES := 32
## Rows, encore and all, that the badger has special words for.
const GREAT_LINES := 48
const SECOND_TRACK_LEVEL := 3
const DONE_FLAG := "mushroom_stack_done"
const BEST_FLAG := "mushroom_stack_best"
const KEEP_ACTIONS: Array[StringName] = [&"what_now", &"battle_run", &"battle_feed", &"creep", &"run_toggle"]

## Seconds a row takes to fall at the first level, and how long a landed piece may still be moved. Easy mode stretches both.
@export var fall_time := 0.9
@export var lock_delay := 0.7
## Seconds a held left or right waits before it repeats, and between repeats.
@export var repeat_after := 0.17
@export var repeat_every := 0.04

const TRACKS := [
	{"name": "lajuda", "bpm": 118.0, "first_beat": 0.0, "pitch": 1.0},
	{"name": "kiwano", "bpm": 146.0, "first_beat": 0.128, "pitch": 0.7071},   # E down to B flat, for the tuned sounds
]
const STRENGTHS: Array[String] = ["low", "medium", "max"]
const STRENGTH_DB: Array[float] = [6.0, 2.0, 0.0]
const MUSIC_DB := -3.0

## The camera's distance to the basket, and how many cells high the screen is there.
const AWAY := 4.0
const CELLS_HIGH := 20.9
const COLS := StackBoard.COLS
const ROWS := StackBoard.ROWS
const HIDDEN := StackBoard.HIDDEN
const PIP_AT := Vector3(13.2, -8.7, -1.5)
const PIP_TALL := 8.6
const MOUTH := Vector3(13.0, -3.4, 0.6)
const KEPT_AT := Vector3(-8.0, 5.7, 0.0)
const NEXT_AT := Vector3(8.0, 6.3, 0.0)
## The lowest row that words come out of, so there is room for more under them.
const DEEP_SHOUT := HIDDEN + 13.0
const CREAM := Color(1.0, 0.95, 0.82)
const GOLD := Color(1.0, 0.82, 0.3)

## Quietens the music of wherever he was (MinigameLink).
var own_music := true
var board := StackBoard.new()

## idle (the first card), playing, clearing, won, over, leaving
var _state := "idle"
var _encore := false
var _card_wait := 0.0          # a card ignores the button for a moment, so a drop doesn't dismiss it
var _pad := false
var _time := 0.0
var _heat := 0.0               # 0 to 2: which strength of the music is up
var _dir := 0
var _dir_time := 0.0
var _saved := {}               # a turn or a keep pressed while rows were being eaten
var _best := 0
var _was_grounded := false
var _danger := false

var _set: LiveSet
var _stand: Node3D             # everything in cells; the middle of the basket is its origin
var _kick := Vector3.ZERO      # the basket knocked off its place, springing back
var _kick_speed := Vector3.ZERO
var _things: Array = []        # DEEP rows of COLS: the settled mushrooms' nodes, or null
var _piece: Node3D
var _piece_parts: Array[Node3D] = []
var _piece_kind := -1
var _piece_pose := -1
var _spin := 0.0
var _ghost: Node3D
var _eyes: Node3D
var _blink := 2.0
var _kept_show: Node3D
var _next_show: Array[Node3D] = []
var _rim: StandardMaterial3D
var _flies: CPUParticles3D
var _pip: PipLive3D
var _pose: PipTalkPose
var _pip_sprite: Sprite3D
var _chewing := 0.0
var _gulp := 0.0

var _players: Array[AudioStreamPlayer] = []
var _streams: Array[AudioStreamSynchronized] = []
var _playing_track := -1
var _track_mix: Array[float] = [0.0, 0.0]
var _sounds := {}
var _voices: Array[AudioStreamPlayer] = []
var _voice := 0

var _hud: Control
var _score_label: Label
var _level_label: Label
var _tummy: ColorRect
var _tummy_label: Label
var _hint: Label
var _card: Panel
var _card_title: Label
var _card_text: Label
var _shown_score := 0.0


func _ready() -> void:
	_best = int(GameState.get_flag(BEST_FLAG, 0))
	_pad = ButtonHints.using_pad()
	_build_place()
	_build_basket()
	_build_pip()
	_build_hud()
	_build_sound()
	_clear_things()
	_show_card("Mushroom stacking", "Turn them and slot them in.\nFill a row, side to side, and Pip eats it.\n%d rows and he's full." % WIN_LINES)


# --- The picture ---------------------------------------------------------------------------------------------------

func _build_place() -> void:
	_set = LiveSet.new()
	add_child(_set)
	_set.build("autumn", Vector3(22.0, 3.0, 9.0), Vector3(22.0, 3.6, -12.0))
	_stand = Node3D.new()
	_stand.scale = Vector3.ONE * (2.0 * AWAY * tan(deg_to_rad(LiveSet.FOV / 2.0)) / CELLS_HIGH)
	_set.camera.add_child(_stand)
	# The leaves and hedges nearest the camera would come through the basket.
	_set.camera.near = 0.3
	_place_stand()


func _place_stand() -> void:
	_stand.position = Vector3(0.0, -0.02, -AWAY) + _kick * _stand.scale.x
	_stand.rotation = Vector3(deg_to_rad(8.0) + _kick.y * 0.006, 0.03 * sin(_time * 0.5), -_kick.x * 0.008)


func _build_basket() -> void:
	var wood := KitForms.paint(Color(0.62, 0.41, 0.22), 0.07)
	var pale := KitForms.paint(Color(0.78, 0.56, 0.32), 0.05)
	var half := Vector2(COLS, ROWS) / 2.0
	var back := KitForms.paint(Color(0.17, 0.12, 0.13), 0.0)
	var slat := KitForms.paint(Color(0.21, 0.15, 0.15), 0.0)
	var box := BoxMesh.new()
	KitForms.add(_stand, box, back, Vector3(0.0, 0.0, -0.75), Vector3.ZERO, Vector3(COLS, ROWS, 0.1))
	for x in range(0, COLS, 2):   # every other column a shade lighter, to aim by
		KitForms.add(_stand, box, slat, Vector3(x + 0.5 - half.x, 0.0, -0.69), Vector3.ZERO, Vector3(1.0, ROWS, 0.02))
	var frame := Node3D.new()   # baked, so the ink is one width however long the plank
	for side: float in [-1.0, 1.0]:
		StackForms.block(frame, Vector3(0.62, ROWS + 1.0, 1.7), wood, Vector3(side * (half.x + 0.34), 0.0, 0.0))
		for y: float in [-6.6, 0.0, 6.6]:   # rope round the posts
			for i in 3:
				StackForms.block(frame, Vector3(0.8, 0.2, 1.85), pale, Vector3(side * (half.x + 0.34), y + i * 0.2, 0.0))
	StackForms.block(frame, Vector3(COLS + 2.0, 0.72, 1.9), wood, Vector3(0.0, -half.y - 0.38, 0.0))
	# Two little shelves: the one kept for later, and what's coming.
	for shelf: Array in [[KEPT_AT, 3.6], [NEXT_AT, 10.4]]:
		var at: Vector3 = shelf[0]
		var tall: float = shelf[1]
		var middle := Vector3(at.x, at.y + 1.7 - tall / 2.0, -0.9)
		StackForms.block(frame, Vector3(4.1, tall, 0.5), wood, middle)
		StackForms.block(frame, Vector3(3.6, tall - 0.5, 0.5), KitForms.paint(Color(0.24, 0.17, 0.16), 0.0), middle + Vector3(0.0, 0.0, 0.12))
	var built := MeshInstance3D.new()
	built.mesh = KitForms.baked(frame)
	_stand.add_child(built)
	_rim = StandardMaterial3D.new()   # glows with the music, and red when the basket is nearly full
	_rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rim.disable_fog = true
	for side: float in [-1.0, 1.0]:
		KitForms.add(_stand, box, _rim, Vector3(side * (half.x + 0.03), 0.0, 0.55), Vector3.ZERO, Vector3(0.07, ROWS, 0.07))
	KitForms.add(_stand, box, _rim, Vector3(0.0, -half.y - 0.03, 0.55), Vector3.ZERO, Vector3(COLS, 0.07, 0.07))
	_piece = Node3D.new()
	_stand.add_child(_piece)
	_ghost = Node3D.new()
	_stand.add_child(_ghost)
	_flies = _spray(_stand, GOLD, true)
	_flies.one_shot = false
	_flies.explosiveness = 0.0
	_flies.amount = 46
	_flies.lifetime = 3.2
	_flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_flies.emission_box_extents = Vector3(COLS * 0.75, 1.0, 0.8)
	_flies.position = Vector3(0.0, -half.y, 1.0)
	_flies.direction = Vector3.UP
	_flies.spread = 22.0
	_flies.initial_velocity_min = 3.0
	_flies.initial_velocity_max = 7.5
	_flies.gravity = Vector3.ZERO
	_flies.scale_amount_min = 0.12
	_flies.scale_amount_max = 0.34
	_flies.emitting = false


func _build_pip() -> void:
	_pip = PipLive3D.new()
	add_child(_pip)
	_pip.viewport.size = Vector2i(640, 640)
	_pose = _pip.talk_pose()
	_pip_sprite = Sprite3D.new()
	_pip_sprite.texture = _pip.viewport.get_texture()
	_pip_sprite.shaded = false
	_pip_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_pip_sprite.pixel_size = PIP_TALL / 478.0
	_pip_sprite.offset = Vector2(0, 232)   # his feet at the node
	_pip_sprite.position = PIP_AT
	_stand.add_child(_pip_sprite)
	var shade := _dot_card(Color(0.08, 0.05, 0.08, 0.5), false)
	shade.position = PIP_AT + Vector3(0.0, 0.1, -0.3)
	shade.scale = Vector3(8.0, 1.7, 1.0)
	_stand.add_child(shade)


func _dot_card(colour: Color, glow: bool) -> MeshInstance3D:
	var quad := QuadMesh.new()
	var mat := StackForms.dot_paint(glow)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	mat.vertex_color_use_as_albedo = false
	mat.albedo_color = colour
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = mat
	return node


## Where a cell of the basket is, in the stand.
static func spot(cell: Vector2i) -> Vector3:
	return Vector3(cell.x + 0.5 - COLS / 2.0, ROWS / 2.0 - 0.5 - (cell.y - HIDDEN), 0.0)


## The nodes of one piece's cells, joined up, each standing on its foot where nothing of its own is under it.
func _make_cells(on: Node3D, kind: int, cells: Array[Vector2i], from := Vector3.ZERO) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for c in cells:
		var node := Node3D.new()
		node.position = Vector3(c.x, -c.y, 0.0) + from
		var body := MeshInstance3D.new()
		body.mesh = StackForms.cell(kind, not cells.has(c + Vector2i(0, 1)))
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(body)
		if cells.has(c + Vector2i(1, 0)):
			StackForms.neck(node, kind, Vector2i(1, 0))
		if cells.has(c + Vector2i(0, -1)):
			StackForms.neck(node, kind, Vector2i(0, -1)).name = "Up"   # cut when the row above is eaten
		on.add_child(node)
		out.append(node)
	return out


func _dress_piece() -> void:
	for node in _piece_parts:
		node.queue_free()
	var middle := Vector3(1.0, -1.0, 0.0) * (StackBoard.BOX[board.kind] - 1) / 2.0
	_piece_parts = _make_cells(_piece, board.kind, board.cells, -middle)
	_eyes = StackForms.eyes(true)
	_eye_cell(_piece_parts).add_child(_eyes)
	for child in _ghost.get_children():
		child.queue_free()
	for c in board.cells:
		KitForms.add(_ghost, StackForms.soft_box(), StackForms.ghost_paint(board.kind), Vector3(c.x, -c.y, 0.0), Vector3.ZERO, Vector3(0.94, 0.94, 0.5))
	_piece_kind = board.kind
	_piece_pose = board.pose


## The face goes on the cell nearest the middle of the piece, the upper one if two are as near.
func _eye_cell(parts: Array[Node3D]) -> Node3D:
	var middle := Vector3.ZERO
	for p in parts:
		middle += p.position / parts.size()
	var pick := parts[0]
	for p in parts:
		if (p.position - middle).length() - p.position.y * 0.01 < (pick.position - middle).length() - pick.position.y * 0.01 - 0.001:
			pick = p
	return pick


func _piece_home() -> Vector3:
	var middle := Vector3(1.0, -1.0, 0.0) * (StackBoard.BOX[board.kind] - 1) / 2.0
	return spot(board.at) + middle


func _show_shelf() -> void:
	if _kept_show != null:
		_kept_show.queue_free()
		_kept_show = null
	if board.kept >= 0:
		_kept_show = _on_shelf(board.kept, KEPT_AT, 0.78)
	for node in _next_show:
		node.queue_free()
	_next_show.clear()
	for i in mini(StackBoard.AHEAD, board.queue.size()):
		_next_show.append(_on_shelf(board.queue[i], NEXT_AT + Vector3(0.0, -i * 2.42, 0.0), 0.8 if i == 0 else 0.62))
	if not _next_show.is_empty():   # they shuffle up
		for i in _next_show.size():
			var home := _next_show[i].position
			_next_show[i].position.y -= 1.2
			create_tween().tween_property(_next_show[i], "position", home, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_shelf(kind: int, at: Vector3, size: float) -> Node3D:
	var holder := Node3D.new()
	var cells: Array[Vector2i] = []
	cells.assign(StackBoard.SHAPES[kind])
	var low := Vector2(9, 9)
	var high := Vector2(-9, -9)
	for c in cells:
		low = low.min(Vector2(c))
		high = high.max(Vector2(c))
	var parts := _make_cells(holder, kind, cells, Vector3(-(low.x + high.x) / 2.0, (low.y + high.y) / 2.0, 0.0))
	_eye_cell(parts).add_child(StackForms.eyes(true))
	holder.position = at
	holder.scale = Vector3.ONE * size
	_stand.add_child(holder)
	return holder


func _clear_things() -> void:
	for row: Array in _things:
		for node: Node3D in row:
			if node != null:
				node.queue_free()
	_things.clear()
	for r in StackBoard.DEEP:
		_things.append(_no_things())
	_piece.visible = false
	_ghost.visible = false


static func _no_things() -> Array:
	var row: Array = []
	row.resize(COLS)
	return row


# --- Sparks and dust -----------------------------------------------------------------------------------------------

func _spray(on: Node3D, colour: Color, glow: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.material = StackForms.dot_paint(glow)
	p.mesh = quad
	p.local_coords = true
	p.one_shot = true
	p.explosiveness = 1.0
	p.color = colour
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(p)
	return p


## A burst at `at`: `many` dots flying out at up to `speed` cells a second.
func _burst(at: Vector3, colour: Color, many: int, speed: float, size := 0.3, glow := false, fall := -9.0, spread := Vector3(0.3, 0.3, 0.3), life := 0.7) -> void:
	var p := _spray(_stand, colour, glow)
	p.position = at
	p.amount = many
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = spread
	p.direction = Vector3(0.0, 0.5, 0.5)
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.25
	p.initial_velocity_max = speed
	p.damping_min = speed * 0.6
	p.damping_max = speed * 1.1
	p.gravity = Vector3(0.0, fall, 0.0)
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size * 1.3
	p.emitting = true
	p.finished.connect(p.queue_free)


## A ring of light that opens out and goes.
func _ring(at: Vector3, colour: Color, wide: float, seconds := 0.45) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.disable_fog = true
	mat.albedo_color = colour
	var ring := KitForms.ring(_stand, 0.92, 1.0, mat, at, Vector3(PI / 2.0, 0.0, 0.0))
	(ring.mesh as TorusMesh).rings = 64
	ring.scale = Vector3.ONE * 0.3
	var tw := create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(wide, 0.3, wide), seconds).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, seconds)
	tw.chain().tween_callback(ring.queue_free)


## A bar of light along something, gone in a blink: a drop's trail, or a full row.
func _streak(at: Vector3, size: Vector2, colour: Color, seconds: float) -> void:
	var bar := _dot_card(colour, true)
	bar.position = at
	bar.scale = Vector3(size.x, size.y, 1.0)
	_stand.add_child(bar)
	var tw := create_tween().set_parallel()
	tw.tween_property(bar, "scale:x" if size.y > size.x else "scale:y", 0.02, seconds)
	tw.tween_property(bar.material_override, "albedo_color:a", 0.0, seconds)
	tw.chain().tween_callback(bar.queue_free)


func _confetti() -> void:
	for i in 7:
		_burst(Vector3(randf_range(-7.0, 7.0), randf_range(2.0, 8.0), 1.0), StackForms.CAPS[i], 26, 15.0, 0.34, false, -11.0, Vector3(1.0, 0.5, 0.5), 1.6)


func _knock(by: Vector3) -> void:
	_kick_speed += by * GameSettings.shake_strength()


# --- The words -----------------------------------------------------------------------------------------------------

func _label(font_size: int, at: Vector2, size: Vector2, colour := CREAM) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", KitForms.INK)
	l.add_theme_constant_override("outline_size", maxi(8, font_size / 4))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = at
	l.size = size
	return l


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Control.new()
	_hud.size = Vector2(1920, 1080)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hud)
	var kept := _label(36, Vector2(415, 78), Vector2(260, 50))
	kept.text = "For later"
	_hud.add_child(kept)
	var next := _label(36, Vector2(1245, 48), Vector2(260, 50))
	next.text = "Next"
	_hud.add_child(next)
	var board_ := Panel.new()   # a slate behind the numbers, or the village shows through them
	board_.position = Vector2(196, 408)
	board_.size = Vector2(388, 540)
	var slate := StyleBoxFlat.new()
	slate.bg_color = Color(0.13, 0.08, 0.09, 0.72)
	slate.set_corner_radius_all(26)
	board_.add_theme_stylebox_override("panel", slate)
	_hud.add_child(board_)
	_score_label = _label(64, Vector2(200, 420), Vector2(380, 80), GOLD)
	_hud.add_child(_score_label)
	_level_label = _label(36, Vector2(200, 496), Vector2(380, 50))
	_hud.add_child(_level_label)
	var rim := ColorRect.new()
	rim.color = KitForms.INK
	rim.position = Vector2(234, 610)
	rim.size = Vector2(312, 36)
	_hud.add_child(rim)
	_tummy = ColorRect.new()
	_tummy.color = Color(1.0, 0.62, 0.25)
	_tummy.position = Vector2(240, 616)
	_tummy.size = Vector2(0, 24)
	_hud.add_child(_tummy)
	_tummy_label = _label(30, Vector2(200, 556), Vector2(380, 46))
	_hud.add_child(_tummy_label)
	_hint = _label(34, Vector2(200, 664), Vector2(380, 270))
	_hud.add_child(_hint)

	_card = Panel.new()
	_card.position = Vector2(610, 330)
	_card.size = Vector2(700, 400)
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.13, 0.08, 0.09, 0.93)
	look.border_color = Color(0.78, 0.56, 0.32)
	look.set_border_width_all(8)
	look.set_corner_radius_all(30)
	_card.add_theme_stylebox_override("panel", look)
	_hud.add_child(_card)
	_card_title = _label(68, Vector2(10, 30), Vector2(680, 90), GOLD)
	_card.add_child(_card_title)
	_card_text = _label(34, Vector2(10, 126), Vector2(680, 250))
	_card.add_child(_card_text)
	_refresh()


var _card_words := ""

func _show_card(title: String, words: String) -> void:
	_card_title.text = title
	_card_words = words
	_card.visible = true
	_card.pivot_offset = _card.size / 2.0
	_card.scale = Vector2.ONE * 0.7
	create_tween().tween_property(_card, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_card_wait = 0.7
	_refresh()


## What to press, in the player's own buttons.
func _key(action: StringName) -> String:
	var names := GameSettings.binding_name(action, _pad).split(" / ")
	return "Space" if names.has("Space") else names[0]


func _refresh() -> void:
	var go := _key(&"talk")
	var leave := "      %s: leave" % (GameSettings.pad_button_name(JOY_BUTTON_B) if _pad else "Esc") if MinigameLink.active() else ""
	match _state:
		"idle":
			_card_text.text = "%s\n\n%s: start%s" % [_card_words, go, leave]
		"won":
			_card_text.text = "%s\n\n%s: carry on stacking%s" % [_card_words, go, leave]
		"over":
			_card_text.text = "%s\n\n%s: another basket%s" % [_card_words, go, leave]
	var later := "Y or a bumper" if _pad else "C or Shift"
	_hint.text = "%s: turn\n%s: turn back\n%s: drop\nDown: hurry\n%s: for later" % (
			[go, _key(&"fart"), "D-pad up", later] if _pad else ["Up", _key(&"fart"), go, later])
	_level_label.text = "Level %d" % board.level
	var eaten := mini(board.lines, WIN_LINES)
	_tummy_label.text = "Encore! %d rows" % board.lines if _encore else "Pip's tummy %d / %d" % [eaten, WIN_LINES]
	create_tween().tween_property(_tummy, "size:x", 300.0 * eaten / WIN_LINES, 0.3)


## Words that jump up out of the basket and fade.
func _shout(text: String, row: float, colour: Color, font_size := 60, shift := 0.0) -> void:
	row = clampf(row, HIDDEN + 4.0, DEEP_SHOUT)
	var y := 540.0 + shift - (ROWS / 2.0 - 0.5 - (row - HIDDEN)) * 1080.0 / CELLS_HIGH
	var l := _label(font_size, Vector2(460, y - 50.0), Vector2(1000, 100), colour)
	l.text = text
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2.ONE * 0.4
	_hud.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.45)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(l, "position:y", l.position.y - 70.0, 0.35)
	tw.tween_callback(l.queue_free)


# --- The noise -----------------------------------------------------------------------------------------------------

func _build_sound() -> void:
	for sound: String in ["move", "turn", "land", "drop", "keep", "no", "clear_1", "clear_2", "clear_3", "clear_4", "munch", "level", "stuffed"]:
		_sounds[sound] = load("res://assets/audio/stack/%s.ogg" % sound)
	_sounds["fart"] = PipSounds.fart_stream()
	for i in 8:
		var v := AudioStreamPlayer.new()
		v.bus = GameSettings.bus("Effects")
		add_child(v)
		_voices.append(v)
	for track: Dictionary in TRACKS:
		var all := AudioStreamSynchronized.new()
		all.stream_count = STRENGTHS.size()
		for i in STRENGTHS.size():
			var one := load("res://assets/music/%s/%s_%s.ogg" % [track["name"], track["name"], STRENGTHS[i]]) as AudioStreamOggVorbis
			one.loop = true
			all.set_sync_stream(i, one)
			all.set_sync_stream_volume(i, STRENGTH_DB[0] if i == 0 else -60.0)
		var player := AudioStreamPlayer.new()
		player.stream = all
		player.bus = GameSettings.bus("Music")
		player.volume_db = -60.0
		add_child(player)
		_players.append(player)
		_streams.append(all)


func _sound(sound: String, volume := 0.0, pitch := 1.0) -> void:
	var v := _voices[_voice]
	_voice = (_voice + 1) % _voices.size()
	v.stream = PipSounds.fart_stream() if sound == "fart" else _sounds[sound]
	v.volume_db = volume
	v.pitch_scale = pitch
	v.play()


## The tuned sounds, moved into the key of the track that is playing.
func _tuned(sound: String, volume := 0.0) -> void:
	_sound(sound, volume, float(TRACKS[maxi(_playing_track, 0)]["pitch"]))


func _play_track(which: int) -> void:
	if _playing_track == which:
		return
	_playing_track = which
	if which >= 0:
		_players[which].play()


func _step_music(delta: float) -> void:
	# It never sinks right back while he plays: later levels keep the middle strength up.
	var floor_ := clampf(0.15 + 0.17 * (board.level - 1), 0.0, 1.0) if _state in ["playing", "clearing"] else 0.0
	_heat = move_toward(_heat, floor_, delta * 0.085)
	var level := clampf(_heat, 0.0, 2.0)
	for t in _players.size():
		_track_mix[t] = move_toward(_track_mix[t], 1.0 if t == _playing_track else 0.0, delta / 1.2)
		if _track_mix[t] <= 0.0:
			if _players[t].playing:
				_players[t].stop()
			continue
		_players[t].volume_db = MUSIC_DB + linear_to_db(sin(_track_mix[t] * PI / 2.0))
		for i in STRENGTHS.size():
			var up := clampf(1.0 - absf(level - i), 0.0, 1.0)
			var now := db_to_linear(_streams[t].get_sync_stream_volume(i) - STRENGTH_DB[i])
			var to := move_toward(now, sin(up * PI / 2.0), delta * 1.6)
			_streams[t].set_sync_stream_volume(i, STRENGTH_DB[i] + linear_to_db(maxf(to, 0.001)))


## 1 on the music's beat, falling to 0 before the next.
func _beat() -> float:
	if _playing_track < 0 or not _players[_playing_track].playing:
		return 0.0
	var t: Dictionary = TRACKS[_playing_track]
	var at := _players[_playing_track].get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	return pow(1.0 - fposmod((at - float(t["first_beat"])) * float(t["bpm"]) / 60.0, 1.0), 2.0)


# --- Playing -------------------------------------------------------------------------------------------------------

func _start() -> void:
	board.reset()
	_clear_things()
	_encore = false
	_shown_score = 0.0
	_heat = 0.15
	_danger = false
	_play_track(0)
	_go()
	_next_piece()


func _go() -> void:
	_state = "playing"
	_card.visible = false
	_saved = {}
	_refresh()


func _next_piece() -> void:
	board.fall_time = fall_time
	board.lock_delay = lock_delay
	if not board.bring_next():
		_stuffed()
		return
	if _saved.has("keep"):
		board.keep()
	if _saved.has("turn"):
		board.turn(_saved["turn"])
	_saved = {}
	_new_in_hand()


func _new_in_hand() -> void:
	_dress_piece()
	_show_shelf()
	_piece.visible = true
	_ghost.visible = true
	_piece.position = _piece_home() + Vector3(0.0, 0.7, 0.0)
	_piece.scale = Vector3.ONE * 0.6
	_spin = 0.0
	_was_grounded = false
	if board.over:
		_stuffed()


func _shift(dx: int) -> void:
	if board.shift(dx):
		_sound("move", -9.0, randf_range(0.95, 1.05))


func _turn(clockwise: bool) -> void:
	if _state == "clearing":
		_saved["turn"] = clockwise
		return
	if board.turn(clockwise):
		if board.kind != StackBoard.O:
			_spin = PI / 2.0 if clockwise else -PI / 2.0
		_sound("turn", -7.0, 1.0 if clockwise else 0.9)
	else:
		_sound("no", -12.0)


func _keep() -> void:
	if _state == "clearing":
		_saved["keep"] = true
		return
	if board.keep():
		_burst(_piece.position, StackForms.CAPS[_piece_kind], 14, 6.0, 0.3)
		_sound("keep", -3.0)
		_new_in_hand()
	else:
		_sound("no", -12.0)


func _drop() -> void:
	if _state != "playing":
		return
	var from := board.at
	var shape := board.cells.duplicate()
	var kind := board.kind
	var out := board.drop()
	var far: int = out["far"]
	if far > 1:
		var colour := StackForms.CAPS[kind].lightened(0.3)
		colour.a = 0.75
		for c: Vector2i in shape:
			if not shape.has(c + Vector2i(0, -1)):
				var top := spot(c + from)
				_streak(top - Vector3(0.0, far / 2.0, -0.2), Vector2(1.1, far + 2.0), colour, 0.22)
	_knock(Vector3(0.0, -6.0 - minf(far, 14.0) * 0.45, 0.0))
	_sound("drop", -4.0, randf_range(0.94, 1.06))
	Feel.vibrate(0.25, 0.45, 0.07)
	_settled(out)


## A piece has come to rest: its mushrooms join the basket, and full rows are eaten.
func _settled(out: Dictionary) -> void:
	var cells: Array[Vector2i] = out["cells"]
	var kind: int = out["kind"]
	var holder := Node3D.new()
	_stand.add_child(holder)
	var parts := _make_cells(holder, kind, cells)
	_eye_cell(parts).add_child(StackForms.eyes(false))   # asleep the moment they land
	for i in parts.size():
		var node := parts[i]
		holder.remove_child(node)
		_stand.add_child(node)
		node.position = spot(cells[i])
		_things[cells[i].y][cells[i].x] = node
		node.scale = Vector3(1.16, 0.8, 1.1)
		create_tween().tween_property(node, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if not cells.has(cells[i] + Vector2i(0, 1)):
			_burst(spot(cells[i]) + Vector3(0.0, -0.5, 0.5), Color(0.95, 0.88, 0.72, 0.8), 5, 5.0 if out["far"] > 1 else 2.5, 0.32, false, 1.0, Vector3(0.45, 0.05, 0.2), 0.45)
	holder.queue_free()
	_piece.visible = false
	_ghost.visible = false
	if board.over:
		_stuffed()
		return
	var rows: Array[int] = out["rows"]
	if out["twist"]:
		_shout("Toadstool twist!", cells[0].y - 1.0, StackForms.CAPS[StackBoard.T].lightened(0.4), 56)
		_ring(spot(cells[0]), StackForms.CAPS[StackBoard.T], 4.0)
	if rows.is_empty():
		_check_danger()
		_refresh()
		_next_piece()
		return
	_eat(out)


func _eat(out: Dictionary) -> void:
	_state = "clearing"
	var rows: Array[int] = out["rows"]
	var n := rows.size()
	var combo: int = out["combo"]
	var middle := 0.0
	for r in rows:
		middle += float(r) / n
	_heat = minf(_heat + 0.26 * n + 0.22 * combo + (0.4 if n == 4 or out["twist"] else 0.0), 2.0)
	_tuned("clear_%d" % n, minf(combo, 4.0))
	_sound("munch", -4.0, randf_range(0.92, 1.08))
	_chewing = 0.75 + 0.1 * n
	var words: String = ["", "Nom!", "Nom nom!", "Nom nom NOM!", "THE WHOLE LOT!"][n]
	_shout(words, middle, GOLD if n == 4 else CREAM, 58 + n * 12)
	_shout("+%d" % out["points"], middle, CREAM, 40, 46.0 + n * 9.0)
	if combo > 0:
		_shout("%d in a row!" % (combo + 1), middle, Color(1.0, 0.6, 0.35).lerp(Color(1.0, 0.3, 0.6), clampf(combo / 6.0, 0.0, 1.0)), 48 + mini(combo, 6) * 5, -74.0 - n * 9.0)
	if out["streak"]:
		_shout("Greedy!", middle, GOLD, 48, 104.0 + n * 9.0)
	Feel.vibrate(0.3 + 0.12 * n, 0.15 * n, 0.1 + 0.05 * n)
	_knock(Vector3(0.0, 2.0 * n, 0.0))
	for r in rows:
		var y := spot(Vector2i(0, r)).y
		_streak(Vector3(0.0, y, 0.7), Vector2(15.0, 1.5), Color(1.0, 0.95, 0.75, 0.95), 0.3)
		for x in COLS:
			_fly(_things[r][x], Vector2i(x, r), n)
			_things[r][x] = null
		if r + 1 < StackBoard.DEEP:   # what was joined to this row from below is on its own now
			for x in COLS:
				var under: Node3D = _things[r + 1][x]
				if under != null and under.has_node("Up"):
					under.get_node("Up").queue_free()
	if n == 4:
		_big_one(middle)
	if out["empty"]:
		_shout("Not a crumb left!", HIDDEN + 6.0, GOLD, 76)
		_confetti()
	if out["level_up"]:
		_level_up()
	_refresh()
	var tw := create_tween()
	tw.tween_interval(0.3 if n < 4 else 0.45)
	await tw.finished
	_close_up(rows)
	if board.lines >= WIN_LINES and not _encore:
		_win()
		return
	_state = "playing"
	_check_danger()
	_next_piece()


## One mushroom leaves its row and goes to Pip in a high arc, the middle ones first.
func _fly(node: Node3D, from: Vector2i, n: int) -> void:
	if node == null:
		return
	var body := node.get_child(0) as MeshInstance3D
	var kind := board.grid[from.y][from.x]
	var start := node.position
	var late := absf(from.x - 4.5) * 0.024
	var over := start.lerp(MOUTH, 0.45) + Vector3(randf_range(-1.0, 1.0), 5.0 + randf_range(0.0, 3.0), 4.0)
	var end := MOUTH + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.3), 0.0)
	var spin := Vector3(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0), randf_range(-7.0, 7.0))
	var tw := create_tween()
	tw.tween_interval(late)
	tw.tween_callback(func() -> void: _burst(start + Vector3(0.0, 0.0, 0.4), StackForms.CAPS[kind].lightened(0.15), 7 + n * 2, 7.0 + n * 2.0, 0.3, n == 4, -7.0))
	tw.tween_property(node, "scale", Vector3.ONE * 1.25, 0.08)
	tw.tween_method(func(k: float) -> void:
		node.position = start.lerp(over, k).lerp(over.lerp(end, k), k)
		node.rotation = spin * k
		node.scale = Vector3.ONE * lerpf(1.25, 0.35, k * k), 0.0, 1.0, 0.42 + randf() * 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		_gulp = 1.0
		if randf() < 0.5:
			_burst(end, StackForms.CAPS[kind], 4, 5.0, 0.24)
		node.queue_free())
	body.sorting_offset = 1.0


## Four rows at once. Pip is only small.
func _big_one(middle: float) -> void:
	Feel.hit_stop(0.08)
	var at := Vector3(0.0, spot(Vector2i(0, int(middle))).y, 0.8)
	_ring(at, Color(1.0, 0.85, 0.4, 0.9), 12.0, 0.6)
	_ring(at, Color(1.0, 0.5, 0.3, 0.7), 8.0, 0.45)
	_burst(at, GOLD, 60, 26.0, 0.36, true, -6.0, Vector3(4.5, 1.5, 0.3), 1.0)
	var tw := create_tween()
	tw.tween_interval(0.85)
	tw.tween_callback(func() -> void:
		_sound("fart", -2.0)
		_pose.play(&"cheer")
		Feel.rumble(&"fart")
		_burst(PIP_AT + Vector3(-1.4, 1.8, 0.5), Color(0.55, 0.8, 0.3, 0.55), 26, 7.0, 1.5, false, 1.5, Vector3(0.5, 0.4, 0.3), 1.2))


func _level_up() -> void:
	_tuned("level", 1.0)
	_shout("Level %d" % board.level, HIDDEN + 2.0, Color(0.7, 1.0, 0.75), 70)
	for side: float in [-1.0, 1.0]:
		_burst(Vector3(side * 5.4, 0.0, 0.8), Color(0.7, 1.0, 0.6), 36, 8.0, 0.3, true, 3.0, Vector3(0.2, ROWS / 2.0, 0.2), 0.9)
	if board.level >= SECOND_TRACK_LEVEL:
		_play_track(1)


## The rows above come down, with a bounce that runs up the stack.
func _close_up(rows: Array[int]) -> void:
	for r in rows:
		_things.remove_at(r)
		_things.insert(0, _no_things())
	board.clear_rows()
	for r in StackBoard.DEEP:
		for x in COLS:
			var node: Node3D = _things[r][x]
			if node == null:
				continue
			var home := spot(Vector2i(x, r))
			if not node.position.is_equal_approx(home):
				create_tween().tween_property(node, "position", home, 0.2 + (StackBoard.DEEP - r) * 0.006).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_sound("land", -5.0, 0.85)


func _check_danger() -> void:
	_danger = board.height() >= ROWS - 5


func _remember_best() -> bool:
	if board.score <= _best:
		return false
	_best = board.score
	GameState.set_flag(BEST_FLAG, _best)
	return true


func _win() -> void:
	_state = "won"
	MinigameLink.went_by(board.lines, WIN_LINES, GREAT_LINES)
	_encore = true
	_danger = false
	GameState.set_flag(DONE_FLAG)
	var new_best := _remember_best()
	_heat = 2.0
	_confetti()
	_tuned("level", 2.0)
	_pose.play(&"cheer")
	Feel.rumble(&"heavy")
	_show_card("Pip is full!", "%d rows, and he'd still find room for a lolly.\nScore %d%s" % [board.lines, board.score, "   Best yet!" if new_best else "   Best %d" % _best])


func _stuffed() -> void:
	if _state == "over":
		return
	_state = "over"
	MinigameLink.went_by(board.lines, WIN_LINES, GREAT_LINES)
	_piece.visible = false
	_ghost.visible = false
	_danger = false
	var new_best := _remember_best()
	_play_track(-1)
	_sound("stuffed", -2.0)
	_pose.play(&"shake")
	Feel.rumble(&"hurt")
	_knock(Vector3(0.0, -10.0, 0.0))
	for r in StackBoard.DEEP:   # the whole stack slumps, from the top
		for x in COLS:
			var node: Node3D = _things[r][x]
			if node != null:
				var tw := create_tween()
				tw.tween_interval((r - HIDDEN + 4) * 0.03)
				tw.tween_property(node, "rotation:z", randf_range(-0.3, 0.3), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(node, "scale", Vector3(1.05, 0.82, 1.0), 0.3)
	_show_card("The basket's full", "Pip got through %d rows first.\nScore %d%s" % [board.lines, board.score, "   Best yet!" if new_best else "   Best %d" % _best])


# --- Every frame ---------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_card_wait = maxf(0.0, _card_wait - delta)
	if _state == "playing" and not ScreenChanger.busy:
		_steer(delta)
		board.fall_time = fall_time   # easy mode may be switched on half way
		board.lock_delay = lock_delay
		var out := board.tick(delta, Input.get_action_strength("move_down") > 0.5)
		if not out.is_empty():
			_sound("land", -3.0, randf_range(0.95, 1.05))
			_knock(Vector3(0.0, -2.0, 0.0))
			_settled(out)
	if _state == "playing":
		_show_piece(delta)
	_step_music(delta)
	_step_basket(delta)
	_step_pip(delta)
	if absf(_shown_score - board.score) > 0.5:
		_shown_score = move_toward(_shown_score, board.score, maxf(absf(board.score - _shown_score) * 8.0, 60.0) * delta)
	_score_label.text = str(roundi(_shown_score))


## Held left or right, from the stick, the D-pad or the keys. A press has already moved it once (`_unhandled_input`).
func _steer(delta: float) -> void:
	var left := Input.get_action_strength("move_left") > 0.5
	var right := Input.get_action_strength("move_right") > 0.5
	var dir := _dir if left and right else int(right) - int(left)
	if dir != _dir:
		_dir = dir
		_dir_time = 0.0
		if dir != 0:
			_shift(dir)
		return
	if dir == 0:
		return
	_dir_time += delta
	while _dir_time >= repeat_after + repeat_every:
		_dir_time -= repeat_every
		_shift(dir)


func _show_piece(delta: float) -> void:
	if board.kind < 0:
		return
	if _piece_kind != board.kind or _piece_pose != board.pose:
		_dress_piece()
	var home := _piece_home()
	_piece.position = _piece.position.lerp(home, 1.0 - exp(-delta * 34.0))
	_spin = lerpf(_spin, 0.0, 1.0 - exp(-delta * 26.0))
	_piece.scale = _piece.scale.lerp(Vector3.ONE, 1.0 - exp(-delta * 18.0))
	var down := board.grounded()
	if down and not _was_grounded:
		_piece.scale = Vector3(1.08, 0.9, 1.0)
		_sound("land", -14.0, 1.5)
	_was_grounded = down
	# On the ground with time left it shivers, more as the time runs out.
	var left := board.settling / maxf(board.lock_delay, 0.01) if down else 0.0
	_piece.rotation = Vector3(0.0, clampf((home.x - _piece.position.x) * 0.5, -0.5, 0.5), _spin + sin(_time * 55.0) * 0.022 * left)
	_ghost.position = spot(board.landing())
	_ghost.visible = board.landing().y - board.at.y > 0
	# It looks where it is going, blinks, and stares when the basket is nearly full.
	_blink -= delta
	if _blink < -0.1:
		_blink = randf_range(1.2, 3.5)
	_eyes.scale = Vector3(1.0, 0.12 if _blink < 0.0 else 1.0, 1.0) * (1.25 if _danger else 1.0)
	for side: String in ["L", "R"]:
		var pupil := _eyes.get_node(side) as Node3D
		pupil.position.x = (-0.17 if side == "L" else 0.17) + 0.05 * _dir
		pupil.position.y = 0.12 - (0.05 if not down else 0.0)


func _step_basket(delta: float) -> void:
	var step := minf(delta, 1.0 / 30.0)
	_kick_speed += (-_kick * 420.0 - _kick_speed * 22.0) * step
	_kick += _kick_speed * step
	_place_stand()
	var beat := _beat()
	var warm := clampf(_heat / 2.0, 0.0, 1.0)
	var glow := Color(0.5, 0.36, 0.22).lerp(Color(1.0, 0.72, 0.25), warm)
	glow = glow.lerp(Color(1.0, 0.95, 0.75), beat * (0.2 + 0.5 * warm))
	if _danger:
		glow = glow.lerp(Color(1.0, 0.15, 0.1), 0.6 + 0.4 * sin(_time * 9.0))
	_rim.albedo_color = glow
	_flies.emitting = _heat > 0.75
	_flies.speed_scale = 0.6 + _heat * 0.5
	for i in _next_show.size():
		_next_show[i].rotation = Vector3(0.0, sin(_time * 1.6 + i) * 0.25, 0.0)
	if _kept_show != null:
		_kept_show.rotation = Vector3(0.0, sin(_time * 1.4) * 0.25, 0.0)
		_kept_show.scale = Vector3.ONE * (0.78 if board.may_keep else 0.62)


func _step_pip(delta: float) -> void:
	_pip.step(Vector2(-0.45, 1.0), "idle", 1.0, delta)
	_chewing = maxf(0.0, _chewing - delta)
	_gulp = maxf(0.0, _gulp - delta * 7.0)
	var chew := _chewing > 0.0
	_pose.talk = move_toward(_pose.talk, 0.35 if chew else 0.0, delta * 6.0)
	_pose.mouth = move_toward(_pose.mouth, 0.3 + 0.7 * absf(sin(_time * 19.0)) if chew else 0.0, delta * 14.0)
	_pose.step(delta, _state in ["idle", "won", "playing"] and not chew)
	# He fills out as he goes, and bobs to the music.
	var fat := 1.0 + 0.16 * minf(float(board.lines) / WIN_LINES, 1.3)
	var bob := _beat() * 0.02 * clampf(_heat, 0.3, 2.0)
	_pip_sprite.scale = Vector3(fat + _gulp * 0.07 + bob, 1.0 - _gulp * 0.04 - bob, 1.0)


# --- Buttons -------------------------------------------------------------------------------------------------------

## Prompts follow whatever the player last touched.
func _input(event: InputEvent) -> void:
	var pad := _pad
	if event is InputEventJoypadButton:
		pad = true
	elif event is InputEventKey:
		pad = false
	if pad != _pad:
		_pad = pad
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	# The stick is read in `_steer`: one push of it is many events.
	if event.is_echo() or event is InputEventJoypadMotion or ScreenChanger.busy:
		return
	if _state in ["idle", "won", "over"]:
		if event.is_action_pressed("talk") and _card_wait <= 0.0:
			if _state == "won":
				_go()
				_next_piece()
			else:
				_start()
		elif event.is_action_pressed("ui_cancel") and MinigameLink.active():
			_state = "leaving"
			MinigameLink.leave()
		return
	var pad := event is InputEventJoypadButton
	if event.is_action_pressed("fart"):
		_turn(false)
	elif event.is_action_pressed("talk" if pad else "move_up"):
		_turn(true)
	elif event.is_action_pressed("move_up" if pad else "talk"):
		_drop()
	elif _asks_to_keep(event, pad):
		_keep()
	elif _state == "playing":
		for dir: int in [-1, 1]:
			if event.is_action_pressed("move_left" if dir < 0 else "move_right"):
				_dir = dir
				_dir_time = 0.0
				_shift(dir)


func _asks_to_keep(event: InputEvent, pad: bool) -> bool:
	for action in KEEP_ACTIONS:
		if pad and action == &"run_toggle":   # that is the stick's own click, too easy to press while steering
			continue
		if InputMap.has_action(action) and event.is_action_pressed(action):
			return true
	return false
