class_name WraithArms
extends RefCounted
## How one of the Swamp Wood's lamp carriers moves (LampCarrier, THE-461). murk_wraith_rig.glb has bones and no clips (tools/creatures/
## rig_wraith.py): its four hands are sent to places and the arms follow. One keeps hold of the charm its jar hangs from. The other three feel
## their way towards whoever it is after, by fits and starts, a slow reach and a snatch. Seen, it pulls them all in and keeps dead still.
## Places are in the model's own units (it is 1.9 tall, its middle at 0, its front +z).

const REACH := {   ## middle of where each hand goes as it comes
	"B": Vector3(0.28, 0.28, 0.34), "C": Vector3(-0.36, 0.74, 0.22), "D": Vector3(-0.22, 0.2, 0.28),
}
const PULLED_IN := {"B": Vector3(0.2, 0.2, 0.08), "C": Vector3(-0.2, 0.46, 0.1), "D": Vector3(-0.1, 0.16, 0.06)}
const LIMP := {"B": Vector3(0.34, -0.05, 0.15), "C": Vector3(-0.5, 0.0, -0.3), "D": Vector3(-0.3, -0.05, -0.1)}
const ELBOWS := {"A": Vector3(0.7, -0.5, -0.2), "B": Vector3(1.0, 0.3, -0.4), "C": Vector3(-1.0, 0.6, -0.4), "D": Vector3(-1.0, 0.2, -0.5)}   ## which way they stick out: like a spider's
const AT := {"B": 0.0, "C": 0.37, "D": 0.68}      ## how far into the same reach each is
const STRETCH := 1.35

var skeleton: Skeleton3D
var _bone := {}
var _rest := {}              ## bone name -> where its joint is at rest
var _hand := {}              ## where each hand is now
var _t := 0.0


func _init(model: Node3D, seed_ := 0.0) -> void:
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in skeleton.get_bone_count():
		var named := skeleton.get_bone_name(i)
		_bone[named] = i
		_rest[named] = skeleton.get_bone_global_rest(i).origin
	for k: String in REACH:
		_hand[k] = _rest["Hand" + k]
	_t = seed_


## `seen` 0 to 1 is how far it has pulled itself in, `near` 0 to 1 how close to getting him, `holds` where the charm's hand should be (INF: let go).
func move(delta: float, seen: float, near: float, limp: bool, calm: bool, holds: Vector3) -> void:
	var live := 1.0 - seen if not limp else 0.0
	_t += delta * live * (0.9 + 0.9 * near) * (0.45 if calm else 1.0)
	_turn("Body", Quaternion(Vector3.UP, 0.10 * sin(_t * 2.1) * live))
	# its head hangs to one side, and jerks to the other
	var tip := 0.0 if calm else lerpf(-0.22, 0.3, smoothstep(0.82, 0.9, fposmod(_t * 0.31, 1.0)) - smoothstep(0.96, 1.0, fposmod(_t * 0.31, 1.0))) * live
	_turn("Head", Quaternion(Vector3.BACK, tip) * Quaternion(Vector3.RIGHT, -0.12 * live))
	_turn("Tail1", Quaternion(Vector3.BACK, 0.16 * sin(_t * 3.0) * live) * Quaternion(Vector3.RIGHT, 0.1 * sin(_t * 2.3) * live))
	_turn("Tail2", Quaternion(Vector3.BACK, 0.28 * sin(_t * 3.0 - 1.1) * live))
	for k: String in REACH:
		var want: Vector3
		if limp:
			want = LIMP[k]
		else:
			var u := fposmod(_t * 0.62 + float(AT[k]), 1.0)
			var out := smoothstep(0.0, 0.72, u) - smoothstep(0.8, 0.94, u)   # out it creeps, and back it snatches
			out = lerpf(out, floorf(out * 5.0) / 5.0, 0.55)                  # a little at a time
			want = (REACH[k] as Vector3) + Vector3(0.05 * sin(_t * 5.0 + float(AT[k]) * 9.0), 0.16 * out - 0.1, 0.3 * out - 0.16 + 0.12 * near)
			if calm:
				want = (LIMP[k] as Vector3) + Vector3(0.0, 0.03 * sin(_t * 2.0 + float(AT[k]) * 6.0), 0.05)
			want = want.lerp(PULLED_IN[k], seen)
		_hand[k] = (_hand[k] as Vector3).lerp(want, 1.0 - exp(-delta * (14.0 if seen > 0.5 else 9.0)))
		_send(k, _hand[k], 0.5 * sin(_t * 6.0 + float(AT[k]) * 9.0) * live - 0.35 * live)
	if holds != Vector3.INF:
		_send("A", holds, 0.0)
	else:
		_send("A", _rest["HandA"] + Vector3(0.0, -0.35, -0.05), 0.0)
	# the charm hangs straight down, whatever the hand does
	skeleton.set_bone_pose_rotation(_bone["Charm"], skeleton.get_bone_global_pose(_bone["HandA"]).basis.get_rotation_quaternion().inverse())


func _turn(named: String, by: Quaternion) -> void:
	skeleton.set_bone_pose_rotation(_bone[named], by)


## Bends arm `k` so that its wrist is at `to`, or as near as it will go, and the hand flicked by `flick` from there.
func _send(k: String, to: Vector3, flick: float) -> void:
	var upper: int = _bone["Upper" + k]
	var s0: Vector3 = _rest["Upper" + k]
	var e0: Vector3 = _rest["Fore" + k]
	var h0: Vector3 = _rest["Hand" + k]
	var body := skeleton.get_bone_global_pose(_bone["Body"])
	var s := body * (s0 - (_rest["Body"] as Vector3))
	var a := s0.distance_to(e0)
	var b := e0.distance_to(h0)
	var far := maxf(s.distance_to(to), 0.05)
	var longer := clampf(far * 1.02 / (a + b), 1.0, STRETCH)
	skeleton.set_bone_pose_position(_bone["Fore" + k], (e0 - s0) * longer)
	skeleton.set_bone_pose_position(_bone["Hand" + k], (h0 - e0) * longer)
	a *= longer
	b *= longer
	var d := clampf(far, absf(a - b) + 0.01, a + b - 0.005)
	var way := (to - s) / far
	var along := (a * a - b * b + d * d) / (2.0 * d)
	var pole: Vector3 = ELBOWS[k]
	pole = (pole - way * pole.dot(way)).normalized()
	var e := s + way * along + pole * sqrt(maxf(a * a - along * along, 0.0))
	var up := Quaternion((e0 - s0).normalized(), (e - s).normalized())
	var on := Quaternion((h0 - e0).normalized(), (s + way * d - e).normalized())
	skeleton.set_bone_pose_rotation(upper, body.basis.get_rotation_quaternion().inverse() * up)
	skeleton.set_bone_pose_rotation(_bone["Fore" + k], up.inverse() * on)
	skeleton.set_bone_pose_rotation(_bone["Hand" + k], Quaternion(Vector3.RIGHT, flick))
