class_name PipWear
extends BoneAttachment3D
## What Pip has bought to wear (THE-382): one thing on his head and one round his neck, on every 3D Pip there is, because PipHat.dress puts
## them on. And what he bonks with (THE-384), in his hand, only in a fight or while he is trying it out in a shop. The things are items in lines/menu.cfg with `wear` (the place) and `model` (a file in assets/houses/posy/, made by
## tools/plank_kit/posy.py in his own model's space, so nothing here has to be fitted). What he has on is a GameState flag, so a save keeps it.

const FOLDER := "res://assets/houses/posy/"
const PICTURE := "res://assets/houses/tidesend/plank_kit_base.png"
const BONES := {"head": "head", "neck": "chest", "hand": "hand.R"}
const FLAG := "wears_"               ## + the place: the item's id, "" for nothing

## What he is trying on in a shop, place -> item id. It goes over what he has on, and nothing keeps it.
static var trying := {}
## More than none while he is in a fight: what he bonks with is in his hand (TurnFight).
static var armed := 0
static var _paint: StandardMaterial3D

var place := "head"
var _to_bone := Transform3D.IDENTITY
var _shown := ""
var _lit := true


## The item he has on there now, "" for none.
static func on(where: String) -> String:
	if trying.has(where):
		return trying[where]
	if where == "hand":
		return Gear.used("bonk") if armed > 0 else ""
	var id := String(GameState.get_flag(FLAG + where, ""))
	return id if id != "" and GameState.has_item(id) else ""


static func place_of(id: String) -> String:
	return String(Inventory.item(id, "wear", ""))


static func put_on(id: String) -> void:
	GameState.set_flag(FLAG + place_of(id), id)


static func take_off(where: String) -> void:
	GameState.clear_flag(FLAG + where)


## Whether he owns anything to wear, which is enough for the menu to have a Gear page.
static func any_owned() -> bool:
	for s in Inventory.data().get_sections():
		var id := s.trim_prefix("item.")
		if s.begins_with("item.") and place_of(id) != "" and GameState.has_item(id):
			return true
	return false


## Called by PipHat.dress, which has worked out `to_model`: the way from the skeleton to the model's own space.
static func dress(skeleton: Skeleton3D, to_model: Transform3D, squash := 1.0) -> void:
	for where: String in BONES:
		var bone := skeleton.find_bone(BONES[where])
		if bone < 0:
			continue
		var w := PipWear.new()
		w.name = "PipWear" + where.capitalize()
		w.place = where
		w.bone_name = BONES[where]
		var flat := Transform3D(Basis.from_scale(Vector3(1, squash, 1)), Vector3(0, PipHat.BRIM_Y * (1.0 - squash), 0)) if where == "head" else Transform3D.IDENTITY
		w._to_bone = (to_model * skeleton.get_bone_global_rest(bone)).affine_inverse() * flat
		skeleton.add_child(w)
		w._change()


## One of them by itself, in his model's space, to stand on a shelf or put on him.
static func model_of(id: String) -> MeshInstance3D:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.albedo_texture = load(PICTURE)
		_paint.roughness = 1.0
	var scene := (load(FOLDER + String(Inventory.item(id, "model", id)) + ".glb") as PackedScene).instantiate()
	var mi := MeshInstance3D.new()
	mi.mesh = (scene.get_node("fill") as MeshInstance3D).mesh
	mi.material_override = null
	for i in mi.mesh.get_surface_count():
		mi.set_surface_override_material(i, _paint)
	scene.free()
	return mi


func _process(_delta: float) -> void:
	if on(place) != _shown:
		_change()
	if _shown != "" and _lit and PipHat.unlit_like_him(self):
		_lit = false


func _change() -> void:
	for c in get_children():
		c.queue_free()
	_shown = on(place)
	_lit = true
	if _shown != "":
		var mi := model_of(_shown)
		mi.transform = _to_bone
		add_child(mi)
