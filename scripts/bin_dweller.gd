class_name BinDweller
extends Node3D
## Somebody already lives in the bins (THE-308). Every few bins Pip searches, the lid comes up and there is a hedgehog
## under it, wearing it: "Occupied." He keeps moving house to get away from Pip, and Pip keeps finding him, until he gives in
## and gets Pip a bin of his own, where it is Pip's turn to say it. Words: lines/dustin.txt; how it fits the bins: docs/recipes/bins.md.
## A visit isn't a search: it doesn't count as one, and that bin holds nothing. Flags: `dustin` is how many visits there have been,
## `dustin:<bin id>` which visit a bin was, `bin_home` the bin that is Pip's.
## Story3D asks `has_scene(id)` before it searches a bin, and plays `run` instead when it says so. A line in (brackets) with "lid" in
## it moves the lid: "lifts" or "up" and whoever is inside comes up under it, "down" or "shut" and it drops.

const FILE := "res://lines/dustin.txt"
const FLAG := "dustin"
const HOME := "bin_home"
const KEY := "bin_key"
## Bins searched before each visit.
const VISITS: Array[int] = [2, 4, 6, 9, 12, 15]
## How much of him shows over the rim on each visit, metres.
const SHOWS: Array[float] = [0.27, 0.27, 0.3, 0.42, 0.46, 0.46]
const HOME_TALKS := 3
const TALL := 0.8                ## how tall he is, metres
const PIP_SHOWS := 0.44
const PIP_SHRINK := 0.8          ## Pip breathes in
const LID_FROM := 0.7            ## where the lid starts, in the bin model's own metres
const HOP_S := 0.55
const CAM_BACK := 3.3
const CLANG := preload("res://assets/audio/town/bin_lid_down.ogg")
const CREAK := preload("res://assets/audio/town/bin_lid_up.ogg")

var _host: Node3D
var _piece: Node3D               ## the bin as the square built it: the holder
var _old: MeshInstance3D         ## its mesh, hidden while this stands in for it
var _can: Node3D
var _lid: Node3D
var _who: Node3D
var _who_tall := TALL
var _shows := 0.3
var _up := 0.0                   ## 0 shut, 1 up
var _rim := 0.0                  ## the top of the can, in the bin model's own metres
var _wobble := 0.0
var _t := 0.0
var _tween: Tween
var _noise := AudioStreamPlayer3D.new()


# --- Whose bin ------------------------------------------------------------------------------------------------

static func visits() -> int:
	return int(GameState.get_flag(FLAG, 0))


## Which visit happened at this bin, 0 for none.
static func visit_at(id: String) -> int:
	return int(GameState.get_flag(FLAG + ":" + id, 0))


static func is_home(id: String) -> bool:
	return String(GameState.get_flag(HOME, "")) == id


## True when he is in this bin: it hasn't been looked in, and enough others have.
static func is_in(id: String) -> bool:
	var n := visits()
	return n < VISITS.size() and not BinSearch.searched(id) and BinSearch.total_searched() >= VISITS[n]


static func has_scene(id: String) -> bool:
	return is_in(id) or visit_at(id) > 0


## The Talk prompt for a bin he has been in, "" for any other. Nothing gives him away beforehand.
static func prompt(id: String) -> String:
	if is_home(id):
		return "Pip's bin (get in)"
	return "Somebody's bin" if visit_at(id) > 0 else ""


## Marks the next visit as made at `id`, with what it gives. Returns which it was, from 1.
static func call_at(id: String) -> int:
	var n := visits() + 1
	GameState.set_flag(FLAG, n)
	GameState.set_flag(FLAG + ":" + id, n)
	GameState.set_flag(id, true)
	Inventory.ensure_started()
	if n == 4:
		GameState.add_item("bog_mint")
	elif n == VISITS.size():
		GameState.set_flag(HOME, id)
		GameState.add_item(KEY)
	return n


# --- The scene ------------------------------------------------------------------------------------------------

