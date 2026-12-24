class_name GrassStir
extends Node
## The grass gets out of Pip's way (THE-323): it parts round him, closes behind him, and lies down flat behind a fart before it springs
## up again. In Wickwater that is the tufts, flowers and clover; on the Prologue's 3D marsh screens, the reeds and tufts. No meshes and no
## draw calls: it only tells the plants' own shaders where he is (grass_stir.gdshaderinc). Off on Low. How-to: docs/recipes/grass-stir.md.

const STEPS := 10               ## as many as the shader takes, and BLASTS too
const BLASTS := 3
const STRIDE := 0.45            ## metres between the places he has been
const FEET_WIDE := 1.1         ## how far round him it parts, in metres
const FEET_HARD := 1.0          ## how far over it goes there, in radians
const CLOSE_S := 0.9            ## seconds before it stands again behind him
const FART_REACH := 5.5         ## metres behind him that a fart flattens
const FART_DOWN_S := 1.1        ## seconds it stays down
const FART_OVER_S := 4.0        ## and when it is all upright again
const BENDS := ["Clump_", "Flower_", "Clover_"]   ## the ground cover that isn't stone or mushroom

var pip_at: Callable            ## where he stands; Vector3.INF when he isn't walking about
var mats: Array[ShaderMaterial] = []
var steps: Array[Vector4] = []  ## x, z, age, 0: for the probe too
var blasts: Array[Vector4] = [] ## x, z, age, power
var _ways: Array[Vector4] = []
var _find: Callable             ## the materials, or none while they aren't made yet
var _host: Node3D
var _farts := 0
var _due := -1.0
var _told := false              ## the plants know of something
var _was := Vector2.INF
var _near: Array[ShaderMaterial] = []   ## the plants and the turf the stir reaches now


static func in_wickwater(host: Node3D) -> GrassStir:
	var g := GrassStir.new()
	g.name = "GrassStir"
	g._host = host
	g._farts = host.farts_let
	g.pip_at = func() -> Vector3:
		var pip: Node3D = host.pip_node()
		return pip.global_position if pip != null and not host._interior_open and host.place_game == null else Vector3.INF
	g._find = func() -> Array[ShaderMaterial]:
		var out: Array[ShaderMaterial] = []
		var made: Dictionary = host._nature_meshes
		if made.size() < host.NATURE_PIECES.size() + host.CLUMPS.size():
			return out
		for piece: String in made:
			var mesh: Mesh = made[piece]
			if mesh != null and BENDS.any(func(b: String) -> bool: return piece.begins_with(b)):
				for i in mesh.get_surface_count():
					var m := mesh.surface_get_material(i) as ShaderMaterial
					if m != null:
						m.set_shader_parameter(&"bends", 1.0)
						out.append(m)
		return out
	host.add_child(g)
	return g


static func in_marsh(view: MarshView3D) -> GrassStir:
	var g := GrassStir.new()
	g.name = "GrassStir"
	g.pip_at = func() -> Vector3: return view._stand_in(view.screen.pip).global_position
	g._find = func() -> Array[ShaderMaterial]: return view.land.bending_cards()
	view.add_child(g)
	return g


func _exit_tree() -> void:
	_hush()   # Wickwater's materials outlive the scene


func _process(delta: float) -> void:
	if mats.is_empty():
		mats = _find.call()
		return
	if _host != null and _host.farts_let != _farts:
		_farts = _host.farts_let
		_due = _host.FART_RELEASE
	if Quality.current() == Quality.Tier.LOW:
		_due = -1.0
		_hush()
		return
	if _due >= 0.0:
		_due -= delta
		if _due < 0.0:
			var pip: Node3D = _host.pip_node()
			if pip != null and not _host._interior_open:
				blast(pip.global_position, -Vector2(sin(pip.rotation.y), cos(pip.rotation.y)), _host.fart_size)
	for i in steps.size():
		steps[i].z += delta
	for i in blasts.size():
		blasts[i].z += delta
	steps.assign(steps.filter(func(s: Vector4) -> bool: return s.z < CLOSE_S))
	while not blasts.is_empty() and blasts[0].z > FART_OVER_S:
		blasts.pop_front()
		_ways.pop_front()
	var p: Vector3 = pip_at.call()
	var at := Vector2(p.x, p.z) if p != Vector3.INF else Vector2.INF
	var moved := at != _was
	if at == Vector2.INF:
		steps.clear()
	elif steps.is_empty() or at.distance_to(Vector2(steps[-1].x, steps[-1].y)) > STRIDE:
		if moved:
			steps.append(Vector4(at.x, at.y, 0.0, 0.0))
			if steps.size() > STEPS - 1:   # the first place in the shader's list is where he is now
				steps.pop_front()
	_was = at
	if _host != null and _host.turfs.size() > 0 and Engine.get_process_frames() % 60 == 0:
		_host.turfs.assign(_host.turfs.filter(func(w: WeakRef) -> bool: return w.get_ref() != null))
	if moved or not steps.is_empty() or not blasts.is_empty():
		_tell(at)


