class_name VillageWater
extends Node3D
## Wickwater's water (THE-320). The ponds wear the lake's moving water; Pip leaves rings where he wades, and a big one when he farts
## beside a pond or the lake; after dark the street lamps and the moon shine on it. No lights and no draw calls of its own: it is all in
## lake_water.gdshader, through village_water.gdshaderinc. On Low the ponds are the old flat colour. How-to: docs/recipes/village-water.md.

const PONDS := &"village_ponds"
const TOP := -0.5               ## the height of the meadow ponds' and the lake's water
const RINGS := 12               ## as many as the shader takes, and LAMPS too
const LAMPS := 8
const STRIDE := 0.5             ## metres he wades between rings
const STILL := 1.5              ## seconds between them when he stands in it
const FEET := 1.0               ## the size of a ring from his feet: how wide, fast and long-lived
const FART := 4.0
const FART_REACH := 6.0         ## metres from him to the water
const FART_WAIT := 0.55         ## after he squats
const LAMP_FAR := 75.0          ## a lamp further off than this isn't seen in the water
const ASIDE := 5.0              ## how much sooner a lamp straight ahead is taken than one off to the side
const LAMP_FULL := 2.2          ## the lamp energy at its full shine, as NightLook's halos
const LAMP_WIDE := 0.45
const LAMP_STRONG := 1.5
const MOON_STRONG := 0.9
const LOOK_EVERY := 0.1

static var _pond: ShaderMaterial

var rings: Array[Vector4] = []  ## x, z, age, size
var lamps := 0                  ## shining on the water now, the moon with them: for the probe
var _host: Node3D
var _plain := false
var _farts := 0
var _last := Vector2.INF
var _since := 0.0
var _wait := 0.0


## Give a pond's disc the moving water. `walled` is its radius when it has a kerb round it.
static func dress(disc: MeshInstance3D, walled := 0.0) -> void:
	disc.set_meta("plain", disc.material_override)
	disc.set_meta("walled", walled)
	disc.add_to_group(PONDS)
	_wear(disc, Quality.current() == Quality.Tier.LOW)


static func _wear(disc: MeshInstance3D, plain: bool) -> void:
	disc.material_override = disc.get_meta("plain") if plain else pond_water()


## The one material every pond shares.
static func pond_water() -> ShaderMaterial:
	if _pond == null:
		_pond = ShaderMaterial.new()
		_pond.shader = preload("res://scripts/lake_water.gdshader")
		_pond.set_shader_parameter("deep", Color("3c8799"))
		_pond.set_shader_parameter("shallow", Color("7cc3cb"))
		_pond.set_shader_parameter("fine", 1.7)
	return _pond


static func attach(host: Node3D) -> VillageWater:
	var v := VillageWater.new()
	v.name = "VillageWater"
	v._host = host
	host.add_child(v)
	return v


func _ready() -> void:
	_farts = _host.farts_let
	_plain = Quality.current() == Quality.Tier.LOW


func _exit_tree() -> void:
	_tell(&"ring_count", 0)
	_tell(&"lamp_count", 0)


func _process(delta: float) -> void:
	var plain := Quality.current() == Quality.Tier.LOW
	if plain != _plain:
		_plain = plain
		for disc: MeshInstance3D in get_tree().get_nodes_in_group(PONDS):
			_wear(disc, plain)
		rings.clear()
		_tell(&"ring_count", 0)
		_tell(&"lamp_count", 0)
		lamps = 0
	var let: int = _host.farts_let
	var farted := let != _farts
	_farts = let
	if plain:
		return
	var pip: Node3D = _host.pip_node()
	if pip != null and not _host._interior_open:
		if farted:
			_fart(pip)
		if _host.place_game == null:
			_wade(Vector2(pip.global_position.x, pip.global_position.z), delta)
	_age(delta)
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK_EVERY
		_look_at_lamps(pip)


func _tell(what: StringName, v: Variant) -> void:
	pond_water().set_shader_parameter(what, v)
	for lk: Dictionary in _host.lakes:
		if lk.has("water"):
			(lk["water"] as ShaderMaterial).set_shader_parameter(what, v)


# --- Rings -----------------------------------------------------------------------------------------------------------------

func ring(at: Vector2, size: float) -> void:
	if rings.size() >= RINGS:
		var oldest := 0   # but never a fart's for his feet
		while oldest < rings.size() - 1 and rings[oldest].w > size:
			oldest += 1
		rings.remove_at(oldest)
	rings.append(Vector4(at.x, at.y, 0.0, size))


func _age(delta: float) -> void:
	if rings.is_empty():
		return
	for i in rings.size():
		rings[i].z += delta
	rings.assign(rings.filter(func(r: Vector4) -> bool: return r.z < 0.9 + 0.9 * r.w))   # the shader's own fade
	var packed := PackedVector4Array(rings)
	packed.resize(RINGS)
	_tell(&"rings", packed)
	_tell(&"ring_count", rings.size())


