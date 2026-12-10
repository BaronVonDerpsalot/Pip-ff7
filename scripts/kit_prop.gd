@tool
class_name KitProp
extends Resource
## One prop on a KitCreature (creature kit side track, DECISIONS 2026-12-09): a model from
## assets/creatures/props/, held by a bone (or standing at the creature's feet when the bone is empty).
## Offset and size are in the creature's own height, so a crown sits the same on a big frog and a small one.

const PROPS_DIR := "res://assets/creatures/props/"
## The bones every Meshy biped rig has (no "mixamorig_" prefix on Meshy rigs).
const BONES := "Head,Spine02,Spine01,Spine,Hips,LeftHand,RightHand,LeftArm,RightArm,LeftFoot,RightFoot"

## The prop's name: its .glb in assets/creatures/props/ without the extension.
@export var prop := "reed_crown":
	set(v):
		prop = v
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


static func make(prop_name: String, bone_name: String, at: Vector3, scale: float) -> KitProp:
	var p := KitProp.new()
	p.prop = prop_name
	p.bone = bone_name
	p.offset = at
	p.size = scale
	return p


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
