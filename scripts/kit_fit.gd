@tool
class_name KitFit
extends RefCounted
## Where a kit prop sits on a particular creature (KitProp's `fitted`), found from the creature's own body
## instead of one offset for every creature: a quill and paper sit in the right hand whether the hand is a
## frog's or a general's. Each prop has a hold (HOLDS): the bone that carries it and a spot found on the mesh
## round that bone (the middle of the hand, the top of the head, the front of the chest, the side of the hips).
## The spot comes from the vertices the bone mostly moves, in the bone's own space, so it stays put whatever
## the clip does. The prop's turn is given facing the camera's way (the creature's front), whatever way the
## creature's bones point.

## Per prop: anchor (hand, head_top, neck, chest, hip_side, front), turn in degrees (the creature's own axes:
## x across, y up, z front), size in creature heights (on the head and neck, compared with the body's width
## there instead: the props are about half a unit wide), and `grip`: for a hand, how far up the prop the hand
## holds it (0 its bottom, 1 its top); for the others, how far it is pushed out from the body.
const HOLDS := {
	# The paper stood up facing out (it lies flat in its model and is one-sided, so it must face the camera),
	# tipped back a little and held by its bottom edge, like a scroll being read out.
	"quill_paper": {"anchor": "hand", "hand": "right", "turn": Vector3(-75, 0, 0), "size": 0.4, "grip": 0.1},
	# The ledger stood on end, cover out, held by its bottom edge.
	"ledger_pencil": {"anchor": "hand", "hand": "left", "turn": Vector3(-90, 0, 0), "size": 0.4, "grip": 0.15},
	"reed_crown": {"anchor": "head_top", "turn": Vector3(-12, 0, 0), "size": 0.8, "grip": 0.0},
	"reed_crown_lily": {"anchor": "head_top", "turn": Vector3(-12, 0, 0), "size": 0.8, "grip": 0.0},
	# The chain lies round the neck as modelled, flat, tipped so it hangs lower in front.
	"acorn_chain": {"anchor": "neck", "turn": Vector3(15, 0, 0), "size": 1.9, "grip": 0.0},
	"letter_satchel": {"anchor": "hip_side", "hand": "right", "turn": Vector3(0, 90, 0), "size": 0.42, "grip": 0.03},
	# Held in front of the belly with both hands on its sides (KitCreature reaches the arms to it): `both_hands`
	# on a prop makes it, so the drum is in the frog's hands and not stuck on his belly (Mike, 2026-12-10).
	"log_drum": {"anchor": "front", "turn": Vector3.ZERO, "size": 0.36, "grip": 0.12, "both_hands": true},
	# The band's instruments (KitBand moves the hands): the fiddle under the chin with its neck out to the front left, the pipe
	# down from the mouth.
	"fiddle": {"anchor": "chest", "turn": Vector3(30, -48, 6), "size": 1.25, "grip": 0.07, "up": 0.13},
	"reed_pipe": {"anchor": "chest", "turn": Vector3(0, -90, -42), "size": 1.25, "grip": 0.1, "up": 0.24},
	# The extra wardrobe (2026-12-10): any creature can wear or carry these.
	"boater_hat": {"anchor": "head_top", "turn": Vector3(-8, 0, 0), "size": 1.15, "grip": 0.0},
	"curly_wig": {"anchor": "head_top", "turn": Vector3(90, 0, 0), "size": 0.95, "grip": 0.0, "sink": 0.1, "back": 0.4},
	"bead_necklace": {"anchor": "neck", "turn": Vector3(15, 0, 0), "size": 1.7, "grip": 0.0},
	"round_glasses": {"anchor": "face", "turn": Vector3.ZERO, "size": 0.9, "grip": 0.0},
	"apple_basket": {"anchor": "hand", "hand": "left", "turn": Vector3.ZERO, "size": 0.45, "grip": 0.95},
}

## Where a crown sits: how far up the back half of the head (1 its top) and how far back, in head radii.
const HEAD_SINK := 0.55
const HEAD_BACK := 0.35

## Where glasses sit: how far out to the front of the face (1 its front) and up from the head's middle, in mean radii (ears and horns would push a share of the head's top too high).
const FACE_OUT := 0.95
const FACE_UP := 0.0

## Bones each anchor rides, Meshy's biped names.
const ANCHOR_BONES := {"head_top": "Head", "face": "Head", "neck": "Spine02", "chest": "Spine02", "front": "Hips",
	"hip_side": "Hips"}
