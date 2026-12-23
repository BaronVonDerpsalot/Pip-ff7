class_name QuestGuide
extends Node3D
## Makes quests easy to pick out in the 3D squares (THE-236): a gold mark floats over whoever has a quest, whatever is to
## be found and wherever Pip has to go, with the same three signs as the map; a strip under the minimap says what to do
## now and how far off it is; the minimap draws a dotted trail along the streets to it; and while the goal is out of
## view (the camera looks down, so that is anything past about 25 m) a small gold arrow ahead of Pip points along that
## trail. Everything comes from
## WorldMapData.quest_markers() and QuestNudge, so a new quest needs nothing here. Added by WorldMapHud, which owns the
## map and the clock. How-to: docs/recipes/quests.md, "Making a quest easy to spot".

## Quests that get marks, the strip and the trail, to try a change on a few. Empty means every quest.
const TRIAL: Array[String] = []
## How far off a mark shows, in metres, for the quest to do now and for the others.
const RANGE_MAIN := 70.0
const RANGE_SIDE := 32.0
const FADE := 8.0            ## metres over which a mark fades in
const MAX_MARKS := 6
const RANGE_TALK := 18.0     ## and for somebody with something new to say, who gets a small cream speech bubble
const MAX_TALK := 4
const TALK_STRENGTH := 0.85
const PLACE_LIFT := 2.4      ## a mark over a place rather than a person floats this high
const HEAD_LIFT := 0.75      ## above a person's head, or over a thing
const ARROW_AHEAD := 2.4     ## metres in front of Pip
const ARROW_LIFT := 0.3
const ARROW_LOOK := 7.0      ## it points at the spot this far along the trail
const PICKUPS := &"quest_pickups"   ## placed things to find, with their story id in the meta "story"
const KINDS := {"give": 0, "step": 1, "item": 2, "talk": 3}
const STRIP_W := 300.0
const PAPER := Color("e8d9b4")
const INK := Color("4a3520")

## The quest to do now ("" when there is none on trial), and its nearest target as {pos, kind, target, ...}.
var quest := ""
var goal: Dictionary = {}

var _host: Node3D
var _pip: Node3D
var _data: WorldMapData
var _marks: Array[MeshInstance3D] = []
var _shown: Array[Dictionary] = []   # one per mark in use: the marker, plus "entry" (the live NPC) when it is built
var _name: Label
var _arrow: MeshInstance3D
var _trail := PackedVector2Array()
var _strip: PanelContainer
var _strip_text: Label
var _strip_where: Label


func setup(host: Node3D, pip: Node3D, data: WorldMapData, hud: CanvasLayer) -> void:
	_host = host
	_pip = pip
	_data = data
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/quest_mark.gdshader")
	mat.render_priority = Look3DAtmosphere.OVERLAY_PRIORITY   # after the fog quad, or it paints over the mark
	var quad := QuadMesh.new()
	for i in MAX_MARKS + MAX_TALK:
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 3.0
		mi.visible = false
		add_child(mi)
		_marks.append(mi)
	_name = Label.new()   # where a minigame's prompt sits, in the same lettering
	_name.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_name.position = Vector2(-420, -200)
	_name.size = Vector2(840, 60)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 34)
	_name.add_theme_color_override("font_color", Color("fff1b0"))
	_name.add_theme_color_override("font_outline_color", Color("2a1a10"))
	_name.add_theme_constant_override("outline_size", 10)
	_name.visible = false
	hud.add_child(_name)
	_arrow = MeshInstance3D.new()
	_arrow.mesh = _arrow_mesh()
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.vertex_color_use_as_albedo = true
	am.vertex_color_is_srgb = true
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	_arrow.material_override = am
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow.visible = false
	add_child(_arrow)
	_build_strip(hud)


## A chevron lying flat, pointing along +z: gold on a slightly bigger ink one.
func _arrow_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer: Array in [[INK, 0.07, 0.0], [Color("f2b31c"), 0.0, 0.02]]:
		var g: float = layer[1]
		var y: float = layer[2]
		st.set_color(layer[0])
		var tip := Vector3(0, y, 0.42 + g * 1.4)
		var notch := Vector3(0, y, -0.02 - g)
		for sx: float in [-1.0, 1.0]:
			for v: Vector3 in [tip, Vector3(sx * (0.40 + g), y, -0.22 - g * 1.4), notch]:
				st.add_vertex(v)
	return st.commit()


static func covers(id: String) -> bool:
	return id != "" and (TRIAL.is_empty() or TRIAL.has(id))


func _build_strip(hud: CanvasLayer) -> void:
	_strip = PanelContainer.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(PAPER, 0.94)
	box.border_color = INK
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(12)
	_strip.add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	_strip.add_child(col)
	_strip_text = _strip_label(col, 21, INK)
	_strip_where = _strip_label(col, 18, Color("8a5a10"))
	hud.add_child(_strip)
	_strip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_strip.offset_left = -STRIP_W - 18.0
	_strip.offset_right = -18.0
	_strip.visible = false


