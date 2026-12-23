class_name NightLook
extends Node3D
## Wickwater after dark (THE-315): windows light up one after another, the street lamps have halos, and there are stars and a moon.
## All of it is paint and no light, in three draws for the whole village; nothing is drawn by day or on Low (docs/recipes/night-look.md).
## Where a model's windows are: data/night_windows.json, made by tools/night_windows/.

## The times of day that count as dark: how many of the windows are lit, how much of the starry sky is out, how bright all that is,
## and the colour the sky's lights are seen through.
const DARK := {
	"dusk": {"windows": 0.8, "stars": 0.35, "sky": 0.8, "tint": Color("fff0e2")},
	"bluehour": {"windows": 0.85, "stars": 0.6, "sky": 0.8, "tint": Color("f4e8ff")},
	"night": {"windows": 0.6, "stars": 1.0, "sky": 1.0, "tint": Color.WHITE},
	"murk": {"windows": 0.5, "stars": 0.22, "sky": 0.32, "tint": Color("c8d68c")},   # what gets through it
}
const WARM: Array[Color] = [Color("ffb950"), Color("ffa63e"), Color("ffcb74"), Color("ff9838")]
const LIGHTING_UP := 7.0     ## seconds for all the windows to come on
const SKY_COMES := 3.0      ## and for the stars and the moon
const LOOK_EVERY := 0.1      ## seconds between looks at the lamps
const BUDGET_MS := 0.8       ## of a frame, for working out the panes of houses that have just loaded
const FLOATS := 20           ## a pane in the MultiMesh's buffer: 12 of place, 4 of colour, 4 of its own
const HALO := 3.4            ## metres across
const LAMP_FULL := 2.2       ## the lamp energy (LIGHTS) at which a halo is at its full
const STARS := 420
const MOON_TOWARD := Vector3(-0.5, 0.14, -1.0)
const MOON_WIDE := 95.0      ## its card at SKY metres, haze and all
const SKY := 200.0
const WINDOWS_FILE := "res://data/night_windows.json"

static var _windows := {}

var lit := 0.0               ## how many of the windows are on now, 0 to 1
var _host: Node3D
var _look := {}
var _panes := _layer(0)
var _halos := _layer(1)
var _sky := _layer(2)
var _seen := -1              # which chunks the panes were laid for
var _laid := PackedFloat32Array()   # the panes in the MultiMesh now
var _panes_of := {}          # chunk -> [its blockers, its panes ready for the buffer]
var _lamps: Array = []
var _wait := 0.0
var _out := 0.0              # how far the sky has come out
var _first := true


static func attach(host: Node3D) -> NightLook:
	var n := NightLook.new()
	n.name = "NightLook"
	n._host = host
	host.add_child(n)
	return n


static func _layer(part: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/night_look.gdshader")
	mat.set_shader_parameter("part", part)
	mat.render_priority = -1 if part == 2 else 0   # the haze is at -100, and everything see-through goes over the sky
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	mi.visible = false
	return mi


func _ready() -> void:
	for l: MultiMeshInstance3D in [_panes, _halos, _sky]:
		add_child(l)
	_hang_sky()


func _process(delta: float) -> void:
	_look = DARK.get(_host.light_now(), {}) if Quality.current() != Quality.Tier.LOW else {}
	var cinema: Node = _host._story.cinema
	var want: float = _look.get("windows", 0.0) if not cinema.get("_dark") else 0.0
	var was := lit
	lit = want if _first or want == 0.0 else move_toward(lit, want, delta / LIGHTING_UP)
	if lit != was:
		_tell(_panes, "share", lit)
	_first = false
	_panes.visible = lit > 0.0
	_halos.visible = not _look.is_empty()
	# the piano scene hangs a sky of its own, and his dream, Lowmere's basin and a moment's room are somewhere else
	_sky.visible = not _look.is_empty() and _host.get_node_or_null(^"NightPiano") == null \
			and not is_instance_valid(cinema.get("dream")) and not is_instance_valid(cinema.get("lair")) \
			and not is_instance_valid(cinema.get("room"))
	_out = move_toward(_out, 1.0, delta / SKY_COMES) if _sky.visible else 0.0
	if _look.is_empty():
		_seen = -1
		return
	_tell(_sky, "share", _look["stars"])
	_tell(_sky, "strength", _look["sky"] * smoothstep(0.0, 1.0, _out))
	_tell(_sky, "tint", _look["tint"])
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK_EVERY
		_lay_panes()
		_look_at_lamps(cinema)


func _tell(l: MultiMeshInstance3D, what: StringName, v: Variant) -> void:
	(l.material_override as ShaderMaterial).set_shader_parameter(what, v)


# --- Windows ---------------------------------------------------------------------------------------------------------------

## The panes of every house standing now. Done again only when a piece of the village has loaded or gone.
func _lay_panes() -> void:
	var ready_ := []
	for id: String in _host._chunks:
		if _host._chunks[id]["state"] == "ready":
			ready_.append(id)
	var now := hash(ready_)
	if now == _seen:
		return
	# Each piece's panes are worked out once. All of them again, whenever a street loaded, was a 17 ms frame.
	var from := Time.get_ticks_usec()
	var hurry: bool = _host.slice_ms > _host.SLICE_MS   # the screen is covered
	var buf := PackedFloat32Array()
	for id: String in ready_:
		var blockers: Array = _host._chunks[id]["blockers"]
		if not _panes_of.has(id) or not is_same(_panes_of[id][0], blockers):
			if not hurry and (Time.get_ticks_usec() - from) / 1000.0 > BUDGET_MS:
				return   # the rest at the next look
			var some := PackedFloat32Array()
			for b: Dictionary in blockers:
				if b.has("model"):
					var c: Vector2 = b["c"]
					some.append_array(_house_panes(b["model"], Transform3D(Basis(Vector3.UP, deg_to_rad(b["face"])),
							Vector3(c.x, _host._ground_y(c.x, c.y) + float(b["lift"]), c.y)), b["house"]))
			_panes_of[id] = [blockers, some]
		buf.append_array(_panes_of[id][1])
	_seen = now
	_laid = buf
	_fill(_panes.multimesh, buf)


static func _house_panes(model: String, house: Transform3D, wide: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if _windows.is_empty():
		_windows = JSON.parse_string(FileAccess.get_file_as_string(WINDOWS_FILE))
	var panes: Array = _windows.get(model, [])
	for i in panes.size():
		var p: Array = panes[i]
		var turn := Basis(Vector3.UP, deg_to_rad(p[3])) * Basis.from_scale(Vector3(p[4] * wide, p[5] * wide, 1.0))
		var t := house * Transform3D(turn, Vector3(p[0], p[1], p[2]) * wide)
		var h := hash(Vector3i(roundi(house.origin.x * 10.0), roundi(house.origin.z * 10.0), i))
		var warm := WARM[h % WARM.size()]
		out.append_array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y,
				t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z, warm.r, warm.g, warm.b, warm.a,
				(h % 997) / 997.0, p[6], (h / 997 % 991) / 991.0, h % WARM.size()])
	return out


