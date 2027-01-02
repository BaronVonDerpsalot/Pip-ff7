class_name TadHome
extends Node3D
## The inside of Tad Fairweather's upturned boat (THE-362): the kart garage by day, and the first home Pip has had since the Mouldworks.
## Work is down the right and home is down the left: a stove, a barrel of lemonade, his map with the folded corner, his chair, his lamp and
## the bed. Between them it is clear from end to end, for a rooster to walk about in (`SPOTS`, and test_tad_home.gd keeps it so).
## It is a small world with its own light, so put it in a SubViewport, or anywhere nothing else is. The great doors are at -z.
## `make_bed()` says how far Tad has got with "the shelf", `night()` shuts the doors, and `lamp` is how high his lamp is turned.

enum Bed { NONE, SHEET, MADE, BARE }                 ## not there yet; under its sheet; out in the open; and with its blanket taken off it

const HALF := 4.4                                    ## as in tools/plank_kit/tad.py
const NEAR := 5.5
const FAR := -9.5
const DOORS := 3.0
const BED_AT := Vector3(-3.60, 0, -4.15)
const SHELF_AT := Vector3(-4.06, 1.42, -3.55)
const LAMP_AT := Vector3(-3.72, 0.60, -2.8)
const CHAIR_AT := Vector3(-3.35, 0, -1.95)
const CHAIR_TURN := 2.5                              ## it looks across at the bed
const CHAIR_BIG := 1.15                              ## Tad is about 1 m across his wings
const PLANE_AT := Vector3(1.55, 0, -6.0)
const PLANE_TURN := 0.38
const HANGING: Array[Vector3] = [Vector3(-1.6, 3.05, -2.2), Vector3(2.5, 2.85, -0.6), Vector3(-0.6, 3.2, -6.5)]
const LOW := 0.45                                    ## the lamp turned down. Never off
## Where people stand, on the floor. `WALKS` are the ways between.
const SPOTS := {
	"way_in": Vector3(-1.5, 0, 4.2), "stove": Vector3(-2.55, 0, 1.35), "table": Vector3(-2.6, 0, 0.2), "map": Vector3(-2.45, 0, -1.0),
	"chair": Vector3(-2.15, 0, -2.0), "bedside": Vector3(-2.45, 0, -4.1), "foot_of_bed": Vector3(-2.2, 0, -2.9), "doors": Vector3(-1.9, 0, -8.6),
	"plane": Vector3(-1.75, 0, -5.6), "stand": Vector3(-0.75, 0, 1.9), "bench": Vector3(2.55, 0, -1.75),
}
## The ways between them, each a straight walk.
const WALKS: Array[Array] = [
	["way_in", "stove"], ["stove", "table"], ["table", "map"], ["map", "chair"], ["chair", "foot_of_bed"], ["foot_of_bed", "bedside"],
	["bedside", "plane"], ["plane", "doors"], ["way_in", "stand"], ["stand", "table"], ["chair", "bench"],
]
const FLOOR_SPOT := Vector3(-2.55, 0, -4.05)         ## where Pip lies down instead

var plane := TadPlane.new()
var chair: Node3D
var bed := Bed.NONE
var dark := false
var lamp := 0.0                                      ## 0 is out, by day; 1 is full
var _bed := Node3D.new()
var _sheet: Node3D
var _made: Node3D
var _blanket: Node3D
var _shelves: Array[Node3D] = []                     ## bare, and with its cushion
var _leaves: Array[Node3D] = []
var _env := Environment.new()
var _sun := DirectionalLight3D.new()
var _light := OmniLight3D.new()
var _stove := OmniLight3D.new()
var _flame: MeshInstance3D
var _glasses: Array[MeshInstance3D] = []
var _outside: StandardMaterial3D
var _t := 0.0