func _strip_label(col: VBoxContainer, font_size: int, tint: Color) -> Label:
	var l := Label.new()
	l.custom_minimum_size.x = STRIP_W - 24.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", tint)
	col.add_child(l)
	return l


## Looks at the run again: what to do now, which marks to show and the trail (WorldMapHud calls it a few times a second).
## `markers` is WorldMapData.quest_markers(); `top` is where the strip starts, under the minimap. Returns the trail to
## the goal in world metres, empty when there is nowhere to go.
func refresh(markers: Array[Dictionary], top: float) -> PackedVector2Array:
	var here := Vector2(_pip.position.x, _pip.position.z)
	var now := QuestNudge.now()
	quest = String(now["quest"])
	if quest == "":
		quest = WorldMapData.chapter_key()   # a chapter with no quest of its own still has somewhere to go
	if not covers(quest):
		quest = ""
	var live := {}
	for n: Dictionary in _host.get("_active_npcs"):
		if String(n.get("story", "")) != "":
			live[n["story"]] = n
			if _data.story_loose.has(n["story"]):
				_data.story_pos[n["story"]] = Vector2(n["pos"].x, n["pos"].z)
	for p: Node in get_tree().get_nodes_in_group(PICKUPS):
		(p as Node3D).visible = not bool(GameState.get_flag(String(p.get_meta("story")) + "_found", false))
	goal = {}
	var near: Array[Dictionary] = []
	for m: Dictionary in markers:
		if not covers(String(m["quest"])):
			continue
		if m["quest"] == QuestNudge.PEOPLE and live.has(m["target"]):   # out on their round, not where they were placed
			m["pos"] = Vector2(live[m["target"]]["pos"].x, live[m["target"]]["pos"].z)
		var d := here.distance_to(m["pos"])
		if m["quest"] == quest and (goal.is_empty() or d < float(goal["d"])):
			goal = m.duplicate()
			goal["d"] = d
		var reach := RANGE_MAIN if m["quest"] == quest else RANGE_SIDE
		if d > reach:
			continue
		if m.has("hunt"):
			continue   # Pip has to find it himself: the trail goes as far as its square, and there is no mark over it
		var it := m.duplicate()
		it["d"] = d
		it["reach"] = reach
		it["entry"] = live.get(m["target"], {})
		near.append(it)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if (a["quest"] == quest) != (b["quest"] == quest):
			return a["quest"] == quest
		return a["d"] < b["d"])
	if quest == QuestNudge.SIGHT and not goal.is_empty():
		QuestNudge.at_sight(float(goal["d"]))
	_shown = []
	var taken := {}
	for it: Dictionary in near:   # one mark each, however many quests somebody has a part in
		if not taken.has(it["target"]) and _shown.size() < MAX_MARKS:
			taken[it["target"]] = true
			_shown.append(it)
	_add_talkers(live, here, taken)
	for i in _marks.size():
		if i < _shown.size():
			var main: bool = _shown[i]["quest"] == quest and _shown[i]["kind"] != "talk"
			_marks[i].set_instance_shader_parameter("kind", KINDS[_shown[i]["kind"]])
			_marks[i].set_instance_shader_parameter("world_size", 1.25 if main else 0.62 if _shown[i]["kind"] == "talk" else 0.85)
	_set_strip(String(now["log"]) if not goal.is_empty() else "", top)
	_trail = PackedVector2Array() if goal.is_empty() or _hunting() else _data.route(here, goal["pos"])
	return _trail


## Whoever is near with something new to say, and no quest mark already, nearest first. The crowd only ever has barks, so
## this is how the player tells the talkers from the milling about.
func _add_talkers(live: Dictionary, here: Vector2, taken: Dictionary) -> void:
	var story := _host.get("_story") as Story3D
	if story == null:
		return
	var talkers: Array[Dictionary] = []
	for id: String in live:
		var n: Dictionary = live[id]
		var at := Vector2(n["pos"].x, n["pos"].z)
		var d := here.distance_to(at)
		if n.get("inside", false):
			continue   # gone indoors on their round
		if d > RANGE_TALK or taken.has(id) or not _data.is_out(id) or not story.has_news(id):
			continue
		if n.has("swirl_node") and GameState.get_npc_flag(id, "woken") != true:
			continue   # asleep on their feet: the swirl says so already
		talkers.append({"target": id, "h": float(_data.story_h.get(id, 0.0)), "pos": at, "kind": "talk", "quest": "",
				"d": d, "reach": RANGE_TALK, "entry": n})
	talkers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["d"] < b["d"])
	_shown.append_array(talkers.slice(0, MAX_TALK))


