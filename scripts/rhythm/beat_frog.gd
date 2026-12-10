class_name BeatFrog
extends Node
## Moves one KitCreature frog to the music, for the rhythm games (Later: Minigames). The kit's frog has only a
## walk clip, held on its first frame, so every move here is made by turning bones on top of that pose: a bob on
## each beat, a sway every two, a throat puff and head tilt while it sings, poses for the dance moves, and a
## turn to glare at Pip. The game sets `beat` every frame from its BeatClock and calls sing(), strike() or
## stare(); everything else follows the beat by itself.
##
## Add it as a child of the KitCreature. It runs after the creature has reset its pose each frame, and leaves
## the creature kit's own script untouched.

## The creature it moves (its parent).
var frog: KitCreature
## Where the music is, in beats (BeatClock.beat_now()), set by the game each frame.
var beat := 0.0
## How much it grooves when it has nothing else to do: 0 still, 1 full bob and sway.
var groove := 1.0
## 0 to 1: how much it's singing right now (throat puffed, head back, arms out). Eases back to 0 by itself.
var singing := 0.0
## Where it turns to look while staring, in its parent's space (Pip's spot). Staring holds until `stare_until`.
var stare_at := Vector3(0, 0, 6)
## 0 to 1: how far it has nodded off (the band minigame). Its groove fades, its head drops onto its chest, its
## shoulders slump and its arms hang; past halfway it breathes slow and deep.
var dozing := 0.0
var stare_until := -INF

var _move := ""
var _move_beat := -INF
var _skeleton: Skeleton3D
var _base := {}       # bone index -> pose rotation of the held frame
var _axes := {}       # bone index -> Basis that turns skeleton-space axes into the bone's parent space
var _bones := {}      # name -> index
var _scale := Vector3.ONE
var _yaw := 0.0
var _home_yaw := 0.0
var _home := Vector3.ZERO
var _arm_left := "LeftArm"   # the arm bone on the screen's left as it faces the camera
var _arm_right := "RightArm"

const BONES := ["Hips", "Spine", "Spine01", "Spine02", "neck", "Head", "LeftArm", "RightArm", "LeftForeArm",
	"RightForeArm", "LeftUpLeg", "RightUpLeg"]


func _ready() -> void:
	frog = get_parent() as KitCreature
	# After the KitCreature (priority 0) has put its held frame back.
	process_priority = 10
	_scale = frog.scale
	_home_yaw = frog.rotation.y
	_yaw = _home_yaw
	_home = frog.position


## Sings for a moment (a croak): the puff jumps to `amount` and falls away over about a beat.
func sing(amount := 1.0) -> void:
	singing = maxf(singing, amount)


## Strikes a dance move now: "left", "right", "up", "down", or "slump" (a miss).
func strike(move: String) -> void:
	_move = move
	_move_beat = beat


## Turns to glare at `at` until beat `until`.
func stare(at: Vector3, until: float) -> void:
	stare_at = at
	stare_until = until