## Where each prop went before fitting (the market crowd's places: bone, offset and size in creature
## heights), for a body the fit can't read.
const FALLBACK := {
	"reed_crown": ["Head", Vector3(0, 0.17, -0.02), 0.6],
	"reed_crown_lily": ["Head", Vector3(0, 0.17, -0.02), 0.6],
	"letter_satchel": ["Hips", Vector3(0.22, -0.11, 0.09), 0.52],
	"acorn_chain": ["Spine02", Vector3(0, -0.04, 0.12), 0.75],
	"ledger_pencil": ["LeftHand", Vector3(0, -0.05, 0.08), 0.55],
	"quill_paper": ["RightHand", Vector3(0, -0.12, 0.08), 0.5],
	"log_drum": ["Hips", Vector3(0, -0.05, 0.3), 0.45],
}

## Per creature type, per prop: a saved correction on top of the fit above (offset in creature heights, turn in
## degrees, size multiplier). Every variant of that creature (skins, builds) uses it. Made in
## scenes/prop_fitting.tscn, which saves here.
const FITS_PATH := "res://assets/creatures/prop_fits.json"
static var _table := {}
static var _table_read := false
## Set by scenes/prop_fitting.tscn while editing: {"creature", "prop", "fit"}. Empty otherwise.
static var preview := {}

static var _spots := {}


## The saved correction for this creature and prop as {"offset", "turn", "size"}, or empty if there is none.
static func creature_fit(creature: String, prop: String) -> Dictionary:
	# The fitting scene's unsaved edit, shown on every creature of that type while it is being tuned.
	if not preview.is_empty() and preview["creature"] == creature and preview["prop"] == prop:
		return preview["fit"]
	if not _table_read:
		reload_table()
	var one: Variant = _table.get(creature, {}).get(prop)
	if one == null:
		return {}
	var o: Array = one.get("offset", [0, 0, 0])
	var t: Array = one.get("turn", [0, 0, 0])
	return {"offset": Vector3(o[0], o[1], o[2]), "turn": Vector3(t[0], t[1], t[2]), "size": float(one.get("size", 1.0))}


static func reload_table() -> void:
	_table_read = true
	_table = {}
	if FileAccess.file_exists(FITS_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FITS_PATH))
		if parsed is Dictionary:
			_table = parsed


## Saves (or, with `fit` empty, removes) one creature's correction for one prop, keeping the file tidy.
static func save_fit(creature: String, prop: String, fit: Dictionary) -> void:
	reload_table()
	var one: Dictionary = _table.get(creature, {})
	if fit.is_empty():
		one.erase(prop)
	else:
		var o: Vector3 = fit["offset"]
		var t: Vector3 = fit["turn"]
		one[prop] = {"offset": [snappedf(o.x, 0.001), snappedf(o.y, 0.001), snappedf(o.z, 0.001)],
				"turn": [snappedf(t.x, 0.1), snappedf(t.y, 0.1), snappedf(t.z, 0.1)], "size": snappedf(fit["size"], 0.001)}
	if one.is_empty():
		_table.erase(creature)
	else:
		_table[creature] = one
	var f := FileAccess.open(FITS_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(_table, "\t", true) + "\n")
	f.close()



## The fitted place for a prop on a rigged creature, or empty if it has no hold or the body no such bone.
## Returns {"bone", "position" (bone units), "basis" (bone space, unscaled), "size" (creature heights)}.
## `k` is bone units per creature height, `frame` the skeleton's turn in the creature's space (Meshy armatures
## are often turned from Blender's Z-up), and `hand` overrides the hold's hand ("left", "right"; "" keeps it).
static func place(prop: String, skel: Skeleton3D, mi: MeshInstance3D, k: float, frame: Basis, hand := "") \
		-> Dictionary:
	if not HOLDS.has(prop) or skel == null or mi == null or mi.skin == null:
		return {}
	var hold: Dictionary = HOLDS[prop]
	var anchor: String = hold["anchor"]
	var side: String = hand if hand != "" else hold.get("hand", "right")
	var bone_name: String = ("RightHand" if side == "right" else "LeftHand") if anchor == "hand" \
			else ANCHOR_BONES[anchor]
	var bone := skel.find_bone(bone_name)
	if bone < 0:
		return {}
	frame = frame.orthonormalized()
	var spot := _spot(skel, mi, bone, anchor, side, frame)
	if spot.is_empty():
		return {}
	# The creature's front, up and right as the bone sees them in the held pose.
	var to_bone := (frame * skel.get_bone_global_pose(bone).basis.orthonormalized()).inverse()
	var turn: Vector3 = hold["turn"]
	var want := Basis.from_euler(Vector3(deg_to_rad(turn.x), deg_to_rad(turn.y), deg_to_rad(turn.z)))
	var size: float = hold["size"]
	var grip: float = hold["grip"]
	var at: Vector3 = spot["at"]
	if anchor == "head_top" and (hold.has("sink") or hold.has("back")):
		# A prop's own seat on the head: a wig comes further down than a crown.
		at = spot["mid"] + spot["up"] * hold.get("sink", HEAD_SINK) - spot["back"] * hold.get("back", HEAD_BACK)
	match anchor:
		"hand":
			# In front of the palm, far enough out to clear the fingers, and lowered so the hand holds the
			# prop `grip` of the way up (props stand on their origin).
			at += to_bone * (Vector3.BACK * spot["radius"] * 0.9 + Vector3.DOWN * size * k * grip)
		"chest", "front":
			at += to_bone * ((Vector3.BACK * grip + Vector3.UP * float(hold.get("up", 0.0))) * k)
		"hip_side":
			at += to_bone * (Vector3.LEFT * (1.0 if side == "right" else -1.0) * grip * k)
		"head_top", "neck", "face":
			# Sized to the body there: a crown as wide as the head, a chain round the chest.
			size = spot["width"] / k * size
	return {"bone": bone_name, "position": at, "basis": to_bone * want, "size": size, "to_bone": to_bone}