func _init() -> void:
	name = "TadHome"
	var we := WorldEnvironment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = _env
	add_child(we)
	_sun.rotation_degrees = Vector3(-48, 32, 0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 18.0
	add_child(_sun)
	var hull := TadKit.make("boat_hull")
	(hull.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # the light comes through her
	add_child(hull)
	add_child(TadKit.make("boat_things", 0.009))
	for side: float in [-1.0, 1.0]:
		var leaf := TadKit.make("boat_door")
		leaf.position = Vector3(side * DOORS, 0, FAR)
		add_child(leaf)
		_leaves.append(leaf)
	_mudflats()
	plane.position = PLANE_AT
	plane.rotation.y = PLANE_TURN
	add_child(plane)
	chair = TadKit.make("chair", 0.009)
	chair.position = CHAIR_AT
	chair.rotation.y = CHAIR_TURN
	chair.scale = Vector3.ONE * CHAIR_BIG
	add_child(chair)
	_lamps()
	_the_shelf()
	night(false)
	make_bed(Bed.NONE)


func _process(delta: float) -> void:
	_t += delta
	var flicker := 1.0 + 0.04 * sin(_t * 9.0) + 0.03 * sin(_t * 23.0)
	_light.light_energy = lamp * 2.6 * flicker
	_light.visible = lamp > 0.01
	_flame.visible = lamp > 0.01
	_flame.scale = Vector3(1, 1.35, 1) * (0.6 + 0.4 * lamp) * flicker
	_stove.light_energy = (0.55 if dark else 0.0) * flicker


## The doors still open and the lamps lit, on the evening outside (TownDusk's "dusk").
func dusk(late := false) -> void:
	night(false)
	lamp = 0.7
	_env.background_color = Color("f2a878")
	_env.ambient_light_color = Color("d3b3c0")
	_sun.light_color = Color("ffb486")
	_sun.light_energy *= 0.8
	_outside.albedo_color = Color(0.93, 0.62, 0.55)
	if late:
		_env.background_color = Color(0.07, 0.09, 0.19)
		_env.ambient_light_color = Color("7a80b4")
		_sun.light_color = Color("93a4e0")
		_sun.light_energy *= 0.5
		_outside.albedo_color = Color(0.22, 0.25, 0.36)
	_process(0.0)


## Where Tad's hips go when he sits in his chair (Tad.sit), leaning back a little.
func chair_seat() -> Transform3D:
	var turn := Basis(Vector3.UP, chair.rotation.y)   # he turns it to the stove for supper (TadSecondNight)
	return Transform3D(turn * Basis(Vector3.RIGHT, -0.10), CHAIR_AT + turn * Vector3(0, 0.73, -0.04))


## How far "the shelf" has got.
func make_bed(how: Bed) -> void:
	bed = how
	_sheet.visible = how == Bed.SHEET
	_made.visible = how == Bed.MADE or how == Bed.BARE
	_blanket.visible = how == Bed.MADE
	_shelves[0].visible = how == Bed.SHEET
	_shelves[1].visible = _made.visible


## The great doors shut, the hanging lamps out, and only his lamp and the stove to see by.
func night(on: bool) -> void:
	dark = on
	lamp = 1.0 if on else 0.0
	_env.background_color = Color("1d2436") if on else Color("f3e6c2")
	_env.ambient_light_color = Color("7f86b8") if on else Color("f1dfc8")
	_env.ambient_light_energy = 0.24 if on else 0.44
	_sun.light_color = Color("8fa0d8") if on else Color("ffe9c4")
	# Compatibility lays a sun with shadows on more strongly than Forward+ does, and washes the cream out to white
	_sun.light_energy = 0.10 if on else 0.36 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 0.60
	for i in 2:   # each hangs on its outer edge, so the right one is turned about
		var shut := 0.0 if i == 0 else PI
		_leaves[i].rotation.y = shut + (0.0 if on else (1.85 if i == 0 else -1.85))
	for g in _glasses:
		(g.material_override as StandardMaterial3D).albedo_color = Color("6b6152") if on else Color("ffd98a")
	_outside.albedo_color = Color(0.22, 0.25, 0.36) if on else Color.WHITE
	_process(0.0)


func _the_shelf() -> void:
	_bed.position = BED_AT
	add_child(_bed)
	_sheet = TadKit.make("dust_sheet", 0.009)
	_made = TadKit.make("bed", 0.009)
	_blanket = TadKit.make("blanket", 0.007)
	for n: Node3D in [_sheet, _made, _blanket]:
		_bed.add_child(n)
	_shelves = [TadKit.make("shelf_bare", 0.006), TadKit.make("shelf", 0.006)]
	for s in _shelves:
		s.position = SHELF_AT
		s.rotation.y = PI * 0.5
		add_child(s)


func _lamps() -> void:
	for at in HANGING:
		var l := Node3D.new()
		l.position = at
		add_child(l)
		KartModel._box(l, Vector3(0.02, 1.1, 0.02), Vector3(0, 0.65, 0), KartModel.DARK)
		KartModel._drum(l, 0.12, 0.05, Vector3(0, 0.16, 0), KartModel.IRON)
		KartModel._melt(l)
		_glasses.append(_glow(l, 0.13, Vector3.ZERO))
	var his := TadKit.make("table_lamp", 0.006)
	his.position = LAMP_AT
	add_child(his)
	_flame = _glow(his, 0.05, Vector3(0, 0.28, 0))
	_light.position = LAMP_AT + Vector3(0.12, 0.55, 0)
	_light.light_color = Color("ffc27a")
	_light.omni_range = 7.5
	_light.omni_attenuation = 0.9
	add_child(_light)
	_stove.position = Vector3(-2.95, 0.5, 1.35)
	_stove.light_color = Color("ff8a4a")
	_stove.omni_range = 3.0
	add_child(_stove)


func _glow(on: Node3D, r: float, at: Vector3) -> MeshInstance3D:
	var g := KartModel._ball(on, r, at, Color("ffd98a"))
	var m := g.material_override.duplicate() as StandardMaterial3D
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	g.material_override = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g


## What can be seen through the great doors: mud, sea, and The Divide a long way off.
func _mudflats() -> void:
	var out := Node3D.new()
	add_child(out)
	KartModel._box(out, Vector3(40, 0.1, 14), Vector3(0, -0.12, FAR - 7.2), Color("a08a68"))
	KartModel._box(out, Vector3(60, 0.1, 10), Vector3(0, -0.10, FAR - 18), Color("b9c4ae"))
	for i in 7:
		KartModel._box(out, Vector3(1.4 + i % 3, 1.0 + (i * 5) % 4 * 0.5, 1.0), Vector3(-10 + i * 3.4, 0.5, FAR - 23), Color("c9b594"))
	KartModel._melt(out)
	_outside = (out.get_child(-1) as MeshInstance3D).material_override as StandardMaterial3D
	_outside.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