func _process(delta: float) -> void:
	if frog == null:
		return
	if _skeleton == null or not is_instance_valid(_skeleton) or not _skeleton.is_inside_tree():
		_learn(_find_skeleton(frog))
	if _skeleton == null:
		return
	singing = maxf(0.0, singing - delta * 2.2)
	var staring := beat < stare_until
	var g := 0.0 if staring else groove * (1.0 - dozing)
	var phase := beat - floorf(beat)          # 0 on the beat, rising to 1 just before the next
	var hit := pow(1.0 - phase, 3.0)          # sharp on the beat, then falls away
	var side := 1.0 if int(floorf(beat)) % 2 == 0 else -1.0
	var sway := sin(beat * PI) * g            # one side and back every two beats

	# Each bone's turn, as [axis in the skeleton's space, angle], added up before they go on.
	var turns := {}
	_add(turns, "Spine", Vector3.BACK, 0.07 * sway)
	_add(turns, "Head", Vector3.BACK, -0.1 * sway)
	_add(turns, "Head", Vector3.RIGHT, 0.12 * hit * g)            # nod down on the beat
	_raise(turns, -1.0, 0.3 * hit * g * maxf(side, 0.0))         # pump one arm, then the other
	_raise(turns, 1.0, 0.3 * hit * g * maxf(-side, 0.0))
	# Singing: head tips back, arms open.
	_add(turns, "Head", Vector3.RIGHT, -0.4 * singing)
	_add(turns, "Spine02", Vector3.RIGHT, -0.12 * singing)
	_raise(turns, -1.0, 0.6 * singing)
	_raise(turns, 1.0, 0.6 * singing)

	# A struck move holds for half a beat, then eases out over the next.
	var age := beat - _move_beat
	var m := 0.0
	if age >= 0.0 and age < 1.5:
		m = clampf(age / 0.06, 0.0, 1.0) * (1.0 - clampf((age - 0.5) / 1.0, 0.0, 1.0))
	var lift := 0.0
	match _move:
		"left":  # lean to screen left, that arm flung out and up
			_add(turns, "Spine", Vector3.BACK, 0.3 * m)
			_raise(turns, -1.0, 1.7 * m)
			_raise(turns, 1.0, -0.2 * m)
		"right":
			_add(turns, "Spine", Vector3.BACK, -0.3 * m)
			_raise(turns, 1.0, 1.7 * m)
			_raise(turns, -1.0, -0.2 * m)
		"up":  # both arms high, chin up, a hop
			_raise(turns, -1.0, 2.4 * m)
			_raise(turns, 1.0, 2.4 * m)
			_add(turns, "Head", Vector3.RIGHT, -0.3 * m)
			lift = 0.12 * m
		"down":  # crouch, arms out low
			_raise(turns, -1.0, 0.7 * m)
			_raise(turns, 1.0, 0.7 * m)
			_add(turns, "Spine01", Vector3.RIGHT, 0.3 * m)
			_add(turns, "Head", Vector3.RIGHT, 0.2 * m)
		"slump":
			_add(turns, "Spine", Vector3.RIGHT, 0.35 * m)
			_add(turns, "Head", Vector3.RIGHT, 0.35 * m)
			_raise(turns, -1.0, -0.15 * m)
			_raise(turns, 1.0, -0.15 * m)
	# Nodding off: head drops onto the chest, with a jerk back up now and then while only half gone.
	if dozing > 0.001:
		var jerk := 0.0
		if dozing < 0.7:
			jerk = maxf(0.0, sin(beat * 0.9 + _home.x * 3.0) - 0.85) * 4.0 * dozing
		_add(turns, "Head", Vector3.RIGHT, (0.75 - jerk) * dozing)
		_add(turns, "Spine02", Vector3.RIGHT, 0.25 * dozing)
		_add(turns, "Spine", Vector3.BACK, 0.12 * dozing * sin(_home.x * 7.0))
		_raise(turns, -1.0, -0.25 * dozing)
		_raise(turns, 1.0, -0.25 * dozing)
	if staring:
		_add(turns, "Head", Vector3.RIGHT, 0.15)
		_add(turns, "Spine02", Vector3.RIGHT, 0.1)

	for b: int in _base:
		var q: Quaternion = _base[b]
		if turns.has(b):
			for t: Array in turns[b]:
				var axis: Vector3 = (_axes[b] as Basis) * (t[0] as Vector3)
				q = Quaternion(axis.normalized(), t[1]) * q
		_skeleton.set_bone_pose_rotation(b, q)

	# The whole frog: squash on the beat and stretch after, a hop for "up", a crouch for "down", a puff to sing.
	var squash := -0.06 * hit * g + 0.03 * (1.0 - hit) * g
	if _move == "down":
		squash -= 0.14 * m
	squash += 0.05 * singing
	squash += 0.03 * sin(beat * 0.5) * maxf(0.0, dozing - 0.5) * 2.0  # slow, deep breaths when asleep
	var sy := 1.0 + squash
	var sxz := 1.0 / sqrt(maxf(sy, 0.3)) + 0.06 * singing
	frog.scale = Vector3(_scale.x * sxz, _scale.y * sy, _scale.z * sxz)
	frog.belly = 1.0 + 0.35 * singing
	frog.position = _home + Vector3(0, lift * frog.height, 0)
	# Asleep on its feet: the whole frog sags and tips forward.
	frog.scale.y *= 1.0 - 0.1 * dozing
	frog.rotation.x = 0.22 * dozing

	# Turn to stare, then turn back.
	var want := _home_yaw
	if staring:
		var d := stare_at - _home
		want = atan2(d.x, d.z)
	_yaw = lerp_angle(_yaw, want, minf(1.0, delta * 12.0))
	frog.rotation.y = _yaw


## Raises the arm on one side of the screen (-1 left, 1 right) out and up by `angle`; negative tucks it in.
func _raise(turns: Dictionary, screen_side: float, angle: float) -> void:
	var bone := _arm_left if screen_side < 0.0 else _arm_right
	_add(turns, bone, Vector3.BACK, -angle if screen_side < 0.0 else angle)


func _add(turns: Dictionary, bone: String, axis: Vector3, angle: float) -> void:
	if absf(angle) < 0.0001 or not _bones.has(bone):
		return
	var b: int = _bones[bone]
	if not turns.has(b):
		turns[b] = []
	(turns[b] as Array).append([axis, angle])


## The KitCreature keeps its built body as an internal child, so search those too.
func _find_skeleton(node: Node) -> Skeleton3D:
	for child in node.get_children(true):
		if child is Skeleton3D:
			return child as Skeleton3D
		var found := _find_skeleton(child)
		if found:
			return found
	return null


## Reads the held frame's bone turns and each bone's parent orientation, once per built body.
func _learn(sk: Skeleton3D) -> void:
	_skeleton = sk
	_base.clear()
	_axes.clear()
	_bones.clear()
	if sk == null:
		return
	for n: String in BONES:
		var i := sk.find_bone(n)
		if i < 0:
			continue
		_bones[n] = i
		_base[i] = sk.get_bone_pose_rotation(i)
		var parent := sk.get_bone_parent(i)
		var parent_basis := sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
		_axes[i] = parent_basis.orthonormalized().inverse()
	if _bones.has("LeftArm") and _bones.has("RightArm"):
		var lx := sk.get_bone_global_pose(_bones["LeftArm"]).origin.x
		var rx := sk.get_bone_global_pose(_bones["RightArm"]).origin.x
		_arm_left = "LeftArm" if lx < rx else "RightArm"
		_arm_right = "RightArm" if lx < rx else "LeftArm"
