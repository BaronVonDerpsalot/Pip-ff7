@tool
class_name KitProp
extends Resource
## One prop on a KitCreature or a kit creature villager (creature kit side track, DECISIONS 2026-12-09): a
## model from assets/creatures/props/. Fitted (the default), it sits where it fits this creature's body
## (KitFit: in its hand, on its head...), and the Nudge settings move, turn and size it from there. Not fitted,
## bone, offset, turn and size place it by hand; an empty bone stands it at the creature's feet.

const PROPS_DIR := "res://assets/creatures/props/"
## The bones every Meshy biped rig has (no "mixamorig_" prefix on Meshy rigs).
const BONES := "Head,Spine02,Spine01,Spine,Hips,LeftHand,RightHand,LeftArm,RightArm,LeftFoot,RightFoot"

## The prop's name: its .glb in assets/creatures/props/ without the extension.
@export var prop := "reed_crown":
	set(v):
		prop = v
		emit_changed()
## Placed where it fits this creature (KitFit), on rigged creatures. Off: placed by bone, offset, turn and size.
@export var fitted := true:
	set(v):
		fitted = v
		notify_property_list_changed()
		emit_changed()
## Which hand holds a hand prop when fitted (each prop has its usual one).
@export_enum("usual", "right", "left") var hand := "usual":
	set(v):
		hand = v
		emit_changed()
## The bone that holds it. Empty: it stands at the creature's feet and doesn't follow the body.
@export var bone := "Head":
	set(v):
		bone = v
		emit_changed()
## Where it sits from the bone (or the feet), in creature heights.
@export var offset := Vector3.ZERO:
	set(v):
		offset = v
		emit_changed()
## How it's turned on the bone, in degrees (a staff in a hand needs flipping to stand upright).
@export var turn := Vector3.ZERO:
	set(v):
		turn = v
		emit_changed()
## Its size in creature heights.
@export_range(0.05, 3.0, 0.01) var size := 0.6:
	set(v):
		size = v
		emit_changed()

@export_group("Nudge")
## Moves it from where it sits, in creature heights: x to the creature's left, y up, z out in front.
@export var nudge_offset := Vector3.ZERO:
	set(v):
		nudge_offset = v
		emit_changed()
## Turns it from how it sits, in degrees, round the creature's own axes.
@export var nudge_turn := Vector3.ZERO:
	set(v):
		nudge_turn = v
		emit_changed()
## Grows or shrinks it.
@export_range(0.2, 3.0, 0.01) var nudge_size := 1.0:
	set(v):
		nudge_size = v
		emit_changed()


## A prop placed by hand (not fitted), as the crowd test and line-up give them.
static func make(prop_name: String, bone_name: String, at: Vector3, scale: float) -> KitProp:
	var p := KitProp.new()
	p.prop = prop_name
	p.fitted = false
	p.bone = bone_name
	p.offset = at
	p.size = scale
	return p


## A fitted prop.
static func fit(prop_name: String) -> KitProp:
	var p := KitProp.new()
	p.prop = prop_name
	return p


## Where it goes on a skeleton: {"bone", "transform"} in the bone's space, or empty to stand it at the feet.
## `k` is bone units per creature height and `frame` the skeleton's turn in the creature's space.
func place_on(skel: Skeleton3D, mi: MeshInstance3D, k: float, frame: Basis, creature := "") -> Dictionary:
	var to_bone := Basis.IDENTITY
	var at := Vector3.ZERO
	var basis := Basis.IDENTITY
	var s := size
	var b := bone
	var fit_place := KitFit.place(prop, skel, mi, k, frame, "" if hand == "usual" else hand) if fitted else {}
	if not fit_place.is_empty():
		b = fit_place["bone"]
		at = fit_place["position"]
		basis = fit_place["basis"]
		s = fit_place["size"]
		to_bone = fit_place["to_bone"]
	else:
		if fitted and KitFit.FALLBACK.has(prop):
			var fb: Array = KitFit.FALLBACK[prop]
			b = fb[0]
			at = fb[1] * k
			s = fb[2]
		else:
			at = offset * k
			basis = _euler(turn)
		if b == "" or skel == null or skel.find_bone(b) < 0:
			return {}
		to_bone = (frame.orthonormalized() * skel.get_bone_global_pose(skel.find_bone(b)).basis.orthonormalized()).inverse()
	# The creature type's saved fit for this prop (KitFit.creature_fit, made in scenes/prop_fitting.tscn), then
	# this instance's own nudges. Both are in the creature's own axes; the bone's turn takes them into its space.
	var cf := KitFit.creature_fit(creature, prop) if fitted else {}
	if not cf.is_empty():
		at += to_bone * (cf["offset"] as Vector3 * k)
		basis = to_bone * _euler(cf["turn"]) * to_bone.inverse() * basis
		s *= cf["size"]
	at += to_bone * (nudge_offset * k)
	basis = to_bone * _euler(nudge_turn) * to_bone.inverse() * basis
	return {"bone": b, "transform": Transform3D(basis.scaled(Vector3.ONE * s * nudge_size * k), at)}


static func _euler(deg: Vector3) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(deg.x), deg_to_rad(deg.y), deg_to_rad(deg.z)))


func _validate_property(property: Dictionary) -> void:
	if property.name == "prop":
		var names: PackedStringArray = []
		for file in DirAccess.get_files_at(PROPS_DIR):
			if file.ends_with(".glb"):
				names.append(file.get_basename())
		property.hint = PROPERTY_HINT_ENUM_SUGGESTION
		property.hint_string = ",".join(names)
	elif property.name == "bone":
		property.hint = PROPERTY_HINT_ENUM_SUGGESTION
		property.hint_string = BONES
	if fitted and property.name in ["bone", "offset", "turn", "size"]:
		property.usage = PROPERTY_USAGE_NO_EDITOR | PROPERTY_USAGE_STORAGE
	if not fitted and property.name == "hand":
		property.usage = PROPERTY_USAGE_NO_EDITOR | PROPERTY_USAGE_STORAGE
