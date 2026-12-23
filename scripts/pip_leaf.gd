class_name PipLeaf
extends BoneAttachment3D
## Pip never sleeps. He rests his eyes, and keeps a leaf in the air by blowing on it (the user, 2026-12-23), so this is what
## shows instead of Zs. He breathes in as the leaf rocks down to him, and puffs it up again just before it lands; now and then
## he opens one eye to see that it's still there. Used by PipLive3D (the marsh, fights) and TitleWorld.
## `on` starts and stops it. It breathes for PipRestPose and shapes PipFace's mouth. Distances are in his model's units.

## Seconds from one puff to the next, and the share of that the leaf spends going up.
const PERIOD := 4.4
const RISE := 0.26
## How high over his mouth the leaf is when he blows, and at the top.
const LOW := 0.65
const HIGH := 2.2
## How far it rocks to each side on the way down, how many times, and how far it tips, in degrees.
const SWING := 0.6
const ROCKS := 1.5
const TIP := 34.0
## How far its face leans to the camera, in degrees, so it is never seen edge on.
const LEAN := 30.0
const LENGTH := 0.86
## His mouth, from the head bone, in the head's own rest axes (up, and out of his face).
const MOUTH_UP := 0.2
const MOUTH_OUT := 0.75
## He peeks once in this many puffs, while the leaf comes down.
const PEEK_EVERY := 4
const PEEK := Vector2(0.45, 0.8)

## An autumn leaf: a green one is lost against the marsh.
const LIT := Color("f7b733")
const SHADE := Color("e07a26")
const RIB := Color("fff0b0")
const INK := Color("33241b")

var on := false
var pose: PipRestPose
var face: PipFace

var _leaf: MeshInstance3D
var _t := 0.0
var _shown := 0.0
var _fall := 0.0
var _from := Vector3.ZERO   # where it was when he got up
var _puffs := 0


## Puts one on a Pip whose skeleton already has `with_pose` and `with_face`.
static func give(skeleton: Skeleton3D, with_pose: PipRestPose, with_face: PipFace) -> PipLeaf:
	var leaf := PipLeaf.new()
	leaf.pose = with_pose
	leaf.face = with_face
	leaf.bone_name = "head"
	skeleton.add_child(leaf)
	return leaf


func _ready() -> void:
	_leaf = MeshInstance3D.new()
	_leaf.mesh = _shape()
	_leaf.top_level = true
	_leaf.visible = false
	add_child(_leaf)


func _process(delta: float) -> void:
	if on:
		if _shown == 0.0:
			_t = RISE * PERIOD   # the first one drifts down to him
			_puffs = 0
		_fall = 0.0
		_shown = move_toward(_shown, 1.0, delta / 0.8)
		_t += delta
		if _t >= PERIOD:
			_t -= PERIOD
			_puffs += 1
	else:   # he's up: it drops
		if _shown == 1.0:
			face.mood = &"neutral"
		_fall += delta
		_shown = move_toward(_shown, 0.0, delta / 0.5)
	var p := _t / PERIOD
	pose.breath = smoothstep(0.55, 0.95, p) + 1.0 - smoothstep(0.0, 0.16, p) if on and (p > 0.5 or _puffs > 0) else 0.0
	pose.peek = 0.0
	if on:
		face.mood = &"blow" if p < 0.17 and _puffs > 0 or p > 0.95 else &"neutral"
		if _puffs % PEEK_EVERY == PEEK_EVERY - 2:
			# with the eye we can see
			var ours := 1.0 if (get_parent() as Node3D).global_basis.x.dot(_to_camera()) > 0.0 else -1.0
			pose.peek = ours * smoothstep(PEEK.x, PEEK.x + 0.05, p) * (1.0 - smoothstep(PEEK.y - 0.05, PEEK.y, p))
	_leaf.visible = _shown > 0.0
	if _leaf.visible:
		_put(p)


## The way to the camera, along the ground.
func _to_camera() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var to := camera.global_basis.z if camera != null else Vector3.BACK
	return Vector3(to.x, 0.0, to.z).normalized()


func _put(p: float) -> void:
	var size := (get_parent() as Node3D).global_basis.get_scale().x
	var head := global_basis.orthonormalized()
	var skeleton := get_parent() as Skeleton3D
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone_name)).basis.orthonormalized()
	var mouth := global_position + head * rest.inverse() * Vector3(0.0, MOUTH_UP, MOUTH_OUT) * size
	var side := skeleton.global_basis.x.normalized()
	var along := side.cross(Vector3.UP).normalized()
	var high := 0.0
	var rock := 0.0
	var spin := 0.0
	if p < RISE:
		var k := p / RISE
		high = lerpf(LOW, HIGH, 1.0 - pow(1.0 - k, 2.4))
		spin = TAU * (1.0 - pow(1.0 - k, 2.0))
	else:
		var k := (p - RISE) / (1.0 - RISE)
		rock = sin(k * TAU * ROCKS) * sin(k * PI)
		high = lerpf(HIGH, LOW, k) + 0.12 * absf(rock)   # it climbs a little at the end of each swing
	var tip := deg_to_rad(TIP) * (rock if p >= RISE else 0.35 * sin(p / RISE * PI))
	var to := mouth + (Vector3.UP * high + along * rock * SWING) * size
	if on:
		_from = to
	else:
		to = _from + (Vector3.DOWN * 5.0 * _fall * _fall + along * _fall) * size
	var flat := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	var turned := Basis(Vector3.UP.cross(_to_camera()), deg_to_rad(LEAN)) * Basis(side, tip) * Basis(Vector3.UP, spin) * flat
	_leaf.global_transform = Transform3D(turned.scaled(Vector3.ONE * size * _shown), to)


## A leaf lying flat along x, curled a little, inked round the edge as he is, a light rib down the middle and a stalk.
static func _shape() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 14
	const EDGE := 0.05
	var strip := func(a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3, colour: Color) -> void:
		for v: Vector3 in [a0, b0, a1, b0, b1, a1]:
			st.set_color(colour)
			st.add_vertex(v)
	var at := func(u: float, wide: float) -> Vector3:   # u along it, `wide` across: it dips along and cups across
		return Vector3((u - 0.5) * LENGTH, 0.1 * LENGTH * (4.0 * (u - 0.5) * (u - 0.5)) + 0.9 * wide * wide, wide)
	for i in STEPS:
		var u0 := float(i) / STEPS
		var u1 := float(i + 1) / STEPS
		var w0 := _half_width(u0)
		var w1 := _half_width(u1)
		for way: float in [-1.0, 1.0]:
			strip.call(at.call(u0, 0.018 * way), at.call(u0, w0 * way), at.call(u1, 0.018 * way), at.call(u1, w1 * way), LIT if way > 0.0 else SHADE)
			strip.call(at.call(u0, w0 * way), at.call(u0, (w0 + EDGE * 0.7) * way), at.call(u1, w1 * way), at.call(u1, (w1 + EDGE * 0.7) * way), INK)
		strip.call(at.call(u0, -0.018), at.call(u0, 0.018), at.call(u1, -0.018), at.call(u1, 0.018), RIB)
	strip.call(at.call(0.0, -0.03), at.call(0.0, 0.03), at.call(-0.28, -0.02), at.call(-0.28, 0.02), INK)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	st.set_material(mat)
	return st.commit()


static func _half_width(u: float) -> float:
	return 0.27 * LENGTH * pow(sin(pow(u, 0.75) * PI), 0.9) if u > 0.0 and u < 1.0 else 0.0
