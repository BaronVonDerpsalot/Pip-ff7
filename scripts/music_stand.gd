class_name MusicStand
extends Node3D
## Fennick's music stand, beside him at the Bandstand. It is bare until Pip brings him something to put on it: the pot that
## rings (THE-223) and the carved King Mothrag (THE-221), next to each other once he has both. Placed by "music_stand" in
## tools/district3d/wickwater_hand.json. LaidOut borrows `make` for the same two things when Pip takes them out of his pocket.

const WOOD := Color("8a5a34")
const WOOD_PALE := Color("c89a62")
const CLAY := Color("c4785a")
const CLAY_DARK := Color("6e3b2b")
const SEEN_TO := 28.0         ## metres: past this it isn't drawn
const LEDGE := Vector3(0.0, 0.86, 0.16)
const EVERY := 0.25           ## seconds between looks at the story flags
## What can stand on it: the flag that puts it there, what `make` calls it, and how far along the ledge it goes.
const THINGS: Array[Array] = [["pot_given", "pot", -0.24], ["mothrag_stand", "carving", 0.24]]

var _host: Node3D
var _on := {}                 # what -> Node3D
var _wait := 0.0


static func attach(host: Node3D, at: Vector3, yaw: float) -> MusicStand:
	var s := MusicStand.new()
	s.name = "MusicStand"
	s._host = host
	s.position = at
	s.rotation_degrees.y = yaw
	host.add_child(s)
	return s


func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0.06, 0.84, 0.06), Vector3(0.0, 0.42, 0.0))
	for i in 3:   # feet
		var turn := Basis(Vector3.UP, TAU * i / 3.0 + PI / 3.0)
		_box(st, Vector3(0.05, 0.05, 0.34), turn * Vector3(0.0, 0.03, 0.17), turn)
	_box(st, Vector3(1.0, 0.04, 0.36), LEDGE - Vector3(0.0, 0.02, 0.0))
	_box(st, Vector3(1.0, 0.06, 0.03), LEDGE + Vector3(0.0, 0.01, 0.18))
	var lean := Basis(Vector3.RIGHT, deg_to_rad(-16.0))
	for y: float in [0.08, 0.28, 0.48]:   # the desk is slats, so whatever stands on it shows from behind too
		_box(st, Vector3(1.0, 0.07, 0.03), LEDGE + Vector3(0.0, 0.0, -0.18) + lean * Vector3(0.0, y, 0.0), lean)
	for x: float in [-0.46, 0.46]:
		_box(st, Vector3(0.05, 0.56, 0.035), LEDGE + Vector3(x, 0.0, -0.19) + lean * Vector3(0.0, 0.26, 0.0), lean)
	_limit(_host.call("_shape", st.commit(), _host.call("_mat", 0, WOOD), Vector3.ZERO, 0.0, self, true, 0.02))
	_look(true)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		_look(false)


