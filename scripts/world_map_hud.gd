class_name WorldMapHud
extends CanvasLayer
## The corner minimap and the way into the full map (THE-233). Added by the 3D district builder (district_3d.gd) once
## it has Pip and the layout. The minimap follows Pip, north up (or turning with him, an option), and fills in as districts are found; a banner says
## when one is. O opens the full map (WorldMapPanel), the pad's Select (View) does too; comma cycles the minimap: near, far,
## off. Keys are keyboard-only debug actions like the quest log's (LookTrial.add_key), the pad has the Select button.

const MAP_KEY := &"debug_map"
const MINI_KEY := &"debug_minimap"
## Minimap zoom steps in pixels a metre: near, far, off (0).
const ZOOMS: Array[float] = [2.6, 1.3, 0.0]
const MINI := Vector2(284, 284)
## Room for the wood round the minimap, from the screen's corner.
const CORNER := 18.0 + WorldMapView.RIM
## The group the HUD joins, so the pause menu can find the map of the place Pip is in.
const GROUP := &"world_map_hud"

var data: WorldMapData
var view: WorldMapView
var banner: Label
var guide: QuestGuide
var turns: NpcTurns
var followers: QuestFollowers
var _pip: Node3D
var _zoom_i := 0
var _prev := Vector2.INF
var _dir := Vector2(0, 1)
var _tick := 0.0
var _banner_t := 0.0
var _first := true


func setup(pip: Node3D, layout: Dictionary) -> void:
	_pip = pip
	add_to_group(GROUP)
	data = WorldMapData.from_layout(layout)
	var lakes: Array = []
	for lk: Dictionary in layout.get("lakes", []):
		lakes.append({"c": Vector2(float(lk["c"][0]), float(lk["c"][1])), "r": float(lk["r"])})
	_build_view(lakes)
	guide = QuestGuide.new()
	get_parent().add_child(guide)
	guide.setup(get_parent() as Node3D, pip, data, self)
	turns = NpcTurns.new()
	add_child(turns)
	turns.setup(get_parent() as Node3D, pip, data)
	followers = QuestFollowers.new()
	get_parent().add_child(followers)
	followers.setup(get_parent() as Node3D, pip, data)
	_apply_zoom()
	_follow(true)
	_turn_map(INF)


## The minimap itself and the banner under it, in their corner.
func _build_view(lakes: Array) -> void:
	layer = 11
	LookTrial.add_key(MAP_KEY, KEY_O)
	LookTrial.add_key(MINI_KEY, KEY_COMMA)
	view = data.make_view()
	view.data = data
	view.lakes = lakes
	view.size = MINI
	view.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	view.position = Vector2(-MINI.x - CORNER, CORNER)
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	view.offset_left = -MINI.x - CORNER
	view.offset_top = CORNER
	view.offset_right = -CORNER
	view.offset_bottom = CORNER + MINI.y
	banner = Label.new()
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.add_theme_font_size_override("font_size", 40)
	banner.add_theme_color_override("font_color", Color("fff3c8"))
	banner.add_theme_color_override("font_outline_color", Color("3a2412"))
	banner.add_theme_constant_override("outline_size", 12)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.position = Vector2(-500, 90)
	banner.size = Vector2(1000, 60)
	banner.modulate.a = 0.0
	add_child(banner)


func _process(delta: float) -> void:
	if data == null or _pip == null:
		return
	_follow(false)
	_turn_map(delta)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.35
		var found := data.discover_at(_here())
		if found != "":
			_announce("Map: %s" % String(data.district(found).get("name", "")), not _first)
		_first = false
		data.visit(_here())
		view.markers = data.quest_markers()
		view.finds = data.finds()
		for m: Dictionary in view.markers:   # somebody running to where the quest goes next: point at them
			var on_way := turns.on_the_way(String(m["target"]))
			if on_way != Vector2.INF:
				m["pos"] = on_way
				m["moving"] = true
		view.trail = guide.refresh(view.markers, CORNER + MINI.y + WorldMapView.PLATE_DROP + 14.0 if view.visible else 18.0)
	if _banner_t > 0.0:
		_banner_t -= delta
		banner.modulate.a = clampf(_banner_t / 0.6, 0.0, 1.0) if _banner_t < 0.6 else 1.0


func _here() -> Vector2:
	return Vector2(_pip.position.x, _pip.position.z)


func _follow(force: bool) -> void:
	var p := _here()
	if _prev != Vector2.INF and p.distance_to(_prev) > 0.02:
		_dir = _dir.lerp((p - _prev).normalized(), 0.35)
	if force or _prev == Vector2.INF or p.distance_to(_prev) > 0.05:
		_prev = p
		view.pip = p
		view.centre = p
		view.pip_dir = _dir
		view.queue_redraw()


## With the turning minimap on, brings the way Pip faces round to the top; otherwise north is up.
func _turn_map(delta: float) -> void:
	var on: bool = GameSettings.value("minimap_turns")
	# Pip faces (sin y, cos y) on the ground, so y - PI puts that at the top
	var to := lerp_angle(view.turn, _pip.rotation.y - PI, 1.0 - exp(-10.0 * delta)) if on else 0.0
	if on == view.heading_up and absf(angle_difference(view.turn, to)) < 0.001:
		return
	view.heading_up = on
	view.turn = to
	view.queue_redraw()


## The full map over whatever is up (the pause menu keeps the game paused beneath it).
func open_full() -> WorldMapPanel:
	return WorldMapPanel.open(get_tree(), data, _here(), _dir, view.trail, view.lakes)


func _apply_zoom() -> void:
	var z := ZOOMS[_zoom_i]
	view.visible = z > 0.0
	view.px_per_m = maxf(z, 0.1)


func _announce(text: String, show := true) -> void:
	if not show:
		return
	banner.text = text
	_banner_t = 3.2


## The pad's Select (View) button: the map's own. Start is left to the pause menu.
static func is_select(event: InputEvent) -> bool:
	var pad := event as InputEventJoypadButton
	return pad != null and pad.pressed and pad.button_index == JOY_BUTTON_BACK


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or data == null or MinigameLink.active():
		return
	if event.is_action_pressed(MAP_KEY) or is_select(event):
		# not during a swirl into a fight: closing the map would unpause the town under it
		if WorldMapPanel.current == null and not get_tree().paused and not DialogueBox.is_open(get_tree()) and not ScreenChanger.busy:
			get_viewport().set_input_as_handled()
			open_full()
	elif event.is_action_pressed(MINI_KEY):
		get_viewport().set_input_as_handled()
		_zoom_i = (_zoom_i + 1) % ZOOMS.size()
		_apply_zoom()
		view.queue_redraw()
