class_name TadGrip
extends KitHoldArms
## Closes a character's hands round things, on a Meshy rig made with `include_fingers`. After the clip, each hand in `hold` has its
## wrist taken to `at`, its fingers pointed along `fingers` with the thumb side towards `thumb`, and its fingers shut by `curl`
## (0 open to 1 a fist). All in the space of `body`. (THE-431)

const JOINTS := ["Middle", "Ring", "Index", "Thumb"]
const BEND := [0.95, 1.25, 0.9]     ## knuckle, middle and end joint, in radians, for a fist

var body: Node3D
var hold := {}                      ## "Left" or "Right": {at, fingers, thumb, curl, thumb_curl}
var tail := 1.7                     ## the picture's tail is a big one, and Meshy made it small
var head := 1.0
var _aim := {}


func _process_modification() -> void:
	var skel := get_skeleton()
	if skel == null or body == null:
		return
	var root := skel.find_bone("Bone_011")
	if root >= 0:
		skel.set_bone_pose_scale(root, Vector3.ONE * tail)
	skel.set_bone_pose_scale(skel.find_bone("Head"), Vector3.ONE * head)
	for side: String in hold:
		var h: Dictionary = hold[side]
		if not _aim.has(side):
			_aim[side] = Node3D.new()
			body.add_child(_aim[side])
		(_aim[side] as Node3D).position = h["at"]
		_reach(skel, side, (_aim[side] as Node3D).global_position, 1.0 if side == "Left" else -1.0)
		_turn(skel, side, h)


func _turn(skel: Skeleton3D, side: String, h: Dictionary) -> void:
	var out := 1.0 if side == "Left" else -1.0
	var hand := skel.find_bone(side + "Hand")
	var rest := skel.get_bone_global_rest(hand)
	var u := (skel.get_bone_global_rest(skel.find_bone(side + "HandRing1")).origin - rest.origin).normalized()
	var w := skel.get_bone_global_rest(skel.find_bone(side + "HandThumb3")).origin - rest.origin
	w = (w - u * w.dot(u)).normalized()
	var from := Basis(u, w, u.cross(w))
	var into := (skel.global_basis.inverse() * body.global_basis).orthonormalized()
	var u2 := (into * (h["fingers"] as Vector3)).normalized()
	var w2 := into * (h["thumb"] as Vector3)
	w2 = (w2 - u2 * w2.dot(u2)).normalized()
	var pose := skel.get_bone_global_pose(hand)
	pose.basis = Basis(u2, w2, u2.cross(w2)) * from.inverse() * rest.basis
	skel.set_bone_global_pose(hand, pose)
	var palm := u.cross(w) * out         # out of the palm, at rest
	for f: String in JOINTS:
		var thumb := f == "Thumb"
		var axis := (w.cross(palm) + u * 0.35 * out).normalized() if thumb else u.cross(palm)
		for j in 3:
			var b := skel.find_bone("%sHand%s%d" % [side, f, j + 1])
			if b < 0:
				continue
			var r := skel.get_bone_global_rest(b).basis.orthonormalized()
			var much: float = BEND[j] * float(h["curl"]) if not thumb else 0.55 * float(h.get("thumb_curl", h["curl"]))
			skel.set_bone_pose_rotation(b, skel.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion((r.inverse() * axis).normalized(), much))
