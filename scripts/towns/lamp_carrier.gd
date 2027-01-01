class_name LampCarrier
extends Node3D
## One of the things with a jar lamp in the Swamp Wood (THE-444): how it looks, ducking behind its lamp when somebody is looking, and
## leaning in when nobody is. SwampWood decides where it goes. Its front is its own +z.

const MODEL := preload("res://assets/creatures/murk_wraith/murk_wraith_live.glb")
const FLAME := Color(1.0, 0.84, 0.42)
const LAMPLIGHTER := Color(1.0, 0.93, 0.72)

var at := Vector2.ZERO        ## on the ground, in the wild's metres
var home := Vector2.ZERO
var room := Vector3.ZERO      ## the clearing it keeps to: x, z, radius
var tall := 2.2
var big := false              ## the old one at the far end
var down := 0.0               ## seconds it is still out of it
var hidden := 0.0             ## 0 coming, 1 ducked behind its lamp
var freed := false            ## the murk is off it for good
var flame_at: Node3D
var _body := Node3D.new()     ## what ducks and leans
var _lamp := Node3D.new()
var _halo := Sprite3D.new()
var _t := 0.0
var _cracks: Array[MeshInstance3D] = []


func _init(height := 2.2) -> void:
	tall = height
	add_child(_body)
	var model := MODEL.instantiate() as Node3D
	_body.add_child(model)
	var box := _bounds(model, Transform3D.IDENTITY)
	var s := tall / maxf(box.size.y, 0.001)
	model.scale = Vector3.ONE * s
	model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * s
	add_child(_lamp)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.85, 0.92, 0.95, 0.2)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var jar := CylinderMesh.new()
	jar.top_radius = tall * 0.09
	jar.bottom_radius = tall * 0.09
	jar.height = tall * 0.2
	jar.radial_segments = 10
	var flame := SphereMesh.new()
	flame.radius = tall * 0.055
	flame.height = tall * 0.14
	var lit := StandardMaterial3D.new()
	lit.albedo_color = FLAME
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for part: Array in [[flame, lit], [jar, glass]]:
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		mi.material_override = part[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lamp.add_child(mi)
	flame_at = _lamp
	_halo = glow(FLAME, tall * 0.75)
	_lamp.add_child(_halo)


## A soft round glow that always faces the camera: the cheap half of a lamp.
static func glow(colour: Color, across: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = FireflyFollower.glow_texture()
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.pixel_size = across / 128.0
	s.modulate = Color(colour, 0.75)
	return s


## The old one's jar after `hurt` rounds: that many cracks in the glass, and less in it.
func crack(hurt: int) -> void:
	for c in _cracks:
		c.queue_free()
	_cracks.clear()
	_lamp.get_child(0).scale = Vector3.ONE * (1.0 - 0.22 * hurt)
	_halo.scale = Vector3.ONE * (1.0 - 0.18 * hurt)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(1.0, 0.97, 0.85)
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in hurt * 2:
		var a := i * 2.4 + 0.5
		var from := Vector3(cos(a), 0.0, sin(a)) * tall * 0.092 + Vector3.UP * tall * 0.095
		for k in 4:   # down the glass, this way and that
			a += 0.5 if k % 2 == 0 else -0.28
			var to := Vector3(cos(a), 0.0, sin(a)) * tall * 0.092 + Vector3.UP * tall * (0.095 - 0.042 * (k + 1))
			var line := CylinderMesh.new()
			line.top_radius = tall * 0.0035
			line.bottom_radius = tall * 0.0035
			line.height = from.distance_to(to)
			line.radial_segments = 4
			line.rings = 0
			var mi := MeshInstance3D.new()
			mi.mesh = line
			mi.material_override = white
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())), (from + to) * 0.5)
			_lamp.add_child(mi)
			_cracks.append(mi)
			from = to


static func _bounds(node: Node, to: Transform3D) -> AABB:
	var out := AABB()
	var here := to * (node as Node3D).transform if node is Node3D else to
	if node is MeshInstance3D:
		out = here * (node as MeshInstance3D).get_aabb()
	for child in node.get_children():
		var inner := _bounds(child, here)
		if inner.size != Vector3.ZERO:
			out = inner if out.size == Vector3.ZERO else out.merge(inner)
	return out


## Poses it for `delta` seconds on. `seen`: somebody is holding it still.
func pose(delta: float, seen: bool) -> void:
	_t += delta
	hidden = move_toward(hidden, 1.0 if seen else 0.0, delta * (9.0 if seen else 2.5))
	var h := hidden
	var bob := (1.0 - h) * sin(_t * 4.0 + at.x) * 0.05
	if down > 0.0:   # flat out, lamp guttering
		_body.rotation.x = lerpf(_body.rotation.x, -1.45, minf(1.0, delta * 6.0))
		_body.position.y = 0.18
		_lamp.position = Vector3(0.45, 0.15, 0.3)
		_halo.modulate.a = 0.25 + 0.1 * sin(_t * 9.0)
		return
	_halo.modulate = Color(LAMPLIGHTER if freed else FLAME, 0.75)
	if freed:
		_body.rotation.x = 0.0
		_body.position.y = bob
		_lamp.position = Vector3(0.0, tall * lerpf(0.5, 0.78, h), tall * 0.28)
		return
	_body.rotation.x = lerpf(0.28, -0.06, h)
	_body.position.y = bob - h * tall * 0.1
	_lamp.position = Vector3(lerpf(tall * 0.2, 0.0, h), tall * lerpf(0.34, 0.72, h), tall * lerpf(0.36, 0.3, h))