## Plays whatever this bin has to say. `entry` is the bin among the square's people (its `bin` is the model).
func run(host: Node3D, entry: Dictionary, id: String, box_top: bool) -> void:
	name = "BinDweller"
	_host = host
	_piece = entry.get("bin")
	var home := is_home(id)
	var been := visit_at(id)
	var conv := ""
	if home:
		var turn := int(GameState.get_flag("bin_home_sits", 0))
		conv = GagMeets.take("bin") if turn > 0 else ""
		if conv == "":
			GameState.set_flag("bin_home_sits", turn + 1)
			conv = "dustin_home_%d" % (turn % HOME_TALKS + 1)
	elif been > 0:
		conv = "dustin_%d_again" % been
	else:
		been = call_at(id)
		conv = "dustin_%d" % been
		_shows = SHOWS[been - 1]
	if is_instance_valid(_piece):
		_stand_in()
		if home:
			_shows = PIP_SHOWS
			await _pip_in()
		elif conv.ends_with("_again"):
			pass
		else:
			_who = _dustin()
	var box := DialogueBox.open(get_tree(), conv, box_top, GagMeets.file_of(conv, FILE))
	if box != null:
		box.line_shown.connect(_on_line.bind(box))
		_on_line(0, box)
		await box.finished
	if not is_inside_tree():
		return
	if home and is_instance_valid(_who):
		await _pip_out()
	elif _up > 0.0:
		_move_lid(false)
		await get_tree().create_timer(0.45).timeout
	if been == VISITS.size() and is_instance_valid(_piece):
		put_sign(_piece, _to_pip())


func _on_line(index: int, box: DialogueBox) -> void:
	if box.speaker_at(index) != "":
		if _up > 0.5 and box.speaker_at(index) != "Pip":
			_wobble = 1.0
		return
	var text := box.text_at(index).to_lower()
	if not text.contains("lid"):
		return
	if text.contains("lifts") or text.contains(" up"):
		_move_lid(true)
	elif text.contains(" down") or text.contains("shut"):
		_move_lid(false)


## Which way the bin sees Pip.
func _to_pip() -> Vector3:
	var pip: Node3D = _host.pip_node()
	var d := pip.global_position - _piece.global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.BACK


## A bin whose lid comes off, drawn over the square's own: the same mesh cut in two under the lid.
func _stand_in() -> void:
	_old = _piece.find_children("*", "MeshInstance3D", true, false)[0]
	global_transform = _old.global_transform
	_old.visible = false
	_can = Node3D.new()
	_lid = Node3D.new()
	add_child(_can)
	add_child(_lid)
	for i in _old.mesh.get_surface_count():
		for top: bool in [false, true]:
			var part := _cut(_old.mesh, i, top)
			if part == null:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = part
			mi.material_override = _old.get_active_material(i)
			(_lid if top else _can).add_child(mi)
			_host._add_hull(mi, 0.03)
			if not top:
				_rim = maxf(_rim, part.get_aabb().end.y)
	_noise.unit_size = 5.0
	_noise.bus = GameSettings.bus("Effects")
	add_child(_noise)
	var way := _to_pip()
	var mid := _piece.global_position.lerp(_host.pip_node().global_position, 0.3)
	var view := clear_view(_host, mid, way)
	_host.set("cam_scene", {"at": mid + Vector3(0.0, 0.85, 0.0), "yaw": view.x, "pitch": deg_to_rad(16.0), "dist": view.y})


## Over one shoulder or the other of whoever stands on the `way` side of `mid`, whichever has no stall in it: [yaw, metres back].
static func clear_view(host: Node3D, mid: Vector3, way: Vector3) -> Vector2:
	var best := Vector2(atan2(way.x, way.z), 0.0)
	for turn: float in [0.62, -0.62, 0.95, -0.95, 0.3, -0.3, 1.4, -1.4]:
		var side := way.rotated(Vector3.UP, turn)
		var across := side.rotated(Vector3.UP, PI / 2.0)
		var back := 1.2
		while back < CAM_BACK:
			var at := mid + side * (back + 0.3)
			if not [0.0, 0.7, -0.7].all(func(w: float) -> bool:
				var p := at + across * w * back / CAM_BACK
				return host._free(Vector2(p.x, p.z))):
				break
			back += 0.3
		if back > best.y + 0.2:
			best = Vector2(atan2(side.x, side.z), back)
	return best


static func _cut(mesh: Mesh, surface: int, top: bool) -> ArrayMesh:
	var a := mesh.surface_get_arrays(surface)
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for k in range(0, index.size(), 3):
		var low := minf(verts[index[k]].y, minf(verts[index[k + 1]].y, verts[index[k + 2]].y))
		if (low > LID_FROM) != top:
			continue
		for m in 3:
			st.set_normal(normals[index[k + m]])
			st.add_vertex(verts[index[k + m]])
		n += 1
	if n == 0:
		return null
	st.index()
	return st.commit()


func _dustin() -> Node3D:
	var who := KitCreature.new()
	who.creature = "hedgehog"
	who.height = TALL
	who.saturation = 0.7      # the sweet shop's hedgehog, but he lives in a bin
	who.brightness = 1.35
	who.action = "idle_2"
	who.walking = true
	who.visible = false
	add_child(who)
	_face(who)
	_who_tall = TALL
	return who


