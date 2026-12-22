class_name ViewPrefs
extends RefCounted
## Player view options for the 3D districts, kept in user://view.cfg: how far back the camera sits and whether the raised
## "grass jam" layer is drawn (docs/recipes/grass-jam.md). The debug menu changes them live; the district
## reads them every frame, so a change shows at once and is there next time.

const PATH := "user://view.cfg"
const DIST_NAMES: Array[String] = ["Close", "Normal", "Far", "Very far"]
const DIST_METRES: Array[float] = [12.0, 17.0, 23.0, 30.0]
const DEFAULT_DIST := 0   # Close; this and the defaults below are the ones the user plays with (THE-240)

static var _loaded := false
static var _dist := DEFAULT_DIST
static var _jam := true
static var _tilt := true           # the tilt-shift blur (scripts/tilt_shift_3d.gd)
static var _names := false         # the name and title labels over villagers, doors, quest spots, signs and minigame hosts
static var _marsh := -1            # the Prologue's marsh screens in 3D: -1 as release.json says, 0 painted, 1 in 3D
static var marsh_for_now := false      # the review list is showing the 3D marsh: wins over the choice, never saved
const GROUP_LABELS := &"name_labels"
static var _line_width := 0.3      # outline thickness of houses and props, a multiple of the built width
static var _line_strength := 0.85  # 1 = full dark ink, 0 = soft grey


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		_dist = clampi(int(cfg.get_value("view", "camera_distance", DEFAULT_DIST)), 0, DIST_NAMES.size() - 1)
		_jam = bool(cfg.get_value("view", "grass_jam", true))
		_tilt = bool(cfg.get_value("view", "tilt_shift", true))
		_names = bool(cfg.get_value("view", "name_labels", _names))
		_marsh = clampi(int(cfg.get_value("view", "marsh_3d", -1)), -1, 1)
		_line_width = float(cfg.get_value("view", "outline_width", _line_width))
		_line_strength = float(cfg.get_value("view", "outline_strength", _line_strength))


static func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("view", "camera_distance", _dist)
	cfg.set_value("view", "grass_jam", _jam)
	cfg.set_value("view", "tilt_shift", _tilt)
	cfg.set_value("view", "name_labels", _names)
	cfg.set_value("view", "marsh_3d", _marsh)
	cfg.set_value("view", "outline_width", _line_width)
	cfg.set_value("view", "outline_strength", _line_strength)
	if cfg.save(PATH) != OK:
		push_warning("ViewPrefs: couldn't save %s" % PATH)


## Index into DIST_NAMES.
static func camera_distance_index() -> int:
	_ensure()
	return _dist


## Metres from Pip to the camera when nothing is in the way.
static func camera_distance() -> float:
	_ensure()
	return DIST_METRES[_dist]


static func set_camera_distance(i: int) -> void:
	_ensure()
	_dist = clampi(i, 0, DIST_NAMES.size() - 1)
	_save()


static func grass_jam() -> bool:
	_ensure()
	return _jam


static func set_grass_jam(on: bool) -> void:
	_ensure()
	_jam = on
	_save()


static func tilt_shift() -> bool:
	_ensure()
	return _tilt


static func set_tilt_shift(on: bool) -> void:
	_ensure()
	_tilt = on
	_save()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.call_group(TiltShift3D.GROUP, "refresh")


static func outline_width() -> float:
	_ensure()
	return _line_width


static func outline_strength() -> float:
	_ensure()
	return _line_strength


## Houses' and props' ink lines (the world hull, m3d_hull.gdshader; NPCs have their own page). Applies to every outline now.
static func set_outline(width: float, strength: float) -> void:
	_ensure()
	_line_width = width
	_line_strength = strength
	_save()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		for h in tree.get_nodes_in_group(Quality.GROUP_INK):
			apply_outline(h as Node)


## Puts the saved look on one outline twin (a new one as it is built, or all of them after a change). A zero width hides it.
static func apply_outline(twin: Node) -> void:
	_ensure()
	var mi := twin as MeshInstance3D
	if mi == null:
		return
	var m := mi.material_override as ShaderMaterial
	if m != null:
		m.set_shader_parameter("width_scale", _line_width)
		m.set_shader_parameter("strength", _line_strength)
	mi.visible = Quality.ink_outlines() and _line_width > 0.001


static func name_labels() -> bool:
	_ensure()
	return _names


static func set_name_labels(on: bool) -> void:
	_ensure()
	_names = on
	_save()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		for l in tree.get_nodes_in_group(GROUP_LABELS):
			(l as Node3D).visible = on


## Marks a name or title label (over a villager, a door, a quest spot, a minigame host) so the debug menu can hide them all.
static func tag_label(l: Label3D) -> void:
	_ensure()
	l.add_to_group(GROUP_LABELS)
	l.visible = _names


## Whether the Prologue's four painted marsh screens show as 3D places (MarshView3D). Until it is set here, the release
## switch says (`marsh_3d` in release.json).
static func marsh_3d() -> bool:
	_ensure()
	if marsh_for_now:
		return true
	return Release.marsh_3d() if _marsh < 0 else _marsh == 1


static func set_marsh_3d(on: bool, keep := true) -> void:
	_ensure()
	marsh_for_now = false
	_marsh = 1 if on else 0
	if keep:
		_save()