static func _fill(mm: MultiMesh, buf: PackedFloat32Array) -> void:
	mm.instance_count = buf.size() / FLOATS
	if not buf.is_empty():
		mm.buffer = buf


## One house's panes by themselves, all lit: for the tool that checks them (tools/night_windows/sides.gd).
static func panes_of(model: String, house: Transform3D, wide: float) -> MultiMeshInstance3D:
	var l := _layer(0)
	_fill(l.multimesh, _house_panes(model, house, wide))
	l.visible = true
	return l


## How many panes there are, and how many of them are lit: for the probe.
func count() -> Vector2i:
	var on := 0
	for i in range(16, _laid.size(), FLOATS):   # when in the evening each comes on
		on += int(_laid[i] <= lit - 0.001)
	return Vector2i(_panes.multimesh.instance_count, on)


# --- Lamps -----------------------------------------------------------------------------------------------------------------

## Each halo is as bright, and the colour, that its lamp is: so it goes out with it, and turns green with it (LampFlare). A lamp
## the finale is seeing to has the finale's halo.
func _look_at_lamps(cinema: Node) -> void:
	var lamps: Array = _host._lamp_lights.filter(func(l: Variant) -> bool: return is_instance_valid(l) and (l as Node).is_inside_tree())
	var mm := _halos.multimesh
	if lamps != _lamps:
		_lamps = lamps
		mm.instance_count = lamps.size()
		for i in lamps.size():
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * HALO), (lamps[i] as Node3D).global_position + Vector3.UP * 0.2))
	var taken := {}
	for l: Dictionary in cinema.get("_lamp_plan"):
		taken[l["id"]] = true
	for i in lamps.size():
		var om: OmniLight3D = lamps[i]
		var k := minf(om.light_energy / LAMP_FULL, 1.8) if om.visible and not taken.has(om.get_instance_id()) else 0.0
		mm.set_instance_color(i, om.light_color * k)


# --- Sky -------------------------------------------------------------------------------------------------------------------

func _hang_sky() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 315
	var mm := _sky.multimesh
	mm.instance_count = STARS + 1
	var moon := MOON_TOWARD.normalized()
	for i in STARS:
		var way := moon
		while way.angle_to(moon) < 0.09:   # none in front of the moon
			var a := rng.randf_range(-PI, PI)
			var up := asin(rng.randf_range(0.03, 0.97))
			way = Vector3(sin(a) * cos(up), sin(up), cos(a) * cos(up))
		var size := rng.randf_range(0.9, 1.7) * (1.9 if i % 17 == 0 else 1.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), way * SKY))
		mm.set_instance_color(i, ([Color("ffffff"), Color("cfdcff"), Color("ffe9c9")][i % 3] as Color) * rng.randf_range(0.5, 1.0))
		mm.set_instance_custom_data(i, Color(rng.randf(), 0.0, rng.randf()))
	mm.set_instance_transform(STARS, Transform3D(Basis.from_scale(Vector3.ONE * MOON_WIDE), moon * SKY))
	mm.set_instance_color(STARS, Color("fff6dc"))
	mm.set_instance_custom_data(STARS, Color(0.0, 1.0, 0.0))