## Is there water over the ground here, in a meadow pond or the lake?
func wet(at: Vector2) -> bool:
	return wet_at(_host, at)


static func wet_at(host: Node3D, at: Vector2) -> bool:
	for pd: Dictionary in host._terrain.ponds:
		if at.distance_to(pd["c"]) < float(pd["r"]) + 12.0:
			return host._ground_y(at.x, at.y) < TOP
	return false


func _wade(at: Vector2, delta: float) -> void:
	_since += delta
	if at.distance_to(_last) < STRIDE and _since < STILL:
		return
	if wet(at):
		ring(at, FEET if at.distance_to(_last) >= STRIDE else FEET * 0.7)
	_last = at
	_since = 0.0


func _fart(pip: Node3D) -> void:
	await get_tree().create_timer(FART_WAIT).timeout
	if not is_instance_valid(pip) or _plain:
		return
	var at := water_by(Vector2(pip.global_position.x, pip.global_position.z))
	if at != Vector2.INF:
		ring(at, FART)


## The nearest water to `from` within FART_REACH, a little out from its edge. INF when there is none.
func water_by(from: Vector2) -> Vector2:
	var best := Vector2.INF
	for disc: MeshInstance3D in get_tree().get_nodes_in_group(PONDS):
		var r := float(disc.get_meta("walled"))
		var c := Vector2(disc.global_position.x, disc.global_position.z)
		if r > 0.0 and from.distance_to(c) - r < FART_REACH:
			var p := c + (from - c).limit_length(r * 0.7)
			if from.distance_to(p) < from.distance_to(best):
				best = p
	for pd: Dictionary in _host._terrain.ponds:
		var c: Vector2 = pd["c"]
		if from.distance_to(c) > float(pd["r"]) + 12.0 + FART_REACH:
			continue
		var out := (c - from).normalized()
		var d := 0.0
		while d < FART_REACH and not wet(from + out * d):
			d += 0.4
		if d < FART_REACH and d < from.distance_to(best):
			best = from + out * (d + 0.8)
	return best


# --- Lamps -----------------------------------------------------------------------------------------------------------------

## Each shines as bright, and the colour, that its lamp is, so it goes out with it and turns green with it (LampFlare).
func _look_at_lamps(pip: Node3D) -> void:
	var spots: Array[Vector4] = []
	var tints: Array[Vector4] = []
	if pip != null and NightLook.DARK.has(_host.light_now()):
		var near := []
		var cam := get_viewport().get_camera_3d()
		var ahead := -cam.global_basis.z if cam != null else Vector3.FORWARD
		var eye := cam.global_position if cam != null else pip.global_position
		for l: Variant in _host._lamp_lights:
			if is_instance_valid(l) and (l as Node).is_inside_tree() and (l as OmniLight3D).visible:
				var at := (l as Node3D).global_position
				var far := at.distance_to(pip.global_position)
				var facing := Vector2(ahead.x, ahead.z).normalized().dot(Vector2(at.x - eye.x, at.z - eye.z).normalized())
				if far < LAMP_FAR and (facing > 0.4 or far < 6.0):   # one behind you can't be seen in the water
					near.append([far * (1.0 + ASIDE * (1.0 - facing)), l, far])
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for e: Array in near.slice(0, LAMPS - 1):
			var om: OmniLight3D = e[1]
			var p := om.global_position
			var k := minf(om.light_energy / LAMP_FULL, 1.8) * LAMP_STRONG * (1.0 - smoothstep(0.7, 1.0, float(e[2]) / LAMP_FAR))
			_add(spots, tints, p, LAMP_WIDE, om.light_color, k)
		var night := _host.get_node_or_null(^"NightLook") as NightLook
		if night != null and night._sky.visible:
			var sky: Dictionary = NightLook.DARK[_host.light_now()]
			_add(spots, tints, pip.global_position + NightLook.MOON_TOWARD.normalized() * 1000.0, 45.0, Color("fff6dc") * (sky["tint"] as Color),
					MOON_STRONG * float(sky["sky"]))
	if lamps == 0 and spots.is_empty():
		return
	lamps = spots.size()
	spots.resize(LAMPS)
	tints.resize(LAMPS)
	_tell(&"lamps", PackedVector4Array(spots))
	_tell(&"lamp_tints", PackedVector4Array(tints))
	_tell(&"lamp_count", lamps)


static func _add(spots: Array[Vector4], tints: Array[Vector4], at: Vector3, wide: float, col: Color, strong: float) -> void:
	var c := col.srgb_to_linear()
	spots.append(Vector4(at.x, at.y, at.z, wide))
	tints.append(Vector4(c.r, c.g, c.b, strong))