## A gust from `from` that blows towards `way` and lays the grass down.
func blast(from: Vector3, way: Vector2, power := 1.0) -> void:
	if Quality.current() == Quality.Tier.LOW:
		return
	if blasts.size() >= BLASTS:
		blasts.pop_front()
		_ways.pop_front()
	way = way.normalized()
	blasts.append(Vector4(from.x, from.z, 0.0, minf(power, 1.0)))
	_ways.append(Vector4(way.x, way.y, FART_REACH * sqrt(power), FART_DOWN_S))


func _tell(at: Vector2) -> void:
	var list := PackedVector4Array()
	var box := Rect2()
	if at != Vector2.INF:
		list.append(Vector4(at.x, at.y, FEET_HARD, FEET_WIDE))
	for s in steps:
		var left := 1.0 - s.z / CLOSE_S
		list.append(Vector4(s.x, s.y, FEET_HARD * left * left * (3.0 - 2.0 * left), FEET_WIDE * lerpf(0.7, 1.0, left)))
	var known := list.size()
	for i in known:
		var here := Rect2(list[i].x, list[i].y, 0.0, 0.0).grow(list[i].w)
		box = here if i == 0 else box.merge(here)
	for i in blasts.size():
		var here := Rect2(blasts[i].x, blasts[i].y, 0.0, 0.0).grow(_ways[i].z)
		box = here if i == 0 and known == 0 else box.merge(here)
	if known == 0 and blasts.is_empty():
		_hush()
		return
	list.resize(STEPS)
	var mid := box.get_center()
	var reach := box.size.length() * 0.5
	_gather(mid, reach)
	_set_all(&"stir", Vector3(mid.x, mid.y, reach))
	_set_all(&"stir_steps", list)
	_set_all(&"stir_step_count", known)
	if not blasts.is_empty():
		var b := PackedVector4Array(blasts)
		var w := PackedVector4Array(_ways)
		b.resize(BLASTS)
		w.resize(BLASTS)
		_set_all(&"stir_blasts", b)
		_set_all(&"stir_ways", w)
	_set_all(&"stir_blast_count", blasts.size())
	_told = true


## Everything stands up and stays up.
func _hush() -> void:
	steps.clear()
	blasts.clear()
	_ways.clear()
	_was = Vector2.INF
	if _told:
		_told = false
		_gather(Vector2.ZERO, INF)
		_set_all(&"stir", Vector3(0.0, 0.0, -1.0))
		_set_all(&"stir_step_count", 0)
		_set_all(&"stir_blast_count", 0)


## Finds what the stir reaches: every plant, and the turf that lies within `reach` of `mid`. Telling all 75 pieces of turf in town
## cost 0.3 ms a frame. A piece it has just left is told that nothing stirs there.
func _gather(mid: Vector2, reach: float) -> void:
	var was := _near
	_near = mats.duplicate()
	if _host == null:
		return
	var round_ := Rect2(mid, Vector2.ZERO).grow(minf(reach, 1e6))
	for w: WeakRef in _host.turfs:
		var m := w.get_ref() as ShaderMaterial
		if m == null:
			continue
		if not m.has_meta(&"box") or round_.intersects(m.get_meta(&"box"), true):
			_near.append(m)
		elif was.has(m):
			m.set_shader_parameter(&"stir", Vector3(0.0, 0.0, -1.0))


func _set_all(what: StringName, v: Variant) -> void:
	for m in _near:
		m.set_shader_parameter(what, v)
