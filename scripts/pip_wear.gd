class_name PipWear
extends BoneAttachment3D
## What Pip has bought to wear (THE-382): one thing on his head and one round his neck, on every 3D Pip there is, because PipHat.dress puts
## them on. And what he bonks with (THE-384), in his hand, only in a fight or while he is trying it out in a shop. The things are items in lines/menu.cfg with `wear` (the place) and `model` (a file in assets/houses/posy/, made by
## tools/plank_kit/posy.py in his own model's space, so nothing here has to be fitted). What he has on is a GameState flag, so a save keeps it.

const FOLDER := "res://assets/houses/posy/"
const PICTURE := "res://assets/houses/tidesend/plank_kit_base.png"
const BONES := {"head": "head", "neck": "chest", "back": "chest", "hand": "hand.R"}
const FLAG := "wears_"               ## + the place: the item's id, "" for nothing

## What he is trying on in a shop, place -> item id. It goes over what he has on, and nothing keeps it.
static var trying := {}
## More than none while he is in a fight: what he bonks with is in his hand (TurnFight).
static var armed := 0
static var _paint: StandardMaterial3D

var place := "head"
var _to_bone := Transform3D.IDENTITY
var _grip: PipGrip           ## his hand, when what he wears there wants holding
var _shown := ""
var _lit := true


## The item he has on there now, "" for none.
static func on(where: String) -> String:
	if trying.has(where):
		return trying[where]
	if where == "hand":
		return Gear.held() if armed > 0 else ""
	var id := String(GameState.get_flag(FLAG + where, ""))
	return id if id != "" and GameState.has_item(id) else ""


static func place_of(id: String) -> String:
	return "hand" if Gear.slot_of(id) == "bonk" else String(Inventory.item(id, "wear", ""))


## What he has chosen to be seen with there, in a fight or not.
static func chosen(where: String) -> String:
	return Gear.held() if where == "hand" else on(where)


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
	if String(Inventory.item(id, "model", id)) == "jar_lamp":
		return _jar_lamp()
	if String(Inventory.item(id, "model", id)) == "burridge_key":
		return _door_key()
	if PipMade.has(String(Inventory.item(id, "model", id))):
		return PipMade.make(String(Inventory.item(id, "model", id)))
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


## The Lamplighter's Jar (THE-444): built here, in his model's space, high on his back and lit from inside.
static func _jar_lamp() -> MeshInstance3D:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.85, 0.93, 0.95, 0.28)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.5, 0.36, 0.16)
	brass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var lit := StandardMaterial3D.new()
	lit.albedo_color = Color(1.0, 0.84, 0.42)
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var root := MeshInstance3D.new()
	root.mesh = ArrayMesh.new()  # nothing to draw itself, but the hat code counts every mesh
	var parts := [[0.66, 1.3, glass, 0.0], [0.52, 0.24, brass, 0.76], [0.6, 0.16, brass, -0.68], [0.3, 0.64, lit, -0.12]]
	for part: Array in parts:
		var mesh := CylinderMesh.new()
		mesh.top_radius = part[0]
		mesh.bottom_radius = part[0]
		mesh.height = part[1]
		mesh.radial_segments = 10
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = part[2]
		mi.position = Vector3(0.6, 2.25 + float(part[3]), -1.15)
		root.add_child(mi)
	# a stick over his shoulder for it to hang from, and the cord
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.42, 0.29, 0.17)
	wood.roughness = 1.0
	for rod: Array in [[Vector3(1.05, 1.8, 1.0), Vector3(0.6, 3.6, -1.3), 0.1], [Vector3(0.6, 3.55, -1.15), Vector3(0.6, 3.1, -1.15), 0.035]]:
		var from: Vector3 = rod[0]
		var to: Vector3 = rod[1]
		var mesh := CylinderMesh.new()
		mesh.top_radius = rod[2]
		mesh.bottom_radius = rod[2]
		mesh.height = from.distance_to(to)
		mesh.radial_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = wood
		mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())), (from + to) * 0.5)
		root.add_child(mi)
	var held := Node3D.new()   # his left hand stays on the stick (PipGrip)
	held.name = "Held"
	held.position = Vector3(1.05, 1.8, 1.0).lerp(Vector3(0.6, 3.6, -1.3), 0.17)
	root.add_child(held)
	var light := OmniLight3D.new()
	light.light_color = lit.albedo_color
	light.omni_range = 3.5
	light.light_energy = 0.7
	light.position = Vector3(0.6, 2.1, -1.3)
	root.add_child(light)
	return root


## Mrs Burridge's front door key (THE-449), on a loop of string round his neck: built here, in his model's space.
static func _door_key() -> MeshInstance3D:
	var root := MeshInstance3D.new()
	root.mesh = ArrayMesh.new()
	var string := StandardMaterial3D.new()
	string.albedo_color = Color("c94f3d")
	string.roughness = 1.0
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("e0b64a")
	brass.roughness = 0.6
	var loop := func(i: int) -> Vector3:
		var a := TAU * i / 18.0
		return Vector3(sin(a) * 0.74, 2.8 - 0.42 * maxf(0.0, cos(a)), 0.1 + cos(a) * 0.68)
	for i in 18:
		_rod(root, loop.call(i), loop.call(i + 1), 0.045, string)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.11
	ring.outer_radius = 0.21
	var bow := MeshInstance3D.new()
	bow.mesh = ring
	bow.material_override = brass
	bow.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 2.2, 0.9))
	root.add_child(bow)
	_rod(root, Vector3(0, 2.02, 0.9), Vector3(0, 1.45, 0.92), 0.055, brass)
	for y: float in [1.5, 1.66]:
		_rod(root, Vector3(0, y, 0.92), Vector3(0.2, y, 0.92), 0.05, brass)
	return root


static func _rod(on_what: Node3D, from: Vector3, to: Vector3, thick: float, paint: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = thick
	mesh.bottom_radius = thick
	mesh.height = from.distance_to(to)
	mesh.radial_segments = 6
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint
	mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())), (from + to) * 0.5)
	on_what.add_child(mi)


func _process(_delta: float) -> void:
	if on(place) != _shown:
		_change()
	if _grip != null and _grip.get_parent() != null and _grip.get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(_grip, -1)   # after his clip, his fidgets and his talking, whenever those were added
	if _shown != "" and _lit and PipHat.unlit_like_him(self):
		_lit = false


func _change() -> void:
	for c in get_children():
		c.queue_free()
	if _grip != null:
		_grip.queue_free()
		_grip = null
	_shown = on(place)
	_lit = true
	if _shown != "":
		var mi := model_of(_shown)
		mi.transform = _to_bone
		add_child(mi)
		var held := mi.get_node_or_null(^"Held") as Node3D
		if held != null:
			_grip = PipGrip.new()
			_grip.left_target = held
			get_parent().add_child.call_deferred(_grip)
