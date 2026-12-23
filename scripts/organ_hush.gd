class_name OrganHush
extends Node3D
## The hush round the sleeping Bog Organ (THE-202): until the murk comes the stewards keep a rope round its pond, and Pip can
## only creep past, on tiptoe, however hard he pushes. If he tries to run or lets one off, the nearest steward shushes him.
## The one way inside the rope is the sneak along the bank (the lullaby, data/minigames/spots.json), at night, for the pots.
## The stewards' telling-off is the cutscene `organ_stewards`; who they are and what they say is in lines/story_3d.txt.

const POND := Vector2(0, 190)
const ROPE_R := 9.3        ## round the pond (8 m), with room to talk to whoever stands outside it
const HUSH_R := 18.0       ## he creeps this near
const PACE := 0.8          ## of his walk
const POSTS := 22
const POST_H := 0.95
const SAG := 0.22
const STEWARDS: Array[String] = ["organ_steward", "organ_steward_2"]
const SHUSH_GAP := 6.0     ## seconds between one shush and the next
const RAN: Array[String] = ["(whispering) Walking. WALKING.", "(whispering) Soup! Think of soup!", "(whispering) Feet!",
	"(whispering) Is that a RUN?"]
const PARPED: Array[String] = ["(whispering) What was THAT?", "(whispering) Was that a pipe? Tell me that was a pipe.",
	"(whispering) ...It smiled. Did you see? It smiled."]

## In the host's blockers all the time; no size when the rope is down.
var blocker := {"c": POND, "r": 0.0}
var _host: Node3D
var _label: Label3D
var _left := 0.0
var _rest := 0.0
var _said := 0
var _farts := 0


## Whether the rope is up.
static func up() -> bool:
	return not QuestLog.passes("ch:wk_murk") and not QuestLog.passes("flag:wickwater_done")


static func attach(host: Node3D) -> OrganHush:
	var o := OrganHush.new()
	o.name = "OrganHush"
	o._host = host
	host.add_child(o)
	return o


func _ready() -> void:
	_build_rope()
	_label = Label3D.new()
	_label.add_to_group(&"speech")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 64
	_label.pixel_size = 0.006
	_label.outline_size = 18
	_label.modulate = Color("fff1d0")
	_label.outline_modulate = Color("2b2033")
	_label.visible = false
	add_child(_label)
	_farts = int(_host.get("farts_let"))
	_tidy()


func _process(delta: float) -> void:
	_tidy()
	_rest = maxf(_rest - delta, 0.0)
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_label.visible = false
	var farts := int(_host.get("farts_let"))
	if farts != _farts:
		_farts = farts
		if near():
			_rest = 0.0
			_shush(PARPED)


func _tidy() -> void:
	var on := up()
	blocker["r"] = ROPE_R if on else 0.0
	visible = on and _host.get("place_game") == null   # the sneak is inside it


## Whether Pip is where he has to creep.
func near() -> bool:
	var pip := _host.get("_pip") as Node3D
	return pip != null and up() and Vector2(pip.position.x, pip.position.z).distance_to(POND) < HUSH_R


func speaking() -> bool:
	return _left > 0.0


## He is trying to run in here.
func running() -> void:
	if _rest <= 0.0:
		_shush(RAN)


func _shush(words: Array[String]) -> void:
	var story := _host.get("_story") as Story3D
	if story == null or story.busy or not GameState.get_flag("organ_told"):
		return
	var pip := (_host.get("_pip") as Node3D).position
	var from := Vector3.INF
	for id in STEWARDS:
		var at: Vector3 = _host.call("npc_position", id)
		if at != Vector3.INF and (from == Vector3.INF or at.distance_to(pip) < from.distance_to(pip)):
			from = at
	if from == Vector3.INF:
		return
	_label.text = Babble.shown(words[_said % words.size()])
	_said += 1
	_label.position = from + Vector3(0, 2.1, 0)
	_label.visible = true
	_left = 2.6
	_rest = SHUSH_GAP


## Posts in the ground and a sagging rope between them, all one mesh each.
func _build_rope() -> void:
	var post := CylinderMesh.new()
	post.top_radius = 0.07
	post.bottom_radius = 0.09
	post.height = POST_H
	post.radial_segments = 8
	var posts := MultiMesh.new()
	posts.transform_format = MultiMesh.TRANSFORM_3D
	posts.mesh = post
	posts.instance_count = POSTS
	var tops: Array[Vector3] = []
	for i in POSTS:
		var a := TAU * float(i) / POSTS
		var p := POND + Vector2(sin(a), cos(a)) * (ROPE_R - 0.35)
		var y := float(_host.call("_ground_y", p.x, p.y))
		posts.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(p.x, y + POST_H / 2.0, p.y)))
		tops.append(Vector3(p.x, y + POST_H - 0.12, p.y))
	var stakes := MultiMeshInstance3D.new()
	stakes.multimesh = posts
	stakes.material_override = _host.call("_mat", 0, Color("8a5f3c")) as Material
	add_child(stakes)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in POSTS:
		var from := tops[i]
		var to := tops[(i + 1) % POSTS]
		var last := from
		for k in range(1, 7):
			var f := k / 6.0
			var at := from.lerp(to, f) - Vector3(0, SAG * 4.0 * f * (1.0 - f), 0)
			_length(st, last, at)
			last = at
	var rope := MeshInstance3D.new()
	rope.mesh = st.commit()
	rope.material_override = _host.call("_mat", 0, Color("c8463c")) as Material
	add_child(rope)


## A square length of rope from `a` to `b`.
func _length(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var side := (b - a).cross(Vector3.UP).normalized() * 0.045
	var lift := Vector3(0, 0.045, 0)
	var round_: Array[Vector3] = [side + lift, -side + lift, -side - lift, side - lift]
	for i in 4:
		var p := round_[i]
		var q := round_[(i + 1) % 4]
		st.set_normal((p + q).normalized())
		for v: Vector3 in [a + p, b + p, b + q, a + p, b + q, a + q]:
			st.add_vertex(v)