## The anchor's spot on the body, in the bone's space (cached per mesh, bone and anchor): the middle of the
## vertices the bone mostly moves, moved to the side the anchor wants, with their spread and width.
static func _spot(skel: Skeleton3D, mi: MeshInstance3D, bone: int, anchor: String, side: String,
		frame: Basis) -> Dictionary:
	var key := "%d/%d/%s/%s" % [mi.mesh.get_instance_id(), bone, anchor, side]
	if _spots.has(key):
		return _spots[key]
	var arrays := mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	@warning_ignore("integer_division")
	var per := bones.size() / maxi(verts.size(), 1)
	# The skin's binds for this bone: which bind index, and the bind pose (mesh to bone space).
	var bind := -1
	for b in mi.skin.get_bind_count():
		var bb := mi.skin.get_bind_bone(b)
		if bb == bone or (bb < 0 and mi.skin.get_bind_name(b) == StringName(skel.get_bone_name(bone))):
			bind = b
			break
	if bind < 0:
		return {}
	var to_bone := mi.skin.get_bind_pose(bind)
	# Vertices this bone moves most, in the bone's rest space, and in the skeleton's (for the rest-pose
	# directions: up, front, out to the side).
	var pts := PackedVector3Array()
	var from_creature := (frame * skel.get_bone_global_rest(bone).basis.orthonormalized()).inverse()
	for v in verts.size():
		for j in per:
			if bones[v * per + j] == bind and weights[v * per + j] > 0.35:
				pts.append(to_bone * verts[v])
				break
	if pts.size() < 4:
		return {}
	var mid := Vector3.ZERO
	for p in pts:
		mid += p
	mid /= pts.size()
	var r := 0.0
	var up := from_creature * Vector3.UP
	var front := from_creature * Vector3.BACK
	# The creature faces +Z, so its right side is -X.
	var out := from_creature * (Vector3.LEFT if side == "right" else Vector3.RIGHT)
	var top := -INF
	var top_back := -INF
	var fore := -INF
	var outer := -INF
	var across := from_creature * Vector3.RIGHT
	var wmin := INF
	var wmax := -INF
	for p in pts:
		r += p.distance_to(mid)
		top = maxf(top, (p - mid).dot(up))
		if (p - mid).dot(front) < 0.0:
			top_back = maxf(top_back, (p - mid).dot(up))
		fore = maxf(fore, (p - mid).dot(front))
		outer = maxf(outer, (p - mid).dot(out))
		wmin = minf(wmin, (p - mid).dot(across))
		wmax = maxf(wmax, (p - mid).dot(across))
	r /= pts.size()
	# Props on the body's middle line sit on the bone's own line across the body (a lopsided mesh or the
	# arms' vertices would push them off to one side).
	if anchor != "hand" and anchor != "hip_side":
		mid -= across * mid.dot(across)
	var at := mid
	match anchor:
		"head_top":
			# On the back half of the head's top, behind the eyes (a frog's eyes are the top of its head, and a
			# crown on them reads as a blindfold: Mike, 2026-12-10), a little below that top so it sits down.
			at = mid + up * (top_back if top_back > -INF else top) * HEAD_SINK - front * r * HEAD_BACK
		"face":
			# Across the front of the face, a little above the middle: where glasses sit.
			at = mid + front * fore * FACE_OUT + up.normalized() * r * FACE_UP
		"chest", "front":
			at = mid + front * fore
		"hip_side":
			at = mid + out * outer
	var spot := {"at": at, "radius": r, "width": wmax - wmin, "mid": mid,
		"up": up * (top_back if top_back > -INF else top), "back": front * r}
	_spots[key] = spot
	return spot