func _set_strip(text: String, top: float) -> void:
	if text != "" and QuestLog.is_active(quest):
		var p := QuestLog.step_progress(quest, String(QuestLog.current_step(quest).get("id", "")))
		if p.y > 1:
			text += " (%d of %d)" % [p.x, p.y]
	_strip.visible = text != "" and not _busy()
	_strip.offset_top = top
	if text != _strip_text.text:
		_strip_text.text = text
		_strip.reset_size()
		if text != "":
			_strip.modulate = Color(1.7, 1.5, 1.0)   # a flash of gold: the thing to do has changed
			create_tween().tween_property(_strip, "modulate", Color.WHITE, 1.2)
	if goal.is_empty():
		_strip_where.text = ""
		return
	var place := _data.place_name_at(goal["pos"])
	if _hunting():
		_strip_where.text = "%s, somewhere close" % place
		return
	var far := int(round(float(goal["d"]) / 5.0)) * 5
	_strip_where.text = "%s%s" % [place + ", " if place != "" else "", "here" if far < 10 else "%d m" % far]


## Pip is in the square the hidden thing is in, or just outside it: the rest is up to him.
func _hunting() -> bool:
	return goal.has("hunt") and float(goal["d"]) < float(goal["hunt"])


func _busy() -> bool:
	var story := _host.get("_story") as Story3D
	return (story != null and story.busy) or bool(_host.get("_interior_open")) or bool(_host.get("_int_busy")) \
			or MinigameLink.active()


func _process(_delta: float) -> void:
	if _host == null:
		return
	var hide_all := _busy()
	if hide_all:
		_strip.visible = false
	var here := Vector2(_pip.position.x, _pip.position.z)
	var named := false
	for i in _marks.size():
		var mi := _marks[i]
		mi.visible = i < _shown.size() and not hide_all
		if not mi.visible:
			continue
		var it: Dictionary = _shown[i]
		var at: Vector2 = it["pos"]
		var entry: Dictionary = it["entry"]
		if it.has("moving"):
			var now_at := (_host.get("_map_hud") as WorldMapHud).turns.on_the_way(String(it["target"]))
			at = now_at if now_at != Vector2.INF else at
		elif not entry.is_empty():
			at = Vector2(entry["pos"].x, entry["pos"].z)   # they stroll, so follow them
		var lift := float(it["h"]) + HEAD_LIFT if float(it["h"]) > 0.0 else PLACE_LIFT
		var foot := Vector3(at.x, float(_host.call("_ground_y", at.x, at.y)), at.y)
		mi.position = foot + Vector3(0, lift, 0)
		var d := here.distance_to(at)
		mi.set_instance_shader_parameter("strength", clampf((float(it["reach"]) - d) / FADE, 0.0, 1.0) * (TALK_STRENGTH if it["kind"] == "talk" else 1.0))
		if not named and d < Story3D.TALK_RANGE + 1.0 and String(_host.call("_story_npc_near")) == String(it["target"]):
			named = true
			var who := String((_host.get("_story") as Story3D).npc_def(String(it["target"])).get("name", ""))
			_name.text = "%s: %s" % [who, String(_host.call("_talk_keys"))]
	_name.visible = named
	_place_arrow(here, hide_all)


## The arrow ahead of Pip, only while the goal's own mark is out of the picture.
func _place_arrow(here: Vector2, hide_all: bool) -> void:
	_arrow.visible = false
	if hide_all or _trail.size() < 2 or here.distance_to(_trail[_trail.size() - 1]) < ARROW_LOOK:
		return
	var goal_at := _trail[_trail.size() - 1]
	var up := float(goal["h"]) + HEAD_LIFT if float(goal["h"]) > 0.0 else PLACE_LIFT
	var cam := get_viewport().get_camera_3d()
	if cam != null and here.distance_to(goal_at) < RANGE_MAIN - FADE \
			and cam.is_position_in_frustum(Vector3(goal_at.x, float(_host.call("_ground_y", goal_at.x, goal_at.y)) + up, goal_at.y)):
		return
	var to := goal_at
	var left := ARROW_LOOK
	for i in range(1, _trail.size()):
		var a := here if i == 1 else _trail[i - 1]
		var step := a.distance_to(_trail[i])
		if step >= left:
			to = a.lerp(_trail[i], left / step)
			break
		left -= step
	var dir := (to - here).normalized()
	if dir == Vector2.ZERO:
		return
	var yaw := atan2(dir.x, dir.y)
	_arrow.rotation.y = lerp_angle(_arrow.rotation.y, yaw, minf(1.0, get_process_delta_time() * 6.0))
	var ahead := Vector2(sin(_arrow.rotation.y), cos(_arrow.rotation.y)) * (ARROW_AHEAD + 0.12 * sin(Time.get_ticks_msec() * 0.004))
	_arrow.position = Vector3(here.x + ahead.x, _pip.position.y + ARROW_LIFT, here.y + ahead.y)
	_arrow.visible = true