## Puts out what the story says is on it. `quiet`: it was there already when Pip came, so nothing hops.
func _look(quiet: bool) -> void:
	for t in THINGS:
		var there: bool = GameState.get_flag(t[0]) == true
		if there == _on.has(t[1]):
			continue
		if not there:
			(_on[t[1]] as Node).queue_free()
			_on.erase(t[1])
			continue
		var thing := make(_host, t[1])
		thing.position = LEDGE + Vector3(t[2], 0.0, 0.0)
		add_child(thing)
		_limit(thing)
		for n in thing.find_children("*", "GeometryInstance3D", true, false):   # the stand's own shadow does for all three
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_on[t[1]] = thing
		if not quiet:
			thing.scale = Vector3.ONE * 0.05
			thing.create_tween().tween_property(thing, "scale", Vector3.ONE, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


static func _limit(root: Node) -> void:
	for n: Node in [root] + root.find_children("*", "GeometryInstance3D", true, false):
		if n is GeometryInstance3D:
			(n as GeometryInstance3D).visibility_range_end = SEEN_TO


## The pot ("pot") or the frog with wings ("carving"), standing on its own origin and facing +z.
static func make(host: Node3D, what: String) -> Node3D:
	var root := Node3D.new()
	if what == "pot":
		# as plain as the rest: a belly, a neck and a lip, and the dark inside
		var clay := _lathe([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.17, 0.09), Vector2(0.185, 0.17), Vector2(0.15, 0.27),
				Vector2(0.115, 0.31), Vector2(0.135, 0.35), Vector2(0.115, 0.355), Vector2(0.1, 0.32)])
		host.call("_shape", clay, host.call("_mat", 0, CLAY), Vector3.ZERO, 0.0, root, true, 0.016)
		host.call("_shape", _lathe([Vector2(0.105, 0.325), Vector2(0.0, 0.32)]), host.call("_mat", 0, CLAY_DARK), Vector3.ZERO, 0.0, root, false)
		return root
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(body, Vector3(0.24, 0.04, 0.2), Vector3(0.0, 0.02, 0.0))
	_ball(body, Vector3(0.1, 0.11, 0.09), Vector3(0.0, 0.14, 0.0))
	_ball(body, Vector3(0.115, 0.075, 0.09), Vector3(0.0, 0.27, 0.02))
	for side: float in [-1.0, 1.0]:
		_ball(body, Vector3(0.038, 0.04, 0.036), Vector3(0.062 * side, 0.335, 0.035))
		_ball(body, Vector3(0.05, 0.035, 0.07), Vector3(0.08 * side, 0.06, 0.05))
	host.call("_shape", body.commit(), host.call("_mat", 0, WOOD_PALE), Vector3.ZERO, 0.0, root, true, 0.014)
	var wings := SurfaceTool.new()
	wings.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		_ball(wings, Vector3(0.125, 0.09, 0.014), Vector3(0.15 * side, 0.27, -0.07), Basis(Vector3.BACK, 0.5 * side))
		_ball(wings, Vector3(0.085, 0.065, 0.014), Vector3(0.12 * side, 0.14, -0.07), Basis(Vector3.BACK, -0.4 * side))
	host.call("_shape", wings.commit(), host.call("_mat", 0, WOOD), Vector3.ZERO, 0.0, root, false)
	var eyes := SurfaceTool.new()
	eyes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		_ball(eyes, Vector3(0.016, 0.018, 0.01), Vector3(0.064 * side, 0.34, 0.07))
	_box(eyes, Vector3(0.12, 0.01, 0.01), Vector3(0.0, 0.258, 0.107))   # a very wide mouth
	host.call("_shape", eyes.commit(), host.call("_mat", 0, Color("3a2416")), Vector3.ZERO, 0.0, root, false)
	return root


static func _box(st: SurfaceTool, size: Vector3, middle: Vector3, turn := Basis()) -> void:
	var m := BoxMesh.new()
	m.size = size
	st.append_from(m, 0, Transform3D(turn, middle))


static func _ball(st: SurfaceTool, radii: Vector3, middle: Vector3, turn := Basis()) -> void:
	var m := SphereMesh.new()
	m.radial_segments = 14
	m.rings = 7
	m.radius = 1.0
	m.height = 2.0
	st.append_from(m, 0, Transform3D(turn * Basis.from_scale(radii), middle))


## A shape turned on a wheel: `line` is (how far out, how high), from the bottom up.
static func _lathe(line: Array[Vector2]) -> ArrayMesh:
	const ROUND := 18
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in line.size() - 1:
		for k in ROUND:
			var a := TAU * k / ROUND
			var b := TAU * ((k + 1) % ROUND) / ROUND
			var quad: Array[Vector3] = []
			for c: Array in [[a, line[i]], [b, line[i]], [b, line[i + 1]], [a, line[i + 1]]]:
				var p: Vector2 = c[1]
				quad.append(Vector3(cos(c[0]) * p.x, p.y, sin(c[0]) * p.x))
			for v: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(quad[v])
	st.generate_normals()
	return st.commit()