## Stands someone in the middle of the bin, at their own size whatever the bin's is, looking at Pip.
func _face(who: Node3D, size := 1.0) -> void:
	var way := _to_pip()
	who.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)).scaled(Vector3.ONE * size), _piece.global_position)


func _move_lid(up: bool) -> void:
	if _lid == null or up == (_up > 0.5):
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_noise.stream = CREAK if up else CLANG
	_noise.play()
	if up:
		_tween.tween_property(self, "_up", 1.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_tween.tween_property(self, "_up", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_tween.tween_property(_can, "scale", Vector3(1.09, 0.9, 1.09), 0.06)
		_tween.tween_property(_can, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _lid == null:
		return
	_t += delta
	_wobble = maxf(0.0, _wobble - delta * 1.4)
	var s := global_basis.get_scale().y
	_lid.position.y = _up * _shows / s + (_can.scale.y - 1.0) * _rim
	_lid.rotation.z = _up * (0.1 + sin(_t * 1.7) * 0.03) + sin(_t * 21.0) * 0.07 * _wobble
	if is_instance_valid(_who):
		_who.visible = _up > 0.02
		_who.global_position.y = _piece.global_position.y + _rim * s + _up * _shows - _who_tall


# --- Pip's own ------------------------------------------------------------------------------------------------

## Pip hops in. The one in the bin is a copy: the real one stays where he was, out of sight.
func _pip_in() -> void:
	var pip: Node3D = _host.pip_node()
	_who_tall = 1.0
	_who = pip.duplicate(DUPLICATE_GROUPS) as Node3D
	add_child(_who)
	_who.global_transform = pip.global_transform
	var box := AABB()
	for mi: MeshInstance3D in _who.find_children("*", "MeshInstance3D", true, false):
		box = box.merge(mi.global_transform * mi.get_aabb()) if box.has_volume() else mi.global_transform * mi.get_aabb()
	_who_tall = (box.end.y - pip.global_position.y) * PIP_SHRINK
	pip.visible = false
	var held := _who
	_who = null     # the hop has him until he is in
	_lid_aside(true)
	await _hop(held, pip.global_position, _piece.global_position + Vector3(0.0, _rim * global_basis.get_scale().y - _who_tall * 0.55, 0.0), PIP_SHRINK)
	_face(held, pip.scale.y * PIP_SHRINK)
	_who = held
	_up = 1.0
	_lid_aside(false)
	await get_tree().create_timer(0.3).timeout


func _pip_out() -> void:
	var pip: Node3D = _host.pip_node()
	if _up < 0.5:
		_move_lid(true)
		await get_tree().create_timer(0.5).timeout
	var held := _who
	_who = null
	_lid_aside(true)
	await _hop(held, held.global_position, pip.global_position, 1.0)
	_up = 0.0
	pip.visible = true
	held.queue_free()
	_noise.stream = CLANG
	_noise.play()
	_lid_aside(false)


func _hop(who: Node3D, from: Vector3, to: Vector3, size: float) -> void:
	var full: Vector3 = _host.pip_node().scale
	var was := who.scale
	var tween := create_tween()
	tween.tween_method(func(k: float) -> void:
		who.global_position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * 0.75
		who.scale = was.lerp(full * size, k), 0.0, 1.0, HOP_S)
	await tween.finished


func _lid_aside(off: bool) -> void:
	var tween := create_tween()
	tween.tween_property(_lid, "position:x", 0.75 if off else 0.0, 0.18)


## The little board that says whose it is, on the side `way` (world) of a bin the square built.
static func put_sign(piece: Node3D, way: Vector3) -> void:
	if piece.has_node("PipSign"):
		return
	var board := MeshInstance3D.new()
	board.name = "PipSign"
	var plank := BoxMesh.new()
	plank.size = Vector3(0.36, 0.17, 0.025)
	board.mesh = plank
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("e8c68a")
	wood.roughness = 1.0
	board.material_override = wood
	var words := Label3D.new()
	words.text = "PIP"
	words.font = UIStyle.board_font()
	words.font_size = 72
	words.outline_size = 0
	words.pixel_size = 0.0019
	words.modulate = Color("5b3420")
	words.position.z = 0.015
	board.add_child(words)
	piece.add_child(board)
	board.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.BACK, 0.07),
			piece.global_position + Vector3(0.0, 0.52, 0.0) + way * 0.36)


func _exit_tree() -> void:
	if _host == null:
		return
	if is_instance_valid(_old):
		_old.visible = true
	_host.set("cam_scene", {})
	var pip: Node3D = _host.pip_node()
	if is_instance_valid(pip):
		pip.visible = true
