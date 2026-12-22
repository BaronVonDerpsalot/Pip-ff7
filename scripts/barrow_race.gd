class_name BarrowRace
extends Node3D
## What the festival barrow race looks like (THE-243): the rivals and their barrows, a gate at each checkpoint, a light and an
## arrow over the next one, and chevrons on the ground that lead Pip there. The clock, the checkpoints and who wins stay in
## district_3d.gd (race_tick), which makes one of these when a race with a `route:` begins and drops it when it ends.
## Data, in the `== race` block of lines/story_3d.txt: `route:` the way round, x,z points with a | at each checkpoint;
## `gates:` a name for each checkpoint and the finish.

const GOLD := Color("ffd35c")
const ARROW := Color("ff7a1a")      ## chevrons: gold is lost on sunlit paving
const DONE := Color("7bd86a")
const WAIT := Color("e8e0cc")
## Creature, skin, its height in Pips, its pace (m/s; Pip runs at 3.45), and its place across the road.
const RIVALS := [
	["squirrel", "twitch", 1.0, 3.3, -1.4],
	["frog", "spawnbury", 1.05, 3.05, 1.9],
	["badger", "", 1.2, 2.8, -2.5],
]
const EASY_PACE := 0.8      ## of the rivals' speed, in easy mode
const CHEVRONS := 7
const CHEVRON_GAP := 4.0

var pip_s := 0.0          ## how far round Pip is, in metres
var gates: Array[Vector2] = []
var names: PackedStringArray = []

var _host: Node3D
var _path := PackedVector2Array()
var _at := PackedFloat32Array()     # how far along the route each point is
var _legs: Array[Vector2] = []      # the first and last metre of each leg
var _rivals: Array[Dictionary] = []
var _posts: Array[StandardMaterial3D] = []
var _beacon: Node3D
var _arrow: Node3D
var _chevrons: Array[MeshInstance3D] = []
var _next := -1
var _t := 0.0


func setup(host: Node3D, block: Dictionary) -> void:
	_host = host
	names = String(block.get("gates", "")).split("|", false)
	for leg in String(block["route"]).split("|", false):
		var from := _at[-1] if not _at.is_empty() else 0.0
		for pt in leg.split(" ", false):
			var p := _xz(pt)
			_at.append((_at[-1] + p.distance_to(_path[-1])) if not _path.is_empty() else 0.0)
			_path.append(p)
		_legs.append(Vector2(from, _at[-1]))
	for c in String(block.get("check", "")).split("|", false):
		gates.append(_xz(c))
	gates.append(_xz(String(block.get("finish", ""))))
	for i in gates.size():
		_build_gate(i)
	_build_beacon()
	for i in RIVALS.size():
		_build_rival(i)
	step(0.0, _path[0], 0)


## Every physics step: Pip's place on the route, and everyone else's.
func step(delta: float, at: Vector2, next: int) -> void:
	_t += delta
	if next != _next:
		_next = next
		for i in _posts.size():
			_posts[i].albedo_color = DONE if i < next else (GOLD if i == next else WAIT)
			_posts[i].emission = _posts[i].albedo_color
			_posts[i].emission_energy_multiplier = 0.9 if i == next else 0.15
		var g := gates[mini(next, gates.size() - 1)]
		_beacon.position = Vector3(g.x, _ground(g), g.y)
	pip_s = _nearest(at, _legs[mini(next, _legs.size() - 1)])
	_step_rivals(delta)
	_arrow.position.y = 5.6 + 0.35 * sin(_t * 4.0)
	_arrow.rotation.y = _t * 1.8
	_step_chevrons()


## 1 for first.
func place() -> int:
	var n := 1
	for r in _rivals:
		if float(r["s"]) > pip_s:
			n += 1
	return n


static func ordinal(n: int) -> String:
	return ["1st", "2nd", "3rd"][n - 1] if n < 4 else "%dth" % n


## The race is over: the markers go at once, the gates and rivals a few seconds later.
func finish() -> void:
	for c in _chevrons:
		c.visible = false
	_beacon.visible = false
	var tw := create_tween()
	tw.tween_interval(6.0)
	tw.tween_callback(queue_free)


# --- The way round --------------------------------------------------------------------------------------------

static func _xz(text: String) -> Vector2:
	return Vector2(float(text.get_slice(",", 0)), float(text.get_slice(",", 1)))


func _ground(p: Vector2) -> float:
	return float(_host.call("_ground_y", p.x, p.y))


## The metre of the route nearest a spot, looking only at one leg (the road is run both ways).
func _nearest(p: Vector2, leg: Vector2) -> float:
	var best := INF
	var out := leg.x
	for i in _path.size() - 1:
		if _at[i] < leg.x - 0.01 or _at[i + 1] > leg.y + 0.01 or _at[i + 1] <= _at[i]:
			continue
		var q := Geometry2D.get_closest_point_to_segment(p, _path[i], _path[i + 1])
		if q.distance_to(p) < best:
			best = q.distance_to(p)
			out = _at[i] + q.distance_to(_path[i])
	return out


## Where the route is at metre s, and which way it runs there: x, z, and the direction's x, z.
func along(s: float) -> Array[Vector2]:
	var i := 0
	while i < _path.size() - 2 and _at[i + 1] < s:
		i += 1
	var dir := (_path[i + 1] - _path[i]).normalized()
	return [_path[i] + dir * minf(s - _at[i], _at[i + 1] - _at[i]), dir]


# --- Rivals ---------------------------------------------------------------------------------------------------

func _build_rival(i: int) -> void:
	var def: Array = RIVALS[i]
	var kc := KitCreature.new()
	kc.creature = def[0]
	kc.skin = def[1]
	kc.height = def[2]
	kc.walking = true
	kc.scale = Vector3.ONE * 1.15
	var body := Node3D.new()
	body.add_child(kc)
	# the same barrow Pip has, held at the same height
	var hold := Node3D.new()
	hold.scale = Vector3.ONE * 0.26 * float(def[2])
	var barrow := (load(PipBarrow.MODEL) as PackedScene).instantiate() as Node3D
	barrow.transform = PipBarrow._barrow_at(PipBarrow.PITCH)
	hold.add_child(barrow)
	body.add_child(hold)
	add_child(body)
	_host.call("_creature_tint", hold, null, 0.012)
	_rivals.append({"node": body, "hold": hold, "s": 1.5 + 1.2 * i, "pace": def[3] * (EASY_PACE if MinigameAssist.easy() else 1.0), "lane": def[4]})
	_put_rival(_rivals[-1], 1.0)


func _step_rivals(delta: float) -> void:
	for i in _rivals.size():
		var r := _rivals[i]
		var s: float = r["s"]
		if s >= _at[-1]:
			continue
		# each has good and bad stretches, and nobody gets so far off that there is no race
		var pace: float = float(r["pace"]) * (1.0 + 0.13 * sin(_t * 0.37 + i * 2.1)) * clampf(1.0 + (pip_s - s) * 0.008, 0.8, 1.18)
		r["s"] = minf(s + pace * delta, _at[-1])
		_put_rival(r, minf(1.0, delta * 4.0))


func _put_rival(r: Dictionary, k: float) -> void:
	var node: Node3D = r["node"]
	var way := along(r["s"])
	var side := Vector2(-way[1].y, way[1].x) * float(r["lane"])
	var p := Vector2(node.position.x, node.position.z).lerp(way[0] + side, k)
	node.position = Vector3(p.x, _ground(p), p.y)
	node.rotation.y = lerp_angle(node.rotation.y, atan2(way[1].x, way[1].y), k)
	(r["hold"] as Node3D).rotation.z = 0.05 * sin(_t * 9.0 + float(r["lane"]))


# --- Gates and markers ----------------------------------------------------------------------------------------

func _build_gate(i: int) -> void:
	# it stands where the route comes in, square to it
	var way := along(maxf(_legs[i].y - 4.0, 0.0))
	var root := Node3D.new()
	root.position = Vector3(way[0].x, _ground(way[0]), way[0].y)
	root.rotation.y = atan2(way[1].x, way[1].y)
	add_child(root)
	var m := StandardMaterial3D.new()
	m.emission_enabled = true
	_posts.append(m)
	for x: float in [-4.2, 4.2]:
		var pole := CylinderMesh.new()
		pole.top_radius = 0.09
		pole.bottom_radius = 0.13
		pole.height = 4.0
		_mesh(root, pole, m, Vector3(x, 2.0, 0))
		var ball := SphereMesh.new()
		ball.radius = 0.24
		ball.height = 0.48
		_mesh(root, ball, m, Vector3(x, 4.1, 0))
	var cloth := BoxMesh.new()
	cloth.size = Vector3(8.4, 0.9, 0.06)
	_mesh(root, cloth, m, Vector3(0, 3.5, 0))
	for face in 2:
		var label := Label3D.new()
		label.text = names[i].strip_edges() if i < names.size() else str(i + 1)
		label.font_size = 96
		label.pixel_size = 0.0075
		label.modulate = Color("3a2a1c")
		label.outline_size = 0
		label.position = Vector3(0, 3.5, 0.05 if face == 0 else -0.05)
		label.rotation.y = 0.0 if face == 0 else PI
		root.add_child(label)


func _build_beacon() -> void:
	_beacon = Node3D.new()
	add_child(_beacon)
	var beam := CylinderMesh.new()
	beam.top_radius = 0.9
	beam.bottom_radius = 0.9
	beam.height = 30.0
	beam.cap_top = false
	beam.cap_bottom = false
	_mesh(_beacon, beam, _glow_mat(0.16), Vector3(0, 15.0, 0))
	_arrow = Node3D.new()
	_beacon.add_child(_arrow)
	var head := CylinderMesh.new()
	head.top_radius = 0.75
	head.bottom_radius = 0.0
	head.height = 1.1
	head.radial_segments = 4
	_mesh(_arrow, head, _glow_mat(1.0), Vector3.ZERO)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-1.0, 1.0]:
		var quad: Array[Vector3] = [Vector3(0, 0, 0.9), Vector3(0, 0, 0.1), Vector3(x * 1.4, 0, -0.9), Vector3(x * 1.4, 0, -0.1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(quad[k])
	var shape := st.commit()
	for i in CHEVRONS:
		_chevrons.append(_mesh(self, shape, _glow_mat(0.8), Vector3.ZERO))


func _step_chevrons() -> void:
	var leg := _legs[mini(_next, _legs.size() - 1)]
	var first := (floorf(pip_s / CHEVRON_GAP) + 1.0) * CHEVRON_GAP
	for i in _chevrons.size():
		var s := first + i * CHEVRON_GAP
		var c := _chevrons[i]
		c.visible = s < leg.y
		if not c.visible:
			continue
		var way := along(s)
		c.position = Vector3(way[0].x, _ground(way[0]) + 0.12, way[0].y)
		c.rotation.y = atan2(way[1].x, way[1].y)
		# a pulse that runs the way he should
		var k := 0.55 + 0.45 * pow(0.5 + 0.5 * sin(_t * 7.0 - s * 0.6), 2.0)
		(c.material_override as StandardMaterial3D).albedo_color = Color(ARROW, k)


func _glow_mat(alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(GOLD, alpha)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _mesh(parent: Node, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
