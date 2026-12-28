extends "res://scripts/market_square_3d.gd"
## The shared 3D scene builder (THE-178): builds a walkable 3D world from layout data made from the map board's scene
## specs (tools/district3d/layout.py writes data/districts/<region>.json). Grown out of the Lantern Market district
## test (THE-196), whose machinery it keeps: the Market Square probe's toon shader, ink lines, Kenney town kit, Meshy
## houses and creatures; squares and streets as chunks built in slices (about 3.5 ms a frame) when Pip comes within
## LOAD_DIST and freed beyond UNLOAD_DIST; models pre-loaded on threads.
##
## Walk area: the union of the squares (discs) and streets (capsules), minus blockers (houses, stalls, props, people).
## Exits: streets. A street can end on a square or at a point; a point end can be a gate (an arch and a label) or a
## way out of the region (`exit_to`: Talk there to leave). Doors on square rims cut to painted interiors.
## Heights: a square has a height `y`; a street runs from `ya` to `yb` (a ramp when they differ); raised squares stand
## on a mesa and raised streets on a causeway; a district may carry a `climb` (the Lantern Market's stair slope).
##
## Size is in walking seconds at the game's walk speed: 1.5 Pip-heights a second (scripts/pip.gd), Pip 1.15 m tall here.
##
## Subclasses set `layout_path` (and `district_only` to build one district of a region). Flags after `--`:
## --start=x,z, --light=day|golden|dusk, --shot=<dir> (needs a display), --run; probes are in the subclasses.

const WALK_SPEED := 1.5 * 1.15
const RUN_SPEED := 3.0 * 1.15
## Pip's speed lives in the base script's `speed_scale`, which the debug menu's walk speed row edits; the 3D scenes
## start at 2.0 (the user asked for a quicker Pip, 19 Dec), so walking is the old running speed. Probes use 1.0.
const START_SPEED_SCALE := 2.0
## The follow camera's field of view; the debug menu's slider edits it.
var cam_fov := 46.0
## How close Pip must stand to a minigame host to play it.
const SPOT_RANGE := 3.2
const LOAD_DIST := 110.0
const UNLOAD_DIST := 145.0
var load_dist := LOAD_DIST
var unload_dist := UNLOAD_DIST
const SLICE_MS := 3.5
## Building time a frame: SLICE_MS while playing, longer while the screen is covered (FirstSight).
var slice_ms := SLICE_MS
## Where squares load round, when that isn't Pip (FirstSight's flight over the roofs); INF is Pip.
var stream_at := Vector2.INF
## Far tier (the frame rate fix): buildings and landmarks always draw to the streaming radius, so none pops in; only
## ink lines (FAR_INK_M) stop drawing with distance, and on the Low and Medium graphics tiers small things under
## SMALL_M do too (Quality.prop_distance). `--no-fartier` keeps all.
const SMALL_M := 2.2
var _prop_end := 0.0
const FAR_INK_M := 45.0
var far_tier := not OS.get_cmdline_user_args().has("--no-fartier")
## This town's houses, remarks and named places (scripts/towns/town_kit.gd). A scene sets it in `_setup`.
var town_kit := TownKit.new()
const H := "res://assets/houses/wickwater/"   # the stilt house and the footings below are facts about these models
const TT := "res://assets/town3d/"
const FW := "res://assets/fancy_world/"
var landmark_at := {}   # square id -> where its landmark stands (for the house-shots probe)
## Free CC0 props (Poly Haven), only placed when `cc0_props` is on (flag `--cc0`, or the scene lantern_market_3d_cc0.tscn). THE-198.
const PH := "res://assets/props_cc0/polyhaven/"
const SKINS := ["bulratha", "croaksworth", "spawnbury", "toad_grump"]
## The door side of a house model, in degrees added to "face the centre" (checked by screenshot).
const HOUSE_YAW_OFFSET := 0.0
## A raised square stands on a mesa this much wider than its walkable disc; a raised street on a causeway this much
## wider each side than the street.
const Terrain := preload("res://scripts/district_terrain.gd")
const DistrictGate := preload("res://scripts/district_gate.gd")
const BlockerGrid := preload("res://scripts/blocker_grid.gd")
const MESA_PAD := 26.0
const CAUSEWAY_PAD := 10.0
## Fairy light strings hang from this high on the lamp posts, above the bunting.
const FAIRY_HEIGHT := 3.15

## The layout file and, to build a single district of a region, its name.
var layout_path := ""
## Dress Market Square with the CC0 props (assets/props_cc0, licences in assets/props_cc0/LICENSES.md). Off by default.
var cc0_props := false
## Reed Row's filler houses built from the free Quaternius kit instead of the Meshy houses (flag `--freehouses`, or the
## scene wickwater_3d_free_houses.tscn). Only squares and streets whose id starts with one of `free_house_prefixes`. THE-218.
var free_houses := false
## `--freehouses=RR.,SB.` picks which squares; without it, the kit's `free_house_prefixes`.
var free_house_prefixes: Array[String] = []
const KitHouseScript := preload("res://scripts/kit_house.gd")
## Christmas fairy lights strung between the lamps, shown only at night (scripts/fairy_lights.gd). `--no-fairy` turns
## them off for a run; the debug menu has the rest.
var fairy_lights := true
var _fairy: FairyLights
var district_only := ""
## The layout, as the debug menu and probes read it: square id -> {c: Vector2, r, name, ...}; streets with `a`, `b`
## (Vector2 ends on the square rims) and, for gates and exits, `gate` (the point) and `gate_name`.
var squares: Dictionary = {}
var streets: Array[Dictionary] = []
var climbs: Array = []
var lakes: Array[Dictionary] = []   # big lakes (THE-234): {id, name, c, r, shore}
const LAKE_WATER := preload("res://scripts/lake_water.gdshader")
const LAKE_LEVEL := -0.55
var layout: Dictionary = {}
## What the map knows (scripts/world_map_data.gd): districts, gates, places, quest markers. Built from `layout`.
var world_map: WorldMapData
var _map_hud: WorldMapHud
var street_half := 5.0
var start_spot := Vector2.ZERO
## A square id to spawn in instead of the layout's start (the free-houses scene sets it, `--spawn=SB.c` overrides). THE-218.
var spawn_square := ""
## Open walking (Wickwater): Pip may walk anywhere inside the region's boundary circle, not only on squares and streets.
## The land between is meadow, built in cells as Pip nears them (trees, rocks, ponds as obstacles), with rolling hills,
## and a mountain rim and thick trees at the circle's edge. Subclasses switch it on in `_setup`.
var open_walk := false
var boundary_c := Vector2.ZERO
var boundary_r := 0.0
var _terrain: Terrain = null
const MEADOW_CELL := 40.0
var _raised: Array[Dictionary] = []   # mesas {c, r, y} and causeways {a, b, ya, yb, half}

var _barks: Dictionary = {}
var _talk: StreetTalk           # picks what each passer-by says
var _firefly: FireflyCompanion
var _chunks: Dictionary = {}   # id -> {"def", "state" (none/queued/building/ready), "node", "blockers", "npcs", "markers", "stats"}
var _queue: Array[String] = []
var _building := false
var _active_blockers: Array = []
var _grids: Array[BlockerGrid] = []   # the same, sorted by place: one for each piece of town (`_blocked`)
var _grids_for: Array = []            # the `_active_blockers` they were sorted from
var _grid_turn := 0
var standing_npcs: Array[Dictionary] = []       # people who belong to no square (ParcelSnail)
var standing_blockers: Array[Dictionary] = []   # in the way whatever is built (the rope round the Organ)
var _active_npcs: Array = []
var _active_markers: Array = []
var _active_spots: Array = []
## How far round from Pip's back the camera goes while a minigame's host talks to him.
const HOST_CAM_TURN := PI * 0.6
const HOST_CAM_BACK := 6.0
const HOST_CAM_UP := 0.75
var _host_mid := Vector3.INF   # between Pip and the host who is talking to him
var _spot_label: WorldPrompt
var _starting := false
var place_game: MinigamePlace   # the game being played in the world, if any
## Each district's own track (scripts/district_music.gd).
var district_music := DistrictMusic.new()
var pip_sounds := PipSounds.new()
var _hint_label: WorldPrompt
var _bark_target: Dictionary = {}
var _bark3d: Label3D
var _interior_open := false
var _int_layer: CanvasLayer
var _int_fade: ColorRect
var _room: RoomHost   # the room he's in, while he's in one
var _int_busy := false
var _bark_timer := 0.0
var _stream_timer := 0.0
var _run := false
var _fx_max_slice_ms := 0.0
var _boot_t0 := 0
var _steps_done := 0
var _preload_paths: Array[String] = []
var _preloaded := false
var _cam_yaw := 0.0
## How far the camera looks down to start with: low enough for sky, roofs and where the road goes (at 30 the frame was all
## paving). That is about twice the draw calls, so the lower picture settings keep the old angle.
const PITCH := 18.0
const PITCH_SLOW := 30.0
var _cam_pitch := deg_to_rad(PITCH)
var _cam_dist := 17.0
var _cam_pitch_eff := deg_to_rad(30.0)
var _cam_focus := Vector3.INF
## A quiet talk may move the camera in: {"at": where it looks, "yaw", "pitch", "dist"}. Empty for the player's own camera.
var cam_scene: Dictionary = {}
var _auto_dir := Vector2.ZERO  # probes drive Pip with this instead of the input actions
var _auto := false
var _cam_follow := true
var _leaving := false
var _ambience: CrowdAmbience  # crowd murmur and market bustle that swell with the villagers near Pip (scripts/crowd_ambience.gd)
var _routines: NpcRoutines  # villagers' daily routines (lines/routines.txt, docs/recipes/npc-routines.md)
var _story: Story3D  # conversations, cutscenes and quests from the lines files (THE-197, docs/recipes/story-3d.md)
## The place only stands behind the title (TitleWorld): it streams in and its people go about their day, but nothing plays,
## speaks, saves or reads a button, and somebody else holds the camera.
var backdrop := false
## Probes hold the streaming still (nothing loads or unloads by distance) while they build everything at once.
var stream_frozen := false
## Probes: print where Pip is every 30 s of a walk.
var walk_trace := false


## Subclasses set layout_path (and district_only) here, before the world is built.
func _setup() -> void:
	pass


## Subclasses start their probes here (args are the user args after `--`).
func _run_flags(_args: PackedStringArray) -> void:
	pass


func _ready() -> void:
	_boot_t0 = Time.get_ticks_usec()
	_setup()
	if free_house_prefixes.is_empty():
		free_house_prefixes.assign(town_kit.free_house_prefixes)
	speed_scale = START_SPEED_SCALE
	_rng.seed = 196
	if town_kit.barks_path != "":
		_barks = JSON.parse_string(FileAccess.get_file_as_string(town_kit.barks_path))
	_talk = StreetTalk.new(_barks)
	_load_layout()
	var args := OS.get_cmdline_user_args()
	var start := start_spot
	var back := SaveGame.take_arrival(scene_file_path)  # a loaded save
	if back.is_empty():
		back = MinigameLink.take_return(scene_file_path)
		_autosave_due = true  # walked in (or back from a minigame): keep that; a load needn't save itself again
	if not back.is_empty() and back["position"] is Vector3:
		var bp: Vector3 = back["position"]
		start = Vector2(bp.x, bp.z)
	for a in args:
		if a.begins_with("--start="):
			var p := a.trim_prefix("--start=").split(",")
			start = Vector2(float(p[0]), float(p[1]))
		elif a.begins_with("--light="):
			_light_name = a.trim_prefix("--light=")
		elif a.begins_with("--shot="):
			_shot_dir = a.trim_prefix("--shot=")
		elif a == "--run":
			_run = true
		elif a == "--cc0":
			cc0_props = true
		elif a == "--freehouses":
			free_houses = true
		elif a.begins_with("--freehouses="):
			free_houses = true
			free_house_prefixes.clear()
			for pre in a.trim_prefix("--freehouses=").split(","):
				free_house_prefixes.append(pre)
		elif a == "--no-fairy":
			fairy_lights = false
	if Engine.has_meta("spots_phase"):
		_phase2.call_deferred(start)
	_preload_models()
	_build_environment()
	_build_static_ground()
	_build_pip(start)
	add_child(pip_sounds)
	add_child(_fart_cloud)
	_town_fart = TownFart.give(self)
	if not back.is_empty() and back["position"] is Vector3:
		_pip.position.y = stand_y(start.x, start.y)
		_pip.rotation.y = float(back.get("heading", 0.0))
	if fairy_lights:
		_fairy = FairyLights.new()
		add_child(_fairy)
		_fairy.set_pip(_pip)
		_fairy.lamp_lights = _lamp_lights
		_fairy.env = _env
	_story = Story3D.new()
	add_child(_story)
	add_child(visitor_groups)
	visitor_groups.setup(self)
	add_child(murk_fight)
	murk_fight.setup(self)
	_story.setup(self)
	add_child(_react)
	_react.setup(self)
	_react.replied.connect(func(n: Dictionary) -> void: _talk.move_on(n))
	_routines = NpcRoutines.new()
	_routines.setup(self)
	_ambience = CrowdAmbience.new()
	add_child(_ambience)
	_ambience.setup(self)
	_build_hud()
	_day = StorySpine.day_progress()
	_apply_light(_light_name)
	QuestLog.events.finished.connect(_on_quest_finished_sound)
	_update_stream(true)
	if backdrop:
		_go_quiet()
	else:
		FirstSight.begin(self, back.is_empty())
		_firefly = FireflyCompanion.attach(self)
	if Quality.current() <= Quality.Tier.MEDIUM:
		_cam_pitch = deg_to_rad(PITCH_SLOW)
	_run_flags(args)


## Behind the title: no map, words or marks, and nothing that waits for Pip.
func _go_quiet() -> void:
	for n: Node in [_story, murk_fight, _react, _ambience]:
		n.process_mode = Node.PROCESS_MODE_DISABLED
	for layer: CanvasLayer in find_children("*", "CanvasLayer", true, false):
		if layer is TiltShift3D:
			continue
		layer.visible = false
		if layer == _map_hud:
			layer.process_mode = Node.PROCESS_MODE_DISABLED


## The time-of-day light; the fairy lights come on with "night".
func _apply_light(name_: String) -> void:
	super._apply_light(name_)
	if _fairy != null:
		_fairy.set_night(name_ in ["night", "dusk", "murk", "bluehour"])
	_set_crickets(name_ in ["night", "dusk", "bluehour"])  # not under the murk: everything goes quiet


var _crickets: AudioStreamPlayer


func _set_crickets(on: bool) -> void:
	if on and _crickets == null:
		_crickets = Sfx.loop(self, "night_crickets", -16.0)
	elif not on and _crickets != null:
		_crickets.queue_free()
		_crickets = null


func _on_quest_finished_sound(_id: String) -> void:
	if not QuestLog.quiet_change:
		Sfx.play(self, "quest_complete", -6.0)


## The room he is in and free to stop in (nobody talking, no scene running), or null.
func room_in() -> Room3D:
	if not _interior_open or _room == null or _room.room == null or not _room.room.at_ease():
		return null
	return _room.room


## Where Pip stands, for SaveGame (docs/recipes/saves.md): {} while a talk, a cutscene or a way out has him, and for
## the probes, so they never write over the player's saves. In a room it is the doorstep he left.
func save_spot() -> Dictionary:
	if _pip == null or _story == null or _story.busy or (_interior_open and room_in() == null) or _int_busy or _leaving or _starting or _auto:
		return {}
	return {"position": _pip.position, "heading": _pip.rotation.y}


const AUTOSAVE_FREE := 1.0    ## seconds Pip must be free first, so a save never lands between two boxes
const AUTOSAVE_GAP := 10.0    ## seconds between autosaves at the least
var _autosave_due := false
var _autosave_seen := -1
var _autosave_free := 0.0
var _autosave_wait := 0.0


## Autosaves when Pip arrives and whenever the story has moved (a flag, a quest, a villager woken, an item), as soon as he is
## free. Called with the time since the last call.
func _autosave_tick(delta: float) -> void:
	_autosave_wait -= delta
	var now := hash([GameState.flags, GameState.npcs, GameState.inventory, GameState.pebbles])
	if _autosave_seen != -1 and now != _autosave_seen:
		_autosave_due = true
	_autosave_seen = now
	_autosave_free = 0.0 if save_spot().is_empty() or ScreenChanger.busy else _autosave_free + delta
	if _autosave_due and _autosave_free >= AUTOSAVE_FREE and _autosave_wait <= 0.0 and get_tree().current_scene == self \
			and _may_autosave():
		_autosave_due = false
		_autosave_wait = AUTOSAVE_GAP
		SaveGame.autosave(self)


## Whether Pip is in the middle of something with a clock on it, which an alt-tab should pause (GameMenu).
func against_the_clock() -> bool:
	return not _race.is_empty() or murk_fight.fighting


## A run with flags is a probe or a screenshot run: it must not write over the player's autosave. The playthrough bot
## (tools/playthrough_bot) keeps its own save folder.
func _may_autosave() -> bool:
	return RendererRelaunch.players_run()


## Back from a minigame (subclasses that test the round trip override this).
func _phase2(_start: Vector2) -> void:
	pass


# --- Layout data ----------------------------------------------------------------------------------------------

func _v2(a: Variant) -> Vector2:
	var arr: Array = a
	return Vector2(float(arr[0]), float(arr[1]))


func _load_layout() -> void:
	layout = JSON.parse_string(FileAccess.get_file_as_string(layout_path))
	world_map = WorldMapData.from_layout(layout)
	street_half = float(layout.get("street_half", 5.0))
	start_spot = _v2(layout.get("start", [0, 0]))
	for cl: Dictionary in layout.get("climbs", []):
		climbs.append(cl)
	if district_only == "":
		for lk: Dictionary in layout.get("lakes", []):
			var lake := lk.duplicate(true)
			lake["c"] = _v2(lk["c"])
			lake["shore"] = _v2(lk["shore"])
			lakes.append(lake)
	for raw: Dictionary in layout["squares"]:
		if district_only != "" and raw.get("district", "") != district_only:
			continue
		var sq := raw.duplicate(true)
		sq["c"] = _v2(raw["c"])
		sq["r"] = float(raw["r"])
		sq["y"] = float(raw.get("y", 0.0))
		squares[String(raw["id"])] = sq
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--spawn="):
			spawn_square = a.trim_prefix("--spawn=")
	if spawn_square != "" and squares.has(spawn_square):
		var ssq: Dictionary = squares[spawn_square]
		start_spot = (ssq["c"] as Vector2) + Vector2(0, float(ssq["r"]) * 0.55)
	for raw: Dictionary in layout["streets"]:
		if district_only != "" and raw.get("district", "") != district_only:
			continue
		var st := raw.duplicate(true)
		var ends: Array[Vector2] = []
		for k in ["a", "b"]:
			var e: Variant = raw[k]
			ends.append(squares[e]["c"] if e is String else _v2(e))
		var dir := (ends[1] - ends[0]).normalized()
		var a := ends[0]
		var b := ends[1]
		if raw["a"] is String:
			a += dir * float(squares[raw["a"]]["r"])
		if raw["b"] is String:
			b -= dir * float(squares[raw["b"]]["r"])
		st["a"] = a
		st["b"] = b
		st["ya"] = float(raw.get("ya", 0.0))
		st["yb"] = float(raw.get("yb", 0.0))
		st["a_sq"] = raw["a"] if raw["a"] is String else ""
		st["b_sq"] = raw["b"] if raw["b"] is String else ""
		if raw.get("gate_name", "") != "":
			st["gate"] = b
		streets.append(st)
	# raised land: mesas under raised squares, causeways (ramps when the ends differ) under raised streets
	# (raised features up to Terrain.SKIRT_MAX, and winding roads of any height, stand on a smooth apron in the terrain, not on a mesa)
	for id: String in squares:
		var sq: Dictionary = squares[id]
		if float(sq["y"]) > Terrain.SKIRT_MAX:
			_raised.append({"c": sq["c"], "r": float(sq["r"]) + MESA_PAD, "y": float(sq["y"])})
	for st: Dictionary in streets:
		if maxf(st["ya"], st["yb"]) > Terrain.SKIRT_MAX and not st.get("sloped", false) and not st.has("wind"):
			_raised.append({"a": st["a"], "b": st["b"], "ya": st["ya"], "yb": st["yb"], "half": street_half + CAUSEWAY_PAD})
	_setup_terrain()


## The boundary circle, the terrain and (when walking is open) the meadow cells.
func _setup_terrain() -> void:
	var core := _chunk_defs()
	if open_walk:
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for id: String in squares:
			var c: Vector2 = squares[id]["c"]
			var rr := float(squares[id]["r"]) + 2.5
			lo = Vector2(minf(lo.x, c.x - rr), minf(lo.y, c.y - rr))
			hi = Vector2(maxf(hi.x, c.x + rr), maxf(hi.y, c.y + rr))
		for st: Dictionary in streets:
			for e: Vector2 in [st["a"], st["b"]]:
				lo = Vector2(minf(lo.x, e.x), minf(lo.y, e.y))
				hi = Vector2(maxf(hi.x, e.x), maxf(hi.y, e.y))
		for lk: Dictionary in lakes:
			var lc: Vector2 = lk["c"]
			var lr := float(lk["r"]) + 2.5
			lo = Vector2(minf(lo.x, lc.x - lr), minf(lo.y, lc.y - lr))
			hi = Vector2(maxf(hi.x, lc.x + lr), maxf(hi.y, lc.y + lr))
		boundary_c = (lo + hi) * 0.5
		var reach := 0.0
		for lk: Dictionary in lakes:
			reach = maxf(reach, (lk["c"] as Vector2).distance_to(boundary_c) + float(lk["r"]) + 2.5)
		for id: String in squares:
			reach = maxf(reach, (squares[id]["c"] as Vector2).distance_to(boundary_c) + float(squares[id]["r"]) + 2.5)
		for st: Dictionary in streets:
			for e: Vector2 in [st["a"], st["b"]]:
				reach = maxf(reach, e.distance_to(boundary_c))
		# room outside the farthest rim for a belt of trees, then the rising rim
		boundary_r = reach + 28.0 + 30.0
	_terrain = Terrain.new()
	_terrain.lakes = lakes
	_terrain.high.assign(_raised)
	for cl: Dictionary in climbs:
		_terrain.high.append({"x": cl["x"], "from_z": cl["from_z"], "slope": cl["slope"], "max": cl["max"], "half_w": cl["half_w"],
				"far": float(cl["from_z"]) - float(cl["max"]) / float(cl["slope"]) - CLIMB_PLATEAU})
	_terrain.setup(core, squares, street_half, open_walk, boundary_c, boundary_r)
	_road_floor = RoadGround.new()
	_road_floor.setup(self)
	_defs_cache = core
	_build_lakes()
	if open_walk:
		var half := MEADOW_CELL * 0.5
		var x := floorf((boundary_c.x - boundary_r) / MEADOW_CELL) * MEADOW_CELL
		while x < boundary_c.x + boundary_r:
			var z := floorf((boundary_c.y - boundary_r) / MEADOW_CELL) * MEADOW_CELL
			while z < boundary_c.y + boundary_r:
				var cc := Vector2(x + half, z + half)
				if cc.distance_to(boundary_c) < boundary_r - 6.0:
					_defs_cache.append({"id": "M_%d_%d" % [int(x / MEADOW_CELL), int(z / MEADOW_CELL)], "kind": "meadow", "c": cc, "half": half, "sloped": false, "name": "Open country"})
				z += MEADOW_CELL
			x += MEADOW_CELL


# --- Static world: grass, raised land, sky, far hills --------------------------------------------------------

var _road_floor: RoadGround   # the floor of every square and road


## A climb (the Lantern Market's Stair Alley and the streets either side): one tilted slab, a paved strip and a
## flight of steps on it, a flat top. From z `from_z` northward the land rises `slope` m a metre up to `max`.
func _build_terraces(cl: Dictionary) -> void:
	var cx := float(cl["x"])
	var from_z := float(cl["from_z"])
	var slope := float(cl["slope"])
	var top_y := float(cl["max"])
	var half_w := float(cl["half_w"])
	var stair_half := float(cl["stair_half_w"])
	var rise := float(cl["stair_rise"])
	var run := rise / slope
	var dirt := _mat(3, DIRT_A, DIRT_B)
	var run_z := top_y / slope            # metres of z the land takes to rise
	var ang := atan(slope)
	var thick := 16.0
	var len_ := run_z / cos(ang)
	var mid_z := from_z - run_z * 0.5
	var mid_y := top_y * 0.5
	var up := Vector3(0, cos(ang), sin(ang))          # the slab's up, tilted toward +z
	var slab := _shape(_box_mesh(Vector3(half_w * 2.0, thick, len_)), dirt, Vector3(cx, mid_y, mid_z) - up * (thick * 0.5), 0.0, null, false)
	slab.rotation_degrees.x = rad_to_deg(ang)
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the paving, earth and grass on the climb and its flat top; it dips under the flight of steps
	var floor_box := Rect2(cx - half_w, from_z - run_z - CLIMB_PLATEAU, half_w * 2.0, run_z + CLIMB_PLATEAU)
	add_child(_road_floor.slope(floor_box, func(p: Vector2) -> float:
		return clampf((from_z - p.y) * slope, 0.0, top_y) + (-0.25 if absf(p.x - cx) < stair_half - 0.1 and p.y > from_z - run_z else 0.02)))
	var stone := _mat(1, Color("cfc6b2"), Color("a89e8a"))
	var n_steps := int(ceil(top_y / rise))
	for i in n_steps:
		var top := minf(float(i + 1) * rise, top_y)
		var tread := _shape(_box_mesh(Vector3(stair_half * 2.0, 0.5, run)), stone, Vector3(cx, top - 0.25, from_z - (float(i) + 0.5) * run), 0.0, null, false)
		tread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top_z := from_z - run_z
	var plateau := _shape(_box_mesh(Vector3(half_w * 2.0, thick, CLIMB_PLATEAU)), dirt, Vector3(cx, top_y - thick * 0.5, top_z - CLIMB_PLATEAU * 0.5), 0.0, null, false)
	plateau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The flat top of a climb ends where its slab does: past it the land is the terrain's again. (It used to count as high all
## the way to the region's edge, so trees, plants and Pip stood 12 m up on nothing: THE-239.)
const CLIMB_PLATEAU := 40.0
const KERB_WIDE := 0.6    # the stone lip round a pond (THE-285)
const KERB_HIGH := 0.5


func _climb_y(cl: Dictionary, x: float, z: float) -> float:
	var dx := absf(x - float(cl["x"]))
	var from_z := float(cl["from_z"])
	var slope := float(cl["slope"])
	var top_y := float(cl["max"])
	var run := float(cl["stair_rise"]) / slope
	if dx < float(cl["stair_half_w"]) and z < from_z and z > from_z - top_y / slope:
		return minf(ceilf((from_z - z) / run) * float(cl["stair_rise"]), top_y)
	if dx >= float(cl["half_w"]) or z < from_z - top_y / slope - CLIMB_PLATEAU:
		return 0.0
	return clampf((from_z - z) * slope, 0.0, top_y)


## The height of the land at (x, z): climbs, mesas and causeways; 0 elsewhere.
func _ground_y(x: float, z: float) -> float:
	var p := Vector2(x, z)
	# the land may dip below 0 (meadow hollows, pond and lake shores): Pip and props stand on it, not on a floor at 0
	var y := _terrain.height(p) if _terrain != null else 0.0
	for cl: Dictionary in climbs:
		var cy := _climb_y(cl, x, z)
		if cy > 0.0:
			y = maxf(y, cy)
	return y if _raised.is_empty() else maxf(y, _raised_y(p))


## What a pair of feet stands on at (x, z): the floor as it is drawn. The paving and the bare earth lie RoadGround.LIFT over the
## land and come down to it where the grass takes over, as in road_ground.gdshader. Anybody put on `_ground_y` there is in it to the ankles.
func stand_y(x: float, z: float) -> float:
	var y := _ground_y(x, z)
	if _road_floor == null:
		return y
	return y + RoadGround.LIFT * (1.0 - smoothstep(-1.5, 1.2, _road_floor.earth_dist(Vector2(x, z))))


## The height of the mesa or causeway at p; -INF where there is none.
func _raised_y(p: Vector2) -> float:
	var y := -INF
	for rz: Dictionary in _raised:
		if rz.has("c"):
			if p.distance_to(rz["c"]) < float(rz["r"]):
				y = maxf(y, float(rz["y"]))
		else:
			var a: Vector2 = rz["a"]
			var b: Vector2 = rz["b"]
			var ab := b - a
			var t := (p - a).dot(ab) / maxf(ab.length_squared(), 0.001)
			if _seg_dist(p, a, b) < float(rz["half"]):
				y = maxf(y, lerpf(float(rz["ya"]), float(rz["yb"]), clampf(t, 0.0, 1.0)))
	return y


func _box_mesh(size: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	return bm


## The world's extent from the squares: centre and half sizes.
func _bounds() -> Rect2:
	var r := Rect2()
	var first := true
	for id: String in squares:
		var c: Vector2 = squares[id]["c"]
		var rr := float(squares[id]["r"])
		var box := Rect2(c - Vector2(rr, rr), Vector2(rr, rr) * 2.0)
		r = box if first else r.merge(box)
		first = false
	for st: Dictionary in streets:
		r = r.expand(st["a"]).expand(st["b"])
	return r


## The ground mesh in tiles that follow the terrain height; flat tiles are a single quad.
func _build_terrain_tiles(grass: Material) -> void:
	var t0 := Time.get_ticks_usec()
	var holder := Node3D.new()
	holder.name = "TerrainTiles"
	add_child(holder)
	var n := 0
	var tris := 0
	var origins: Array[Vector2] = _terrain.tile_origins()
	var meshes: Array[ArrayMesh] = _terrain.tile_meshes(origins)
	for o in origins:
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[n]
		tris += meshes[n].surface_get_array_index_len(0) / 3
		mi.material_override = grass
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
		_tuft_pending.append(o)
		n += 1
	holder.set_meta("noshift", true)
	_tuft_holder = Node3D.new()
	_tuft_holder.name = "GroundCover"
	_tuft_holder.set_meta("noshift", true)
	add_child(_tuft_holder)
	print("TERRAIN %d tiles, %d triangles, built in %.0f ms" % [n, tris, (Time.get_ticks_usec() - t0) / 1000.0])


## The ground cover: Quaternius' Stylized Nature MegaKit (CC0, assets/nature_kit/) scattered as MultiMeshes, one per piece per
## terrain tile, only drawn within TUFT_RANGE metres, so a view costs a handful of draw calls. Clear of paving and ponds,
## thinning and stuttering out with slow noise (`_grass_density`).
const TUFT_RANGE := 34.0              # the plants are gone by here; tiles within this plus a tile are built
const TUFT_FADE_START := 18.0        # where it begins
const TUFT_FADE_END := 34.0
const TUFT_PER_TILE := 5400
const NATURE := "res://assets/nature_kit/"
const NATURE_PIECES := ["Flower_3_Single", "Flower_4_Group", "Clover_1", "Clover_2", "Pebble_Round_1", "Pebble_Round_2",
		"Pebble_Round_3", "Pebble_Square_1", "Pebble_Square_2", "Rock_Medium_1", "Rock_Medium_2", "Mushroom_Common"]
## Grass is our own tufts of swaying blades (grass_clump.gdshader), two shapes of each.
const CLUMPS := ["Clump_1", "Clump_2"]
const CLUMP_SHADER := preload("res://scripts/grass_clump.gdshader")
const CLUMP_LOW_SHARE := 0.45        # the share of tufts the Low preset draws
const TUFT_BUDGET_US := 1500       # most a frame may spend on ground cover, so loading chunks never hitches
static var _nature_meshes := {}   # kept with their materials (`_cover_mats`) while the game runs, like `_held`
var _nature_asked := ""
var tuft_slice_max_us := 0         # the longest frame slice spent on ground cover so far (read by probes)


## The first mesh of a kit piece (cached); its own materials carry the kit's textures. Only call once `_nature_warm` is true.
func _nature_mesh(piece: String) -> Mesh:
	return _nature_meshes.get(piece)


## A tuft of nine tapered, leaning blades as one mesh. UV.y runs from 1 at the root to 0 at the tip.
func _clump_mesh(seed_: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var at := Vector3(rng.randf_range(-0.2, 0.2), 0.0, rng.randf_range(-0.2, 0.2))
		var yaw := Basis(Vector3.UP, rng.randf() * TAU)
		var h := rng.randf_range(0.26, 0.52)
		var lean := yaw * Vector3(0, 0, rng.randf_range(0.05, 0.2))
		for r in 3:
			var q: Array = []
			for y: int in [r, r + 1]:
				var f := float(y) / 3.0
				for x: float in [-0.5, 0.5]:
					var across := yaw * Vector3(x * 0.1 * (1.0 - f), 0, 0)
					q.append([at + across + Vector3(0, f * h, 0) + lean * f * f, Vector2(x + 0.5, 1.0 - f)])
			for k: int in [0, 2, 1, 1, 2, 3]:
				st.set_uv(q[k][1])
				st.set_normal(Vector3.UP)
				st.add_vertex(q[k][0])
	var mesh := st.commit()
	var m := ShaderMaterial.new()
	m.shader = CLUMP_SHADER
	mesh.surface_set_material(0, m)
	return mesh


## Loads the kit's pieces on a thread one after another, and turns one into a cached mesh a frame. True when all are ready,
## so nothing in the stream ever waits on the disk or parses a glTF in the middle of a frame.
func _nature_warm() -> bool:
	if _nature_meshes.size() >= NATURE_PIECES.size() + CLUMPS.size():
		return true
	if not _nature_meshes.has(CLUMPS[0]):
		for i in CLUMPS.size():
			_nature_meshes[CLUMPS[i]] = _clump_mesh(i + 1)
	for piece: String in NATURE_PIECES:
		if _nature_meshes.has(piece):
			continue
		if _nature_asked != piece:   # one at a time (loads_at_once has the reason)
			_nature_asked = piece
			ResourceLoader.load_threaded_request(NATURE + piece + ".gltf")
			break
		var st := ResourceLoader.load_threaded_get_status(NATURE + piece + ".gltf")
		if st == ResourceLoader.THREAD_LOAD_LOADED or st == ResourceLoader.THREAD_LOAD_FAILED:
			var mesh: Mesh = null
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				var scene := ResourceLoader.load_threaded_get(NATURE + piece + ".gltf") as PackedScene
				var inst := scene.instantiate()
				for n in inst.find_children("*", "MeshInstance3D", true, false):
					mesh = (n as MeshInstance3D).mesh
					break
				inst.free()
				if mesh != null:
					for k in mesh.get_surface_count():
						var m := mesh.surface_get_material(k) as BaseMaterial3D
						if m != null:
							mesh.surface_set_material(k, _cover_mat(m))
			_nature_meshes[piece] = mesh
		break   # one a frame
	return false


const COVER_SHADER := preload("res://scripts/ground_cover.gdshader")
static var _cover_mats: Array[ShaderMaterial] = []


func _cover_mat(kit: BaseMaterial3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = COVER_SHADER
	m.set_shader_parameter(&"picture", kit.albedo_texture)
	m.set_shader_parameter(&"cut", kit.alpha_scissor_threshold if kit.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.0)
	m.set_shader_parameter(&"vertex_tint", 1.0 if kit.vertex_color_use_as_albedo else 0.0)
	m.set_shader_parameter(&"far_fade", Vector2(TUFT_FADE_START, TUFT_FADE_END))
	_cover_mats.append(m)
	return m


## Tells the plants where Pip is, so the ones in front of him thin out.
func _part_cover() -> void:
	var at := _pip.global_position + Vector3(0, 0.8, 0)
	if _host_mid != Vector3.INF:  # a minigame's host is talking: both of them are clear
		at = _host_mid
	for m in _cover_mats:
		m.set_shader_parameter(&"pip_at", at)
		m.set_shader_parameter(&"window_m", 1.0 if _host_mid == Vector3.INF else 1.8)


var _tuft_pending: Array[Vector2] = []   # terrain tiles that haven't got their tufts yet
var _tuft_holder: Node3D = null


var _tuft_job: Dictionary = {}
var _tuft_scan_t := 0.0
var _tuft_scan_acc := 0.0


## True once the ground cover around p (the tiles within the draw range) is built; shot and probe code waits on it.
func ground_cover_ready(p: Vector2) -> bool:
	if not _tuft_job.is_empty() or not _nature_warm():
		return false
	for o in _tuft_pending:
		if (o + Vector2(Terrain.TILE, Terrain.TILE) * 0.5).distance_to(p) < TUFT_RANGE + Terrain.TILE:
			return false
	return true


## Whether the grass within `room` metres of p stands (FirstSight waits for it, so it doesn't sprout round Pip's feet).
func grass_stands(p: Vector2, room: float) -> bool:
	if not _nature_warm():
		return false
	var near := _tuft_pending.duplicate()
	if not _tuft_job.is_empty():
		near.append(_tuft_job["o"])
	for o: Vector2 in near:
		if p.distance_to(p.clamp(o, o + Vector2(Terrain.TILE, Terrain.TILE))) < room:
			return false
	return true


const TUFT_COVERED_US := 25000    # the same while a cover hides the picture: the grass took 20 s to come up after it lifted


## More of the ground cover in one frame, while nobody can see how long the frame takes.
func _tuft_hurry() -> void:
	var t0 := Time.get_ticks_usec()
	var here := Vector2(_pip.position.x, _pip.position.z)
	while Time.get_ticks_usec() - t0 < TUFT_COVERED_US and _nature_warm() and not ground_cover_ready(here):
		_tuft_stream()


var _tuft_last_pos := Vector2.INF
var _tuft_vel := Vector2.ZERO
## The plants of the last tiles built, tile to [[MultiMesh, middle, half], ...], kept while the game runs: a tile's plants are
## always the same, and scattering them again was half the wait on the way back from a minigame.
static var _tuft_kept := {}
const TUFT_KEEP := 16


## Ground cover is built per terrain tile, nearest to Pip first, in small slices: a frame spends at most TUFT_BUDGET_US
## here (scatter a few hundred points, or build one piece's MultiMesh), so streaming never stalls a frame.
func _tuft_stream() -> void:
	# nothing is built while the debug menu has the cover off; what is pending waits for it to come back
	if (_tuft_pending.is_empty() and _tuft_job.is_empty()) or _tuft_holder == null or not _tuft_holder.visible or _pip == null:
		return
	if not _nature_warm():
		return
	var t0 := Time.get_ticks_usec()
	if _tuft_job.is_empty():
		# scanning every queued tile for one in range cost about 1.4 ms a frame when none was (21 Dec): look again 3 times a second
		_tuft_scan_t -= get_process_delta_time()
		_tuft_scan_acc += get_process_delta_time()
		if _tuft_scan_t > 0.0:
			return
		var here := Vector2(_pip.position.x, _pip.position.z)
		# tiles are chosen by where Pip will be in a few seconds, so the cover is already there when he arrives. Arriving is no
		# walk: measured from the middle of the map, it sent the first tiles 70 m off to where he wasn't
		var gone := (here - _tuft_last_pos).length() if _tuft_last_pos != Vector2.INF else INF
		if gone > 25.0:
			_tuft_last_pos = here
			_tuft_vel = Vector2.ZERO
		var vel := (here - _tuft_last_pos) / maxf(_tuft_scan_acc, 0.001)
		_tuft_last_pos = here
		_tuft_vel = _tuft_vel.lerp(vel, minf(1.0, 0.05 * _tuft_scan_acc / 0.016))
		_tuft_scan_acc = 0.0
		var ahead := here + _tuft_vel.limit_length(24.0) * 3.0
		var best := -1
		var best_d := TUFT_RANGE + Terrain.TILE * 1.2   # only tiles that can come into range soon
		var covered := slice_ms > SLICE_MS
		for i in _tuft_pending.size():
			var o_ := _tuft_pending[i]
			var tc := o_ + Vector2(Terrain.TILE, Terrain.TILE) * 0.5
			var d := minf(tc.distance_to(here), tc.distance_to(ahead))
			if covered:   # the cover lifts once the ground close to Pip is green (`grass_stands`): those tiles first
				d = here.distance_to(here.clamp(o_, o_ + Vector2(Terrain.TILE, Terrain.TILE)))
			if d < best_d:
				best_d = d
				best = i
		if best < 0:
			_tuft_scan_t = 0.3
			return
		var nx := _tuft_pending[best]
		_tuft_pending.remove_at(best)
		if _tuft_kept.has([layout_path, nx]):
			for kept: Array in _tuft_kept[[layout_path, nx]]:
				_show_mm(_tuft_holder, kept[0], kept[1], kept[2])
			_add_blobs(_tuft_holder, nx)
			return
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector2i(nx))
		_tuft_job = {"o": nx, "rng": rng, "groups": {}, "i": 0, "pieces": [], "cells": [], "phase": 0, "made": []}
	var job := _tuft_job
	var o: Vector2 = job["o"]
	var centre := o + Vector2(Terrain.TILE, Terrain.TILE) * 0.5
	if job["phase"] == 0:
		while job["i"] < TUFT_PER_TILE and Time.get_ticks_usec() - t0 < TUFT_BUDGET_US:
			for k in 10:
				if job["i"] >= TUFT_PER_TILE:
					break
				job["i"] += 1
				_tuft_point(job["groups"], o, job["rng"])
		if job["i"] >= TUFT_PER_TILE:
			job["pieces"] = (job["groups"] as Dictionary).keys()
			job["phase"] = 1
	elif job["phase"] == 1:
		# one cell of one piece at a time: a whole piece could take four times the budget
		var cells: Array = job["cells"]
		while not (cells.is_empty() and (job["pieces"] as Array).is_empty()) and Time.get_ticks_usec() - t0 < TUFT_BUDGET_US:
			if cells.is_empty():
				var piece: String = (job["pieces"] as Array).pop_back()
				cells.append_array(_mm_cells(o, _nature_mesh(piece), job["groups"][piece]))
			else:
				var c: Array = cells.pop_front()
				var half := Terrain.TILE / float(TUFT_CELLS) * 0.5
				var mm := _add_mm(_tuft_holder, c[0], c[1], c[2], job["rng"], half)
				if mm != null:
					(job["made"] as Array).append([mm, c[0], half])
		if cells.is_empty() and (job["pieces"] as Array).is_empty():
			job["phase"] = 2
	else:
		_add_blobs(_tuft_holder, o)
		if not OS.has_feature("web"):
			_tuft_kept[[layout_path, o]] = job["made"]
			if _tuft_kept.size() > TUFT_KEEP:
				_tuft_kept.erase(_tuft_kept.keys()[0])
		_tuft_job = {}
	tuft_slice_max_us = maxi(tuft_slice_max_us, Time.get_ticks_usec() - t0)


## Square id to its paving radius (0 for a grass square), cached: where tufts must not stand.
var _muds: Array[String] = []
var _muds_known := false


func _mud_squares() -> Array[String]:
	if not _muds_known:
		_muds_known = true
		for id: String in squares:
			if (squares[id].get("place", []) as Array).any(func(it: Dictionary) -> bool: return it.get("t", "") == "muddy_rec"):
				_muds.append(id)
	return _muds


## How far p is from the nearest road or square floor, stones or bare earth (negative on it).
func _paving_dist(p: Vector2) -> float:
	var best := minf(_road_floor.earth_dist(p), _road_floor.stone_dist(p))
	for id: String in _mud_squares():
		best = minf(best, p.distance_to(squares[id]["c"]) - MonarchsRec.RADIUS)   # nothing green grows in the mud (THE-301)
	return best


# --- Meadow lumps ---------------------------------------------------------------------------------------------------
## Knee-high, bumpy, two-green low-poly lumps painted across the open ground (the user, 20 Dec). Where they stand is a pure
## function of a 16 m cell, so the drawing (per terrain tile, as Pip nears) and the slowdown agree without sharing a list.
const BLOB_CELL := 16.0
const BLOB_SLOW := 0.72           # Pip's pace at the very middle of a lump
var _blob_cells := {}
var _blob_mesh: ArrayMesh
var _blob_mat: ShaderMaterial


## The lumps in one cell: [{"c": Vector2, "r": radius, "h": height scale, "yaw": rad}]. Kept off paving, streets, squares,
## ponds and the rim, so they are meadow and never in the way of a doorway.
func _blobs_in_cell(cell: Vector2i) -> Array:
	if _blob_cells.has(cell):
		return _blob_cells[cell]
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell) ^ 0x5eed
	var n := rng.randi_range(0, 2)
	for i in n:
		var c := (Vector2(cell) + Vector2(rng.randf_range(0.15, 0.85), rng.randf_range(0.15, 0.85))) * BLOB_CELL
		var r := rng.randf_range(2.2, 4.4)
		var h := rng.randf_range(0.8, 1.25)
		var yaw := rng.randf() * TAU
		if _terrain == null or c.distance_to(boundary_c) > _terrain.walk_radius() - 8.0:
			continue
		if _terrain.dmin(c) < r + 1.0 or _terrain_pond_at(c, r + 1.0):
			continue
		out.append({"c": c, "r": r, "h": h, "yaw": yaw})
	_blob_cells[cell] = out
	return out


## 1 in the open, down to BLOB_SLOW at the middle of a lump.
func _blob_slow(p: Vector2) -> float:
	var cell := Vector2i(floori(p.x / BLOB_CELL), floori(p.y / BLOB_CELL))
	var k := 1.0
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for b: Dictionary in _blobs_in_cell(cell + Vector2i(dx, dz)):
				var d := p.distance_to(b["c"]) / float(b["r"])
				if d < 1.0:
					k = minf(k, lerpf(BLOB_SLOW, 1.0, smoothstep(0.0, 1.0, d)))
	return k


func _blob_resources() -> void:
	if _blob_mesh != null:
		return
	# a squashed dome of 3 rings of 9 points, every point nudged, the middle ring alternately pushed up so the crown is tufty;
	# flat-shaded (no shared vertices), dark at the foot and mid green on top
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var segs := 9
	var ring_r := [1.0, 0.82, 0.5]
	var ring_h := [0.0, 0.26, 0.4]
	var pts: Array = []
	for ri in 3:
		var row: Array[Vector3] = []
		for si in segs:
			var a := TAU * si / segs + rng.randf_range(-0.12, 0.12)
			var rr: float = float(ring_r[ri]) * rng.randf_range(0.85, 1.12)
			var hh: float = float(ring_h[ri]) * rng.randf_range(0.8, 1.2)
			if ri == 1 and si % 2 == 0:
				hh += 0.1
			row.append(Vector3(cos(a) * rr, hh, sin(a) * rr))
		pts.append(row)
	var top := Vector3(rng.randf_range(-0.1, 0.1), 0.5, rng.randf_range(-0.1, 0.1))
	var dark := Color(0.13, 0.28, 0.10)
	var mid := Color(0.30, 0.52, 0.17)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
		for pair: Array in [[a, ca], [b, cb], [c, cc]]:
			st.set_color(pair[1])
			st.add_vertex(pair[0])
	for ri in 2:
		for si in segs:
			var sj := (si + 1) % segs
			var a: Vector3 = pts[ri][si]
			var b: Vector3 = pts[ri][sj]
			var c: Vector3 = pts[ri + 1][sj]
			var d: Vector3 = pts[ri + 1][si]
			var ca := dark.lerp(mid, float(ri) / 2.0 + rng.randf_range(-0.08, 0.08))
			var cb := dark.lerp(mid, float(ri + 1) / 2.0 + rng.randf_range(-0.08, 0.08))
			tri.call(a, d, b, ca, cb, ca)
			tri.call(b, d, c, ca, cb, cb)
	for si in segs:
		var sj := (si + 1) % segs
		tri.call(pts[2][si], top, pts[2][sj], mid, mid.lightened(0.1), mid)
	st.generate_normals()
	_blob_mesh = st.commit()
	_blob_mat = ShaderMaterial.new()
	_blob_mat.shader = preload("res://scripts/meadow_blob.gdshader")


## The lumps whose cells start inside terrain tile `o`, as one MultiMesh at world heights.
func _add_blobs(holder: Node3D, o: Vector2) -> void:
	_blob_resources()
	var cx0 := floori(o.x / BLOB_CELL)
	var cz0 := floori(o.y / BLOB_CELL)
	var n_cells := int(Terrain.TILE / BLOB_CELL)
	var list: Array = []
	for dx in n_cells:
		for dz in n_cells:
			list.append_array(_blobs_in_cell(Vector2i(cx0 + dx, cz0 + dz)))
	if list.is_empty():
		return
	var centre := o + Vector2(Terrain.TILE, Terrain.TILE) * 0.5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _blob_mesh
	mm.instance_count = list.size()
	for i in list.size():
		var b: Dictionary = list[i]
		var bc: Vector2 = b["c"]
		var r := float(b["r"])
		var basis := Basis(Vector3.UP, float(b["yaw"])).scaled(Vector3(r, float(b["h"]), r))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(bc.x - centre.x, _ground_y(bc.x, bc.y) - 0.03, bc.y - centre.y)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _blob_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 120.0
	mmi.position = Vector3(centre.x, 0.0, centre.y)
	mmi.custom_aabb = AABB(Vector3(-60.0, -5.0, -60.0), Vector3(120.0, 60.0, 120.0))
	mmi.set_meta("noshift", true)
	holder.add_child(mmi)



var _grass_noise: FastNoiseLite = null


## How thick the grass grows at p, 0 (bare) to about 1.4 (a second layer on top): slow patches, with thin and bare spots.
func _grass_density(p: Vector2) -> float:
	if _grass_noise == null:
		_grass_noise = FastNoiseLite.new()
		_grass_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_grass_noise.frequency = 0.045
		_grass_noise.seed = 3131
	var n := _grass_noise.get_noise_2dv(p) * 0.5 + 0.5          # 0..1
	var m := _grass_noise.get_noise_2dv(p * 3.7 + Vector2(90, 40)) * 0.5 + 0.5
	return clampf(smoothstep(0.12, 0.5, n) * (0.6 + 0.9 * m), 0.0, 1.4)


## One candidate point of a tile's ground cover: accepted by the grass density, then dropped into `groups` (piece to entries).
func _tuft_point(groups: Dictionary, o: Vector2, rng: RandomNumberGenerator) -> void:
	var p := o + Vector2(rng.randf(), rng.randf()) * Terrain.TILE
	if p.distance_to(boundary_c) > _terrain.walk_radius() - 6.0:
		return
	var dens := _grass_density(p)
	if dens < 0.04:
		return
	var dp := _paving_dist(p)
	if dp < -1.6 or _terrain_pond_at(p, 2.0):
		return
	# a road's edge is ragged: the grass comes right up to it, and the odd tuft stands out on the bare earth
	if dp < 2.0:
		dens *= smoothstep(-1.6, 1.0, dp + rng.randf_range(-0.9, 0.9))
	if rng.randf() > dens:
		return
	var pt := Vector3(p.x, _ground_y(p.x, p.y) - 0.02, p.y)
	_put(groups, CLUMPS[rng.randi() % CLUMPS.size()], pt, rng.randf_range(0.7, 1.2))
	# where the grass is thickest a second tuft stands beside the first
	if dens > 0.95 and rng.randf() < 0.5:
		_put(groups, CLUMPS[rng.randi() % CLUMPS.size()], pt + Vector3(rng.randf_range(-0.4, 0.4), 0.0, rng.randf_range(-0.4, 0.4)), rng.randf_range(0.9, 1.4))
	var extra := rng.randf()
	if dens > 0.5 and extra < 0.04:
		_put(groups, ["Flower_3_Single", "Flower_4_Group"][rng.randi() % 2], pt, rng.randf_range(0.3, 0.48))
	elif extra < 0.06:
		_put(groups, ["Clover_1", "Clover_2"][rng.randi() % 2], pt, rng.randf_range(0.7, 1.1))
	elif extra > 0.994:
		_put(groups, ["Pebble_Round_1", "Pebble_Round_2", "Pebble_Round_3", "Pebble_Square_1", "Pebble_Square_2", "Rock_Medium_1", "Rock_Medium_2", "Mushroom_Common"][rng.randi() % 8], pt, rng.randf_range(0.6, 1.4))


func _put(groups: Dictionary, piece: String, pt: Vector3, sc: float) -> void:
	if not groups.has(piece):
		groups[piece] = []
	(groups[piece] as Array).append([pt, sc])


## Ground cover is vertex-bound (instances x triangles), so it is cut into TUFT_CELLS x TUFT_CELLS cells per tile, each its
## own MultiMesh with a tight box: the camera's view and the distance range then skip whole cells instead of a whole tile.
const TUFT_CELLS := 3


## One piece's plants on the tile at `o`, sorted into its cells: [centre, mesh, entries] for each.
func _mm_cells(o: Vector2, mesh: Mesh, entries: Array) -> Array:
	var cell := Terrain.TILE / float(TUFT_CELLS)
	var buckets := {}
	for e: Array in entries:
		var p: Vector3 = e[0]
		var ci := Vector2i(clampi(int((p.x - o.x) / cell), 0, TUFT_CELLS - 1), clampi(int((p.z - o.y) / cell), 0, TUFT_CELLS - 1))
		if not buckets.has(ci):
			buckets[ci] = []
		(buckets[ci] as Array).append(e)
	var out: Array = []
	for ci: Vector2i in buckets:
		out.append([o + (Vector2(ci) + Vector2(0.5, 0.5)) * cell, mesh, buckets[ci]])
	return out


## One MultiMesh of one kit piece at the given [position, scale] entries, hung off `centre` so the visibility range
## measures from there. Positions are world heights.
## How much of the ground cover is drawn, 0 to 1 (the debug menu's "Ground cover amount"). The plants of each cell are
## shuffled when it is built, so showing the first share of them is an even thinning, not bands.
var cover_density := 1.0:
	set(v):
		cover_density = clampf(v, 0.0, 1.0)
		if _tuft_holder != null:
			for n in _tuft_holder.get_children():
				var m := n as MultiMeshInstance3D
				if m != null and m.multimesh != null:
					m.multimesh.visible_instance_count = int(m.multimesh.instance_count * cover_density * _tuft_share(m.multimesh.mesh))


func _tuft_share(mesh: Mesh) -> float:
	var clump: bool = CLUMPS.any(func(n: String) -> bool: return _nature_meshes.get(n) == mesh)
	return CLUMP_LOW_SHARE if clump and Quality.current() == Quality.Tier.LOW else 1.0


func _add_mm(parent: Node3D, centre: Vector2, mesh: Mesh, entries: Array, rng: RandomNumberGenerator, half := 24.0) -> MultiMesh:
	if mesh == null or entries.is_empty():
		return null
	entries = entries.duplicate()
	entries.shuffle()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = entries.size()
	for i in entries.size():
		var e: Array = entries[i]
		var sc: float = e[1]
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.85, 1.25), sc))
		mm.set_instance_transform(i, Transform3D(b, (e[0] as Vector3) - Vector3(centre.x, 0.0, centre.y)))
	_show_mm(parent, mm, centre, half)
	return mm


## Stands a MultiMesh of plants round `centre`, as thick as the graphics tier and the debug menu have it.
func _show_mm(parent: Node3D, mm: MultiMesh, centre: Vector2, half: float) -> void:
	var share := cover_density * _tuft_share(mm.mesh)
	mm.visible_instance_count = int(mm.instance_count * share) if share < 1.0 else -1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# nothing pops: each plant fades by its own distance from the camera (the kit materials, see `_nature_warm`), and a tile is
	# only hidden outright once even its nearest plant is past the fade (TUFT_FADE_END), measured from the tile's centre
	mmi.visibility_range_end = TUFT_FADE_END + half * 1.5
	mmi.position = Vector3(centre.x, 0.0, centre.y)
	mmi.custom_aabb = AABB(Vector3(-half - 2.0, -8.0, -half - 2.0), Vector3(half * 2.0 + 4.0, 60.0, half * 2.0 + 4.0))
	mmi.set_meta("noshift", true)
	parent.add_child(mmi)


var _turf_noise: Array[NoiseTexture2D] = []
var turfs: Array[WeakRef] = []   ## the land and the roads' edges, which come and go with their streets: GrassStir presses them down


## Gives a grass material its thick turf (m3d_toon.gdshader). The two noise pictures are shared and made once.
func _turfed(m: ShaderMaterial) -> ShaderMaterial:
	if _turf_noise.is_empty():
		for i in 2:
			var noise := FastNoiseLite.new()
			noise.frequency = 0.06 * (i + 1)
			noise.seed = i + 1
			var t := NoiseTexture2D.new()
			t.noise = noise
			t.seamless = true
			t.width = 256
			t.height = 256
			_turf_noise.append(t)
	m.set_shader_parameter("turf", true)
	m.set_shader_parameter("turf_shape", _turf_noise[0])
	m.set_shader_parameter("turf_detail", _turf_noise[1])
	turfs.append(weakref(m))
	m.set_shader_parameter("turf_layers", 6 if Quality.current() == Quality.Tier.LOW else 12)
	return m


func _build_static_ground() -> void:
	for cl: Dictionary in climbs:
		_build_terraces(cl)
	var bb := _bounds().grow(220.0)
	if open_walk:
		bb = Rect2(boundary_c - Vector2(boundary_r, boundary_r) * 1.4, Vector2(boundary_r, boundary_r) * 2.8)
	var plane := PlaneMesh.new()
	plane.size = bb.size
	var terrain_on: bool = open_walk or _terrain.has_low_land()
	# with a terrain mesh the flat plane sinks below its deepest hollow and pond bed, so it never covers them
	var g := _shape(plane, _mat(2, GRASS_A, GRASS_B), Vector3(bb.get_center().x, -3.0 if terrain_on else -0.04, bb.get_center().y), 0.0, null, false)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grass := _turfed(_mat(2, GRASS_A, GRASS_B))
	g.material_override = grass
	if terrain_on:
		_build_terrain_tiles(grass)
	var cliff := _mat(3, DIRT_A, DIRT_B)
	var lane := _mat(3, DIRT_A, DIRT_B)
	var mesa_entries: Array[Dictionary] = []
	for k in _raised.size():
		if _raised[k].has("c"):
			mesa_entries.append({"key": str(k), "kind": 0, "pts": [_raised[k]["c"]], "rad": float(_raised[k]["r"])})
	var mesa_levels := _colour_levels(mesa_entries)
	var rz_i := -1
	for rz: Dictionary in _raised:
		rz_i += 1
		if rz.has("c"):
			var c: Vector2 = rz["c"]
			var y := float(rz["y"]) + LEVEL_STEP * int(mesa_levels[str(rz_i)])
			var side := _cyl(float(rz["r"]) * 2.0 + 0.1, y + 0.9, cliff, Vector3(c.x, -1.0, c.y), null, false, 40)
			side.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var top := _cyl(float(rz["r"]) * 2.0 - 0.6, 0.1, grass, Vector3(c.x, y - 0.13, c.y), null, false, 40)
			top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			var a: Vector2 = rz["a"]
			var b: Vector2 = rz["b"]
			var ya := float(rz["ya"])
			var yb := float(rz["yb"])
			var flat := a.distance_to(b)
			var rise := yb - ya
			var len_ := sqrt(flat * flat + rise * rise) + 2.0
			var mid := (a + b) * 0.5
			var mid_y := (ya + yb) * 0.5
			var yaw := atan2(b.x - a.x, b.y - a.y)
			var pitch := -atan2(rise, flat)
			var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
			var thick := 6.0
			var body := MeshInstance3D.new()
			body.mesh = _box_mesh(Vector3(float(rz["half"]) * 2.0, thick, len_))
			body.material_override = grass
			body.transform = Transform3D(basis, Vector3(mid.x, mid_y - thick * 0.5 - 0.02, mid.y))
			body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(body)
			var strip := MeshInstance3D.new()
			strip.mesh = _box_mesh(Vector3(street_half * 2.0 - 1.0, 0.1, len_))
			strip.material_override = lane
			strip.transform = Transform3D(basis, Vector3(mid.x, mid_y - 0.04, mid.y))   # under the street's own floor, for when that isn't loaded
			strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(strip)
			# a flat causeway still stands on legs of earth down to the grass
			if minf(ya, yb) > 0.5:
				var legs := _box(Vector3(float(rz["half"]) * 2.0 - 2.0, minf(ya, yb), flat), cliff, Vector3(mid.x, 0.0, mid.y), rad_to_deg(yaw), null, false)
				legs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# a round end where no mesa takes over (a causeway that turns a corner), as `_ground_y` has it
			for tip: Array in [[a, ya], [b, yb]]:
				if float(tip[1]) > 0.5 and not _on_mesa(tip[0], float(rz["half"])):
					var cap := _cyl(float(rz["half"]) * 2.0 + 0.2, float(tip[1]) + 0.92, cliff, Vector3((tip[0] as Vector2).x, -1.0, (tip[0] as Vector2).y), null, false, 40)
					cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					var turf := _cyl(float(rz["half"]) * 2.0 - 0.6, 0.1, grass, Vector3((tip[0] as Vector2).x, float(tip[1]) - 0.14, (tip[0] as Vector2).y), null, false, 40)
					turf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var centre := _bounds().get_center()
	var far := maxf(_bounds().size.x, _bounds().size.y) * 0.5 + 150.0
	var cloud_mat := _mat(0, Color("fbfbff"), Color.WHITE, 1.0, 0.25)
	var n_clouds := int(clampf(far / 30.0, 8.0, 24.0))
	for i in n_clouds:
		var a := TAU * i / n_clouds + _rng.randf_range(-0.1, 0.1)
		var c := Node3D.new()
		c.position = Vector3(centre.x + cos(a) * (far + 40.0), _rng.randf_range(34.0, 52.0), centre.y + sin(a) * (far + 40.0))
		add_child(c)
		for k in 5:
			var sm := SphereMesh.new()
			var rr := _rng.randf_range(8.0, 14.0)
			sm.radius = rr
			sm.height = rr * 1.5
			sm.radial_segments = 10
			sm.rings = 5
			var mi := _shape(sm, cloud_mat, Vector3((k - 2.0) * 10.0, _rng.randf_range(-1, 3), _rng.randf_range(-3, 3)), 0.0, c, false)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the hills on the skyline stand outside the circle Pip can walk in (they used to poke up to 40 m into its east side)
	var ring_c := boundary_c if open_walk else centre
	var ring_r := boundary_r + 44.0 if open_walk else far
	var n_hills := int(clampf(far / 14.0, 12.0, 60.0))
	for i in n_hills:
		var a2 := TAU * i / n_hills
		var cone := CylinderMesh.new()
		cone.top_radius = 7.0
		cone.bottom_radius = 44.0
		cone.height = _rng.randf_range(20.0, 38.0)
		cone.radial_segments = 14
		var hp := ring_c + Vector2(cos(a2), sin(a2)) * (ring_r + _rng.randf() * 30.0)
		var hill := _shape(cone, _mat(0, Color("5f8f9a"), Color.WHITE, 1.0, 0.1), Vector3(hp.x, cone.height / 2.0 - 2.0, hp.y), 0.0, null, false)
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Pip's scale in the 3D districts: 0.26 made him 1.15 m, as tall as the villagers (1.15 to 1.3 m); 0.235 is 1.04 m, so
## the villagers read a little bigger without touching their many sizes (THE-229).
const PIP_SCALE := 0.235
const PIP_SOLE := 0.12   ## in his model's units


## Pip, scaled as in the Market Square probe (1.04 m tall).
func _build_pip(at: Vector2) -> void:
	_build_people_pip_only()
	_pip.position = Vector3(at.x, 0, at.y)


func _build_people_pip_only() -> void:
	_pip = PIP_MODEL.instantiate() as Node3D
	add_child(_pip)
	var hull := ShaderMaterial.new()
	hull.shader = PIP_HULL
	hull.set_shader_parameter("thickness", 0.022)
	var sun_dir := (Vector3.ZERO - LIGHTS["day"]["pos"]).normalized()
	for mi: MeshInstance3D in _pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat := ShaderMaterial.new()
			mat.shader = PIP_TOON
			mat.set_shader_parameter("light_dir", sun_dir)
			var mname := src.resource_name if src else ""
			if mname.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false)
				mat.set_shader_parameter("flat_tone", true)
				mat.set_shader_parameter("base_colour", (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE)
			elif mname == "pip_brow":
				mat.set_shader_parameter("base_tex", PIP_BROW)
			else:
				mat.set_shader_parameter("base_tex", PIP_BODY)
				mat.next_pass = hull
			mi.set_surface_override_material(i, mat)
	_pip_anim = _pip.get_node("AnimationPlayer") as AnimationPlayer
	for clip in _pip_anim.get_animation_list():
		_pip_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	PipFace.wake(_pip)
	_rester = PipRester.give(_pip)
	PipXray.on(_pip)
	_sprint = Sprint.bar(self, _pip)
	_rester.patience = REST_PATIENCE
	_pip_anim.play("pip_idle")
	_pip.scale = Vector3.ONE * PIP_SCALE
	for part in _pip.get_children():   # his soles are that far over his model's own floor
		if part is Node3D:
			(part as Node3D).position.y -= PIP_SOLE
	_blob(Vector3.ZERO, 0.6)
	var blob := get_child(get_child_count() - 1)
	blob.reparent(_pip, false)
	blob.scale = Vector3.ONE / PIP_SCALE


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	if not OS.get_cmdline_user_args().has("--nomap"):
		_map_hud = WorldMapHud.new()
		add_child(_map_hud)
		_map_hud.setup(_pip, layout)   # the minimap, and O or Start for the full map (THE-233)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)   # clear of the debug overlay's own lines at the top left
	_label.position = Vector2(20, -44)
	_label.visible = false
	_label.add_theme_font_size_override("font_size", 20)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(_label)
	_bark3d = Label3D.new()
	_bark3d.font_size = 30
	_bark3d.pixel_size = 0.0048
	_bark3d.width = 560.0
	_bark3d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bark3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bark3d.no_depth_test = true
	_bark3d.outline_size = 12
	_bark3d.outline_modulate = Color("2a1a10")
	_bark3d.modulate = Color("fff6d8")
	_bark3d.visible = false
	_bark3d.add_to_group(&"speech")
	add_child(_bark3d)
	_int_layer = CanvasLayer.new()
	_int_layer.layer = 20
	add_child(_int_layer)
	_int_fade = ColorRect.new()
	_int_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_int_fade.color = Color(0, 0, 0, 0)
	_int_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_int_layer.add_child(_int_fade)
	_hint_label = WorldPrompt.new()
	_spot_label = WorldPrompt.new()
	for prompt: WorldPrompt in [_hint_label, _spot_label]:   # the same place and lettering; only one has words at a time
		prompt.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		prompt.offset_top = -200.0
		prompt.offset_bottom = -140.0
		layer.add_child(prompt)


func _update_label() -> void:
	pass


# --- Layout helpers -------------------------------------------------------------------------------------------

func _chunk_defs() -> Array[Dictionary]:
	if not _defs_cache.is_empty():
		return _defs_cache
	var out: Array[Dictionary] = []
	for id: String in squares:
		var s: Dictionary = squares[id]
		out.append({"id": id, "kind": "square", "c": s["c"], "r": s["r"], "name": s.get("name", id), "sq": s, "sloped": bool(s.get("sloped", false))})
	for st: Dictionary in streets:
		var nm := String(st.get("gate_name", ""))
		out.append({"id": st["id"], "kind": "street", "a": st["a"], "b": st["b"], "name": "Street " + String(st["id"]) if nm == "" else nm,
			"gate": nm, "st": st, "sloped": bool(st.get("sloped", false)) or absf(float(st["ya"]) - float(st["yb"])) > 0.01})
	return out


var _defs_cache: Array[Dictionary] = []


func _defs() -> Array[Dictionary]:
	if _defs_cache.is_empty():
		_defs_cache = _chunk_defs()
	return _defs_cache


func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Distance from p to the chunk's open ground (negative inside).
func _def_dist(def: Dictionary, p: Vector2) -> float:
	if def["kind"] == "meadow":
		var q := (p - (def["c"] as Vector2)).abs() - Vector2(float(def["half"]), float(def["half"]))
		return maxf(q.x, q.y)
	if def["kind"] == "square":
		return p.distance_to(def["c"]) - float(def["r"]) - 2.5
	return _seg_dist(p, def["a"], def["b"]) - street_half


## Pip may wet his feet at the edge of a pond or lake, no more.
func _in_deep_water(p: Vector2) -> bool:
	for pd: Dictionary in _terrain.ponds:
		if p.distance_to(pd["c"]) < float(pd["r"]) + 12.0:
			return _terrain.height(p) < LAKE_LEVEL - 0.12
	return false


func _walkable_ground(p: Vector2) -> bool:
	if open_walk:
		if p.distance_to(boundary_c) >= _terrain.walk_radius() or _in_deep_water(p):
			return false
		# the high land has grassy sides Pip can walk up and down, but not a bank squeezed steep by a low street
		return _terrain.dmin(p) < 0.0 or not _terrain.too_steep(p)
	for def in _defs():
		if _def_dist(def, p) < 0.0:
			return true
	return false


## True where p stands over a mesa or causeway (the cliff-sided raised land).
func _on_raised(p: Vector2) -> bool:
	for rz: Dictionary in _raised:
		if rz.has("c"):
			if p.distance_to(rz["c"]) < float(rz["r"]):
				return true
		else:
			var a: Vector2 = rz["a"]
			var b: Vector2 = rz["b"]
			if _seg_dist(p, a, b) < float(rz["half"]):
				return true
	return false


## True where a disc of radius `room` at p lies wholly on a mesa.
func _on_mesa(p: Vector2, room: float) -> bool:
	for rz: Dictionary in _raised:
		if rz.has("c") and p.distance_to(rz["c"]) + room <= float(rz["r"]):
			return true
	return false


func _inside_other(p: Vector2, own: String, margin: float) -> bool:
	for def in _defs():
		if def["kind"] != "meadow" and def["id"] != own and _def_dist(def, p) < margin:
			return true
	return false


# --- Streaming ------------------------------------------------------------------------------------------------

func _preload_models() -> void:
	var paths: Array[String] = []
	for p in town_kit.houses:
		paths.append(p)
	for lm: Array in town_kit.landmarks.values():
		paths.append(lm[0])
	for p in [T + "stall-red.glb", T + "lantern.glb", T + "tree.glb", T + "tree-high-round.glb", T + "tree-crooked.glb", T + "fence.glb", T + "hedge.glb", T + "stairs-stone.glb",
			C + "frog/frog_live.glb", C + "squirrel_cel/squirrel_cel_live.glb", C + "goose/goose_live.glb", C + "ox/ox_live.glb", C + "wheelbarrow/wheelbarrow_live.glb",
			C + "props/apple_basket.glb", C + "props/fruit_stack.glb", C + "props/ice_cream_tub.glb", C + "props/hand_cart.glb",
			C + "props/bunting_strip.glb", C + "props/band_string.glb", C + "props/drum_skin.glb", T + "cart.glb", T + "pillar-wood.glb", FW + "furniture/trashcan.glb"]:
		paths.append(p)
	for s in SKINS:
		paths.append(C + "frog/skins/%s.png" % s)
	paths.append_array(NewModels.town_paths())
	_preload_paths = paths
	_walkers.clear()
	for cp in ["frog/frog_live.glb", "squirrel_cel/squirrel_cel_live.glb", "goose/goose_live.glb", "ox/ox_live.glb", "beetle/beetle_live.glb", "badger/badger_live.glb", "firefly/firefly_live.glb", "donkey/donkey_live.glb"]:
		_walkers.append(C + cp)
	_walkers.append_array(NewModels.paths(NewModels.VILLAGERS.keys()))
	_preload_files.clear()
	for path in _preload_paths + _walkers:
		if not _preload_files.has(path):
			_preload_files.append(path)
	_feed_preload()


## Models load on the engine's worker threads, always leaving two of those free. On a computer that has never run the
## game each new material also needs its shader compiled, on those same threads: with a model on every one of them they all
## wait for each other and the game freezes for good (3 of 8 first starts in the cloud, 2026-12-22, docs/recipes/godot.md).
static func loads_at_once() -> int:
	return clampi(OS.get_processor_count() - 2, 1, 12)


var _preload_next := 0
var _preload_files: Array[String] = []   # all there is to load: `_preload_paths` and `_walkers`, each once
var _walkers: Array[String] = []   # the villagers who walk about, dressed once like the rest
## The models, held for as long as the game runs: a minigame or a room and back again doesn't load the town twice.
static var _held := {}


## Tops the loads up. True once every model has loaded. One already held, or loaded the moment it is asked for, takes no
## turn: counting those as busy let only two to twelve through a frame, so coming back to a town that was all in memory
## still took a second. Under a cover it stays with it for part of the frame, or a small file leaves its thread idle until the next.
func _feed_preload() -> bool:
	var until := Time.get_ticks_usec() + (int(FEED_MS * 1000.0) if slice_ms > SLICE_MS else 0)
	while true:
		_loading = _loading.filter(func(path: String) -> bool: return _still_loading(path))
		while _preload_next < _preload_files.size() and _loading.size() < loads_at_once():
			var path := _preload_files[_preload_next]
			_preload_next += 1
			if not _held.has(path) and ResourceLoader.load_threaded_request(path) == OK and _still_loading(path):
				_loading.append(path)
		if _loading.is_empty() and _preload_next >= _preload_files.size():
			return true
		if Time.get_ticks_usec() >= until:
			return false
		OS.delay_usec(500)
	return false


const FEED_MS := 12.0
var _loading: Array[String] = []


static func _still_loading(path: String) -> bool:
	return ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS


var _stream_last := Vector2(INF, INF)
var _def_discs := PackedVector3Array()


## A circle (x, z, radius) that holds the whole of a chunk's open ground, as `_def_dist` measures it.
func _def_disc(def: Dictionary) -> Vector3:
	if def["kind"] == "street":
		var a: Vector2 = def["a"]
		var b: Vector2 = def["b"]
		var mid := (a + b) * 0.5
		return Vector3(mid.x, mid.y, a.distance_to(b) * 0.5 + street_half + 0.1)
	var c: Vector2 = def["c"]
	return Vector3(c.x, c.y, float(def["half"]) * 1.5 if def["kind"] == "meadow" else float(def["r"]) + 2.6)


func _update_stream(force := false) -> void:
	if stream_frozen:
		return
	var pp := Vector2(_pip.position.x, _pip.position.z) if stream_at == Vector2.INF else stream_at
	# Load and unload only change when Pip has moved: standing still, or between steps, this did 2 ms of work for nothing (21 Dec)
	if not force and pp.distance_to(_stream_last) < 2.0:
		if not _building and not _queue.is_empty():
			_build_next.call_deferred()
		return
	_stream_last = pp
	for id: String in _chunks.keys():
		var ch: Dictionary = _chunks[id]
		if ch["state"] == "ready" and _def_dist(ch["def"], pp) > stream_radius(ch["def"]) * unload_dist / load_dist:
			_unload(id)
	var defs := _defs()
	if _def_discs.size() != defs.size():
		_def_discs.clear()
		for def in defs:
			_def_discs.append(_def_disc(def))
	# most of the 900 chunks are nowhere near: one look at a packed circle rules them out (this whole look took 2.5 ms)
	var most := load_dist * Quality.stream_mul()
	for i in _def_discs.size():
		var disc := _def_discs[i]
		if pp.distance_to(Vector2(disc.x, disc.y)) - disc.z > most:
			continue
		var def := defs[i]
		var id: String = def["id"]
		if not _chunks.has(id) and _def_dist(def, pp) < stream_radius(def):
			_chunks[id] = {"def": def, "state": "queued", "node": null, "blockers": [], "npcs": [], "markers": [], "spots": [], "stats": {}}
			# nearest first
			_queue.append(id)
	if _queue.size() > 1:
		var dist := {}
		for qid: String in _queue:
			dist[qid] = _def_dist(_chunks[qid]["def"], pp)
		_queue.sort_custom(func(a: String, b: String) -> bool: return dist[a] < dist[b])
	if not _building and not _queue.is_empty():
		_build_next.call_deferred()


## How near a chunk must be to load, in metres. Meadow cells (trees, rocks) are cheap and only matter near Pip: they load
## closer than houses do.
func stream_radius(def: Dictionary) -> float:
	return load_dist * Quality.stream_mul() * (0.5 if def["kind"] == "meadow" else 1.0)


## The graphics tier can change while playing (debug menu): dress the built chunks for the new prop distance.
func _sync_far_tier() -> void:
	if not far_tier or _prop_end == Quality.prop_distance():
		return
	_prop_end = Quality.prop_distance()
	for ch: Dictionary in _chunks.values():
		if ch["state"] == "ready":
			_set_far_tier(ch["node"], true)


func _unload(id: String) -> void:
	var ch: Dictionary = _chunks[id]
	if ch["node"] != null:
		(ch["node"] as Node).queue_free()
	_chunks.erase(id)
	_refresh_active()


func _refresh_active() -> void:
	_active_blockers = []
	for lk: Dictionary in lakes:
		_active_blockers.append({"c": lk["c"], "r": float(lk["r"]) * 0.9, "word": "pond"})
	_active_blockers.append_array(standing_blockers)
	_grids = [BlockerGrid.new(_active_blockers, _active_blockers)]
	_active_npcs = []
	_active_npcs.append_array(standing_npcs)
	_active_markers = []
	_active_spots = []
	for id: String in _chunks:
		var ch: Dictionary = _chunks[id]
		if ch["state"] == "ready":
			_active_blockers.append_array(ch["blockers"])
			if not ch.has("grid"):
				var movers: Array = []
				for n: Dictionary in ch["npcs"]:
					movers.append_array(n.get("group_blockers", []))
					for own: Dictionary in [n.get("blk", {}), n.get("blocker", {}), (n.get("wander", {}) as Dictionary).get("blocker", {})]:
						if not own.is_empty():
							movers.append(own)
				ch["grid"] = BlockerGrid.new(ch["blockers"], movers)
			_grids.append(ch["grid"])
			_active_npcs.append_array(ch["npcs"])
			_active_markers.append_array(ch["markers"])
			_active_spots.append_array(ch["spots"])
	_grids_for = _active_blockers


## Loads the creatures and props only this square has (its placements) on threads before it is built. Left to `_place`, each was
## read from the disk in the middle of a frame as Pip walked up (THE-314).
func _fetch_models(def: Dictionary) -> void:
	if OS.has_feature("web"):
		return
	var want: Array[String] = []
	for it: Dictionary in (def.get("sq", {}) as Dictionary).get("place", []):
		var files: Array[String] = []
		if String(it["t"]) in ["creature", "piece"]:
			files.append(_place_path(it))
		if String(it["t"]) == "creature" and it.has("skin"):
			files.append(C + String(it["skin"]))
		if String(it["t"]) == "kit":   # a hypnotised villager and whoever stands with them
			for one: Dictionary in [it] + (it.get("party", []) as Array):
				files.append_array(KitCreature.files(String(one.get("creature", "frog")), String(one.get("skin", ""))))
		for file in files:
			if not _held.has(file) and not want.has(file) and ResourceLoader.exists(file):
				want.append(file)
	var asked: Array[String] = []
	while not want.is_empty() or not asked.is_empty():
		while not want.is_empty() and asked.size() < loads_at_once():
			var file: String = want.pop_back()
			if ResourceLoader.load_threaded_request(file) == OK:
				asked.append(file)
		for file: String in asked.duplicate():
			if ResourceLoader.load_threaded_get_status(file) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				asked.erase(file)
				_held[file] = ResourceLoader.load_threaded_get(file)
		if not want.is_empty() or not asked.is_empty():
			await get_tree().process_frame
			if not is_inside_tree():
				return


func _build_next() -> void:
	if _building or _queue.is_empty() or not is_inside_tree():
		return
	_building = true
	# the models load on threads from the first frame; the first chunk waits for them (this is the boot, not a seam)
	while not _preloaded:
		if _feed_preload():
			for pth in _preload_files:
				if _held.has(pth):
					continue
				var model := ResourceLoader.load_threaded_get(pth)
				if not OS.has_feature("web"):   # a browser tab has less room to spare
					_held[pth] = model
			# warm-up: dress each model once, so the ink-line twin meshes are built now and not at a seam. As many a frame as
			# `slice_ms` allows: one a frame was over 2 s of waiting for the screen to refresh
			var warm_t := Time.get_ticks_usec()
			for pth in _preload_paths:
				if pth.ends_with(".glb"):
					var n0 := get_child_count()
					_piece(pth, Vector3(0, -50, 0), 0.0, 2.0)
					for i in range(get_child_count() - 1, n0 - 1, -1):
						get_child(i).queue_free()
					if (Time.get_ticks_usec() - warm_t) / 1000.0 > slice_ms:
						await get_tree().process_frame
						if not is_inside_tree():
							return  # the scene was left meanwhile
						warm_t = Time.get_ticks_usec()
			for si in SKINS.size():
				var n2 := get_child_count()
				_frog(Vector3(0, -50, 0), 0.0, 1.0, si)
				for i in range(get_child_count() - 1, n2 - 1, -1):
					get_child(i).queue_free()
				if (Time.get_ticks_usec() - warm_t) / 1000.0 > slice_ms:
					await get_tree().process_frame
					if not is_inside_tree():
						return  # the scene was left meanwhile
					warm_t = Time.get_ticks_usec()
			for cp in _walkers:
				var n1 := get_child_count()
				_creature(cp, Vector3(0, -50, 0), 0.0, 1.0, null, Color.WHITE, 0.02)
				for i in range(get_child_count() - 1, n1 - 1, -1):
					get_child(i).queue_free()
				if (Time.get_ticks_usec() - warm_t) / 1000.0 > slice_ms:
					await get_tree().process_frame
					if not is_inside_tree():
						return  # the scene was left meanwhile
					warm_t = Time.get_ticks_usec()
			# the first gate, the first signpost and the clips somebody talks with are made now too, not as Pip walks up
			var firsts: Array[Callable] = [DistrictGate.arch.bind(self, street_half - 0.8, "", ""), DistrictGate.signpost.bind(self, ""), KitCreature.open_clips]
			for sq: Dictionary in squares.values():
				for it: Dictionary in sq.get("place", []):
					if it.get("t", "") == "muddy_rec":
						firsts.append(MonarchsRec.warm.bind(self, (sq["c"] as Vector2) + _v2(it["at"])))
			for what in firsts:
				var made: Variant = what.call()
				if made is Node:
					(made as Node).free()
				if (Time.get_ticks_usec() - warm_t) / 1000.0 > slice_ms:
					await get_tree().process_frame
					if not is_inside_tree():
						return  # the scene was left meanwhile
					warm_t = Time.get_ticks_usec()
			_preloaded = true
			print("PRELOAD done after %.0f ms" % ((Time.get_ticks_usec() - _boot_t0) / 1000.0))
		else:
			await get_tree().process_frame
			if not is_inside_tree():
				return  # the scene was left meanwhile
	var id: String = _queue.pop_front()
	if _chunks.has(id):
		await _fetch_models(_chunks[id]["def"])
		if not is_inside_tree():
			return  # the scene was left meanwhile
	if not _chunks.has(id):
		_building = false
		return
	var ch: Dictionary = _chunks[id]
	ch["state"] = "building"
	var def: Dictionary = ch["def"]
	var node := Node3D.new()
	node.name = "Chunk_" + id
	add_child(node)
	ch["node"] = node
	_blockers = []
	_chunk_npc_list = []
	_chunk_marker_list = []
	_chunk_spot_list = []
	var steps: Array[Callable] = _steps_for(def)
	var t_start := Time.get_ticks_usec()
	var slice_start := t_start
	var frames := 1
	for step in steps:
		var n0 := get_child_count()
		var st0 := Time.get_ticks_usec()
		step.call()
		var st_ms := (Time.get_ticks_usec() - st0) / 1000.0
		var slow_note := ""
		if st_ms > 12.0:
			slow_note = "slow step in chunk %s: step %d took %.1f ms" % [id, _steps_done, st_ms]
		# everything the step added to the district root belongs to this chunk
		var moved: Array[Node] = []
		for i in range(n0, get_child_count()):
			var c := get_child(i)
			if c != node:
				moved.append(c)
		for c in moved:
			c.reparent(node, true)
			if c is Node3D and not c.has_meta("noshift"):
				var c3 := c as Node3D
				if c3.position != Vector3.ZERO:
					c3.position.y += stand_y(c3.position.x, c3.position.z) if c3.has_meta("on_ground") else _ground_y(c3.position.x, c3.position.z)
		if slow_note != "":
			var what := ""
			for c in moved:
				what += " %s[%s]" % [c.name, (c.get_child(0).name if c.get_child_count() > 0 else "")]
			print("  ", slow_note, what.substr(0, 160))
		_steps_done += 1
		var now := Time.get_ticks_usec()
		var sl := (now - slice_start) / 1000.0
		if sl > slice_ms:
			_fx_max_slice_ms = maxf(_fx_max_slice_ms, sl)
			await get_tree().process_frame
			if not is_inside_tree():
				return  # the scene was left meanwhile
			frames += 1
			slice_start = Time.get_ticks_usec()
			if not _chunks.has(id) or _chunks[id] != ch:
				node.queue_free()
				_building = false
				_build_next.call_deferred()
				return
	_fx_max_slice_ms = maxf(_fx_max_slice_ms, (Time.get_ticks_usec() - slice_start) / 1000.0)
	ch["blockers"] = _blockers
	for n_: Dictionary in _chunk_npc_list:
		n_["pos"].y += _ground_y(n_["pos"].x, n_["pos"].z)
	for m_: Dictionary in _chunk_marker_list:
		m_["pos"].y += _ground_y(m_["pos"].x, m_["pos"].z)
	ch["npcs"] = _chunk_npc_list
	ch["markers"] = _chunk_marker_list
	ch["spots"] = _chunk_spot_list
	var meshes := node.find_children("*", "MeshInstance3D", true, false).size()
	ch["stats"] = {"ms": (Time.get_ticks_usec() - t_start) / 1000.0, "frames": frames, "nodes": _count_nodes(node), "meshes": meshes,
		"npcs": _chunk_npc_list.size(), "blockers": _blockers.size(), "steps": steps.size()}
	if far_tier:
		_prop_end = Quality.prop_distance()
		_set_far_tier(node, true)
	ch["state"] = "ready"
	_refresh_active()
	_building = false
	if not _queue.is_empty():
		_build_next.call_deferred()


## Draw distances for one chunk's meshes (on), or unlimited again (off). Whole top-level objects are sized, so a
## house keeps its small parts; only what is under SMALL_M in every direction counts as a prop.
func _set_far_tier(chunk: Node3D, on: bool) -> void:
	for top in chunk.get_children():
		var meshes: Array[Node] = top.find_children("*", "MeshInstance3D", true, false)
		if top is MeshInstance3D:
			meshes.append(top)
		var box := AABB()
		var first := true
		for n in meshes:
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			var b := mi.global_transform * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
		var small := not first and box.get_longest_axis_size() < SMALL_M
		for n in meshes:
			var mi := n as MeshInstance3D
			var mat := mi.material_override as ShaderMaterial
			var end := 0.0
			if on and small:
				end = _prop_end
			if on and mat != null and mat.shader == HULL:
				end = FAR_INK_M
			mi.visibility_range_end = end


func _count_nodes(n: Node) -> int:
	var c := 1
	for k in n.get_children():
		c += _count_nodes(k)
	return c


# --- Chunk contents -------------------------------------------------------------------------------------------

var _chunk_npc_list: Array = []
var _wander_for_story: Dictionary = {}   # the creature _place just made, for _story_spot to register as a wanderer
## Wandering people (npc_wander.gd): how far a crowd member or a story person strolls from their spot, in metres.
const STROLL_RADIUS := 2.4
const STORY_STROLL_RADIUS := 0.9
## A KitCreature is 1 Pip tall at scale 1; here Pip stands 1.15 m (see _build_pip).
const KIT_WORLD_SCALE := 1.15
## How far Pip's fart wakes swirl-eyed villagers (metres), and how long it holds him still (seconds).
const FART_RANGE := 5.0
const FART_HOLD := 1.1
## When the puff comes out of the fart clip (seconds in; its frame 8 at 24 fps).
const FART_RELEASE := 8.0 / 24.0
var _kit_node: KitCreature
var _kit_party: Array = []
var _kit_blockers: Array[Dictionary] = []
var visitor_groups := VisitorGroups.new()
var murk_fight := MurkFight.new()   # the juggling act at the Organ (chapter wk_murk)
var _fart_t := 0.0
var farts_let := 0
var fart_size := 1.0       ## how big the last one was beside the everyday fart (TownFart)
var _fart_cloud := FluidFartCloud.new()
var _town_fart: TownFart
var _react := NpcReact.new()        # how people take Pip's hellos and farts
var _greeting := false              # he is saying hello to someone about to talk to him
var _spot_body: Node3D              # the creature _place just made, for _story_spot
var stall_keepers := StallKeepers.new()
var npc_wander := NpcWander.new()   # the debug menu's "NPCs wander" row switches `npc_wander.enabled`
var _chunk_marker_list: Array = []
var _chunk_spot_list: Array = []


## Each step runs with the chunk's district look set (`_look`, scripts/district_look.gd), so the helpers below read colours
## and picks from it without every call carrying it.
var _look: Dictionary = DistrictLook.of("")


func _steps_for(def: Dictionary) -> Array[Callable]:
	var d_name := ""
	if def.has("sq"):
		d_name = String((def["sq"] as Dictionary).get("district", ""))
	elif def.has("st"):
		d_name = String((def["st"] as Dictionary).get("district", ""))
	var look := DistrictLook.of(d_name)
	var wrapped: Array[Callable] = []
	for s: Callable in _steps_for_raw(def):
		wrapped.append(func() -> void:
			_look = look
			s.call())
	return wrapped


func _steps_for_raw(def: Dictionary) -> Array[Callable]:
	var steps: Array[Callable] = []
	var id: String = def["id"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) + 196
	var sloped: bool = def["sloped"]
	if def["kind"] == "meadow":
		_meadow_steps(steps, def, rng)
		return steps
	if def["kind"] == "square":
		var sq: Dictionary = def["sq"]
		var c: Vector2 = def["c"]
		var r: float = def["r"]
		if not sloped:
			steps.append_array(_road_floor.square_steps(sq))
			steps.append(func() -> void: add_child(_road_floor.square(sq)))
		var dirs := _exit_angles(id)
		var ring: String = sq.get("ring", "houses")
		# ring of houses (or trees, or houses and fences) just outside the walkable disc, skipping where streets leave
		var ring_r := r + 5.5
		var arc := 9.5 if ring != "trees" else 6.5
		var n := maxi(int(TAU * ring_r / arc), 5)
		var landmark_set := false
		var pin_set := false
		var skip_slot := false   # a wide pinned house takes the next slot too
		var rooms_at := _door_footprints(sq, c)
		for i in n:
			var a := TAU * i / n + rng.randf_range(-0.04, 0.04)
			var blocked := false
			for da: float in dirs:
				if absf(angle_difference(a, da)) < asin(minf(6.5 / ring_r, 0.99)):
					blocked = true
			if sq.has("open_arc") and absf(angle_difference(a, deg_to_rad(float((sq["open_arc"] as Array)[0])))) < deg_to_rad(float((sq["open_arc"] as Array)[1])):
				blocked = true   # the side facing a lake stays open
			if blocked:
				continue
			if skip_slot:
				skip_slot = false
				continue
			var p := c + Vector2(cos(a), sin(a)) * ring_r
			if _inside_other(p, id, 4.0):
				continue
			if rooms_at.any(func(f: Vector3) -> bool: return p.distance_to(Vector2(f.x, f.y)) < f.z + 3.4):
				continue   # a themed building behind a door stands there
			if ring == "trees" or (ring == "mixed" and i % 2 == 1):
				var tree_p := c + Vector2(cos(a), sin(a)) * (r + rng.randf_range(2.5, 5.0))
				var kind_i := rng.randi() % 3
				var th := rng.randf_range(4.5, 8.0)
				if ring == "mixed":
					var fyaw := rad_to_deg(-a) + 90.0
					var fp := c + Vector2(cos(a), sin(a)) * (r + 1.2)
					steps.append(func() -> void:
						_piece(T + "fence.glb", Vector3(fp.x, 0, fp.y), fyaw, 4.0, 0.0, Color(0.85, 0.7, 0.55), 0.03)
						_blockers.append({"c": fp, "r": 1.4}))
				else:
					steps.append(func() -> void: _tree(tree_p, kind_i, th))
				continue
			var path: String = _pick_house(rng.randi())
			var w := rng.randf_range(6.6, 8.6)
			if ring == "houses" and town_kit.landmarks.has(id) and not landmark_set:
				landmark_set = true
				path = town_kit.landmarks[id][0]
				w = float(town_kit.landmarks[id][1])
				landmark_at[id] = p
			elif town_kit.pinned.has(id) and not pin_set:
				pin_set = true
				path = town_kit.pinned[id][0]
				w = float(town_kit.pinned[id][1])
				skip_slot = w > 10.0
			var free := free_houses and _is_free_id(id) and not town_kit.landmarks.has(id)
			steps.append(func() -> void: _house_glb(path, p, c, w, free, id))
		# lamps on a ring just inside the houses
		if sq.get("lamps", true):
			var lamp_n := maxi(int(TAU * (r + 1.0) / 11.0), 3)
			var lamp_gap := float(sq.get("lamp_gap", maxf(0.22, asin(minf((street_half + 0.6) / (r + 0.8), 0.99)))))
			var lamp_pts: Array[Vector3] = []
			for i in lamp_n:
				var a2 := TAU * (i + 0.5) / lamp_n
				var blocked2 := false
				for da2: float in dirs:
					if absf(angle_difference(a2, da2)) < lamp_gap:
						blocked2 = true
				if blocked2:
					continue
				var lp := c + Vector2(cos(a2), sin(a2)) * (r + 0.8)
				if _in_door_house(sq, c, lp, 0.3):
					continue
				var l3 := Vector3(lp.x, 0, lp.y)
				lamp_pts.append(l3)
				steps.append(func() -> void: _lamp(l3))
				if i % 5 == 2 and (sq.get("banner", true)):
					var bp := c + Vector2(cos(a2), sin(a2)) * (r + 1.9)
					steps.append(func() -> void: _banner(bp, rad_to_deg(-a2) + 90.0))
			if not sloped and sq.get("bunting", true):
				steps.append(func() -> void:
					_bunting_ring(lamp_pts, true, HallBunting.is_his(id, town_kit.bunting_square))
					HallBunting.watch(self, id, town_kit.bunting_square))
			if not sloped and _fairy != null:
				steps.append(func() -> void: _fairy.add_string(self, lamp_pts, FAIRY_HEIGHT, true, _ground_y))
		_square_theme(steps, def, dirs, rng)
		_scatter_outside(steps, def, rng)
	else:
		var st: Dictionary = def["st"]
		var a: Vector2 = def["a"]
		var b: Vector2 = def["b"]
		if st.has("wind"):
			_winding_steps(steps, def, rng)
			return steps
		var lane: bool = st.get("lane", false)
		if maxf(float(st["ya"]), float(st["yb"])) <= Terrain.SKIRT_MAX or not sloped:
			steps.append_array(_street_ground(a, b, float(st["ya"]), float(st["yb"])))
		var len_ := a.distance_to(b)
		var dir := (b - a).normalized()
		var perp := Vector2(-dir.y, dir.x)
		if lane:
			# a country lane between districts: hedges and trees, no houses
			var along0 := 6.0
			while along0 < len_ - 4.0:
				for side in [-1.0, 1.0]:
					var q: Vector2 = a + dir * (along0 + rng.randf_range(-2.0, 2.0)) + perp * side * (street_half + rng.randf_range(2.5, 6.0))
					if _inside_other(q, id, 3.0):
						continue
					if rng.randf() < 0.55:
						var kind_t := rng.randi() % 3
						var th2 := rng.randf_range(4.5, 8.0)
						steps.append(func() -> void: _tree(q, kind_t, th2))
					else:
						var hy := rad_to_deg(atan2(dir.x, dir.y)) + 90.0
						steps.append(func() -> void:
							_piece(T + "hedge.glb", Vector3(q.x, 0, q.y), hy, 3.0, 0.0, Color.WHITE, 0.03)
							_blockers.append({"c": q, "r": 1.0}))
				along0 += 11.0
		else:
			var along := 5.0
			while along < len_ - 4.0:
				for side in [-1.0, 1.0]:
					var p: Vector2 = a + dir * (along + rng.randf_range(-1.0, 1.0)) + perp * side * (street_half + 3.6)
					if _inside_other(p, id, 5.0):
						continue
					var path: String = _pick_house(rng.randi())
					var w := rng.randf_range(6.0, 8.0)
					var look: Vector2 = p - perp * side * 10.0
					var kit := free_houses and _is_free_id(id)
					steps.append(func() -> void: _house_glb(path, p, look, w, kit, "st:" + id))
				along += 9.0
		var story_lamps := String(st.get("lamps_need", ""))
		if story_lamps != "":
			steps.append(func() -> void: _far_road(a, b, dir, story_lamps))
		var lamp_step := 14.0 if not lane else 22.0
		var lamp_along := 7.0 if story_lamps == "" else INF   # a road the story lights has its own lamps
		var lamp_pts2: Array[Vector3] = []
		while lamp_along < len_ - 2.0:
			var side2 := 1.0 if int(lamp_along / lamp_step) % 2 == 0 else -1.0
			var lp2: Vector2 = a + dir * lamp_along + perp * side2 * (street_half - 0.9)
			var l32 := Vector3(lp2.x, 0, lp2.y)
			lamp_pts2.append(l32)
			steps.append(func() -> void: _lamp(l32))
			lamp_along += lamp_step
		if not sloped and not lane:
			steps.append(func() -> void:
				_bunting_ring(lamp_pts2, false, HallBunting.is_his(id, town_kit.bunting_square))
				HallBunting.watch(self, id, town_kit.bunting_square))
		if not sloped and _fairy != null:
			steps.append(func() -> void: _fairy.add_string(self, lamp_pts2, FAIRY_HEIGHT, false, _ground_y))
		_street_theme(steps, def, dir, perp, len_, rng)
		_scatter_outside(steps, def, rng)
	return steps


## A district banner: a pole and a hanging cloth in the district's colour, two shared-material boxes (a district with no
## banner colour has none). Seen from the square's middle, it says whose ground this is.
func _banner(p: Vector2, yaw: float) -> void:
	var col: Color = _look["banner"]
	if col.a <= 0.0:
		return
	var pole := _box(Vector3(0.12, 4.2, 0.12), _mat(7, Color("5a3a28")), Vector3(p.x, 0, p.y), yaw, null, false)
	pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cloth := _box(Vector3(0.9, 1.8, 0.04), _mat(0, col), Vector3(p.x, 2.2, p.y), yaw, null, false)
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blockers.append({"c": p, "r": 0.4})


func _tree(p: Vector2, kind: int, h: float) -> void:
	if _terrain != null and _terrain_pond_at(p, 0.0):
		return
	var trees := [T + "tree-high-round.glb", T + "tree.glb", T + "tree-crooked.glb"]
	# on a slope the drawn ground lies a little under the true height: the trunk goes down to meet it
	var sink := minf(_drawn_y(p) - _ground_y(p.x, p.y), 0.0) - 0.12 if _terrain != null else 0.0
	_piece(trees[kind % 3], Vector3(p.x, sink, p.y), float(kind) * 47.0, 0.0, h, Color.WHITE.lerp(_look["tree_tint"], 0.7), 0.06).add_to_group(&"ring_trees")
	_blockers.append({"c": p, "r": 0.9, "wide": h * 0.3, "top": h})
	_dressing_count += 1


func _exit_angles(id: String) -> Array[float]:
	var out: Array[float] = []
	var c: Vector2 = squares[id]["c"]
	for def in _defs():
		if def["kind"] != "street":
			continue
		for pt: Vector2 in [def["a"], def["b"]]:
			if pt.distance_to(c) < float(squares[id]["r"]) + 0.6:
				out.append((pt - c).angle())
	return out


const LEVEL_STEP := 0.003   # metres between flat tops that touch: two at one height flicker


## Greedy colouring: each entry (key, kind, pts, rad) gets the lowest level none of the earlier touching entries of
## its kind has. Two entries touch when any two of their points are closer than their radii together.
func _colour_levels(entries: Array[Dictionary]) -> Dictionary:
	var out := {}
	for i in entries.size():
		var e := entries[i]
		var used := {}
		for j in i:
			var o := entries[j]
			if o["kind"] != e["kind"]:
				continue
			var reach := float(e["rad"]) + float(o["rad"])
			var touch := false
			for p: Vector2 in e["pts"]:
				for q: Vector2 in o["pts"]:
					if p.distance_squared_to(q) < reach * reach:
						touch = true
						break
				if touch:
					break
			if touch:
				used[int(out[o["key"]])] = true
		var level := 0
		while used.has(level):
			level += 1
		out[e["key"]] = level
	return out


## A road out of the region whose lamps the story lights (the street's `lamps_need`, scripts/road_lamps.gd): the lamps run
## along the street and on past the gate, with the road itself, so from the gate Pip sees them going away into the distance.
const FAR_ROAD_ON := 46.0     # metres of road past the gate
const FAR_LAMP_STEP := 8.5
const FAR_LAMPS_ON := 172.0   # metres past the gate the lamps alone go on, winding, so they can be seen round the gate
const FAR_LAMPS_BEND := 44.0  # and how far to the side they swing


func _far_road(a: Vector2, b: Vector2, dir: Vector2, need: String) -> void:
	var perp := Vector2(-dir.y, dir.x)
	var end := b + dir * FAR_ROAD_ON
	var along_it: Array[Array] = []
	for i in int(FAR_ROAD_ON / 2.0) + 1:
		along_it.append([b + dir * 2.0 * i, dir, INF])
	add_child(_road_floor.street(along_it))
	var lamps := RoadLamps.new()
	lamps.set_meta("noshift", true)
	add_child(lamps)
	var along := 5.0
	var side := 1.0
	while along < a.distance_to(end):
		if absf(along - a.distance_to(b)) > 2.5:   # clear of the gate's own posts
			var p := a + dir * along + perp * side * (street_half - 0.9)
			var y := _ground_y(p.x, p.y)
			var post := _piece(T + "lantern.glb", Vector3(p.x, y, p.y), 0.0, 0.0, 3.1, Color(1.0, 0.95, 0.85), 0.03, 0.0)
			post.set_meta("noshift", true)
			var bulb := _mat(0, RoadLamps.DARK_BULB).duplicate() as ShaderMaterial
			var glass := _cyl(0.46, 0.5, bulb, Vector3(p.x, y + 2.65, p.y), null, false, 8)
			glass.set_meta("noshift", true)
			lamps.add_lamp(Vector3(p.x, y + 2.9, p.y), y, bulb)
			_blockers.append({"c": p, "r": 0.5})
		along += FAR_LAMP_STEP
		side = -side
	# From there on a lamp is only its post, its glow and its pool: nobody walks there.
	along = FAR_ROAD_ON
	while along < FAR_LAMPS_ON:
		along += FAR_LAMP_STEP * 0.75
		var on := (along - FAR_ROAD_ON) / (FAR_LAMPS_ON - FAR_ROAD_ON)
		var p := b + dir * along + perp * (street_half - 0.9 + FAR_LAMPS_BEND * sin(on * TAU * 0.8))
		var y := _ground_y(p.x, p.y)
		var post := _piece(T + "lantern.glb", Vector3(p.x, y, p.y), 0.0, 0.0, 3.1, Color(1.0, 0.95, 0.85), 0.03, 0.0)
		post.set_meta("noshift", true)
		lamps.add_lamp(Vector3(p.x, y + 2.9, p.y), y, null, 1.0 + 1.6 * on)
	lamps.begin(need)


## Is p on the stretch of a story-lit road past its gate? (The meadow's trees and rocks keep off it.)
func _on_far_road(p: Vector2) -> bool:
	for st: Dictionary in streets:
		if String(st.get("lamps_need", "")) != "":
			var b: Vector2 = st["b"]
			var dir := (b - (st["a"] as Vector2)).normalized()
			if Geometry2D.get_closest_point_to_segment(p, b, b + dir * FAR_ROAD_ON).distance_to(p) < street_half + 2.0:
				return true
	return false


## A street's floor, following its heights, with a flight of stairs lying on it where it is steep.
func _street_ground(a: Vector2, b: Vector2, ya: float, yb: float) -> Array[Callable]:
	var len_ := a.distance_to(b)
	var stairs := absf(yb - ya) >= Terrain.STAIR_MIN_RISE
	var line: Array[Array] = []
	var n := maxi(ceili(len_ / 2.0), 1)
	for i in n + 1:
		var t := float(i) / n
		var y := Terrain.street_y(ya, yb, len_, t)
		line.append([a.lerp(b, t), (b - a).normalized(), INF if stairs and not (is_equal_approx(y, ya) or is_equal_approx(y, yb)) else y])
	var steps := _road_floor.street_steps(line, absf(yb - ya) > 0.01, add_child)
	if stairs:
		steps.append(func() -> void:
			var mi := MeshInstance3D.new()
			mi.mesh = _terrain.ribbon_mesh(a, b, ya, yb, street_half - 0.5)
			mi.material_override = _mat(1, Color("cfc6b2"), Color("a89e8a"))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("noshift", true)
			add_child(mi))
	return steps


# --- Winding roads (THE-252): layout.py cuts one into short straight streets, each with a `wind` record --------------

const WIND_LAMP := 22.0        # metres between lamps, side to side
const WIND_WALKER := 30.0      # and between villagers out for a stroll
const WIND_CLEAR := 1.6        # no trunk nearer the road than this
const WIND_TOWN := 12.0        # nor this near a square or another street, where the houses stand

## One piece of a winding road: its stretch of the curve, then whatever the whole road has due here (lamps and walkers are
## spaced along all of it, signposts stand at its two ends), and clumps of trees.
func _winding_steps(steps: Array[Callable], def: Dictionary, rng: RandomNumberGenerator) -> void:
	var a: Vector2 = def["a"]
	var b: Vector2 = def["b"]
	var st: Dictionary = def["st"]
	var id := String(def["id"])
	var wind: Dictionary = st["wind"]
	var ta := _v2(wind["ta"])
	var tb := _v2(wind["tb"])
	steps.append_array(_winding_ground(a, b, ta, tb, st))
	var from := float(wind["from"])
	var len_ := a.distance_to(b)
	var lamp_n := int(ceilf((from - 7.0) / WIND_LAMP))
	if lamp_n * WIND_LAMP + 7.0 < from + len_ and lamp_n * WIND_LAMP + 7.0 < float(wind["len"]) - 2.0:
		var t := (lamp_n * WIND_LAMP + 7.0 - from) / len_
		var side := (1.0 if lamp_n % 2 == 0 else -1.0) * (street_half - 0.9)
		var lp := _wind_point(a, b, ta, tb, t) + _wind_tangent(a, b, ta, tb, t).orthogonal() * -side
		steps.append(func() -> void: _lamp(Vector3(lp.x, 0, lp.y)))
	var walk_n := int(ceilf((from - 6.0) / WIND_WALKER))
	if walk_n * WIND_WALKER + 6.0 < from + len_:
		var wp := _wind_point(a, b, ta, tb, (walk_n * WIND_WALKER + 6.0 - from) / len_) + ta.orthogonal() * rng.randf_range(-3.0, 3.0)
		var bark: String = town_kit.crowd_bark(walk_n)
		steps.append(func() -> void: _stroller(wp, bark, _rng, 1 if walk_n % 4 == 2 else 0, walk_n, "st:" + id))
	var link: Dictionary = world_map.link_for_street(id) if world_map != null else {}
	for end: String in ["at_a", "at_b"]:
		if link.has(end):
			var dir := ta if end == "at_a" else tb
			var at := a + dir * SIGN_OFFSET if end == "at_a" else b - dir * SIGN_OFFSET
			var reads := String(link[end])
			if not _gate_near(at):
				steps.append(func() -> void: _gate_sign(at, dir, reads))
	# the inside of a bend is wooded more often than not, so the road ahead is hidden until Pip comes round it
	var turn := ta.cross(tb)
	for side: float in [-1.0, 1.0]:
		var chance := 0.45
		if absf(turn) > 0.12:
			chance = 0.85 if signf(turn) == side else 0.35
		if rng.randf() < chance:
			_tree_clump(steps, def, rng.randf_range(0.2, 0.8), side, rng.randi_range(5, 9), rng)
		elif rng.randf() < 0.5:
			_tree_clump(steps, def, rng.randf(), side, 1, rng)


## `n` trees standing together beside a winding road: mostly one kind, the tall ones in the middle and saplings round them,
## with a boulder now and then. A tree that would stand on a road, by the houses or in a pond is left out.
func _tree_clump(steps: Array[Callable], def: Dictionary, t: float, side: float, n: int, rng: RandomNumberGenerator) -> void:
	var a: Vector2 = def["a"]
	var b: Vector2 = def["b"]
	var out := (b - a).normalized().orthogonal() * -side
	var spread := 1.2 + 1.5 * sqrt(float(n))
	var mid := a.lerp(b, t) + out * (street_half + WIND_CLEAR + rng.randf_range(0.4, 0.9) * spread)
	var main_kind := rng.randi() % 3
	var stood: Array[Vector2] = []
	for i in n:
		for attempt in 4:
			var off := Vector2.from_angle(rng.randf() * TAU) * spread * sqrt(rng.randf())
			var p := mid + off
			if _terrain.dmin(p) < WIND_CLEAR or _near_town(p, String(def["st"]["gate_of"])):
				continue
			if stood.any(func(q: Vector2) -> bool: return q.distance_to(p) < 2.3):
				continue
			stood.append(p)
			var kind := main_kind if rng.randf() < 0.7 else rng.randi() % 3
			var h := lerpf(8.5, 4.0, off.length() / spread) * rng.randf_range(0.85, 1.15)
			steps.append(func() -> void: _tree(p, kind, h))
			break
	if n > 1 and rng.randf() < 0.4:
		var rp := mid - out * spread * 0.9
		var rr := rng.randf_range(0.5, 1.0)
		var ry := rng.randf() * 360.0
		if _terrain.dmin(rp) > rr + 0.8 and not _near_town(rp, String(def["st"]["gate_of"])) and not _terrain_pond_at(rp, 1.0):
			steps.append(func() -> void: _rock(rp, rr, ry))


func _near_town(p: Vector2, own_road: String) -> bool:
	for def in _defs():
		if def["kind"] == "meadow" or (def["kind"] == "street" and String(def["st"].get("gate_of", "")) == own_road):
			continue
		if _def_dist(def, p) < WIND_TOWN:
			return true
	return false


## The curve through one piece: a cubic that leaves `a` along `ta` and reaches `b` along `tb`, so pieces join smoothly.
func _wind_point(a: Vector2, b: Vector2, ta: Vector2, tb: Vector2, t: float) -> Vector2:
	var third := a.distance_to(b) / 3.0
	return a.bezier_interpolate(a + ta * third, b - tb * third, b, t)


func _wind_tangent(a: Vector2, b: Vector2, ta: Vector2, tb: Vector2, t: float) -> Vector2:
	var third := a.distance_to(b) / 3.0
	return a.bezier_derivative(a + ta * third, b - tb * third, b, t).normalized()


## The floor of one piece of a winding road, along its curve.
func _winding_ground(a: Vector2, b: Vector2, ta: Vector2, tb: Vector2, st: Dictionary) -> Array[Callable]:
	var line: Array[Array] = []
	for i in 7:
		var t := i / 6.0
		line.append([_wind_point(a, b, ta, tb, t), _wind_tangent(a, b, ta, tb, t), lerpf(float(st["ya"]), float(st["yb"]), t)])
	return _road_floor.street_steps(line, false, add_child)


## The meadow between squares and streets: scattered trees (thick near the boundary), rocks, and the odd pond.
func _meadow_steps(steps: Array[Callable], def: Dictionary, rng: RandomNumberGenerator) -> void:
	var c: Vector2 = def["c"]
	var half := float(def["half"])
	var wr: float = _terrain.walk_radius()
	var rim: float = _terrain.rim_start()
	var trees := [T + "tree-high-round.glb", T + "tree.glb", T + "tree-crooked.glb"]
	var batch: Array[Callable] = []
	var tree_n := 6
	var dc := c.distance_to(boundary_c)
	if dc > wr - 30.0:
		tree_n = 18
	for i in tree_n:
		var p := c + Vector2(rng.randf_range(-half, half), rng.randf_range(-half, half))
		var dp := p.distance_to(boundary_c)
		var kind := rng.randi() % 3
		var h := rng.randf_range(4.5, 8.0) * (1.0 + 0.5 * smoothstep(wr - 30.0, wr + 10.0, dp))
		var near_edge := dp > wr - 30.0
		# the belt of trees leaves gaps where streets run out (exits) and the usual clearance around squares
		var d_core: float = _terrain.dmin(p)
		if dp > boundary_r - 6.0 or d_core < (14.0 if not near_edge else 10.0):
			continue
		if near_edge and rng.randf() < 0.2:
			continue
		if _terrain_pond_at(p, 3.0) or _on_far_road(p):
			continue
		var pp := p
		batch.append(func() -> void: _tree(pp, kind, h))
		if batch.size() >= 5:
			var b2 := batch.duplicate()
			steps.append(func() -> void:
				for f: Callable in b2:
					f.call())
			batch.clear()
	if not batch.is_empty():
		var b3 := batch.duplicate()
		steps.append(func() -> void:
			for f: Callable in b3:
				f.call())
	# rocks
	for i in 2:
		var rp := c + Vector2(rng.randf_range(-half, half), rng.randf_range(-half, half))
		var rr := rng.randf_range(0.7, 1.6)
		if _terrain.dmin(rp) < 12.0 or rp.distance_to(boundary_c) > wr or _terrain_pond_at(rp, 3.0) or _on_far_road(rp):
			continue
		var ry := rng.randf() * 360.0
		steps.append(func() -> void: _rock(rp, rr, ry))
	# ponds whose centre is in this cell
	for pd: Dictionary in _terrain.ponds:
		if pd.get("lake", false):
			continue
		var pc: Vector2 = pd["c"]
		if absf(pc.x - c.x) <= half and absf(pc.y - c.y) <= half:
			var pr := float(pd["r"])
			steps.append(func() -> void: _pond(pc, pr))


func _terrain_pond_at(p: Vector2, pad: float) -> bool:
	for pd: Dictionary in _terrain.ponds:
		var d := p.distance_to(pd["c"])
		if d < float(pd["r"]) + pad or (d < float(pd["r"]) + 12.0 and _terrain.height(p) < LAKE_LEVEL + 0.1):
			return true
	return false


## The rocks by size, in steps of 5 cm: one mesh and one ink line each, or every rock in the meadow made its own as Pip walked up.
var _rock_meshes := {}


func _rock(p: Vector2, r: float, yaw: float) -> void:
	r = snappedf(r, 0.05)
	var sm := _rock_meshes.get(r) as SphereMesh
	if sm == null:
		sm = SphereMesh.new()
		sm.radius = r
		sm.height = r * 1.3
		sm.radial_segments = 8
		sm.rings = 4
		_rock_meshes[r] = sm
	var mi := _shape(sm, _mat(0, Color("8d8a82"), Color("6f6c66")), Vector3(p.x, r * 0.25, p.y), yaw, null, true, 0.03)
	mi.scale = Vector3(1.0, 0.8, 1.25)
	_blockers.append({"c": p, "r": r * 1.05})


## Each big lake: one flat disc of water, one draw call, drawn for good (the terrain's bowl is in `Terrain.ponds`).
func _build_lakes() -> void:
	for lk: Dictionary in lakes:
		var cm := CylinderMesh.new()
		var r := float(lk["r"]) * 1.1   # past the waterline all round: the land rising out of the water is the shore
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = 0.04
		cm.radial_segments = 56
		cm.rings = 1
		var mat := ShaderMaterial.new()
		mat.shader = LAKE_WATER
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = mat
		mi.name = "Lake_" + String(lk["id"])
		lk["water"] = mat
		mi.position = Vector3((lk["c"] as Vector2).x, LAKE_LEVEL, (lk["c"] as Vector2).y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _pond(c: Vector2, r: float) -> void:
	var w := _cyl(r * 2.0 + 14.0, 0.05, _mat(6, Color("5aa4b4"), Color("8fd0d8")), Vector3(c.x, -0.55, c.y), null, false, 28)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.set_meta("noshift", true)
	VillageWater.dress(w)
	_blockers.append({"c": c, "r": r * 0.9})


## One of the kit's houses by the district's list (a random int in, so the random stream is the same whatever the look).
func _pick_house(r: int) -> String:
	var idx: Array = _look["houses"]
	return town_kit.houses[int(idx[r % idx.size()]) % town_kit.houses.size()]


func _house_glb(path: String, p: Vector2, look_at_p: Vector2, width: float, kit := false, sq_id := "") -> void:
	var d := look_at_p - p
	var yaw := rad_to_deg(atan2(d.x, d.y)) + HOUSE_YAW_OFFSET
	# on a bank the house stands on footings: lifted off the uphill side so it isn't buried, walled in below on the downhill side
	var ground := _ground_under(p, yaw, width)
	var lift := clampf(ground.y - DUG_IN, 0.0, LIFT_MAX)
	if ground.y - lift > DUG_IN + 0.3:
		_tree(p, int(absf(p.x) + absf(p.y)), 6.0)   # half in a cliff: no house could stand here
		return
	_note_sight("house", p)
	if kit:
		_kit_house(p, yaw, width, lift)
	else:
		_piece(path, Vector3(p.x, lift, p.y), yaw, width, 0.0, _look["house_tint"], 0.04)
		if path == STILT:
			_undercroft(p, yaw, width, lift)
		if SHOP_WINDOWS.has(path) and sq_id != "":
			_shopkeeper(path, p, yaw, width, d.normalized(), sq_id, lift)
	_footing(p, yaw, width * (FOOT.get(path, Vector2(0.94, 0.94)) if not kit else Vector2(0.94, 0.94)), lift, ground.x)
	_blockers.append({"c": p, "hx": width / 2.0 + 0.7, "hz": width / 2.0 + 0.7, "yaw": yaw, "house": width, "face": yaw, "lift": lift, "model": "kit" if kit else path})
	var scribbles := Graffiti.on_house(p, yaw, lift)
	if scribbles != null:
		add_child(scribbles)
	_dressing_count += 1


const STILT := H + "stilt.glb"


## The stilt house's floor is over a metre up on thin legs, which reads as a house hanging in the air wherever there's no
## water under it (THE-285): a stone room between the legs, a little inside them. Sizes are shares of the house's width.
func _undercroft(p: Vector2, yaw: float, width: float, lift: float) -> void:
	_box(Vector3(0.55, 0.17, 0.62) * width, _mat(1, Color("a39c8c"), Color("857e70")), Vector3(p.x, lift, p.y), yaw, null, false)


const FOOTING := 0.94    # how much of the house's width has to have ground under it
## Each model's outline at the ground, as shares of its width (across, deep), a little generous.
const FOOT := {
	H + "single.glb": Vector2(0.94, 0.9), H + "shop.glb": Vector2(0.92, 0.92), H + "inn.glb": Vector2(0.92, 0.9), H + "row.glb": Vector2(0.96, 0.56), STILT: Vector2(0.7, 0.8), H + "hut.glb": Vector2(0.92, 0.92),
	H + "lily.glb": Vector2(0.9, 0.9), H + "toad.glb": Vector2(0.9, 0.8), H + "shed.glb": Vector2(0.9, 0.8),
	H + "hall.glb": Vector2(0.9, 0.8), H + "bath.glb": Vector2(0.8, 0.8), H + "bandstand.glb": Vector2(0.9, 0.9),
	TT + "house_a.glb": Vector2(0.92, 0.88), TT + "house_b.glb": Vector2(0.76, 0.88), TT + "shop.glb": Vector2(1.0, 0.80),
}
const DUG_IN := 0.9      # metres the uphill side may sink into a bank before the house is lifted
const LIFT_MAX := 0.9


## Stone footings under a house whose ground falls away, down into the lowest ground under it, so no side of it hangs in
## the air (THE-285). A house on the level gets none. `low` is that ground, from the ground at p.
func _footing(p: Vector2, yaw: float, size: Vector2, lift: float, low: float) -> void:
	if lift - low < 0.06:
		return
	var deep := lift - low + 0.25
	var foot := _box(Vector3(size.x, deep, size.y), _mat(1, Color("a39c8c"), Color("857e70")), Vector3(p.x, lift - deep + 0.03, p.y), yaw, null, false)
	foot.add_to_group(&"footing")


## The lowest (x) and highest (y) ground drawn under a house of this width, from the ground at its middle.
func _ground_under(p: Vector2, yaw: float, width: float) -> Vector2:
	var base := _ground_y(p.x, p.y)
	var out := Vector2.ZERO
	for ix in 5:
		for iz in 5:
			var y := _drawn_y(p + (Vector2(ix - 2, iz - 2) * 0.25 * width * FOOTING).rotated(-deg_to_rad(yaw))) - base
			out = Vector2(minf(out.x, y), maxf(out.y, y))
	return out


## The ground you see at p: the drawn land, or the climb, mesa or causeway standing over it.
func _drawn_y(p: Vector2) -> float:
	var top := _ground_y(p.x, p.y)
	return top if top > _terrain.height(p) + 0.01 else _terrain.drawn(p)


## Where a shop's keeper stands, in the model's own frame at 6.5 m wide (x along the front, y feet height, z from the middle toward
## the street, then the keeper's height); the offsets scale with the house's width. The town shop is open over its counter
## (top at 1.2, from z 1.54 to 1.92), so the keeper is behind that. The Wickwater shop has a recessed hatch beside its door,
## and its keeper stands in that.
const SHOP_WINDOWS := {
	"res://assets/houses/wickwater/shop.glb": [1.1, 0.0, 1.6, 1.2],
	"res://assets/town3d/shop.glb": [0.5, 0.8, 1.05, 1.2],
}
var _shop_n := 0


## A keeper behind the shop window. Registered like a stallholder (a "stall" index of 100 and up, a spot in front), so
## the villagers' lines (NpcRoutines `queue`) form at shops as they do at stalls.
func _shopkeeper(path: String, p: Vector2, yaw: float, width: float, out: Vector2, sq_id: String, lift := 0.0) -> void:
	var k: Array = SHOP_WINDOWS[path]
	var sc := width / 6.5
	var rot := Basis(Vector3.UP, deg_to_rad(yaw))
	var pos := Vector3(p.x, lift, p.y) + rot * Vector3(k[0] * sc, k[1] * sc, k[2] * sc)
	if k[1] > 0.0:
		pos.y += _ground_y(p.x, p.y) - _ground_y(pos.x, pos.z)   # on the shop's floor; the builder adds the ground at his own feet
	else:
		pos.y = _drawn_y(Vector2(pos.x, pos.z)) - _ground_y(pos.x, pos.z)
	var keeper := _frog(pos, yaw, k[3] * sc, 1 + _shop_n)
	# the front: just outside the house's blocker box (an axis-aligned square), so a queue stands on open ground
	var t := (width / 2.0 + 0.7) / maxf(absf(out.x), absf(out.y)) + 0.9
	var front := p + out * t
	_chunk_npc_list.append({"pos": pos, "bark": town_kit.stall_bark(_shop_n), "who": "shopkeeper", "story": "",
			"stand": Vector3(front.x, 0, front.y), "node": keeper, "sq": sq_id, "stall": 100 + _shop_n, "shop": path})
	_shop_n += 1
	_dressing_count += 1


## Wall and roof colours toward the Meshy houses' palette: teal and cream plaster under orange, green or red tiles.
const KIT_PALETTES := [
	[Color("3f8f78"), Color("c9743e"), Color("9a5530")],
	[Color("4a9a6a"), Color("6a9a50"), Color("456f3c")],
	[Color("d9cfa8"), Color("c9743e"), Color("9a5530")],
	[Color("3f8f78"), Color("b84a32"), Color("8a3426")],
]
var _kit_templates: Dictionary = {}


## Does this square or street id belong to a district dressed with the free kit?
func _is_free_id(id: String) -> bool:
	for pre in free_house_prefixes:
		if id.begins_with(pre):
			return true
	return false


## Is this point in a square or on a street of the district the free kit dresses (by id prefix)?
func _in_free_district(p: Vector2) -> bool:
	if not free_houses:
		return false
	for id: String in squares:
		if _is_free_id(id) and (squares[id]["c"] as Vector2).distance_to(p) < float(squares[id]["r"]) + 16.0:
			return true
	for st: Dictionary in streets:
		if _is_free_id(str(st["id"])):
			var a: Vector2 = st["a"]
			var b: Vector2 = st["b"]
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 14.0:
				return true
	return false


static func _kit_seed(p: Vector2) -> int:
	return int(absf(p.x * 13.0 + p.y * 7.0))


## What KitHouse.build is asked for at this spot: cells across, cells deep, storeys, seed. The chimney smoke asks too.
static func kit_shape(p: Vector2, width: float) -> Array[int]:
	var sd := _kit_seed(p)
	return [clampi(roundi((width - 1.4) / 2.0), 2, 4), 3 if sd % 3 != 0 else 2, 2 if sd % 4 == 1 else 1, sd % 6]


## A filler house of the free kit (kit_house.gd) in the toon fill, with one ink line. Same footprint as the Meshy house
## it replaces (`width`), the door side toward `yaw`'s front. The shape and palette come from where it stands, so
## the street varies but the same spot always gets the same house.
func _kit_house(p: Vector2, yaw: float, width: float, lift := 0.0) -> void:
	var sd := _kit_seed(p)
	var shape := kit_shape(p, width)
	var cx := shape[0]
	var cz := shape[1]
	var storeys := shape[2]
	var pals: Array = _look["kit_pals"] if not (_look["kit_pals"] as Array).is_empty() else KIT_PALETTES
	var pal: Array = pals[sd % pals.size()]
	var key := "%s|%d|%d|%d|%d|%d" % [_look["name"], cx, cz, storeys, sd % 6, sd % pals.size()]
	if not _kit_templates.has(key):
		var mi := MeshInstance3D.new()
		mi.mesh = KitHouseScript.build(cx, cz, storeys, shape[3])
		mi.set_surface_override_material(0, _mat(0, pal[0]))
		mi.set_surface_override_material(1, _mat(4, pal[1], pal[2]))
		mi.set_surface_override_material(2, _mat(0, Color("5a3a28")))
		mi.set_surface_override_material(3, _mat(0, Color("8d8576")))
		mi.set_surface_override_material(4, _mat(0, Color("2a2630")))
		mi.set_surface_override_material(5, _mat(0, pal[0]))
		_add_hull(mi, 0.04)
		_kit_templates[key] = mi
	var holder := Node3D.new()
	holder.position = Vector3(p.x, lift, p.y)
	holder.rotation_degrees.y = yaw
	add_child(holder)
	holder.add_child((_kit_templates[key] as MeshInstance3D).duplicate())


var _dressing_count := 0


## The stall model's long side lies along its own z: turned this much, the counter faces the customers and not its end.
const STALL_TURN := 90.0
const KEEPER_BACK := 1.3    # from the stall's middle to the keeper; the table top reaches 0.88
const KEEPER_STEP := 0.25


## Where a stall's keeper stands, from its middle, clear of the table: x to their left, y the step under them, z behind.
## Beside the new ones, at the front corner: in behind their counters nobody could be seen properly (the user, 24 Dec).
func _keeper_place(turn: int) -> Vector3:
	if NewModels.path("stall_a" if turn % 2 == 0 else "stall_b") == "":
		return Vector3(0, KEEPER_STEP, -KEEPER_BACK)
	return Vector3(2.3, 0, 1.0)


## A market stall: the new red and green ones by turns (NewModels), or the kit's. Returns how high its counter is.
func _market_stall(pos: Vector3, yaw: float, turn: int, tint := Color.WHITE) -> float:
	var file := NewModels.path("stall_a" if turn % 2 == 0 else "stall_b")
	if file == "":
		_piece(T + "stall-red.glb", pos, yaw + STALL_TURN, 2.7, 0.0, tint, 0.04)
		return 1.0
	_piece(file, pos, yaw, 3.4, 0.0, tint, 0.03)
	return 0.74


func _stall_at(p: Vector2, look_at_p: Vector2, bark_id: String, goods_idx: int, quest_marker := "", story_id := "", sq_id := "") -> void:
	_note_sight("stall", p)
	var d := look_at_p - p
	var yaw := rad_to_deg(atan2(d.x, d.y))
	var pos := Vector3(p.x, 0, p.y)
	var high := _market_stall(pos, yaw, goods_idx)
	var place := _keeper_place(goods_idx)
	var goods := ["apple_basket", "fruit_stack", "ice_cream_tub", "apple_basket", "fruit_stack"]
	var rot := Basis(Vector3.UP, deg_to_rad(yaw))
	for k in 2:
		var wp := pos + rot * Vector3(-0.55 + 1.1 * k, high, 0.4)
		if bark_id == "bark_stall_rope":
			RopeWalk.coil(self, wp, 0.62 - 0.12 * k, 4 - k)
			continue
		_piece(C + "props/%s.glb" % goods[(goods_idx + k) % goods.size()], wp, yaw + _rng.randf_range(-20, 20), 0.0, 0.5, Color.WHITE, 0.02)
	_blockers.append({"c": p, "r": 1.45})
	if cc0_props:
		_cc0_stall(pos, yaw, goods_idx)
	# the keeper stands clear of the table, on a step where the counter would hide head and hands (THE-294)
	var behind := pos + rot * place
	if place.y > 0.1:
		_box(Vector3(1.5, KEEPER_STEP, 0.75), _mat(7, Color("8a6240")), Vector3(behind.x, 0, behind.z), yaw)
	_blockers.append({"c": Vector2(behind.x, behind.z), "r": 0.5})
	var keeper := _frog(behind, yaw, 1.3, goods_idx)
	_chunk_npc_list.append({"pos": behind, "bark": bark_id, "who": "stallholder", "story": story_id,
			"stand": pos + rot * Vector3(place.x * 0.8, 0, 1.8 + maxf(place.z, 0.0)), "node": keeper, "sq": sq_id, "stall": goods_idx})
	_dressing_count += 3
	if quest_marker != "":
		_marker(quest_marker, pos + rot * Vector3(0, 0, 2.4), "quest")


func _frog(pos: Vector3, yaw: float, height: float, skin_idx: int) -> Node3D:
	var pick: Array = _look["skins"]
	var tex := load(C + "frog/skins/%s.png" % SKINS[int(pick[skin_idx % pick.size()]) % SKINS.size()]) as Texture2D
	return _creature(C + "frog/frog_live.glb", pos, yaw, height, tex, _look["npc_tint"], 0.024, float(_look["npc_hue"]))


func _stroller(p: Vector2, bark_id: String, rng: RandomNumberGenerator, kind := 0, slot := -1, sq_id := "") -> void:
	var pos := Vector3(p.x, 0, p.y)
	var yaw := rng.randf() * 360.0
	var body: Node3D
	var folk: String = ["frog", "squirrel", "goose"][kind]
	var fresh := "" if kind == 2 else NewModels.villager(kind == 1, absi(hash(p.round())))
	if fresh != "" and kind == 0:   # the same turns of the dice as the frog who stood here, so nobody else moves
		rng.randf_range(1.15, 1.3)
		rng.randi()
	match kind:
		_ when fresh != "":
			var who: Dictionary = NewModels.VILLAGERS[fresh]
			folk = who["folk"]
			body = _creature(NewModels.path(fresh), pos, yaw, who["tall"], null, _look["npc_tint"], 0.02, float(_look["npc_hue"]))
		1:
			body = _creature(C + "squirrel_cel/squirrel_cel_live.glb", pos, yaw, 1.0, null, _look["npc_tint"], 0.02, float(_look["npc_hue"]))
		2:
			body = _creature(C + "goose/goose_live.glb", pos, yaw, 0.8, null, _look["npc_tint"], 0.02, float(_look["npc_hue"]))
		_:
			body = _frog(pos, yaw, rng.randf_range(1.15, 1.3), rng.randi())
	var blk := {"c": p, "r": 0.45, "mover": true}
	_blockers.append(blk)
	# "node", "blk", "sq" and "slot" let a routine (scripts/npc_routines.gd, docs/recipes/npc-routines.md) find and move this villager
	var entry := {"pos": pos, "bark": bark_id, "who": "villager", "node": body, "blk": blk, "sq": sq_id, "slot": slot,
			"folk": folk}   # "folk": what a passer-by can say (StreetTalk)
	NpcWander.register(entry, body, blk, STROLL_RADIUS, rng.randi())
	_chunk_npc_list.append(entry)
	_dressing_count += 1


func _barrels(p: Vector2, rng: RandomNumberGenerator) -> void:
	var stood: Array[Vector2] = []
	for i in rng.randi_range(2, 4):
		var q := p + Vector2(rng.randf_range(-1.1, 1.1), rng.randf_range(-1.1, 1.1))
		for go in 12:   # beside the others, not through them
			if stood.all(func(o: Vector2) -> bool: return o.distance_to(q) > 1.15):
				break
			q = p + Vector2(rng.randf_range(-1.4, 1.4), rng.randf_range(-1.4, 1.4))
		stood.append(q)
		if rng.randf() < 0.5:
			var cask := NewModels.path("barrel")
			if cask != "":
				_piece(cask, Vector3(q.x, 0, q.y), float(hash(q) % 360), 0.0, 1.0, Color.WHITE, 0.025)
			else:
				_cyl(0.8, 0.9, _mat(7, Color("8a6240")), Vector3(q.x, 0, q.y), null, true, 12)
			_blockers.append({"c": q, "r": 0.6, "word": "barrel"})
		else:
			var turn := rng.randf() * 90.0
			var chest := NewModels.path("crate")
			if chest != "":
				_piece(chest, Vector3(q.x, 0, q.y), turn, 0.95, 0.0, Color.WHITE, 0.025)
			else:
				_box(Vector3(0.9, 0.8, 0.9), _mat(7, Color("b48f58")), Vector3(q.x, 0, q.y), turn)
			_blockers.append({"c": q, "r": 0.8, "word": "crate"})
		_dressing_count += 1


func _marker(text: String, pos: Vector3, kind: String, interior := "", exit_to := "", built := false) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 40
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 12
	l.modulate = Color("ffe9a8") if kind == "quest" else (Color("e3c9ff") if kind == "door" else (Color("ffb0a0") if kind == "exit" else Color("bfe9ff")))
	l.position = pos + Vector3(0, 2.7, 0)
	l.visibility_range_end = 14.0 if kind != "exit" else 40.0
	ViewPrefs.tag_label(l)
	add_child(l)
	var ring_col := Color("ffd36a") if kind == "quest" else (Color("b98cff") if kind == "door" else (Color("ff7a5c") if kind == "exit" else Color("7fd0ff")))
	if not built:   # a sign that stands there says so by itself
		marker_ring(ring_col, 1.9, pos).add_to_group(&"marker_rings")   # left out of the picture in cutscenes (Cinema3D)
	_chunk_marker_list.append({"text": text, "pos": pos, "kind": kind, "interior": interior, "exit_to": exit_to})


## A chalked ring on the ground, `wide` metres across.
func marker_ring(colour: Color, wide: float, pos: Vector3) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * wide
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/marker_ring.gdshader")
	m.set_shader_parameter("colour", colour)
	m.render_priority = Look3DAtmosphere.OVERLAY_PRIORITY  # after the fog quad, or it paints over it
	var ring := MeshInstance3D.new()
	ring.mesh = plane
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = pos + Vector3(0, 0.12, 0)
	add_child(ring)
	return ring


## A door you can go in by (THE-196): a lit violet frame on a violet ring, a bobbing label that shows from across the square and
## a faint light beam seen from across the square. Minigame hosts are orange, doors are violet, and both are quieter
## than the gold marks over quests (QuestGuide, THE-236).
## Walk up and press talk to go in (see _cut_interior).
func _door(text: String, pos: Vector3, interior: String, yaw := 0.0) -> void:
	_marker(text, pos, "door", interior)
	var built := DoorBuildings.of(text)
	if not built.is_empty():
		_chunk_marker_list.back()["leaf"] = _door_building(built, pos, yaw)
	var glow := _mat(0, Color("8f78b8"), Color.WHITE, 1.0, 0.3)   # quiet, so the gold quest marks stand out (THE-236)
	var rot := Basis(Vector3.UP, deg_to_rad(yaw))
	for sx in ([-0.9, 0.9] if built.is_empty() else []):
		var post := _box(Vector3(0.22, 2.5, 0.22), glow, pos + rot * Vector3(sx, 0, 0), yaw, null, false)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if built.is_empty():
		var lintel := _box(Vector3(2.2, 0.24, 0.26), glow, pos + Vector3(0, 2.4, 0), yaw, null, false)
		lintel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pane := _box(Vector3(1.58, 2.4, 0.06), _mat(0, Color("2a1d44"), Color("e3c9ff"), 1.0, 0.5), pos + Vector3(0, 0.05, 0), yaw, null, false)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.18
	cm.bottom_radius = 0.5
	cm.height = 7.0
	cm.radial_segments = 10
	cm.rings = 1
	beam.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.albedo_color = Color(0.72, 0.6, 0.95, 0.1)
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.no_depth_test = false
	bm.render_priority = Look3DAtmosphere.OVERLAY_PRIORITY  # after the fog quad, or it paints over the beam
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = pos + Vector3(0, 3.5, 0)
	beam.visibility_range_end = 45.0
	add_child(beam)
	_dressing_count += 5


## Where the themed door buildings of a square stand: (x, z, half their width).
func _door_footprints(sq: Dictionary, c: Vector2) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for it: Dictionary in sq.get("place", []):
		if it.get("t") != "door" or not RoomHost.opens(String(it["text"])):
			continue
		var b := DoorBuildings.of(String(it["text"]))
		if b.is_empty():
			continue
		var wide := float(b["wide"])
		var m := DoorBuildings.middle(b, c + _v2(it["at"]), float(it.get("yaw", 0.0)), wide)
		out.append(Vector3(m.x, m.y, wide / 2.0))
	return out


## Is `p` in the themed building behind one of the square's doors, or within `grow` of it? Lamps and barrels go elsewhere.
func _in_door_house(sq: Dictionary, c: Vector2, p: Vector2, grow: float) -> bool:
	for it: Dictionary in sq.get("place", []):
		if it.get("t") != "door" or not RoomHost.opens(String(it["text"])):
			continue
		var b := DoorBuildings.of(String(it["text"]))
		if b.is_empty():
			continue
		var wide := float(b["wide"])
		var yaw := float(it.get("yaw", 0.0))
		var off := (p - DoorBuildings.middle(b, c + _v2(it["at"]), yaw, wide)).rotated(deg_to_rad(yaw))
		if absf(off.x) < wide * 0.5 + grow and absf(off.y) < float(b["z"]) * wide + grow:
			return true
	return false


## The building behind a door, with a violet door on a hinge in its doorway. Returns the hinge, which _cut_interior swings.
func _door_building(b: Dictionary, at: Vector3, yaw: float) -> Node3D:
	var wide := float(b["wide"])
	var path := DoorBuildings.path(b)
	var size := _aabb((load(path) as PackedScene).instantiate() as Node3D, Transform3D.IDENTITY).size
	var sc := wide / maxf(size.x, size.z)
	var mid := DoorBuildings.middle(b, Vector2(at.x, at.z), yaw, sc)
	var ground := _ground_under(mid, yaw, wide)
	var lift := clampf(ground.y - DUG_IN, 0.0, LIFT_MAX)
	_piece(path, Vector3(mid.x, lift, mid.y), yaw, wide, 0.0, _look["house_tint"], 0.04)
	_footing(mid, yaw, Vector2(size.x, size.z) * sc * 0.9, lift, ground.x)
	var deep := float(b["z"]) * sc
	_blockers.append({"c": mid, "hx": size.x * sc * 0.45, "hz": deep + 0.1, "yaw": yaw, "house": wide, "face": yaw, "lift": lift, "model": path})
	var door := Node3D.new()
	door.position = Vector3(mid.x, lift, mid.y)
	door.rotation_degrees.y = yaw
	add_child(door)
	var w := float(b["w"]) * sc
	var h := float(b["h"]) * sc
	var x := float(b["x"]) * sc
	# the dark inside, seen once the door is open (Meshy leaves a doorway open right through)
	var solid: bool = b.get("solid", false)
	_box(Vector3(w * 1.1, h, 0.06 if solid else 0.1), _mat(0, Color("1c1430")), Vector3(x, 0, deep + 0.02 if solid else deep - 0.45), 0.0, door, false)
	var hinge := Node3D.new()
	hinge.position = Vector3(x - w / 2.0, 0, deep + 0.14 if solid else deep - 0.1)
	door.add_child(hinge)
	_box(Vector3(w, h, 0.1), _mat(0, Color("7d5fb0")), Vector3(w / 2.0, 0.02, 0), 0.0, hinge, true)
	var pane := _box(Vector3(w * 0.45, h * 0.24, 0.04), _mat(0, Color("2a1d44"), Color("e3c9ff"), 1.0, 0.8), Vector3(w / 2.0, h * 0.62, 0.06), 0.0, hinge, true)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(Vector3(0.14, 0.14, 0.12), _mat(0, Color("e8b64a")), Vector3(w * 0.84, h * 0.42, 0.09), 0.0, hinge, false)
	_dressing_count += 4
	return hinge


## A minigame host (THE-192): a creature on a small orange ring with a big bobbing note over it that shows from
## across the square. Walk up and press talk (see _try_start_minigame); the HUD names the button when Pip is close.
func _minigame_spot(sp: Dictionary, key := "lantern_market") -> void:
	var game: Dictionary = MinigameSpots.minigames().get(sp.get("minigame", ""), {})
	if game.is_empty():
		return
	var at: Array = sp[key]
	var pos := Vector3(float(at[0]), 0, float(at[1]))
	var kind: String = sp.get("creature", "frog")
	var h: float = float(sp.get("height_factor", 0.7)) * 1.6
	var tex: Texture2D = null
	if sp.get("skin", "") != "":
		tex = load(C + "%s/skins/%s" % [kind, sp["skin"]]) as Texture2D
	var body: Node3D = null
	if not FireflyCompanion.hosts(sp):  # Firefly's own game: she flies over there herself
		body = _creature(C + "%s/%s_live.glb" % [kind, kind], pos, 180.0, h, tex, Color.WHITE, 0.024)
	_blockers.append({"c": Vector2(pos.x, pos.z), "r": 0.8})
	var ring := marker_ring(Color("ffb066"), 2.6, pos)
	var l := Label3D.new()
	l.text = "♪ %s ♪" % game.get("title", "")
	l.font_size = 64
	l.pixel_size = 0.014
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.outline_size = 18
	l.modulate = Color("fff1b0")
	l.position = pos + Vector3(0, h + 1.3, 0)
	l.visibility_range_end = 40.0
	ViewPrefs.tag_label(l)
	add_child(l)
	_chunk_spot_list.append({"pos": pos, "game": sp.get("minigame", ""), "title": game.get("title", ""), "spot": sp, "label": l, "ring": ring, "base_y": l.position.y, "body": body})
	_dressing_count += 3


## `big`: Mr Teeterlow's, twice as many flags and twice the size, so it shows from the ground (HallBunting).
func _bunting_ring(pts: Array[Vector3], closed := true, big := false) -> void:
	if pts.size() < 2:
		return
	var sorted := pts.duplicate()
	if closed:
		var cx := 0.0
		var cz := 0.0
		for q in sorted:
			cx += q.x
			cz += q.z
		var cen := Vector2(cx, cz) / sorted.size()
		sorted.sort_custom(func(a: Vector3, b: Vector3) -> bool: return (Vector2(a.x, a.z) - cen).angle() < (Vector2(b.x, b.z) - cen).angle())
	var colours: Array = _look["bunting"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line := SurfaceTool.new()
	line.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := sorted.size()
	for i in (n if closed else n - 1):
		var a: Vector3 = sorted[i]
		var b: Vector3 = sorted[(i + 1) % n]
		# hung from the ground the lamps stand on, as the fairy lights are: on the hilltop it was all under the grass
		a.y += 2.9 + _ground_y(a.x, a.z)
		b.y += 2.9 + _ground_y(b.x, b.z)
		if a.distance_to(b) > 26.0:
			continue
		var prev := a
		for s in range(1, 15):
			var t := float(s) / 14.0
			var p := a.lerp(b, t)
			p.y -= 1.2 * 4.0 * t * (1.0 - t)
			_ribbon(line, prev, p, 0.025)
			if (big or s % 2 == 0) and s < 14:
				var col: Color = colours[((s if big else s / 2) + i) % colours.size()]
				var dd := (p - prev).normalized()
				var wide := 0.38 if big else 0.18
				var f := [p - dd * wide, p + dd * wide, p + Vector3(0, -0.85 if big else -0.42, 0)]
				for v in f:
					st.set_color(col)
					st.add_vertex(v)
				for v in [f[0], f[2], f[1]]:
					st.set_color(col)
					st.add_vertex(v)
			prev = p
	var fm := MeshInstance3D.new()
	fm.mesh = st.commit()
	var fmat := StandardMaterial3D.new()
	fmat.vertex_color_use_as_albedo = true
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	FairyLights.near_fade(fmat)
	fm.material_override = fmat
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fm.add_to_group(&"strings")
	add_child(fm)
	var lm := MeshInstance3D.new()
	lm.mesh = line.commit()
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color("3a2a22")
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	FairyLights.near_fade(lmat)
	lm.material_override = lmat
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lm.add_to_group(&"strings")
	add_child(lm)


## Per-square dressing: stalls and quest spots on the rim, barrels, strollers, minigame hosts, then the square's own
## placements from the layout (doors, markers, creatures, props, the board's shapes).
# --- CC0 props (Poly Haven), Market Square only, behind `cc0_props` -------------------------------------------------

## One CC0 prop standing on the ground. Fitted by height (or width when `h` is 0); `blocker` is a radius, 0 for none.
func _cc0(id: String, p: Vector2, yaw: float, h: float, blocker := 0.0, w := 0.0, tint := Color(1.0, 0.97, 0.92)) -> void:
	_piece(PH + "%s/%s.gltf" % [id, id], Vector3(p.x, 0, p.y), yaw, w, h, tint, 0.025)
	if blocker > 0.0:
		_blockers.append({"c": p, "r": blocker})
	_dressing_count += 1


## Goods round a stall: a crate and a basket at one side, a bucket at the other, a jug on the counter.
func _cc0_stall(pos: Vector3, yaw: float, idx: int) -> void:
	var rot := Basis(Vector3.UP, deg_to_rad(yaw))
	var side := 1.0 if idx % 2 == 0 else -1.0
	var crate := pos + rot * Vector3(side * 1.75, 0, 0.1)
	var basket := pos + rot * Vector3(side * 1.75, 0, 0.95)
	var bucket := pos + rot * Vector3(-side * 1.75, 0, 0.5)
	_cc0("wooden_crate_01" if idx % 2 == 0 else "wooden_crate_02", Vector2(crate.x, crate.z), yaw + 8.0, 0.55, 0.5)
	_cc0("wicker_basket_02", Vector2(basket.x, basket.z), yaw, 0.4)
	_cc0("wooden_bucket_01", Vector2(bucket.x, bucket.z), yaw, 0.42, 0.35)
	var jug := pos + rot * Vector3(0.0, 1.0, 0.7)
	_piece(PH + "jug_01/jug_01.gltf", jug, yaw, 0.0, 0.3, Color(1.0, 0.97, 0.92), 0.02)


## A barrel, crate, bucket and basket cluster in place of the plain barrels.
func _cc0_cluster(p: Vector2, rng: RandomNumberGenerator) -> void:
	var names := ["wine_barrel_01", "wooden_crate_01", "wooden_crate_02", "wooden_bucket_01", "wicker_basket_02", "wine_barrel_01"]
	var heights := {"wine_barrel_01": 1.0, "wooden_crate_01": 0.6, "wooden_crate_02": 0.55, "wooden_bucket_01": 0.45, "wicker_basket_02": 0.45}
	for i in rng.randi_range(2, 4):
		var q := p + Vector2(rng.randf_range(-1.1, 1.1), rng.randf_range(-1.1, 1.1))
		var nm: String = names[rng.randi() % names.size()]
		_cc0(nm, q, rng.randf() * 360.0, float(heights[nm]), 0.55)


## Benches, stools, planter boxes, clay pots and lanterns round the square, clear of the streets.
func _cc0_square(steps: Array[Callable], c: Vector2, r: float, dirs: Array[float], rng: RandomNumberGenerator) -> void:
	var n := 12
	for i in n:
		var a := TAU * (i + 0.5) / n
		var blocked := false
		for da: float in dirs:
			if absf(angle_difference(a, da)) < 0.3:
				blocked = true
		if blocked:
			continue
		var dir := Vector2(cos(a), sin(a))
		var yaw := rad_to_deg(atan2(-dir.x, -dir.y))  # faces the middle
		var kind := i % 4
		var at := c + dir * (r - 0.9)
		steps.append(func() -> void: _cc0_spot(kind, at, dir, yaw))


func _cc0_spot(kind: int, at: Vector2, dir: Vector2, yaw: float) -> void:
	var side := Vector2(-dir.y, dir.x)
	if kind == 0:
		_cc0("painted_wooden_bench", at, yaw, 0.0, 0.9, 1.7)
	elif kind == 1:
		_cc0("planter_box_01", at, yaw, 0.0, 0.8, 1.5)
		_cc0("planter_pot_clay", at - dir * 1.2, yaw, 0.7, 0.4)
	elif kind == 2:
		_cc0("painted_wooden_table", at, yaw, 0.75, 0.7)
		_cc0("painted_wooden_stool", at - dir * 0.9, yaw, 0.5, 0.3)
		_cc0("painted_wooden_stool", at + side * 0.9, yaw, 0.5, 0.3)
	else:
		_cc0("wooden_lantern_01", at, yaw, 0.6, 0.3)
		_cc0("vintage_oil_lamp", at + side * 0.8, yaw, 0.45, 0.2)


func _square_theme(steps: Array[Callable], def: Dictionary, dirs: Array[float], rng: RandomNumberGenerator) -> void:
	var sq: Dictionary = def["sq"]
	var sq_id := String(sq.get("id", ""))
	var c: Vector2 = def["c"]
	var r: float = def["r"]
	var crowd: Array = sq.get("crowd", town_kit.street_crowd)
	if crowd.is_empty():
		crowd = town_kit.street_crowd
	var stall_n := int(sq.get("stalls", 0))
	var stall_r := r - float(sq.get("stall_inset", 5.0))
	var quests: Dictionary = sq.get("quest_stalls", {})
	var stories: Dictionary = sq.get("story_stalls", {})  # stall index -> story NPC id (lines/story_3d.txt)
	for i in stall_n:
		var a: float = TAU * (i + 0.3) / stall_n
		var blocked := false
		for da: float in dirs:
			if absf(angle_difference(a, da)) < 0.32:
				blocked = true
		if blocked:
			continue
		var p := c + Vector2(cos(a), sin(a)) * stall_r
		var bark: String = town_kit.stall_bark(i)
		var q: String = quests.get(str(i), "")
		var story_id: String = stories.get(str(i), "")
		var gi: int = i
		steps.append(func() -> void: _stall_at(p, c, bark, gi, q, story_id, sq_id))
	# barrel and crate clusters
	for i in int(sq.get("barrels", 5 if r >= 15.0 else 2)):
		var a := rng.randf() * TAU
		var p2 := c + Vector2(cos(a), sin(a)) * (r - 2.2)
		var blocked2 := false
		for da2: float in dirs:
			if absf(angle_difference(a, da2)) < 0.3:
				blocked2 = true
		if blocked2:
			continue
		var seed_ := rng.randi()
		if _in_door_house(sq, c, p2, 1.9):   # a heap of them is that wide
			continue
		steps.append(func() -> void:
			var rr := RandomNumberGenerator.new()
			rr.seed = seed_
			if cc0_props and String(sq.get("name", "")) == "Market Square":
				_cc0_cluster(p2, rr)
			else:
				_barrels(p2, rr))
	# strollers
	var n_stroll := int(sq.get("strollers", 4))
	var s_min := float(sq.get("stroll_min", 3.0))
	var s_edge := float(sq.get("stroll_edge", 8.0))
	for i in n_stroll:
		var a3 := rng.randf() * TAU
		var rad := rng.randf_range(s_min, maxf(r - s_edge, s_min + 0.5))
		var p3 := c + Vector2(cos(a3), sin(a3)) * rad
		var bark2: String = "" if crowd.is_empty() else crowd[i % crowd.size()]
		var kind := 0
		if i % 5 == 3:
			kind = 1
		elif i % 7 == 6:
			kind = 2
		var slot_i: int = i
		steps.append(func() -> void: _stroller(p3, bark2, _rng, kind, slot_i, sq_id))
	if cc0_props and String(sq.get("name", "")) == "Market Square":
		_cc0_square(steps, c, r, dirs, rng)
	var spots_key := String(layout.get("spots_key", ""))
	if spots_key != "":
		for sp: Dictionary in MinigameSpots.spots():
			var at: Array = sp.get(spots_key, [])
			var home := String(sp.get("square", ""))  # a host standing outside its square's rim names the square
			if at.size() == 2 and (home == sq_id if home != "" else c.distance_to(Vector2(at[0], at[1])) < r):
				var spd: Dictionary = sp
				steps.append(func() -> void: _minigame_spot(spd, spots_key))
	for item: Dictionary in sq.get("place", []):
		var it: Dictionary = item
		if it["t"] == "awning_maze":
			var seed2 := rng.randi()
			steps.append(func() -> void: _awning_maze(c, r, seed2))
		else:
			var seed3 := hash(str(it.get("at", [])) + String(it["t"]))
			steps.append(func() -> void: _place(it, c, seed3))
	for what: Array in NewModels.EXTRAS.get(sq_id, []) + Pokes.PLACES.get(sq_id, []):   # last, when everything it must keep clear of is there
		steps.append(func() -> void: _extra(what, c, r, dirs, sq_id))
	if TownLandmarks.has(sq_id):
		steps.append(func() -> void: TownLandmarks.build(self, sq_id, c, r, dirs))


func _place_path(it: Dictionary) -> String:
	var path: String = it["path"]
	if path.begins_with("res://"):
		return path
	return (FW + path) if it.get("kit", false) else (C + path)


## One placement from the layout, at its offset `at` from the square's centre `c`.
func _place(it: Dictionary, c: Vector2, seed_: int) -> void:
	_spot_body = null
	# "when": "<checks>" (QuestLog checks joined with +): a placement only the story brings in, such as the toad in the courtyard
	for chk in String(it.get("when", "")).split("+", false):
		if not QuestLog.passes(chk.strip_edges()):
			return
	var off := _v2(it["at"]) if it.has("at") else Vector2.ZERO
	var p := c + off
	var pos := Vector3(p.x, 0, p.y)
	var yaw := float(it.get("yaw", 0.0))
	_note_sight(_sight_kind(it), p)
	match String(it["t"]):
		"fountain":
			var n0 := get_child_count()
			var b0 := _blockers.size()
			_build_fountain()
			for i in range(n0, get_child_count()):
				var ch := get_child(i) as Node3D
				if ch != null:
					ch.position += Vector3(p.x, 0, p.y)
			for i in range(b0, _blockers.size()):
				_blockers[i]["c"] += p
		"creature":
			var tex: Texture2D = load(C + String(it["skin"])) as Texture2D if it.has("skin") else null
			var h := float(it.get("h", 1.2))
			var body := _creature(_place_path(it), pos, yaw, h, tex, _place_tint(it), float(it.get("line", 0.02)))
			var blk := {}
			if float(it.get("block", 0.6)) > 0.0:
				blk = {"c": p, "r": float(it.get("block", 0.6))}
				_blockers.append(blk)
			_spot_body = body
			# "wander": metres from its spot (0 stays put). Default: a person with a bark or a story strolls a little.
			var wr := float(it.get("wander", (STORY_STROLL_RADIUS if it.has("story") else STROLL_RADIUS) if (it.has("bark") or it.has("story")) else 0.0))
			if it.has("bark") and not it.has("story"):
				var entry := {"pos": pos, "bark": it["bark"], "who": "villager", "body": body}
				NpcWander.register(entry, body, blk, wr, seed_)
				_chunk_npc_list.append(entry)
			elif it.has("story"):
				_wander_for_story = {"node": body, "blocker": blk, "radius": wr, "seed": seed_}
		"kit":
			# A creature from the kit (KitCreature) rather than a baked one, so it can have swirl eyes: a hypnotised villager
			# (THE-203). "swirl": true shows the swirls until Pip's fart wakes it (Story3D.wake); a woken one stays woken.
			var kc := KitCreature.new()
			kc.creature = String(it.get("creature", "frog"))
			kc.skin = String(it.get("skin", ""))
			kc.height = float(it.get("h", 1.0))
			kc.hue_turn = float(it.get("hue", 0.0))
			kc.action = String(it.get("action", "idle"))
			kc.walking = true
			var sid := String(it.get("story", ""))
			kc.swirl_eyes = bool(it.get("swirl", false)) and not (sid != "" and GameState.get_npc_flag(sid, "woken") == true)
			kc.position = pos + Vector3(0, float(it.get("y", 0.0)), 0)   # up on something
			kc.rotation_degrees.y = yaw
			kc.scale = Vector3.ONE * KIT_WORLD_SCALE
			kc.instrument = String(it.get("plays", "none"))
			if float(it.get("y", 0.0)) < 0.1:
				kc.set_meta("on_ground", true)
			add_child(kc)   # everything set before this: a change after it builds the whole body a second time
			_spot_body = kc
			var blks: Array[Dictionary] = []
			if float(it.get("block", 0.6)) > 0.0:
				blks.append({"c": p, "r": float(it.get("block", 0.6))})
			if bool(it.get("swirl", false)):
				_kit_node = kc
				_kit_party = []
				# "party": the ones who stand with them and wake with them, each with its own "at" from the leader (VisitorGroups)
				for one: Dictionary in it.get("party", []):
					var mate := KitCreature.new()
					mate.creature = String(one.get("creature", "frog"))
					mate.skin = String(one.get("skin", ""))
					mate.height = float(one.get("h", 1.0))
					mate.hue_turn = float(one.get("hue", 0.0))
					mate.action = "idle_2"
					mate.walking = true
					mate.swirl_eyes = kc.swirl_eyes
					var q := p + _v2(one["at"])
					mate.position = Vector3(q.x, 0, q.y)
					mate.rotation_degrees.y = float(one.get("yaw", yaw))
					mate.scale = Vector3.ONE * KIT_WORLD_SCALE
					mate.set_meta("on_ground", true)
					add_child(mate)
					_kit_party.append(mate)
					blks.append({"c": q, "r": 0.5})
				_kit_blockers = blks
			_blockers.append_array(blks)
		"piece":
			# "y": metres off the ground. With a "story" it is a thing to find: QuestGuide hides it once <id>_found is set.
			var piece := _piece(_place_path(it), pos + Vector3(0, float(it.get("y", 0.0)), 0), yaw, float(it.get("w", 0.0)), float(it.get("h", 0.0)), Color.WHITE, float(it.get("hull", 0.025)))
			if it.has("story"):
				piece.set_meta("story", String(it["story"]))
				piece.add_to_group(QuestGuide.PICKUPS)
			if float(it.get("block", 0.0)) > 0.0:
				_blockers.append({"c": p, "r": float(it["block"])})
		"drying_frame":
			_drying_frame(pos, yaw)
			_blockers.append({"c": p, "r": float(it.get("block", 0.7))})
		"door":
			if RoomHost.opens(String(it["text"])):   # a door with no room behind it isn't built
				_door(String(it["text"]), pos, String(it["interior"]), yaw)
		"marker":
			_marker(String(it["text"]), pos, String(it.get("kind", "sign")), "", "", it.has("sign"))
			if it.has("sign"):
				var board := VillageSign.build(self, String(it["sign"]))
				board.position = pos
				board.rotation.y = deg_to_rad(yaw)
				for q: Array in VillageSign.POSTS[it["sign"]]:
					_blockers.append({"c": p + Vector2(q[0], q[1]).rotated(-deg_to_rad(yaw)), "r": float(q[2])})
		"pond":
			var rr := float(it.get("r", 3.0))
			var w := _cyl(rr * 2.0, 0.08, _mat(6, Color("5ea8cf"), Color("a7dbf0")), pos + Vector3(0, 0.02, 0), null, false, 32)
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			VillageWater.dress(w, rr)
			var lip := _shape(DistrictGate.kerb(rr, KERB_WIDE, KERB_HIGH), _mat(0, Color("a8a294")), pos, 0.0, null, true, 0.03)
			lip.name = "PondLip"
			_blockers.append({"c": p, "r": rr + KERB_WIDE, "word": "pond"})
		"shape":
			var n1 := get_child_count()
			var b1 := _blockers.size()
			_board_shape(it, pos, yaw)
			if float(it.get("block", 1.0)) <= 0.0:   # a thing to find, gone once found: nothing left to bump into
				_blockers.resize(b1)
			if it.has("story"):
				for i in range(n1, get_child_count()):
					get_child(i).set_meta("story", String(it["story"]))
					get_child(i).add_to_group(QuestGuide.PICKUPS)
		"building":
			# a board block big enough to be a building: the nearest house model, its front toward the way in
			var w := float(it["w"])
			var path := town_kit.building_houses[2 if w >= 9.0 else (1 if w >= 6.0 else 0)]
			_piece(path, pos, yaw, w, 0.0, Color(1.0, 0.97, 0.92), 0.04)
			_blockers.append({"c": p, "hx": w / 2.0 + 0.4, "hz": w / 2.0 + 0.4, "yaw": yaw})
		"prop":
			_prop_word(String(it["word"]), p, c, yaw, seed_)
		"wisp":
			# The drifting light that leads to the bluebells (THE-245).
			_wisp(pos, seed_)
		"glade":
			# The bluebell glade (THE-245): bluebells, a ring of trees and the woman in the light.
			_glade(pos, p, float(it.get("r", 7.0)), it.get("gaps", []), seed_)
		"music_stand":
			MusicStand.attach(self, pos, yaw)   # Fennick's, for the pot that rings and the carved Mothrag
			_blockers.append({"c": p, "r": 0.35})
		"stall":
			# a stall set down by hand, away from the ring of them: "kind" is its place in the kit's `stall_barks` (the rope seller's, THE-224)
			_stall_at(p, c, town_kit.stall_bark(int(it["kind"])), int(it["kind"]), "", String(it.get("story", "")), _square_under(p))
			return   # its keeper is the one with the story
		"tale":   # what her answers to Nanny Thrupp's story leave here (TaleMarks)
			TaleMarks.attach(self, String(it["what"]), pos, yaw)
			if String(it["what"]) == "plinth":   # the rest are only in the way once they are there
				_blockers.append({"c": p, "r": float(it.get("block", 1.3))})
		"rope_stake":
			RopeWalk.stake(self, pos)
			_blockers.append({"c": p, "r": 0.3})
		"puddle":
			RopeWalk.puddle(self, pos, float(it.get("r", 1.6)), seed_)
		"muddy_rec":
			# Monarch's Rec (THE-301): the mud, its ping pong tables and the two who play there
			_rec = MonarchsRec.new()
			_rec.position = pos
			add_child(_rec)
			_rec.setup(self, p, seed_)
		"bin":
			# a rubbish bin Pip can search once with Talk (BinSearch; the id comes from where it stands)
			var can := _piece(FW + "furniture/trashcan.glb", pos, yaw, 0.0, 1.0, Color(0.5, 0.56, 0.58), 0.03)
			can.scale = Vector3(1.4, 1.0, 1.4)   # room for somebody (BinDweller)
			_blockers.append({"c": p, "r": 0.6})
			var bin_id := BinSearch.PREFIX + "%d_%d" % [roundi(p.x * 2.0), roundi(p.y * 2.0)]
			_story_spot(bin_id, it, p, c)
			_chunk_npc_list[-1]["bin"] = can   # for whoever lives in it (BinDweller)
			if BinDweller.is_home(bin_id):
				BinDweller.put_sign.call_deferred(can, Vector3(c.x - p.x, 0.0, c.y - p.y).normalized())
	if it.has("story"):
		_story_spot(String(it["story"]), it, p, c)
	_dressing_count += 1


## The drifting light, listed as somebody who walks so that NpcTurns can fly it on to its next spot.
func _wisp(pos_flat: Vector3, seed_: int) -> void:
	var light := DriftLight.new()
	light.set_meta("noshift", true)   # already on the ground: the square would lift it a second time
	light.position = Vector3(pos_flat.x, _ground_y(pos_flat.x, pos_flat.z), pos_flat.z)
	add_child(light)
	_wander_for_story = {"node": light, "blocker": {}, "radius": 1.0, "seed": seed_}


## THE-245: bluebells with somebody in the middle (BluebellGlade), and a ring of trees that shares their centre. `gaps`
## (degrees) are the ways in. Pip can't get close: a blocker keeps him a few steps away.
func _glade(pos_flat: Vector3, p: Vector2, r: float, gaps: Array, seed_: int) -> void:
	var glade := BluebellGlade.new()
	glade.set_meta("noshift", true)   # already on the ground: the square would lift it a second time
	add_child(glade)
	glade.setup(self, Vector3(pos_flat.x, _ground_y(pos_flat.x, pos_flat.z), pos_flat.z), r, seed_)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	const TREES := 16
	for k in TREES:
		var ang := (k + 0.5) * 360.0 / TREES
		if gaps.any(func(g: float) -> bool: return absf(angle_difference(deg_to_rad(ang), deg_to_rad(g))) < deg_to_rad(24.0)):
			continue
		var tp := p + Vector2.from_angle(deg_to_rad(ang)) * (r + 2.6 + (k % 2) * 1.6)
		glade.trees.append(_piece(FW + "town/tree-high-round.glb", Vector3(tp.x, 0, tp.y), rng.randf() * 360.0, 0.0, rng.randf_range(5.5, 8.5), Color.WHITE, 0.025))
		_blockers.append({"c": tp, "r": 1.0})
	_blockers.append({"c": p, "r": 2.4})


## A creature placement's `tint`: [r, g, b] times its own colours; over 1 brightens a dark one.
func _place_tint(it: Dictionary) -> Color:
	var t: Array = it.get("tint", [1.0, 1.0, 1.0])
	return Color(float(t[0]), float(t[1]), float(t[2]))


## Any placement with a "story" key (a villager, a sign, a stone to read) becomes a story NPC: Talk beside it plays its
## entry in lines/story_3d.txt (Story3D). Pip stands on the side facing the square's centre to talk, or at `stand` from it.
func _story_spot(id: String, it: Dictionary, p: Vector2, c: Vector2) -> void:
	var reach := 1.5
	if it.has("size"):
		var size: Array = it["size"]
		reach = maxf(float(size[0]), float(size[1])) * 0.5 + 1.0
	var to_c := (c - p).normalized() if c.distance_to(p) > 0.1 else Vector2(0, 1)
	var stand := p + to_c * reach
	if it.has("stand"):   # tucked in somewhere: the hand file says which side is open
		stand = p + Vector2(float(it["stand"][0]), float(it["stand"][1]))
	var entry := {"pos": Vector3(p.x, 0, p.y), "story": id, "who": String(it["t"]),
			"stand": Vector3(stand.x, 0, stand.y), "reach": reach}
	if _spot_body != null:
		entry["body"] = _spot_body
		_spot_body = null
	if _kit_node != null:
		entry["swirl_node"] = _kit_node  # a hypnotised villager: the farts wake it (let_fart)
		entry["party"] = _kit_party
		entry["group_blockers"] = _kit_blockers
		if it.get("joins", false):
			entry["joins"] = true   # dances once woken
		_kit_node = null
	if not _wander_for_story.is_empty():
		NpcWander.register(entry, _wander_for_story["node"], _wander_for_story["blocker"], float(_wander_for_story["radius"]), int(_wander_for_story["seed"]))
		_wander_for_story = {}
	_chunk_npc_list.append(entry)


## A board blockout shape (block, cyl or roof), drawn as a plain toon shape.
func _board_shape(it: Dictionary, pos: Vector3, yaw: float) -> void:
	var size: Array = it["size"]
	var w := float(size[0])
	var d := float(size[1])
	var h := float(size[2])
	var y := float(it.get("y", 0.0))
	var col := Color(String(it.get("col", "b08a60")))
	var mat := _mat(0, col)
	var base := pos + Vector3(0, y, 0)
	var stand := Bandstand.of(Vector2(pos.x, pos.z))   # drawn whole with its block; its poles and roof are in that
	var fresh := NewModels.shape_at(Vector2(pos.x, pos.z))
	var drawn := not fresh.is_empty()
	if drawn:
		_fresh_shape(fresh, base, yaw)
	else:
		drawn = DressedShapes.build(self, _square_under(Vector2(pos.x, pos.z)), String(it["shape"]), Vector3(w, d, h), base, yaw)
	match String(it["shape"]):
		"block":
			if drawn:
				pass
			elif stand.is_empty():
				_box(Vector3(w, h, d), mat, base, yaw)
			else:
				Bandstand.build(self, stand, Vector3(w, d, h), base, yaw)
			if y < 1.2 and h > 0.15:
				_blockers.append({"c": Vector2(pos.x, pos.z), "hx": w / 2.0 + 0.3, "hz": d / 2.0 + 0.3, "yaw": yaw, "top": h + 0.3 if stand.is_empty() else HOUSE_TOP})
		"cyl":
			if stand.is_empty() and not drawn:
				_cyl(w, h, mat, base, null, true, 18)
			if y < 1.2:
				_blockers.append({"c": Vector2(pos.x, pos.z), "r": w / 2.0 + 0.3, "wide": w / 2.0 + 0.7, "top": h})
		"roof" when stand.is_empty():
			var mi := _shape(_frustum(w, d, w, 0.15, h), mat, base, yaw)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## The square whose ground p is on, or "".
func _square_under(p: Vector2) -> String:
	for id: String in squares:
		if p.distance_to(squares[id]["c"]) < float(squares[id]["r"]):
			return id
	return ""


## Draws what has taken a board shape's place (NewModels.SHAPES), once however many shapes it stands for.
func _fresh_shape(what: Dictionary, base: Vector3, yaw: float) -> void:
	var mark := "fresh_%s_%s" % [what["id"], what["at"]]
	for n in get_tree().get_nodes_in_group(NewModels.GROUP):
		if n.get_meta("mark", "") == mark and not n.is_queued_for_deletion():
			return
	var middle: Vector2 = what["at"]
	var rot := Basis(Vector3.UP, deg_to_rad(yaw))
	for part: Dictionary in what["parts"]:
		var file := NewModels.path(part.get("model", what["id"]))
		if file == "":
			continue
		var at := Vector3(middle.x, base.y, middle.y) + rot * (part.get("off", Vector3.ZERO) as Vector3)
		var node := _piece(file, at, yaw, part.get("wide", 0.0), part.get("tall", 0.0), Color.WHITE, 0.035, part.get("emit", 0.0))
		node.set_meta("mark", mark)
		_note_new(node, part.get("model", what["id"]))
	if what.has("solid"):
		_blockers.append({"c": middle, "r": what["solid"]})


## A new thing for a square (NewModels.EXTRAS), on the free ground nearest to where it was wanted. It faces the middle.
func _extra(what: Array, c: Vector2, r: float, dirs: Array[float], square := "") -> void:
	var file := NewModels.path(what[0])
	if file == "" and what[0] != "nest" and what[0] != "statue" and not Pokes.KINDS.has(what[0]):
		return
	var room: float = what[4]
	for i in 72:
		var turn := deg_to_rad(float(what[1]) + 15.0 * ceilf((i % 24) / 2.0) * (1.0 if i % 2 == 0 else -1.0))
		var out: float = r * (float(what[2]) + float([0.0, 0.12, -0.12][i / 24]))
		var p := c + Vector2.from_angle(turn) * out
		if dirs.any(func(d: float) -> bool: return absf(angle_difference(turn, d)) * out < room + 2.2):
			continue   # in the way of a road
		if not _room_for(p, room):
			continue
		var to_c := (c - p).normalized()
		var stand := p + to_c * (room + 0.9)
		var spot := {"pos": Vector3(p.x, 0.0, p.y), "reach": room + 0.9, "stand": Vector3(stand.x, 0.0, stand.y)}
		if what[0] == "nest":   # the goslings' (GoslingNest)
			spot.merge({"story": GoslingNest.ID, "who": "nest", "talker": GoslingNest.attach(self, spot["pos"], atan2(to_c.x, to_c.y))})
			_chunk_npc_list.append(spot)
			_blockers.append({"c": p, "r": room})
			return
		if what[0] == "statue":   # who only stands there while he's watched (ShyStatue)
			spot.merge({"story": ShyStatue.ID, "who": "statue", "talker": ShyStatue.attach(self, spot["pos"], atan2(to_c.x, to_c.y))})
			_chunk_npc_list.append(spot)
			_blockers.append({"c": p, "r": room})
			return
		if Pokes.KINDS.has(what[0]):   # something silly to poke (THE-334)
			var poke := Pokes.attach(self, what[0], square, spot["pos"], atan2(to_c.x, to_c.y))
			spot.merge({"story": poke.id, "who": "poke", "talker": poke})
			_chunk_npc_list.append(spot)
			_blockers.append({"c": p, "r": room})
			return
		var fit: Dictionary = what[3]
		var piece := _piece(file, Vector3(p.x, 0, p.y), rad_to_deg(atan2(c.x - p.x, c.y - p.y)), fit.get("wide", 0.0), fit.get("tall", 0.0), Color.WHITE, 0.03,
				0.6 if what[0] == "float_lantern" else 0.0)
		_note_new(piece, what[0])
		_blockers.append({"c": p, "r": room, "word": String(what[0])})
		_dressing_count += 1
		if Pokes.ON_MODEL.has(what[0]):
			var on := Pokes.attach(self, Pokes.ON_MODEL[what[0]], square, spot["pos"], atan2(to_c.x, to_c.y), piece)
			spot.merge({"story": on.id, "who": "poke", "talker": on})
			_chunk_npc_list.append(spot)
		if what[0] == "well":
			var well := WishingWell.attach(self, square, spot["pos"], atan2(to_c.x, to_c.y))
			spot.merge({"story": well.id, "who": "well", "talker": well})
			_chunk_npc_list.append(spot)
		return


## Lets the look tool (tools/new_models/look.gd) find one of the new things.
func _note_new(node: Node3D, id: String) -> void:
	node.set_meta("new_model", id)
	node.add_to_group(NewModels.GROUP)


## Whether nothing stands within `room` metres of p, and nobody needs to stand there to be talked to.
func _room_for(p: Vector2, room: float) -> bool:
	for b: Dictionary in _blockers:
		var size: float = b["r"] if b.has("r") else Vector2(b["hx"], b["hz"]).length()
		if p.distance_to(b["c"]) < size + room + 0.7:
			return false
	for n: Dictionary in _chunk_npc_list:
		for key: String in ["pos", "stand"]:
			if n.has(key) and p.distance_to(Vector2(n[key].x, n[key].z)) < room + 1.6:
				return false
	return true


## A wooden frame on two feet with a skin's worth of space in it and the thongs that hold a skin taut (the drum skin on the
## Drying Frames, LPR-14). The skin is a "piece" of its own in the middle, so the frame stays when Pip takes it.
func _drying_frame(pos: Vector3, yaw: float) -> void:
	const HALF := 0.78     # from the middle to a post
	const LOW := 0.4       # the bottom rail
	const HIGH := 1.84     # and the top one
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw
	add_child(holder)
	var wood := _mat(7, Color("8a6240"))
	var dark := _mat(7, Color("6b4a30"))
	var thong := _mat(0, Color("e2cda0"))
	for side: float in [-1.0, 1.0]:
		_cyl(0.11, HIGH + 0.24, wood, Vector3(side * HALF, 0.0, 0.0), holder, true, 10)
		_box(Vector3(0.12, 0.1, 0.9), dark, Vector3(side * HALF, 0.0, 0.0), 0.0, holder)
	for y: float in [LOW, HIGH]:
		var rail := _cyl(0.09, HALF * 2.0 + 0.36, wood, Vector3(0.0, y, 0.0), holder, true, 10)
		rail.rotation.z = PI / 2.0
		rail.position = Vector3(0.0, y, 0.0)
	# thongs run in from the frame to the rim of the skin
	var mid := Vector3(0.0, (LOW + HIGH) / 2.0, 0.0)
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var dir := Vector3(cos(a), sin(a), 0.0)
		var far := minf(HALF / maxf(absf(dir.x), 0.01), (HIGH - LOW) / 2.0 / maxf(absf(dir.y), 0.01))
		var near := 0.46
		var cord := _cyl(0.028, far - near, thong, Vector3.ZERO, holder, false, 6)
		cord.rotation.z = a - PI / 2.0
		cord.position = mid + dir * (near + far) / 2.0


## A board prop word (stall, bench, tree, rock ...) as a kit piece or a simple shape.
func _prop_word(word: String, p: Vector2, c: Vector2, yaw: float, seed_: int) -> void:
	var pos := Vector3(p.x, 0, p.y)
	var wood := _mat(7, Color("8a6240"))
	match word:
		"tree":
			_tree(p, seed_ % 3, 5.0 + float(seed_ % 30) / 10.0)
		"oak":
			_piece(T + "tree-high-round.glb", pos, yaw, 0.0, 9.0, Color.WHITE.lerp(Color(0.95, 1.0, 0.5), 0.6), 0.06)
			_blockers.append({"c": p, "r": 1.6})
		"bush":
			_piece(T + "hedge.glb", pos, yaw, 2.2, 0.0, Color.WHITE, 0.03)
			_blockers.append({"c": p, "r": 0.9, "word": "bush"})
		"rock":
			var stone := NewModels.path("rock_mossy")
			if stone != "":
				_piece(stone, pos, yaw + float(seed_ % 360), 2.2 + float(absi(seed_) % 5) * 0.12, 0.0, Color.WHITE, 0.03)
			else:
				var sm := SphereMesh.new()
				sm.radius = 0.75
				sm.height = 1.0
				sm.radial_segments = 7
				sm.rings = 4
				_shape(sm, _mat(0, Color("9a968c")), pos + Vector3(0, 0.3, 0), yaw)
			_blockers.append({"c": p, "r": 0.8})
		"barrel", "crate":
			var rr := RandomNumberGenerator.new()
			rr.seed = seed_
			_barrels(p, rr)
		"bench":
			var seat := NewModels.path("bench")
			var front := yaw   # which way whoever sits on it looks
			if seat != "":
				# its back to the outside of the square, whichever way round the map has it
				var face := Vector2(sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw)))
				front = yaw if face.dot(c - p) >= 0.0 else yaw + 180.0
				_piece(seat, pos, front, 2.0, 0.0, Color.WHITE, 0.025)
			else:
				_box(Vector3(1.7, 0.12, 0.5), wood, pos + Vector3(0, 0.42, 0), yaw)
				_box(Vector3(1.6, 0.42, 0.4), _mat(7, Color("6e4c32")), pos, yaw)
			_blockers.append({"c": p, "hx": 1.0, "hz": 0.45, "yaw": yaw, "top": 0.6 if seat == "" else 1.2, "word": "bench", "front": front})
		"fence", "lowwall":
			_piece(T + "fence.glb", pos, yaw, 3.5, 0.0, Color(0.85, 0.7, 0.55) if word == "fence" else Color(0.75, 0.75, 0.72), 0.03)
			_blockers.append({"c": p, "r": 1.3, "word": word, "front": yaw})
		"sign":
			_box(Vector3(0.14, 1.6, 0.14), wood, pos, yaw)
			_box(Vector3(1.1, 0.6, 0.08), _mat(7, Color("c9a46a")), pos + Vector3(0, 1.2, 0), yaw)
			_blockers.append({"c": p, "r": 0.4})
		"well":
			_cyl(1.6, 0.9, _mat(1, Color("bdb29c"), Color("968c7a")), pos, null, true, 16)
			_cyl(1.2, 0.05, _mat(6, Color("3f6f8a"), Color("7fb0c8")), pos + Vector3(0, 0.85, 0), null, false, 16)
			_blockers.append({"c": p, "r": 1.0})
		"fountain":
			_piece(T + "fountain-round.glb", pos, yaw, 4.0, 0.0, Color.WHITE, 0.03)
			_blockers.append({"c": p, "r": 2.2})
		"pond":
			var bath := NewModels.path("foot_bath") if c.distance_to(NewModels.FOOT_BATH) < 1.0 else ""
			if bath != "":
				_piece(bath, pos, yaw, 6.4, 0.0, Color.WHITE, 0.03)
				_blockers.append({"c": p, "r": 2.8 + KERB_WIDE})
			else:
				_place({"t": "pond", "r": 2.8}, p, 0)
		"log":
			_box(Vector3(2.4, 0.55, 0.55), wood, pos, yaw)
			_blockers.append({"c": p, "hx": 1.3, "hz": 0.4, "yaw": yaw, "top": 1.5})
		"mushroom":
			_cyl(0.3, 0.8, _mat(0, Color("efe6d0")), pos, null, true, 10)
			var cap := SphereMesh.new()
			cap.radius = 0.5
			cap.height = 0.5
			cap.radial_segments = 10
			cap.rings = 4
			_shape(cap, _mat(0, Color("c8423a")), pos + Vector3(0, 0.85, 0))
			_blockers.append({"c": p, "r": 0.5})
		"stump":
			_piece(C + "props/dead_stump.glb", pos, yaw, 0.0, 0.9, Color.WHITE, 0.03)
			_blockers.append({"c": p, "r": 0.7})
		"heap":
			_shape(_frustum(2.4, 2.4, 0.6, 0.6, 1.1), _mat(3, DIRT_A, DIRT_B), pos, yaw)
			_blockers.append({"c": p, "r": 1.2})
		"stilt", "pillar":
			_piece(T + "pillar-wood.glb", pos, yaw, 0.0, 3.0, Color.WHITE, 0.03)
			_blockers.append({"c": p, "r": 0.4})
		"arch":
			var gate := NewModels.path("festival_arch")
			var rot := Basis(Vector3.UP, deg_to_rad(yaw))
			for sx in [-1.7, 1.7]:
				var q: Vector3 = pos + rot * Vector3(sx, 0, 0)
				if gate == "":
					_box(Vector3(0.4, 3.4, 0.4), _mat(0, Color("a02a22")), q, yaw)
				_blockers.append({"c": Vector2(q.x, q.z), "r": 0.5})
			if gate == "":
				_box(Vector3(4.2, 0.4, 0.5), _mat(0, Color("a02a22")), pos + Vector3(0, 3.2, 0), yaw)
			else:
				_piece(gate, pos, yaw, 5.0, 0.0, Color.WHITE, 0.03)
		"house", "hut", "barn", "shopfront":
			_house_glb(town_kit.houses[seed_ % town_kit.houses.size()], p, c, 6.5, _in_free_district(p))
		"lamp":
			_lamp(pos)


func _street_theme(steps: Array[Callable], def: Dictionary, dir: Vector2, perp: Vector2, len_: float, rng: RandomNumberGenerator) -> void:
	var a: Vector2 = def["a"]
	var st: Dictionary = def["st"]
	var lane: bool = st.get("lane", false)
	var crowd: Array = town_kit.street_crowd
	var gap := 9.0 if not lane else 30.0
	var n := int(len_ / gap)
	for i in n:
		var p := a + dir * (6.0 + i * gap + rng.randf_range(-2, 2)) + perp * rng.randf_range(-3.0, 3.0)
		var bark: String = "" if crowd.is_empty() else crowd[i % crowd.size()]
		var kind := 1 if i % 4 == 2 else 0
		var slot_i: int = i
		var st_id := "st:" + String(st.get("id", ""))   # streets have no square: a routine works around where the villager stands
		steps.append(func() -> void: _stroller(p, bark, _rng, kind, slot_i, st_id))
	if not lane:
		for i in int(len_ / 16.0):
			var p2 := a + dir * (10.0 + i * 16.0) + perp * (street_half - 1.2) * (1.0 if i % 2 == 0 else -1.0)
			var seed_ := rng.randi()
			steps.append(func() -> void:
				var rr := RandomNumberGenerator.new()
				rr.seed = seed_
				_barrels(p2, rr))
		# a stall or two on the wider streets
		if len_ > 40.0:
			var p3 := a + dir * (len_ * 0.5) + perp * (street_half - 1.6)
			var b3: String = town_kit.stall_bark(hash(def["id"]))
			steps.append(func() -> void: _stall_at(p3, p3 - perp * 6.0, b3, 1))
	if def["gate"] != "" and st.has("gate"):
		var g: Vector2 = st["gate"]
		var gname: String = def["gate"]
		var to: String = st.get("exit_to", "")
		steps.append(func() -> void: _gate(g, dir, gname, to, String(st.get("exit_needs", "")), String(st.get("exit_shut", "")),
				String(st.get("district", "")) if to == "" else String(layout.get("region", "")).capitalize()))
	# A signpost at each end of a street that crosses into another district, naming where it leads (THE-233).
	var link: Dictionary = world_map.link_for_street(String(st.get("id", ""))) if world_map != null else {}
	if not link.is_empty() and len_ > SIGN_OFFSET * 3.0:
		var at_a := a + dir * SIGN_OFFSET
		var at_b := a + dir * (len_ - SIGN_OFFSET)
		var name_a := String(link["at_a"])
		var name_b := String(link["at_b"])
		if not _gate_near(at_a):
			steps.append(func() -> void: _gate_sign(at_a, dir, name_a))
		if not _gate_near(at_b):
			steps.append(func() -> void: _gate_sign(at_b, dir, name_b))


## A gate says where it leads itself: no signpost within sight of one.
func _gate_near(p: Vector2) -> bool:
	for st: Dictionary in streets:
		if st.has("gate") and (st["gate"] as Vector2).distance_to(p) < 14.0:
			return true
	return false


func _gate(p: Vector2, dir: Vector2, label: String, exit_to := "", needs := "", shut := "", home := "") -> void:
	var perp := Vector2(-dir.y, dir.x)
	var half := street_half - 0.8
	for s in [-1.0, 1.0]:
		_blockers.append({"c": p + perp * s * half, "r": 0.9})
	# "South gate: Organ Courtyard (Back Lane)" reads "Organ Courtyard" on the board
	var gate := DistrictGate.arch(self, half, label.get_slice(": ", label.get_slice_count(": ") - 1).get_slice(" (", 0), home)
	gate.name = "Gate"
	gate.position = Vector3(p.x, 0, p.y)
	gate.rotation.y = atan2(dir.x, dir.y)
	add_child(gate)
	if exit_to != "":
		# the way out of the region: the road stops here; Talk to leave
		var bar_at := p + dir * 2.2
		_box(Vector3(street_half * 2.0, 1.0, 0.4), _mat(7, Color("8a6240")), Vector3(bar_at.x, 0, bar_at.y), rad_to_deg(atan2(-perp.y, perp.x)))
		_marker(label, Vector3(p.x, 0, p.y), "exit", "", exit_to)
		_chunk_marker_list[-1]["exit_needs"] = needs   # shut until these checks pass; Talk plays `exit_shut` till then
		_chunk_marker_list[-1]["exit_shut"] = shut
	else:
		# nothing to press here, so no ring on the road (a violet one read as a door, THE-285): the board says where it leads
		_chunk_marker_list.append({"text": label, "pos": Vector3(p.x, 0, p.y), "kind": "gate", "interior": "", "exit_to": ""})


## A signpost on the edge of a street, a board that names the district ahead, readable from both ways along the road.
## It stands clear of the walking line (a small blocker), so it never narrows the way. THE-233.
const SIGN_OFFSET := 5.5


func _gate_sign(p: Vector2, dir: Vector2, text: String) -> void:
	var perp := Vector2(-dir.y, dir.x)
	var q := p + perp * (street_half - 2.6)   # clear of the lamps, which stand near the kerb
	for e: float in [-1.0, 1.0]:   # a post at each end of the board, so none stands in front of the words
		_blockers.append({"c": q + perp * e * 1.95, "r": 0.4})
	var board := DistrictGate.signpost(self, text)
	board.name = "GateSign"
	board.position = Vector3(q.x, 0, q.y)
	board.rotation.y = atan2(dir.x, dir.y)
	add_child(board)


func _awning_maze(c: Vector2, r: float, seed_: int) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = seed_
	for i in 9:
		var a := rr.randf() * TAU
		var rad := rr.randf_range(4.0, r - 5.0)
		var p := c + Vector2(cos(a), sin(a)) * rad
		var yaw := rr.randf() * 360.0
		_market_stall(Vector3(p.x, 0, p.y), yaw, i, Color(0.9, 0.85, 1.0))
		_blockers.append({"c": p, "r": 1.45})
		_dressing_count += 1
	for i in 6:
		var a2 := rr.randf() * TAU
		var p2 := c + Vector2(cos(a2), sin(a2)) * rr.randf_range(5.0, r - 4.0)
		_piece(T + "fence.glb", Vector3(p2.x, 0, p2.y), rr.randf() * 180.0, 4.0, 0.0, Color(0.85, 0.7, 0.55), 0.03)
		_blockers.append({"c": p2, "r": 1.3})
		_dressing_count += 1


func _scatter_outside(steps: Array[Callable], def: Dictionary, rng: RandomNumberGenerator) -> void:
	var trees := [T + "tree-high-round.glb", T + "tree.glb", T + "tree-crooked.glb"]
	var n := 16 if def["kind"] == "square" else 10
	for i in n:
		var p: Vector2
		if def["kind"] == "square":
			var c: Vector2 = def["c"]
			var a := rng.randf() * TAU
			p = c + Vector2(cos(a), sin(a)) * (float(def["r"]) + rng.randf_range(11.0, 26.0))
		else:
			var a2: Vector2 = def["a"]
			var b2: Vector2 = def["b"]
			var d := (b2 - a2).normalized()
			var pp := Vector2(-d.y, d.x)
			p = a2 + d * rng.randf_range(0.0, a2.distance_to(b2)) + pp * rng.randf_range(15.0, 26.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		if _inside_other(p, def["id"], 12.0):
			continue
		var path: String = trees[rng.randi() % trees.size()]
		var tint := Color.WHITE.lerp(Color(0.95, 1.0, 0.5), 0.6 + rng.randf() * 0.4)
		var h := rng.randf_range(4.5, 8.0)
		var yaw := rng.randf() * 360.0
		if _terrain != null and _terrain_pond_at(p, 0.0):
			continue
		steps.append(func() -> void:
			_piece(path, Vector3(p.x, 0, p.y), yaw, 0.0, h, tint, 0.06)
			_dressing_count += 1)


# --- Movement, streaming tick, barks, camera ------------------------------------------------------------------

func _free(p: Vector2, from := Vector2.INF) -> bool:
	return not _blocked(p, 0.0, {}, from) and _walkable_ground(p)


## Does anything standing now reach `p`? Always the same answer as looking at every one of `_active_blockers`.
func _blocked(p: Vector2, margin := 0.0, own := {}, from := Vector2.INF) -> bool:
	if not is_same(_grids_for, _active_blockers):   # a check put its own list in
		return BlockerGrid.any_at(_active_blockers, p, margin, own, from)
	for g in _grids:
		if g.hit(p, margin, own, from):
			return true
	return false


## Can a wandering NPC stand at p? Open ground, clear of every blocker but its own (with a body's width to spare) and of Pip.
func _npc_free(p: Vector2, own: Dictionary) -> bool:
	if _pip != null and p.distance_to(Vector2(_pip.position.x, _pip.position.z)) < 1.0:
		return false
	return not _blocked(p, 0.4, own) and _walkable_ground(p)


## Whether he and Firefly may chat as they go (RoadChat): he is on the move, and nothing else has his attention.
func free_to_chat() -> bool:
	return _pip != null and _cam_follow and not _story.busy and not _interior_open and not _int_busy and not _greeting \
			and not debug_frozen and _fart_t <= 0.0 and place_game == null and cam_scene.is_empty() and _race.is_empty() \
			and not _in_zone(_carry, Vector2(_pip.position.x, _pip.position.z)) and not murk_fight.fighting and not _story.cinema.holds_pip()


## Whether one of their chats is up over their heads now.
func road_chatting() -> bool:
	return _firefly != null and _firefly.chat.talking()


## What he and Firefly could remark on (RoadChat, `near:` in lines/road_chat.txt): every kind of thing the builder has
## stood somewhere, by where it stands. The places never move, so what has been built once is remembered.
const SIGHT_M := {"house": 9.0, "building": 9.0, "pond": 8.0, "fountain": 8.0, "awning_maze": 9.0}   # how near counts; SIGHT_NEAR for the rest
const SIGHT_NEAR := 5.0
const FARTED_S := 14.0     # how long a fart is news
var _sights := {}          # kind -> Array[Vector2]
var _farted_at := -INF     # _road_t when he last let one off
var _road_t := 0.0
var _stood := 0.0          # seconds he has stood still
var _stood_at := Vector3.ZERO


static func _sight_kind(it: Dictionary) -> String:
	match String(it["t"]):
		"prop":
			return String(it["word"])
		"creature":
			var who := String(it.get("path", "")).get_slice("/", 0)
			return "" if who == "tadpole" else who   # they are hiding
		"kit":
			return ""   # swirl-eyed: Mistle's quest, nothing to chat about
		"piece":
			return "cart" if String(it.get("path", "")).contains("cart") or String(it.get("path", "")).contains("barrow") else ""
		"wisp", "glade", "shape", "marker":
			return ""
	return String(it["t"])


func _note_sight(kind: String, p: Vector2) -> void:
	if kind == "":
		return
	var all: Array = _sights.get_or_add(kind, [])
	if not all.has(p):
		all.append(p)


## Everything a chat's `near:` can ask for that is true just now: kinds of thing beside him, and what he is up to.
func things_near() -> Array[String]:
	var at := Vector2(_pip.position.x, _pip.position.z)
	var out: Array[String] = []
	for kind: String in _sights:
		var m := float(SIGHT_M.get(kind, SIGHT_NEAR))
		if (_sights[kind] as Array).any(func(q: Vector2) -> bool: return at.distance_to(q) < m):
			out.append(kind)
	for l: Variant in _lamp_lights:
		if is_instance_valid(l) and (l as Node3D).global_position.distance_to(_pip.position) < 5.5:
			out.append("lamp")
			break
	for lake: Dictionary in lakes:
		if at.distance_to(lake["c"]) < float(lake["r"]) + 12.0:
			out.append("lake")
	if place_name() == "" and _ground_kind() == "grass":
		out.append("grass")
	if _pip.position.y > 6.0:
		out.append("high")
	if _stood > 4.0:
		out.append("still")
	if _road_t - _farted_at < FARTED_S:
		out.append("farted")
	return out


## Whether the post-runner is running off along the road with Pip after her (RoadChat shouts).
func chasing() -> bool:
	if _map_hud == null or _map_hud.turns == null:
		return false
	return _map_hud.turns.after_letter(Vector2(_pip.position.x, _pip.position.z))


func light_now() -> String:
	return _light_name


func _note_pip(delta: float) -> void:
	_road_t += delta
	_stood = _stood + delta if _pip.position.distance_to(_stood_at) < 0.02 else 0.0
	_stood_at = _pip.position


## Left alone in town he sits, lies back and keeps a leaf in the air (PipRester), once he has stood about a while. The first
## step, press or word gets him up.
const REST_PATIENCE := 5.0
const REST_CLOSER := 0.5     # the camera comes in this near, as a share of where it was, while he lies there
var _rest_close := 0.0
var _rester: PipRester


func _rest_tick(delta: float) -> void:
	var idle := not _pip_moving and _pip_anim.current_animation == "pip_idle" and _crate == null and _barrow == null \
			and not _auto and not creeping and free_to_chat() and not Poke.lively()
	if idle or not _rester.is_up():
		_rester.tick(idle, delta)
	_rest_close = move_toward(_rest_close, smoothstep(0.0, 1.0, _rester.pose.lie), delta * (0.22 if idle else 1.2))


func someone_speaks() -> bool:
	return _bark3d.visible or Poke.on_air()


## The name of the square Pip is in, "" between squares.
func place_name() -> String:
	var at := Vector2(_pip.position.x, _pip.position.z)
	for sq: Dictionary in squares.values():
		if at.distance_to(sq["c"]) <= float(sq["r"]):
			return String(sq.get("name", ""))
	return ""


## The deep mud of Monarch's Rec while its square is built, else null.
var _rec: MonarchsRec


func _mud_slow(p: Vector2) -> float:
	return _rec.slow_at(p) if is_instance_valid(_rec) else 1.0


const BOARDED: Array[String] = ["Boardwalk", "Duckboard", "Bridge", "Landing", "Lantern Launch", "Balcony"]


## What Pip's feet are on, for their sound (PipSounds.GROUNDS), as RoadGround paints it.
func _ground_kind(at := Vector2(_pip.position.x, _pip.position.z)) -> String:
	if is_instance_valid(_rec) and _rec.is_mud(at):
		return "mud"
	for sq: Dictionary in squares.values():
		if at.distance_to(sq["c"]) <= float(sq["r"]) and BOARDED.any(func(w: String) -> bool: return String(sq["name"]).contains(w)):
			return "boards"
	if _road_floor.stone_dist(at) <= 0.0:
		return "stone"
	if _road_floor.earth_dist(at) <= 0.0:
		return "dirt"
	return "water" if _terrain != null and VillageWater.wet_at(self, at) else "grass"


var _sprint: Sprint
var _cam_help := CamFollow.new()
var _xray := true

const SLIDES: Array[float] = [15.0, 30.0, 45.0, 60.0, 75.0]   ## degrees either way, tried in turn


func _step_pip(dir: Vector2, delta: float) -> void:
	var moving := dir.length() > 0.1
	var bumped := false
	var speed := 0.0
	if moving:
		if _run and creeping:
			_run_refused()
		var boost := _sprint.step(true, delta, not creeping and _carry.is_empty() and _barrow == null and race_left <= 0.0 and not (_story != null and _story.busy))
		var pace := WALK_SPEED * OrganHush.PACE if creeping else (RUN_SPEED if _run or boost > 1.0 else WALK_SPEED)
		pace *= boost
		speed = pace * speed_scale * _carry_speed * _blob_slow(Vector2(_pip.position.x, _pip.position.z)) * _mud_slow(Vector2(_pip.position.x, _pip.position.z))
		var step := Vector3(dir.x, 0, dir.y).normalized() * speed * delta
		var was := _pip.position
		for axis in [Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:
			var np: Vector3 = _pip.position + axis
			if _free(Vector2(np.x, np.z), Vector2(_pip.position.x, _pip.position.z)):
				_pip.position = np
			elif axis.length() > 0.0001:
				bumped = true
		if bumped and Vector2(_pip.position.x - was.x, _pip.position.z - was.z).length() < step.length() * 0.1:
			_slide_pip(step)
		var face := atan2(dir.x, dir.y)
		_pip.rotation.y = lerp_angle(_pip.rotation.y, face, minf(1.0, delta * 12.0))
	if not moving:
		_sprint.step(false, delta)
	var gy := stand_y(_pip.position.x, _pip.position.z)
	_pip.position.y = lerpf(_pip.position.y, gy, minf(1.0, delta * 14.0))
	var ground := _ground_kind()
	pip_sounds.walk_tick(_pip_anim, moving, ground)
	_voice_tick(delta, moving, ground)
	carry_tick(delta, moving, _run, bumped)
	_offer_assist()
	race_tick(delta, Vector2(_pip.position.x, _pip.position.z))
	if _barrow_tick(delta, moving):
		return
	speed /= _pip.scale.x
	var gait: Array = ["pip_creep", PipLoops.pace("pip_creep", speed)] if creeping else PipLoops.gait(speed, _run or _sprint.on)
	if moving != _pip_moving or (moving and gait[0] != _gait):
		_pip_moving = moving
		_gait = gait[0]
		if _pip_anim != null:
			_pip_anim.play(_gait if moving else "pip_idle")
			_pip_anim.speed_scale = 1.0
	if moving and _pip_anim != null:
		_pip_anim.speed_scale = gait[1]


## Stopped dead, as on the corner of a house that stands at an angle: he slips past on whichever side is nearest to where he's
## heading, slower the more he has to turn. A wall met square on still stops him.
func _slide_pip(step: Vector3) -> void:
	var from := Vector2(_pip.position.x, _pip.position.z)
	for deg: float in SLIDES:
		for turn: float in [deg, -deg]:
			var way := Vector2(step.x, step.z).rotated(deg_to_rad(turn)) * cos(deg_to_rad(deg))
			if _free(from + way, from):
				_pip.position += Vector3(way.x, 0.0, way.y)
				return


## A place that wants him on tiptoe sets this (the Organ's courtyard, OrganHush): no running, and the creeping walk.
var creeping := false
var _gait := ""


## He tried to run where he has to creep.
func _run_refused() -> void:
	pass


func _physics_process(delta: float) -> void:
	if backdrop or _pip == null or (place_game != null and place_game.game != null and place_game.game.drives_pip()) \
			or (_story != null and _story.cinema.holds_pip()):
		return
	if debug_frozen:
		_step_pip(Vector2.ZERO, delta)
		return
	var dir := _auto_dir
	if _interior_open or _int_busy:
		dir = Vector2.ZERO
	elif _story != null and _story.busy:
		PipFace.keep_still()
		dir = _story.drive  # a cutscene walks Pip; a conversation holds him still
	elif _fart_t > 0.0 or _greeting:
		dir = Vector2.ZERO  # a fart holds him still
	elif not _auto:
		# "up" is away from the camera: turn the stick by the camera's yaw
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down").rotated(-_cam_yaw)
	_step_pip(dir, delta)


# --- Carrying something that must not be dropped or heard (THE-202, tiptoe past the Organ) -------------------------
# Data: `== carry <id>` blocks in lines/story_3d.txt. While the block's `when:` checks pass Pip carries a crate. Inside any
# `zone:` (x,z,radius) he moves at `speed` times his pace, and a run or a bump fills a noise meter. A full meter fails the
# walk (he is put back at `back:`, the story box `fail:` plays); reaching `goal:` sets the flag `sets:`.

const NOISE_RUN := 0.5      ## per second, running inside a zone
const NOISE_BUMP := 0.15    ## per bump (a step blocked by something), at most one a quarter second
const NOISE_DECAY := 0.25   ## per second, always
# Easy mode and skip for the carry and the race (MinigameAssist).
const EASY_NOISE := 0.5     ## of the noise a run or a bump makes
const EASY_RACE_TIME := 1.5 ## of the clock
const OFFER_AFTER := 2      ## fails before the card is offered
var _offer: Dictionary = {}  # the block to offer easy mode or a skip for, once its fail box is closed
var _carry_speed := 1.0
var _carry: Dictionary = {}
var noise := 0.0
var carry_fails := 0
var _bump_cool := 0.0
var _crate: MeshInstance3D
var _noise_bar: ProgressBar


## The `carry` block that applies now (its checks pass and its goal flag isn't set), or {}.
func _active_carry() -> Dictionary:
	if _story == null:
		return {}
	for blk: Dictionary in _story.carries():
		var ok := true
		for chk in String(blk.get("when", "")).split("+", false):
			if not QuestLog.passes(chk.strip_edges()):
				ok = false
		if ok:
			return blk
	return {}


func _in_zone(blk: Dictionary, at: Vector2) -> bool:
	for z in String(blk.get("zone", "")).split("|", false):
		var f := z.split(",")
		if f.size() >= 3 and at.distance_to(Vector2(float(f[0]), float(f[1]))) <= float(f[2]):
			return true
	return false


## Called every physics step with what Pip did. Probes call it directly with made-up steps.
func carry_tick(delta: float, moving: bool, running: bool, bumped: bool) -> void:
	var blk := _active_carry()
	if blk.is_empty():
		if not _carry.is_empty():
			_carry = {}
			_carry_speed = 1.0
			noise = 0.0
			_show_crate(false)
		return
	_carry = blk
	_show_crate(true)
	var at := Vector2(_pip.position.x, _pip.position.z)
	if _in_zone(blk, at) and blk.has("needs") and not QuestLog.passes(String(blk["needs"])):
		_carry_shut(blk)
		return
	_carry_speed = float(blk.get("speed", 0.6)) if _in_zone(blk, at) else 1.0
	_bump_cool = maxf(_bump_cool - delta, 0.0)
	if _in_zone(blk, at):
		var loud := EASY_NOISE if MinigameAssist.easy() else 1.0
		if moving and running:
			noise += NOISE_RUN * loud * delta
		if bumped and _bump_cool <= 0.0:
			noise += NOISE_BUMP * loud
			_bump_cool = 0.25
	noise = clampf(noise - NOISE_DECAY * delta, 0.0, 1.2)
	_update_noise_bar(_in_zone(blk, at))
	var goal := String(blk.get("goal", "")).split(",")
	if goal.size() >= 3 and at.distance_to(Vector2(float(goal[0]), float(goal[1]))) <= float(goal[2]):
		GameState.set_flag(String(blk.get("sets", "")))
		noise = 0.0
		return
	if noise >= 1.0:
		_carry_fail(blk)


## He has gone round the long way, past what the walk `needs:` first: sent to `turn_back:`, and `shut:` says why.
func _carry_shut(blk: Dictionary) -> void:
	var to := String(blk.get("turn_back", "")).split(",")
	if to.size() >= 2:
		_pip.position = Vector3(float(to[0]), stand_y(float(to[0]), float(to[1])), float(to[1]))
		_cam_focus = _pip.position + Vector3(0, 1.0, 0)
	if blk.has("shut") and not _story.busy:
		_story.say(String(blk["shut"]))


func _carry_fail(blk: Dictionary) -> void:
	carry_fails += 1
	if carry_fails >= OFFER_AFTER:
		_offer = blk
	noise = 0.0
	var back := String(blk.get("back", "")).split(",")
	if back.size() >= 2:
		_pip.position = Vector3(float(back[0]), stand_y(float(back[0]), float(back[1])), float(back[1]))
	if String(blk.get("fail", "")) != "" and not _story.busy:
		_story.say(String(blk["fail"]))


## After a couple of fails, once the fail box is closed: try again, easy mode, or skip the whole thing.
func _offer_assist() -> void:
	if _offer.is_empty() or _story == null or _story.busy:
		return
	var blk := _offer
	_offer = {}
	MinigameAssist.open(get_tree(), "Stuck?", "Try again", "Skip this bit", skip_set_piece.bind(blk))


## Sets the block's goal flag, with whatever finishing it pays, as if Pip had done it.
func skip_set_piece(blk: Dictionary) -> void:
	var done := String(blk.get("sets", ""))
	if blk.has("begin"):
		GameState.set_flag(String(blk["begin"]), false)
	GameState.set_flag(done)
	Story3D.apply_on_set(blk, done)
	noise = 0.0


func _show_crate(on: bool) -> void:
	if on and _crate == null:
		_crate = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.9, 1.3, 1.5)  # Pip's own units: he is scaled 0.26 and stands about 4.4 high
		_crate.mesh = bm
		_crate.material_override = _mat(0, Color("a9794a"))
		_crate.position = Vector3(0, 4.9, 0)
		_pip.add_child(_crate)
	elif not on and _crate != null:
		_crate.queue_free()
		_crate = null
		_update_noise_bar(false)


func _update_noise_bar(show: bool) -> void:
	if _noise_bar == null:
		var layer := CanvasLayer.new()
		layer.layer = 11
		add_child(layer)
		_noise_bar = ProgressBar.new()
		_noise_bar.min_value = 0.0
		_noise_bar.max_value = 1.0
		_noise_bar.custom_minimum_size = Vector2(320, 22)
		_noise_bar.position = Vector2(20, 48)
		_noise_bar.show_percentage = false
		layer.add_child(_noise_bar)
		var lbl := Label.new()
		lbl.text = "Shhh: noise"
		lbl.position = Vector2(26, 46)
		lbl.add_theme_color_override("font_outline_color", Color.BLACK)
		lbl.add_theme_constant_override("outline_size", 6)
		_noise_bar.add_child(lbl)
	_noise_bar.visible = show
	_noise_bar.value = clampf(noise, 0.0, 1.0)


# --- A timed race round checkpoints (THE-204, the festival barrow race) ------------------------------------------------
# Data: `== race <id>` blocks in lines/story_3d.txt: `begin:` the flag the starter's talk sets, `sets:` the flag finishing
# sets, `time:` seconds, `check:` x,z,r | x,z,r ... (in order) and `finish:` x,z,r. The clock runs only while no box is open.
# `route:` and `gates:` bring rivals, gates and chevrons (BarrowRace), and `win_first:` is said when he is home before them all.
# `first_sets:` is the flag for that, and until it is set `again:` starts another go, with no more pay for finishing, which ends
# in `win_again:` or `first_again:`.
# `push: barrow` has Pip push the wheelbarrow for as long as the race is on (PipBarrow).

var _race: Dictionary = {}
var race_left := 0.0
var race_next := 0
var race_fails := 0
var _race_label: Label
var _race_run: WorldPrompt   ## "(X) Run!" under the race's words, until he does
var _race_show: BarrowRace
var _race_music := false   # the race has its own track on


## Called every physics step. Probes call it directly with made-up steps.
func race_tick(delta: float, at: Vector2) -> void:
	var blk: Dictionary = {}
	for b: Dictionary in _story.races():
		if GameState.get_flag(String(b.get("begin", ""))) == true and GameState.get_flag(String(b.get("sets", ""))) != true:
			blk = b
		elif _is_rematch(b):
			blk = b
	if blk.is_empty():
		if not _race.is_empty():
			_race = {}
			race_left = 0.0
		_end_race_show()
		if _race_label != null:
			_race_label.visible = false
			_race_run.visible = false
		return
	if _race.is_empty() or _race != blk:
		_race = blk
		race_left = float(blk.get("time", 60.0)) * (EASY_RACE_TIME if MinigameAssist.easy() else 1.0)
		race_next = 0
		_end_race_show()
		if blk.has("route"):
			_race_show = BarrowRace.new()
			add_child(_race_show)
			_race_show.setup(self, blk)
			_race_music = _story.cinema.play_own("race", INF)
	if _story.busy:
		return
	race_left -= delta
	if _race_show != null:
		_race_show.step(delta, at, race_next)
	var checks := String(blk.get("check", "")).split("|", false)
	if race_next < checks.size():
		var f := checks[race_next].split(",")
		if at.distance_to(Vector2(float(f[0]), float(f[1]))) <= float(f[2]):
			race_next += 1
	else:
		var g := String(blk.get("finish", "")).split(",")
		if at.distance_to(Vector2(float(g[0]), float(g[1]))) <= float(g[2]):
			var rematch := _is_rematch(blk)
			if rematch:
				GameState.set_flag(String(blk["again"]), false)
			else:
				GameState.set_flag(String(blk["sets"]))
				Story3D.apply_on_set(blk, String(blk["sets"]))
			_update_race_label(false)
			_race = {}
			var first := _race_show != null and _race_show.place() == 1
			if first and blk.has("first_sets"):
				GameState.set_flag(String(blk["first_sets"]))
				Story3D.apply_on_set(blk, String(blk["first_sets"]))
			_end_race_show()
			_story.cinema.run("fireworks", PackedStringArray(["4", "%s,%s" % [g[0], g[1]], "up=11", "spread=9"]))
			if rematch:
				_story.say(String(blk.get("first_again" if first else "win_again", "")))
			else:
				_story.say(String(blk.get("win_first" if first and blk.has("win_first") else "win", "")))
			return
	if race_left <= 0.0:
		if _is_rematch(blk):   # he has finished it once: nothing to skip
			GameState.set_flag(String(blk["again"]), false)
		else:
			race_fails += 1
			if race_fails >= OFFER_AFTER:
				_offer = blk
			GameState.set_flag(String(blk["begin"]), false)
		_race = {}
		_end_race_show()
		_update_race_label(false)
		_story.say(String(blk.get("lose", "")))
		return
	_update_race_label(true, checks.size())


## Another go at a race he has finished but not won is on.
func _is_rematch(blk: Dictionary) -> bool:
	return blk.has("again") and GameState.get_flag(String(blk["again"])) == true \
			and GameState.get_flag(String(blk["sets"])) == true and GameState.get_flag(String(blk["first_sets"])) != true


func _end_race_show() -> void:
	if _race_show != null:
		_race_show.finish()
		_race_show = null
	if _race_music:
		_race_music = false
		_story.cinema.drop_music()


func _update_race_label(show: bool, n_checks := 0) -> void:
	if _race_label == null:
		var layer := CanvasLayer.new()
		layer.layer = 11
		add_child(layer)
		_race_label = Label.new()
		_race_label.position = Vector2(20, 80)
		_race_label.add_theme_font_size_override("font_size", 30)
		_race_label.add_theme_color_override("font_color", Color("ffe9a8"))
		_race_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_race_label.add_theme_constant_override("outline_size", 6)
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0.09, 0.08, 0.2, 0.78)
		back.set_corner_radius_all(10)
		back.set_content_margin_all(12)
		_race_label.add_theme_stylebox_override("normal", back)
		layer.add_child(_race_label)
		_race_run = WorldPrompt.new()
		_race_run.say("{run_toggle} Run!")
		layer.add_child(_race_run)
	_race_label.visible = show
	_race_run.visible = show and not _run
	if show:
		_race_label.text = "Barrow race: %d s   checkpoint %d of %d" % [ceili(race_left), mini(race_next + 1, n_checks + 1), n_checks + 1]
		if _race_show != null:
			var to := _race_show.names[race_next].strip_edges() if race_next < _race_show.names.size() else ""
			var left := ceili(race_left)
			_race_label.text = "%s of %d     %d:%02d\nNext: %s" % [BarrowRace.ordinal(_race_show.place()), BarrowRace.RIVALS.size() + 1,
					floori(left / 60.0), left % 60, to]
		_race_run.position = _race_label.position + Vector2(0.0, _race_label.get_combined_minimum_size().y + 8.0)


var _barrow: PipBarrow


## A race block with `push: barrow` puts the wheelbarrow in Pip's hands while its clock is set, and his loops become the
## barrow's (PipBarrow). True while he has it. A fart takes his hands off it for as long as it lasts.
func _barrow_tick(delta: float, moving: bool) -> bool:
	var want := String(_race.get("push", "")) == "barrow" and not _interior_open
	if want and _barrow == null and _pip_anim != null:
		_barrow = PipBarrow.give(_pip, _pip_anim)
		_creature_tint(_barrow, null, 0.012)
	elif not want and _barrow != null:
		_barrow.put_down()
		_barrow = null
		_pip_moving = false
	if _barrow == null:
		return false
	if _fart_t > 0.0:
		return true
	var speed := (RUN_SPEED if _run else WALK_SPEED) * speed_scale * _carry_speed if moving else 0.0
	var wheel := _pip.position + _pip.basis.z.normalized() * PipBarrow.axle_ahead() * _pip.scale.x
	_barrow.tick(delta, speed, _run, stand_y(wheel.x, wheel.z) - _pip.position.y)
	return true


## The story can hold the day clock (`time:` on the current chapter, lines/story.txt): dusk for the festival, night for the
## murk. When the held time changes, the light follows; when the hold ends, back to day. A debug light change is left alone.
func _sync_story_light() -> void:
	var held := StorySpine.held_time()
	if held == _held_light:
		return
	var before := _held_light
	_held_light = held
	if held != "" and LIGHTS.has(held):
		_apply_light(held)
	elif held == "" and before != "":
		_apply_light("day")


var _held_light := ""


## How far through the day the light has got (0 morning, 1 golden). It creeps after StorySpine.day_progress().
var _day := DayClock.NOON
const DAY_SECONDS := 60.0   ## a whole morning-to-golden at this pace, so a main quest's step takes about 20 s
const DAY_JUMP := 0.5       ## further than this is a chapter jump, not a quest: go straight there


func _light_values(name_: String) -> Dictionary:
	return DayClock.look(LIGHTS, _day) if name_ == "day" else super._light_values(name_)


## Pip's toon shader is unshaded and told where the sun is: by day he is lit from the side it is on, and in every other
## light from where he always was.
func _put_light(l: Dictionary) -> void:
	super._put_light(l)
	if _pip == null:
		return
	var from: Vector3 = l["pos"] if _light_name == "day" else LIGHTS["day"]["pos"]
	for mi: MeshInstance3D in _pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m != null and m.shader == PIP_TOON:
				m.set_shader_parameter("light_dir", -from.normalized())


## Moves the daylight on toward where the story has got to (THE-289). Only plain "day" creeps: a held chapter, a cutscene's
## light, a game's stage or a debug pick is left alone, and the light catches up when it is over.
func _creep_day(delta: float) -> void:
	var want := StorySpine.day_progress()
	if is_equal_approx(_day, want) or _light_name != "day" or _held_light != "" or _story.busy or place_game != null:
		return
	_day = want if absf(want - _day) > DAY_JUMP else move_toward(_day, want, delta / DAY_SECONDS)
	_put_light(_light_values("day"))


## What he has to say for himself after one (only now and then: the fart is the main event).
func _host_fart_noise(size: float) -> void:
	await get_tree().create_timer(0.7).timeout
	if not _react.just_caught():
		_react.fart_words("fart_big" if size > 1.0 else "fart", 0.5, 6.0)


var _ran := 0.0        # seconds of running since he last stood still
var _idle_for := 0.0      # seconds since he last moved
var _was_ground := ""


## His noises on foot: a splash into water, puffing after a long run, and something to himself when left standing.
func _voice_tick(delta: float, moving: bool, ground: String) -> void:
	if _story.busy:
		_ran = 0.0
		_idle_for = 0.0
		return
	if moving and ground == "water" and _was_ground != "water":
		PipVoice.now(self, ["move_splash"], 0.8, 20.0)
	_was_ground = ground if moving else _was_ground
	if moving:
		_idle_for = 0.0
		_ran = _ran + delta if _run else 0.0
		return
	if _ran > 8.0:
		PipVoice.now(self, ["move_pant"], 1.0, 30.0, -6.0)
	_ran = 0.0
	_idle_for += delta
	if _idle_for > 30.0:
		_idle_for = 0.0
		PipVoice.now(self, ["feel_hum", "feel_sigh"], 0.8, 60.0, -6.0)


## Pip lets one off (the `fart` action, or a cutscene's `fart` step): the clip plays, a green puff rolls out behind him,
## and any swirl-eyed villager within FART_RANGE wakes (Story3D.wake). Hypnotised villagers are the ones whose placement
## carries "swirl": true. Returns when he is free again. THE-203.
## `size` is how big beside the everyday one: more for a held button (TownFart).
func let_fart(size := 1.0) -> void:
	if _fart_t > 0.0 or _pip == null:
		return
	_fart_t = FART_HOLD
	_farted_at = _road_t
	farts_let += 1
	fart_size = size
	if _pip_anim != null and _pip_anim.has_animation("pip_fart"):
		_pip_anim.get_animation("pip_fart").loop_mode = Animation.LOOP_NONE
		_pip_anim.speed_scale = 1.0
		_pip_anim.play("pip_fart")
		_pip_moving = false   # or stopping for it would put him straight back to standing, and he'd never squat
	await get_tree().create_timer(FART_RELEASE).timeout
	if _pip == null:
		return
	_fart_puff(size)
	pip_sounds.fart(size)
	_host_fart_noise(size)
	Feel.rumble(&"fart", minf(0.55 * size, 1.0))
	var pp := Vector2(_pip.position.x, _pip.position.z)
	var woken: Array[String] = []
	for n: Dictionary in _active_npcs:
		if n.has("swirl_node") and is_instance_valid(n["swirl_node"]) and not n.has("juggled") and not woken.has(n["story"]) \
				and VisitorGroups.distance(n, pp) <= FART_RANGE * size \
				and GameState.get_npc_flag(n["story"], "woken") != true:
			woken.append(n["story"])
	if not _story.busy and not murk_fight.farted(pp):   # in a cutscene everybody has their part to play
		_react.fart(pp, woken, size)
	await get_tree().create_timer(maxf(FART_HOLD - FART_RELEASE, 0.1)).timeout
	_fart_t = 0.0
	if _pip_anim != null:
		_pip_anim.play("pip_idle")
		_pip_moving = false
	for id in woken:
		await _story.wake(id)


## Pip says hello to someone with something to tell him, and then they tell him.
func _greet_and_talk(id: String) -> void:
	for n: Dictionary in _active_npcs:
		if n.get("story", "") == id:
			var hold := _react.greet(n)
			if hold > 0.0:
				_greeting = true
				await get_tree().create_timer(hold).timeout
				_greeting = false
			break
	await _story.talk(id)
	if is_inside_tree() and not _starting and place_game == null:
		for sp: Dictionary in _active_spots:   # "off you go", and off he goes
			if String((sp["spot"] as Dictionary).get("sent_by", "")) == id and MinigameSpots.is_open(sp["spot"]):
				_try_start_minigame(sp)
				return


## The cloud behind Pip (FluidFartCloud), or with that off a green puff that swells and fades.
func _fart_puff(size := 1.0) -> void:
	var fwd := Vector3(sin(_pip.rotation.y), 0.0, cos(_pip.rotation.y))
	if FluidFartCloud.enabled:
		_fart_cloud.let_go(_pip.position, fwd, size)
		return
	var puff := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	puff.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.85, 0.3, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material_override = mat
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.position = _pip.position - fwd * 0.45 + Vector3(0, 0.45, 0)
	add_child(puff)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(puff, "scale", Vector3.ONE * 5.0 * size, 1.2).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 1.2)
	tw.chain().tween_callback(puff.queue_free)


## A swirl-eyed villager has woken: their swirls go (Story3D.wake calls this).
func wake_visual(id: String) -> void:
	for n: Dictionary in _active_npcs:
		if n.get("story", "") == id and n.has("swirl_node") and is_instance_valid(n["swirl_node"]):
			visitor_groups.wake(n)


## How many swirl-eyed villagers stand within `r` metres of `at` and are still asleep (Mistle flickers for these).
func swirled_near(at: Vector2, r: float) -> int:
	var k := 0
	for n: Dictionary in _active_npcs:
		if n.has("swirl_node") and is_instance_valid(n["swirl_node"]) and GameState.get_npc_flag(n["story"], "woken") != true \
				and at.distance_to(Vector2(n["pos"].x, n["pos"].z)) <= r:
			k += 1
	return k


func _process(delta: float) -> void:
	_tuft_stream()
	if not _grids.is_empty():
		_grid_turn = (_grid_turn + 1) % _grids.size()
		_grids[_grid_turn].check_some(20)
	if _pip == null:
		return
	if slice_ms > SLICE_MS:
		_tuft_hurry()
	if backdrop:
		_backdrop_tick(delta)
		return
	if Input.is_action_just_pressed("run_toggle") and not debug_frozen:
		_run = not _run
	_town_fart.tick(delta, not debug_frozen and not _interior_open and not _int_busy and not _story.busy and _fart_t <= 0.0 and not _greeting)
	_creep_day(delta)
	_stream_timer += delta
	if _stream_timer > 0.2:
		_autosave_tick(_stream_timer)
		district_music.tick(self, squares, streets, Vector2(_pip.position.x, _pip.position.z), _stream_timer)
		_stream_timer = 0.0
		_sync_story_light()
		_update_stream()
		_sync_far_tier()
		_update_hud()
		if not _interior_open and not _int_busy:
			if debug_frozen or not _story.check_link():
				_story.check_triggers(Vector2(_pip.position.x, _pip.position.z))
	if not _interior_open and not _int_busy and _story.can_talk() and Input.is_action_just_pressed("talk") and not debug_frozen \
			and not _greeting and PauseMenu.closed_frame != Engine.get_process_frames():
		var ppm := Vector2(_pip.position.x, _pip.position.z)
		var story_npc := _story_npc_near()
		var way := _way_near()
		var taken := story_npc != "" or not _spot_near().is_empty()   # a door, a way out or a game to play comes before a hello
		if story_npc != "":
			_greet_and_talk(story_npc)
		if story_npc == "" and not way.is_empty():  # a person or a sign to read wins over a door
			if way["interior"] != "":
				taken = true
				_cut_interior(way)
			elif not _leaving:
				taken = true
				if exit_is_open(way):
					_leave_region(way)
				else:
					_story.say(String(way.get("exit_shut", "")))
		if not taken:
			_react.hello_near(ppm)
	npc_wander.tick(self, _active_npcs, Vector2(_pip.position.x, _pip.position.z), delta,
			_interior_open or _int_busy or _story.busy or debug_frozen)
	if place_game == null or not place_game.staged:  # a stage keeps the villagers out of sight, and still
		_routines.tick(delta, Vector2(_pip.position.x, _pip.position.z), _story.busy or _interior_open or _int_busy)
	stall_keepers.tick(_active_npcs, _routines, Vector2(_pip.position.x, _pip.position.z),
			Vector2(_cam.global_position.x, _cam.global_position.z) if _cam != null else Vector2(INF, INF), delta)
	_ambience.tick(delta, Vector2(_pip.position.x, _pip.position.z), _story.busy or _interior_open or _int_busy)
	_note_pip(delta)
	_rest_tick(delta)
	_update_barks()
	_update_spots()
	if _cam_follow:
		# Right stick (or Q/E and the keypad) turns and tilts the camera. It stands still while the debug menu is in front.
		var stick := Vector2.ZERO if debug_frozen else Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
		_cam_yaw = wrapf(_cam_yaw - stick.x * 2.2 * delta, -PI, PI)
		_cam_pitch = clampf(_cam_pitch + stick.y * 0.9 * delta, deg_to_rad(12.0), deg_to_rad(65.0))
		# a traditional third-person camera: the look-at point trails Pip a little, the right mouse button also orbits
		if cam_scene.is_empty():
			_cam_focus = _cam_focus.lerp(_pip.position + Vector3(0, 1.0, 0), minf(1.0, delta * 7.0)) if _cam_focus != Vector3.INF else _pip.position + Vector3(0, 1.0, 0)
		else:
			_cam_focus = _cam_focus.lerp(cam_scene["at"], minf(1.0, delta * 1.6))
			_cam_yaw = lerp_angle(_cam_yaw, cam_scene["yaw"], minf(1.0, delta * 1.6))
		var target := murk_fight.view_from(_cam_focus)
		if stick != Vector2.ZERO or debug_frozen:
			_cam_help.looked()
		var helped := _cam_help.turn(_cam_yaw, _pip.position, delta)
		if helped != _cam_yaw and cam_scene.is_empty() and target.is_equal_approx(_cam_focus):   # not in a shot or the murk fight
			var back := Vector3(sin(helped) * cos(_cam_pitch), sin(_cam_pitch), cos(helped) * cos(_cam_pitch))
			var was := Vector3(sin(_cam_yaw) * cos(_cam_pitch), sin(_cam_pitch), cos(_cam_yaw) * cos(_cam_pitch))
			if _camera_reach(target, back, CAM_TIGHT + 2.0) >= _camera_reach(target, was, CAM_TIGHT + 2.0):   # never round into a wall
				_cam_yaw = helped
		var film: bool = _story != null and _story.cinema.on
		if _xray == film:   # no seeing through the scenery in a film
			_xray = not film
			PipXray.on(_pip, _xray)
		var pitch_try: float = cam_scene.get("pitch", murk_fight.view_pitch(_cam_pitch))
		var unit := Vector3(sin(_cam_yaw) * cos(pitch_try), sin(pitch_try), cos(_cam_yaw) * cos(pitch_try))
		# keep the camera out of houses: pull it in close to Pip where its ray passes through a house box lower than the
		# eaves (the user prefers this to tilting up over the roofs, 19 Dec)
		var dist := _camera_reach(target, unit, cam_scene.get("dist", murk_fight.view_distance(ViewPrefs.camera_distance()) * lerpf(1.0, REST_CLOSER, _rest_close)))
		if dist < CAM_TIGHT and cam_scene.is_empty() and absf(stick.x) < 0.1 and not debug_frozen:   # his back is to a wall
			var best := dist
			var swing := 0.0
			for turn: float in [-0.5, 0.5, -1.0, 1.0]:
				var way := Vector3(sin(_cam_yaw + turn) * cos(pitch_try), sin(pitch_try), cos(_cam_yaw + turn) * cos(pitch_try))
				var room := _camera_reach(target, way, CAM_TIGHT + 2.0)
				if room > best + 0.4:
					best = room
					swing = signf(turn)
			_cam_yaw = wrapf(_cam_yaw + swing * 1.2 * delta, -PI, PI)
		var ease_in := 5.0 if cam_scene.is_empty() else 1.6
		_cam_pitch_eff = lerpf(_cam_pitch_eff, pitch_try, minf(1.0, delta * ease_in))
		unit = Vector3(sin(_cam_yaw) * cos(_cam_pitch_eff), sin(_cam_pitch_eff), cos(_cam_yaw) * cos(_cam_pitch_eff))
		_cam_dist = lerpf(_cam_dist, dist, minf(1.0, delta * (8.0 if cam_scene.is_empty() else 1.6)))
		var offset := unit * _cam_dist
		_cam.fov = cam_fov
		var want := target + offset
		_cam.position = _cam.position.lerp(want, minf(1.0, delta * 6.0)) if _cam.position.length() > 0.01 else want
		_cam.position.y = maxf(_cam.position.y, _ground_y(_cam.position.x, _cam.position.z) + 0.6)
		_cam.look_at(target, Vector3.UP)
	_fit_speech()
	_part_cover()
	_sun.look_at_from_position(_pip.position + (_look_now["pos"] as Vector3), _pip.position, Vector3.UP)


## What still goes on behind the title: the streets load, the villagers walk about and the sun stays put.
func _backdrop_tick(delta: float) -> void:
	var at := Vector2(_pip.position.x, _pip.position.z)
	_stream_timer += delta
	if _stream_timer > 0.2:
		_stream_timer = 0.0
		_sync_story_light()
		_update_stream()
		_sync_far_tier()
	npc_wander.tick(self, _active_npcs, at, delta, false)
	_routines.tick(delta, at, false)
	_part_cover()
	_sun.look_at_from_position(_pip.position + (_look_now["pos"] as Vector3), _pip.position, Vector3.UP)


## Words over heads are sized for the camera's usual place. When a wall behind it brings it right in they would cover the
## picture, so they shrink with the distance (in steps: each new size makes the label build its text again).
const SPEECH_FULL_M := 9.0


func _fit_speech() -> void:
	for l: Label3D in get_tree().get_nodes_in_group(&"speech"):
		if not l.visible:
			continue
		if not l.has_meta(&"full_px"):
			l.set_meta(&"full_px", l.pixel_size)
		var k := snappedf(clampf(l.global_position.distance_to(_cam.global_position) / SPEECH_FULL_M, 0.4, 1.0), 0.1)
		var px := float(l.get_meta(&"full_px")) * k
		if not is_equal_approx(l.pixel_size, px):
			l.pixel_size = px


## --residency (headless): what the streaming radius costs. For each radius, stand Pip where the most chunks are in range,
## build them all and print chunks, nodes, static memory and build time.
func _residency_probe() -> void:
	var results: Array[String] = []
	for radius: float in [60.0, 100.0, 130.0, 160.0, 200.0]:
		stream_frozen = false
		load_dist = 9999.0
		unload_dist = 99999.0
		for id: String in _chunks.keys():
			_unload(id)
		_queue.clear()
		await get_tree().process_frame
		await get_tree().process_frame
		var base_mem := Performance.get_monitor(Performance.MEMORY_STATIC)
		var base_nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var best := Vector2.ZERO
		var best_n := -1
		for def in _defs():
			if def["kind"] != "square":
				continue
			var n := 0
			for d2 in _defs():
				if _def_dist(d2, def["c"]) < radius:
					n += 1
			if n > best_n:
				best_n = n
				best = def["c"]
		load_dist = radius
		unload_dist = radius + 35.0
		_pip.position = Vector3(best.x, 0, best.y)
		var t0 := Time.get_ticks_msec()
		_update_stream()
		var want: Array[String] = []
		for def in _defs():
			if _def_dist(def, best) < radius:
				want.append(String(def["id"]))
		var ok := await _wait_ready(want, 300.0)
		var ms := Time.get_ticks_msec() - t0
		var line := "RESIDENCY radius %3.0f m at (%.0f, %.0f): %d chunks %s, %d nodes, +%.0f MB static, %d ms to build all (slices of %.1f ms), longest slice %.1f ms" % [
				radius, best.x, best.y, want.size(), "ready" if ok else "NOT READY", int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - base_nodes,
				(Performance.get_monitor(Performance.MEMORY_STATIC) - base_mem) / 1048576.0, ms, SLICE_MS, _fx_max_slice_ms]
		print(line)
		results.append(line)
	get_tree().quit()


## The nearest minigame host within reach, or {}.
func _spot_near() -> Dictionary:
	var pp := Vector2(_pip.position.x, _pip.position.z)
	var best := {}
	var bd := SPOT_RANGE
	for sp: Dictionary in _active_spots:
		if not MinigameSpots.is_open(sp["spot"]) and not (sp["spot"] as Dictionary).has("closed"):
			continue
		var d := pp.distance_to(Vector2(sp["pos"].x, sp["pos"].z))
		if d < bd:
			bd = d
			best = sp
	return best


## Bobs the notes, pulses the rings and, when Pip is close, names the button that starts the minigame.
func _update_spots() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for sp: Dictionary in _active_spots:
		if is_instance_valid(sp["label"]):
			if (sp["spot"] as Dictionary).has("when") and place_game == null and cam_scene.is_empty():
				(sp["label"] as Label3D).visible = MinigameSpots.is_open(sp["spot"]) and not (_story != null and _story.cinema.on)   # not across a film
				(sp["ring"] as MeshInstance3D).visible = (sp["label"] as Label3D).visible
			(sp["label"] as Label3D).position.y = float(sp["base_y"]) + sin(t * 2.4 + sp["pos"].x) * 0.12
			(sp["ring"] as MeshInstance3D).scale = Vector3.ONE * (1.0 + 0.06 * sin(t * 3.0))
	var near := _spot_near()
	if not near.is_empty() and not _way_near().is_empty():
		near = {}   # he is nearer to a door
	_spot_label.say("" if near.is_empty() or _starting or (_story != null and _story.busy) or _story_npc_near() != "" \
			else ("{talk} Play: %s" % near["title"] if MinigameSpots.is_open(near["spot"]) else "{talk} Talk"))
	# Talk belongs to a conversation while one is open, and to a person or sign in range before a minigame host
	var story_has_talk := _story != null and (not _story.can_talk() or _story_npc_near() != "")
	if not near.is_empty() and not _starting and not _auto and not _interior_open and not _int_busy and not story_has_talk \
			and Input.is_action_just_pressed("talk"):
		_try_start_minigame(near)
	elif not _starting and not _auto and free_to_chat() and not MinigameLink.busy() and (_story == null or _story.can_talk()):
		var host := _spot_played() if near.is_empty() else near
		if not host.is_empty() and MinigameSpots.word_due(host["spot"]) != "":
			_host_reacts(host)
		elif not MinigameLink.how_it_went().is_empty():
			_went_for += get_process_delta_time()
			if _went_for > WENT_STALE:   # he's off somewhere else, and it's old news
				MinigameLink.forget_went()
				_went_for = 0.0


## How far off a host may be and still have a word when Pip comes back from their game: the lake's edge is 4 m from the donkey.
const WENT_RANGE := 6.0


## The host whose game Pip is just back from, if he is in earshot.
func _spot_played() -> Dictionary:
	var game: String = MinigameLink.how_it_went().get("game", "")
	for sp: Dictionary in _active_spots:
		if game != "" and sp["game"] == game and Vector2(sp["pos"].x - _pip.position.x, sp["pos"].z - _pip.position.z).length() < WENT_RANGE:
			return sp
	return {}


## Seconds Pip may be back in the world, away from the host, before how the go went is forgotten.
const WENT_STALE := 8.0
var _went_for := 0.0


## Pip is back beside a host from a go at their game: they have something to say about how it went, once, and a few
## pebbles for a first win.
func _host_reacts(sp: Dictionary) -> void:
	_starting = true
	_went_for = 0.0
	await get_tree().create_timer(0.6).timeout
	if free_to_chat():
		MinigameSpots.word_starts()
		await _host_says(sp, MinigameSpots.word_due(sp["spot"]))
		MinigameSpots.word_said(sp["spot"])
	_starting = false


func _try_start_minigame(sp: Dictionary) -> void:
	_starting = true
	if not MinigameSpots.is_open(sp["spot"]):
		await _host_says(sp, String(sp["spot"]["closed"]))
		_starting = false
		return
	await _host_talks(sp)
	if String((sp["spot"] as Dictionary).get("host", "")) == "place":
		_play_in_place(sp["spot"])
		return
	var heading := _pip.rotation.y
	await MinigameLink.start_game(get_tree(), sp["game"], scene_file_path, _pip.position, heading)
	_starting = false


## A host with a `talk` in spots.json ("conversation res://lines/file.txt") says what the game is before it starts, and
## its shorter `again` every time after that.
func _host_talks(sp: Dictionary) -> void:
	var spot: Dictionary = sp["spot"]
	await _host_says(sp, MinigameSpots.intro(spot))
	GameState.set_flag(MinigameSpots.TALKED + String(spot.get("id", "")))


## A host and Pip turn to each other, the camera comes down beside them, and they talk.
func _host_says(sp: Dictionary, spec: String) -> void:
	if _story == null or spec == "":
		return
	var at: Vector3 = sp["pos"]
	var way := Vector2(at.x - _pip.position.x, at.z - _pip.position.z)
	var facing := atan2(way.x, way.y)
	_pip.rotation.y = facing
	if is_instance_valid(sp["body"]):
		var body: Node3D = sp["body"]
		create_tween().tween_property(body, "rotation:y", body.rotation.y + angle_difference(body.rotation.y, facing + PI), 0.35)
	var mid := (_pip.position + at) * 0.5
	_host_mid = Vector3(mid.x, _ground_y(mid.x, mid.z) + HOST_CAM_UP, mid.z)
	cam_scene = {"at": _host_mid, "yaw": _host_view(Vector2(mid.x, mid.z), facing), "pitch": deg_to_rad(13.0), "dist": HOST_CAM_BACK}
	_show_spot_labels(false)
	await _story.say(spec)
	_show_spot_labels(true)
	cam_scene = {}
	_host_mid = Vector3.INF


## Which side of Pip and a host the camera goes to, as a yaw: the one with less in the way, else the one it is nearer.
func _host_view(mid: Vector2, facing: float) -> float:
	var best := 0.0
	var least := INF
	_find_near_cover()
	for turn: float in [HOST_CAM_TURN, -HOST_CAM_TURN]:
		var yaw := facing + turn
		var cam := mid + Vector2(sin(yaw), cos(yaw)) * HOST_CAM_BACK
		var cost := absf(angle_difference(_cam_yaw, yaw)) * 0.1
		for n: Dictionary in _active_npcs:
			var who := Vector2(n["pos"].x, n["pos"].z)
			if who.distance_to(Geometry2D.get_closest_point_to_segment(who, mid, cam)) < 1.3:
				cost += 1.0
		for m: Dictionary in _active_markers:  # doorways to an inside, and signs, which nobody bumps into
			var door := Vector2(m["pos"].x, m["pos"].z)
			if door.distance_to(Geometry2D.get_closest_point_to_segment(door, mid, cam)) < 1.6:
				cost += 2.0
		for b: Dictionary in _active_blockers:  # stalls, posts: anything standing there but the host
			var c: Vector2 = b["c"]
			if c.distance_to(mid) < 9.0 + float(b.get("r", 0.0)) and c.distance_to(mid) > 1.5 \
					and c.distance_to(Geometry2D.get_closest_point_to_segment(c, mid, cam)) < float(b.get("r", 0.5)) + 0.7:
				cost += 2.0
		for k: float in [0.5, 0.75, 1.0]:
			if _in_near_house(mid.lerp(cam, k)):
				cost += 3.0
		if cost < least:
			least = cost
			best = yaw
	return best


## Plays a spot's game where it stands (MinigamePlace). `_starting` and `_int_busy` hold the prompt, Pip and the talks.
func _play_in_place(spot: Dictionary) -> void:
	var stage: Dictionary = spot.get("stage", {})
	var water: ShaderMaterial = null
	var at := Transform3D.IDENTITY
	for lk: Dictionary in lakes:
		if String(lk["id"]) == String(spot.get("lake", "")):
			water = lk["water"]
			at = lake_anchor(lk)
	if not stage.is_empty():
		at = stage_anchor(spot)
	elif water == null:
		push_warning("district_3d: spot %s has no lake or stage here" % spot.get("id", "?"))
		_starting = false
		return
	_int_busy = true
	_spot_label.say("")
	_show_spot_labels(false)
	_playing = spot
	_won_before = MinigameSpots.finished_flags(spot).filter(func(f: String) -> bool: return GameState.get_flag(f) == true)
	for f: String in _won_before:
		GameState.set_flag(f, false)   # so that getting through it this time shows
	place_game = MinigamePlace.new()
	add_child(place_game)
	place_game.start(self, spot["minigame"], at, water, stage)


## Where a spot's `stage` is: `at` [x, z] and `yaw` in degrees (at 0 the game's far side is north, -z), on the ground, or
## on the water when the spot is on a lake.
func stage_anchor(spot: Dictionary) -> Transform3D:
	var stage: Dictionary = spot["stage"]
	var x := float(stage["at"][0])
	var z := float(stage["at"][1])
	var y := LAKE_LEVEL + 0.02 if spot.has("lake") else _ground_y(x, z)
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(stage.get("yaw", 0.0)))), Vector3(x, y, z))


## For MinigamePlace: the ground a game stands its cast on.
func stage_ground(x: float, z: float) -> float:
	return stand_y(x, z)


## For MinigamePlace: everybody standing within `radius` of a stage, with their shadows, mist and words, and the hosts' rings.
func stage_bodies(at: Vector3, radius: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for c: Node3D in find_children("*", "Node3D", true, false):
		if c == _pip or (place_game != null and place_game.is_ancestor_of(c)) or Vector2(c.global_position.x - at.x, c.global_position.z - at.z).length() > radius:
			continue
		if c is KitCreature or c is PurpleMist or c is Label3D and (c as Label3D).no_depth_test \
				or c.scene_file_path.contains("/creatures/") and not c.scene_file_path.contains("/props/"):
			out.append(c)
			if c.has_meta("blob") and c.get_meta("blob") is Node3D:
				out.append(c.get_meta("blob"))
	for sp: Dictionary in _active_spots:
		if is_instance_valid(sp["ring"]) and Vector2(sp["pos"].x - at.x, sp["pos"].z - at.z).length() < radius:
			out.append(sp["ring"])
	return out


## For MinigamePlace: the bunting and fairy lights hanging over the square, for a stage whose camera they'd cross.
func stage_strings(at: Vector3, radius: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for c in get_tree().get_nodes_in_group(&"strings"):
		var mi := c as VisualInstance3D
		if mi != null and (mi.global_transform * mi.get_aabb()).grow(radius).has_point(at):
			out.append(mi)
	return out


## For MinigamePlace: another light while a game lasts. Returns the one it replaces.
func swap_light(light: String) -> String:
	var was := _light_name
	if LIGHTS.has(light):
		_apply_light(light)
	return was


## Called by MinigamePlace when the player leaves: Pip walks again.
func place_game_over() -> void:
	place_game = null
	_show_spot_labels(true)
	_int_busy = false
	_starting = false
	var spot := _playing
	_playing = {}
	var through := MinigameSpots.finished_flags(spot).any(func(f: String) -> bool: return GameState.get_flag(f) == true)
	for f: String in _won_before:
		GameState.set_flag(f)
	if through:
		MinigameLink.forget_went()  # the quest has its own words for it
	if through and not GameState.get_flag(String(spot["sets"])):
		_spot_done(spot)


var _playing: Dictionary = {}       # the spot whose game is on
var _won_before: Array = []         # its finished flags from earlier times, put back afterwards


## A spot that is a step in a quest was played to the end (or skipped): its flag, where Pip comes out, and what is said.
func _spot_done(spot: Dictionary) -> void:
	GameState.set_flag(String(spot["sets"]))
	if spot.has("lands"):
		var to := Vector2(spot["lands"][0], spot["lands"][1])
		_pip.position = Vector3(to.x, stand_y(to.x, to.y), to.y)
		_cam_focus = _pip.position + Vector3(0, 1.0, 0)
	if spot.has("after") and _story != null and not _story.busy:
		_story.say(String(spot["after"]))


## The floating names over the minigame hosts, and the corner map, are out of the way while a game plays here.
func _show_spot_labels(on: bool) -> void:
	for sp: Dictionary in _active_spots:
		if is_instance_valid(sp["label"]):
			(sp["label"] as Label3D).visible = on and MinigameSpots.is_open(sp["spot"])
	if _map_hud != null:
		_map_hud.visible = on


## For MinigamePlace: the live Pip.
func pip_node() -> Node3D:
	return _pip


## For MinigamePlace: takes the camera off Pip (true) or gives it back, behind him.
func hold_camera(held: bool) -> Camera3D:
	if _cam_follow == held:
		_cam_follow = not held
		if not held:
			_cam_yaw = _pip.rotation.y + PI
			_cam_focus = _pip.position + Vector3(0, 1.0, 0)
	return _cam


## For MinigamePlace: Pip walks to `to` in `seconds` and turns to face `dir`.
func walk_pip_to(to: Vector3, dir: Vector3, seconds: float) -> void:
	var face := atan2(dir.x, dir.z)
	var step := Vector2(to.x - _pip.position.x, to.z - _pip.position.z)
	var pace := step.length() / maxf(seconds, 0.01)
	var gait := PipLoops.gait(pace / _pip.scale.x, pace > 4.5)
	_pip_anim.play(gait[0])
	_pip_anim.speed_scale = gait[1]
	if step.length() > 0.3:
		_pip.rotation.y = atan2(step.x, step.y)
	var tw := create_tween()
	tw.tween_property(_pip, "position:x", to.x, seconds)
	tw.parallel().tween_property(_pip, "position:z", to.z, seconds)
	tw.tween_callback(func() -> void:
		_pip_anim.play("pip_idle")
		_pip_anim.speed_scale = 1.0)
	tw.tween_property(_pip, "rotation:y", _pip.rotation.y + angle_difference(_pip.rotation.y, face), 0.25)


## Where a water game stands on a lake's shore: on dry land by the waterline, at the water's height, -z out over the lake.
func lake_anchor(lk: Dictionary) -> Transform3D:
	var shore: Vector2 = lk["shore"]
	var out := ((lk["c"] as Vector2) - shore).normalized()
	var p := shore + out * 6.0
	for i in 160:
		if _ground_y(p.x, p.y) >= LAKE_LEVEL + 0.12:
			break
		p -= out * 0.1
	return Transform3D(Basis.looking_at(Vector3(out.x, 0, out.y)), Vector3(p.x, LAKE_LEVEL + 0.02, p.y))


## The camera's pull-in test runs 15 steps a frame; checking every house in every loaded chunk each time cost over 3 ms on the
## PC (21 Dec). It checks only the houses within 40 m of Pip, listed again every 0.25 s.
var _near_houses: Array = []
var _near_trees: Array[Dictionary] = []
var _near_houses_t := 0.0
var _near_houses_at := Vector2(INF, INF)


## How far back the camera can stand from `target` along `unit` with no house in the way, and no tree or tower in its face.
func _camera_reach(target: Vector3, unit: Vector3, want_dist: float) -> float:
	_find_near_cover()
	var base_y := _ground_y(target.x, target.z)
	var dist := want_dist
	var t := 1.0
	while t <= want_dist:
		var q := target + unit * t
		if _in_near_house(Vector2(q.x, q.z), q.y - base_y, t):
			dist = maxf(t - 0.5, CAM_NEAREST)
			break
		t += 0.5
	# a tree further off than that is only a tree between them, and Pip walks out from behind it
	t = dist
	while t > maxf(dist - CAM_FACE, CAM_NEAREST):
		var q := target + unit * t
		if _in_near_tree(Vector2(q.x, q.z), q.y - base_y):
			dist = maxf(t - 0.5, minf(dist, CAM_TIGHT))
		t -= 0.5
	return dist


const CAM_NEAREST := 1.6   # the camera never comes nearer to Pip than this
const CAM_TIGHT := 4.0     # nearer than this it swings round to where there's more room
const CAM_FACE := 5.0      # what is this near the camera fills the picture
const HOUSE_TOP := 9.5


## The houses and trees round Pip, looked for again when he has walked on or a second has passed.
func _find_near_cover() -> void:
	_near_houses_t -= get_process_delta_time()
	var pp := Vector2(_pip.position.x, _pip.position.z)
	if _near_houses_t > 0.0 or (pp.distance_to(_near_houses_at) <= 3.0 and _near_houses_t >= -1.0):
		return
	_near_houses_t = 0.0
	_near_houses_at = pp
	_near_houses = []
	_near_trees = []
	for b: Dictionary in _active_blockers:
		var c: Vector2 = b["c"]
		if b.has("hx"):
			if absf(pp.x - c.x) < 30.0 + float(b["hx"]) and absf(pp.y - c.y) < 30.0 + float(b["hz"]):
				_near_houses.append(b)
		elif b.has("wide") and pp.distance_to(c) < 30.0:
			_near_trees.append(b)


func _in_near_house(p: Vector2, high := 2.0, far := INF) -> bool:
	for b: Dictionary in _near_houses:
		if high > float(b.get("top", HOUSE_TOP)) or (far < 3.0 and not b.has("house")):   # it looks over a bench beside him
			continue
		var local := (p - (b["c"] as Vector2)).rotated(deg_to_rad(float(b["yaw"])))
		if absf(local.x) < float(b["hx"]) and absf(local.y) < float(b["hz"]):
			return true
	return false


func _in_near_tree(p: Vector2, high: float) -> bool:
	for b: Dictionary in _near_trees:
		if high < float(b["top"]) and p.distance_to(b["c"]) < float(b["wide"]):
			return true
	return false


func _in_house(p: Vector2) -> bool:
	for b: Dictionary in _active_blockers:
		if b.has("hx"):
			var c: Vector2 = b["c"]
			if absf(p.x - c.x) < float(b["hx"]) and absf(p.y - c.y) < float(b["hz"]):
				return true
	return false


func _update_hud() -> void:
	var pp := Vector2(_pip.position.x, _pip.position.z)
	_label.visible = DebugMenu.show_fps and _shot_dir == ""   # the makers' line: only with the debug menu's "FPS and info" on (THE-247)
	if _label.visible:
		_update_dev_line(pp)
	var near := ""
	var way := _way_near()
	if not way.is_empty():
		near = ("{talk} Go in: %s" if way["interior"] != "" else "{talk} Leave: %s") % way["text"]
	var sn := _story_npc_near()
	if sn != "" and not _story.busy:
		near = "{talk} %s" % _story.npc_def(sn).get("name", sn)
	var held := _story.busy or _starting or _interior_open or _int_busy or MinigameLink.active() or place_game != null
	_hint_label.say("" if held else near)
	_hint_label.visible = _shot_dir == ""


## The makers' line at the top left: where Pip is, how much of the world is built, the frame rate and the debug keys.
func _update_dev_line(pp: Vector2) -> void:
	var ready_n := 0
	for id: String in _chunks:
		if _chunks[id]["state"] == "ready":
			ready_n += 1
	var where := ""
	for def in _defs():
		if _def_dist(def, pp) < 0.0:
			where = String(def["name"])
			break
	_label.text = "%s   %s   chunks %d/%d   %s  fps %d   (Shift/L3: run, Ctrl+Tab: light)" % [String(layout.get("title", "3D")), where, ready_n, _chunks.size(), "run" if _run else "walk", Engine.get_frames_per_second()]


## The door or way out that Talk opens here: the nearest, and only while no game's host is nearer still. {} for none.
func _way_near() -> Dictionary:
	var pp := Vector2(_pip.position.x, _pip.position.z)
	var best := {}
	var bd := 3.4
	for m: Dictionary in _active_markers:
		var d := pp.distance_to(Vector2(m["pos"].x, m["pos"].z))
		if d < bd and (m["interior"] != "" or String(m.get("exit_to", "")) != ""):
			bd = d
			best = m
	var sp := _spot_near()
	if not best.is_empty() and not sp.is_empty() and pp.distance_to(Vector2(sp["pos"].x, sp["pos"].z)) < bd:
		return {}
	return best


## The story NPC within Talk range of Pip, or "".
func _story_npc_near() -> String:
	if murk_fight.fighting:
		return ""   # a slip of the thumb mustn't open a chat, or a look at the pond wall, in the middle of it
	var pp := Vector2(_pip.position.x, _pip.position.z)
	var best := ""
	var bd := Story3D.TALK_RANGE
	for n: Dictionary in _active_npcs:
		var sid: String = n.get("story", "")
		if sid == "" or n.has("juggled"):   # in the murk fight they are too busy to talk
			continue
		# a big thing to read (a stone, a sign board) counts from its edge, not its middle
		var d := pp.distance_to(Vector2(n["pos"].x, n["pos"].z)) - maxf(float(n.get("reach", 1.5)) - 1.5, 0.0)
		if d < bd:
			bd = d
			best = sid
	if best.begins_with(BinSearch.PREFIX):   # a door he is nearer to than the bin beside it
		for m: Dictionary in _active_markers:
			if m["interior"] != "" and pp.distance_to(Vector2(m["pos"].x, m["pos"].z)) < bd:
				return ""
	if best != "":   # a game's host he is nearer to: a doorpost beside one used to take every press of Talk
		var sp := _spot_near()
		if not sp.is_empty() and pp.distance_to(Vector2(sp["pos"].x, sp["pos"].z)) < bd:
			return ""
	return best


## Where a placed story NPC stands, or Vector3.INF while its square isn't built (Story3D asks).
func npc_position(id: String) -> Vector3:
	for n: Dictionary in _active_npcs:
		if n.get("story", "") == id:
			return n["pos"]
	if id == "footprint" and is_instance_valid(_rec):   # the one Pip has just made in Monarch's Rec, for the camera
		return _rec.footprint()
	return Vector3.INF


## A placed story NPC's entry among the people of the squares that are built, {} for none.
func npc_entry(id: String) -> Dictionary:
	for n: Dictionary in _active_npcs:
		if n.get("story", "") == id:
			return n
	return {}


## Where Pip stands to talk to a story NPC (in front of their stall); falls back to beside the NPC. Vector3.INF if not placed.
func npc_stand(id: String) -> Vector3:
	for n: Dictionary in _active_npcs:
		if n.get("story", "") == id:
			return n.get("stand", n["pos"])
	return Vector3.INF


const BARK_LINGER := 2.5   ## seconds a passer-by's words stay up once there has been time to read them

var _bark_scan_t := 0.0
var _bark_text := ""
var _bark_left := 0.0      # of the words that are up
var _bark_best: Dictionary = {}


func _update_barks() -> void:
	# who is near enough to bark is looked up ten times a second, not every frame (the loop over every villager cost
	# about 1 ms a frame on the PC, 21 Dec)
	_bark_scan_t -= get_process_delta_time()
	if _bark_scan_t <= 0.0 or _interior_open or _story.busy:
		_bark_scan_t = 0.1
		var pp := Vector2(_pip.position.x, _pip.position.z)
		_bark_best = {}
		var bd := 3.8
		if not _interior_open and not _story.busy and place_game == null:
			for n: Dictionary in _active_npcs:
				if n.get("story", "") != "" or n.has("inside") or n.has("in_line") or n.has("stays"):
					continue  # a story NPC talks with Talk (Story3D), not with a bark; a villager indoors says nothing, and one in
					# a line has lines of their own (NpcRoutines)
				var d := pp.distance_to(Vector2(n["pos"].x, n["pos"].z))
				if is_same(n, _bark_target):
					d -= 0.7   # whoever is talking keeps the floor, so two people side by side don't take turns every step
				if d < bd:
					bd = d
					_bark_best = n
	var best: Dictionary = _bark_best
	if best.is_empty():
		_bark3d.visible = false
		_bark_target = {}
		return
	var bark_id := Story3D.bark_for(String(best["bark"]))  # the story may swap a bark (lines/story_3d.txt, bark_swap)
	if not is_same(best, _bark_target):
		_bark_target = best
		barks_heard += 1
		_bark_text = ""
	if best.has("reacting") or SoundMix.wanted() or (_firefly != null and _firefly.chat.talking()):   # Pip is chatting to Firefly, or this one is busy with Pip's hello (which moves the bark on once it is answered), or being sick
		_bark3d.visible = false
		return
	_bark3d.global_position = (best["pos"] as Vector3) + Vector3(0, 1.95, 0)
	var denial := ClockStrikes.denial(best)
	if denial == "":
		denial = _react.folk.grudge(best)
	var said: String = denial if denial != "" else _talk.line_for(best, bark_id if _barks.has(bark_id) else String(best["bark"]))
	if said == "":   # a town whose kit brings no remarks
		_bark3d.visible = false
		return
	if said != _bark_text:
		_bark_text = said
		_bark_left = RoadChat.reading_time(said) + BARK_LINGER
	_bark_left -= get_process_delta_time()
	if _bark_left <= 0.0:   # said, and read: they go on standing there without it
		_bark3d.visible = false
		return
	if not _bark3d.visible or _bark3d.text != said:
		PeachRetort.hear(self, "somebody", said, 0.9)   # heard once, as it comes up
	_bark3d.text = said
	_bark3d.visible = true


var barks_heard := 0


## A door is a cut: fade to black, and up again in the room behind it (RoomHost, docs/recipes/rooms.md). The town is off till
## he comes out.
func _cut_interior(m: Dictionary) -> void:
	_int_busy = true
	var leaf := m.get("leaf") as Node3D
	if leaf != null:
		var swing := create_tween()
		swing.tween_property(leaf, "rotation:y", DoorBuildings.OPEN, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await swing.finished
	var tw := create_tween()
	tw.tween_property(_int_fade, "color:a", 1.0, 0.28)
	await tw.finished
	_room = RoomHost.new()
	add_child(_room)
	_room.open(self, String(m["text"]))
	_interior_open = true
	_int_busy = false
	await _room.closed
	_int_busy = true
	_room.queue_free()
	_room = null
	_interior_open = false
	var tw2 := create_tween()
	tw2.tween_property(_int_fade, "color:a", 0.0, 0.28)
	await tw2.finished
	if is_instance_valid(leaf):
		create_tween().tween_property(leaf, "rotation:y", 0.0, 0.35)
	_int_busy = false


## Whether a way out may be used: its `exit_needs` checks (the hand file's exits; joined with +) all pass.
func exit_is_open(m: Dictionary) -> bool:
	for chk in String(m.get("exit_needs", "")).split("+", false):
		if not QuestLog.passes(chk.strip_edges()):
			return false
	return true


## A way out of the region: fade, then open the scene the road leads to.
func _leave_region(m: Dictionary) -> void:
	_leaving = true
	_int_busy = true
	var to := Release.or_ending(String(m["exit_to"]))
	var tw := create_tween()
	tw.tween_property(_int_fade, "color:a", 1.0, 0.4)
	await tw.finished
	if ResourceLoader.exists(to):
		get_tree().change_scene_to_file(to)
	else:
		push_warning("district_3d: exit leads to a missing scene " + to)
		_int_fade.color.a = 0.0
		_int_busy = false
		_leaving = false


func _unhandled_input(event: InputEvent) -> void:
	if backdrop:
		return
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var mm := event as InputEventMouseMotion
		_cam_help.looked()
		_cam_yaw = wrapf(_cam_yaw - mm.relative.x * 0.006, -PI, PI)
		_cam_pitch = clampf(_cam_pitch + mm.relative.y * 0.004, deg_to_rad(12.0), deg_to_rad(65.0))
	# Ctrl, not Shift (ui_focus_prev): Shift is run and Tab the pause menu, so running into the menu changed the hour
	if event is InputEventKey and event.pressed and not event.is_echo() and event.keycode == KEY_TAB and event.ctrl_pressed \
			and DebugMenu.enabled():
		get_viewport().set_input_as_handled()
		var names := LIGHTS.keys()
		_apply_light(names[(names.find(_light_name) + 1) % names.size()])


# --- Ground probe (the floor flicker) ------------------------------------------------------------------------

## Flat ground pieces (box or cylinder, 0.2 m thick or less, lying level) that sit at the same height over the same
## patch of ground: two surfaces at one height fight for the pixel and the floor sparkles (z-fighting). Returns one
## line per pair. Surfaces closer than TOP_GAP in height count as the same height; MIN_SAMPLES is how many 1 m
## samples of overlap it takes to report (a corner touching is not a flicker).
const TOP_GAP := 0.0025
const MIN_SAMPLES := 2


func _ground_pieces() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var gt := mi.global_transform
		if absf(gt.basis.y.normalized().y) < 0.999:
			continue
		var piece := {"mi": mi, "gt": gt, "inv": gt.affine_inverse()}
		if mi.mesh is BoxMesh:
			var size := (mi.mesh as BoxMesh).size
			if size.y > 0.2:
				continue
			piece["top"] = gt.origin.y + size.y * 0.5
			piece["half"] = Vector2(size.x, size.z) * 0.5
			piece["round"] = false
		elif mi.mesh is CylinderMesh:
			var cm := mi.mesh as CylinderMesh
			if cm.height > 0.2 or not is_equal_approx(cm.top_radius, cm.bottom_radius):
				continue
			piece["top"] = gt.origin.y + cm.height * 0.5
			piece["half"] = Vector2(cm.top_radius, cm.top_radius)
			piece["round"] = true
		else:
			continue
		out.append(piece)
	return out


func _ground_has(piece: Dictionary, p: Vector2) -> bool:
	var l: Vector3 = (piece["inv"] as Transform3D) * Vector3(p.x, (piece["gt"] as Transform3D).origin.y, p.y)
	var half: Vector2 = piece["half"]
	if piece["round"]:
		return Vector2(l.x, l.z).length() <= half.x
	return absf(l.x) <= half.x and absf(l.z) <= half.y


func _ground_overlaps() -> Array[String]:
	var pieces := _ground_pieces()
	var found: Array[String] = []
	for i in pieces.size():
		var a := pieces[i]
		var ga: Transform3D = a["gt"]
		var ha: Vector2 = a["half"]
		for j in range(i + 1, pieces.size()):
			var b := pieces[j]
			if absf(float(a["top"]) - float(b["top"])) > TOP_GAP:
				continue
			var gb: Transform3D = b["gt"]
			var hb: Vector2 = b["half"]
			if Vector2(ga.origin.x - gb.origin.x, ga.origin.z - gb.origin.z).length() > ha.length() + hb.length():
				continue
			var n := 0
			var x := -ha.x + 0.5
			while x < ha.x:
				var z := -ha.y + 0.5
				while z < ha.y:
					var w := ga * Vector3(x, 0.0, z)
					var p := Vector2(w.x, w.z)
					if (not a["round"] or Vector2(x, z).length() <= ha.x) and _ground_has(b, p):
						n += 1
					z += 1.0
				x += 1.0
			if n >= MIN_SAMPLES:
				found.append("%s and %s overlap about %d m2 at height %.3f and %.3f near (%.1f, %.1f)" % [
						_ground_name(a), _ground_name(b), n, float(a["top"]), float(b["top"]), ga.origin.x, ga.origin.z])
	return found


func _ground_name(piece: Dictionary) -> String:
	var mi := piece["mi"] as MeshInstance3D
	return "%s %s" % ["disc" if piece["round"] else "slab", mi.name]


# --- Probe helpers (the probes themselves are in the subclasses) ---------------------------------------------

var _fails: Array[String] = []


## Probe (`-- --wander`): at every square, with Pip standing in the middle, runs two simulated minutes of wandering at 30 steps
## a second and checks nobody leaves their radius, enters a blocker or the walk area's edge, that story people keep clear of
## their talking spot, that a held conversation freezes everyone, and prints the cost of one tick.
func _wander_probe() -> void:
	print("PROBE NPC wandering")
	speed_scale = 1.0
	_cam_follow = false
	_skip_story_triggers()
	var total_moving := 0
	var total_npcs := 0
	var worst_us := 0.0
	for id: String in squares:
		var c: Vector2 = squares[id]["c"]
		_pip.position = Vector3(c.x, 0, c.y)
		_update_stream(true)
		await _wait_ready([id], 120.0)
		var wanderers: Array = []
		for n: Dictionary in _active_npcs:
			if n.has("wander") and Vector2(n["pos"].x, n["pos"].z).distance_to(c) < float(squares[id]["r"]):
				wanderers.append(n)
		if wanderers.is_empty():
			continue
		# keep Pip out of the crowd: stand him well away, so nobody notices him
		_pip.position = Vector3(c.x, 0, c.y + 400.0)
		var pipf := c + Vector2(0, 20.0)   # the position the wander tick is told Pip has: far enough that few notice him
		var start_pos: Array[Vector2] = []
		for n: Dictionary in wanderers:
			start_pos.append(Vector2(n["pos"].x, n["pos"].z))
		npc_wander.tick(self, wanderers, pipf, 1.0 / 30.0, false)   # first tick registers homes
		var moved := {}
		var us_sum := 0.0
		var ticks := 0
		for step in 3600:
			npc_wander.tick(self, wanderers, pipf, 1.0 / 30.0, false)
			us_sum += npc_wander.update_us
			ticks += 1
			if step % 10 != 0:
				continue
			for i in wanderers.size():
				var n: Dictionary = wanderers[i]
				var w: Dictionary = n["wander"]
				if not w["ok"] or n.has("routine"):   # a routine took them on meanwhile and walks them elsewhere
					continue
				var p := Vector2(n["pos"].x, n["pos"].z)
				var home: Vector2 = w["home"]
				_check(p.distance_to(home) <= float(w["radius"]) + 0.3, "%s: %s stays within %.1f m of home (%.2f)" % [id, n.get("who", "?"), w["radius"], p.distance_to(home)])
				# somebody standing still may have had another villager walk up close
				_check(_npc_free(p, w["blocker"]) or w["state"] == "idle" or p.distance_to(home) < 0.01, "%s: %s at (%.1f, %.1f) is on open ground and clear of every blocker" % [id, n.get("who", "?"), p.x, p.y])
				if n.has("stand"):
					_check(p.distance_to(Vector2((n["stand"] as Vector3).x, (n["stand"] as Vector3).z)) > 0.9, "%s: story NPC %s keeps their talking spot clear" % [id, n["story"]])
				if p.distance_to(start_pos[i]) > 0.3:
					moved[i] = true
		total_moving += moved.size()
		total_npcs += wanderers.size()
		worst_us = maxf(worst_us, us_sum / maxi(ticks, 1))
		# a conversation (hold) freezes everyone near Pip
		_pip.position = Vector3(c.x, 0, c.y)
		var before: Array[Vector3] = []
		for n: Dictionary in wanderers:
			before.append(n["pos"])
		for _k in 90:
			npc_wander.tick(self, wanderers, c, 1.0 / 30.0, true)
		var still := true
		for i in wanderers.size():
			if (wanderers[i]["pos"] as Vector3) != before[i]:
				still = false
		_check(still, "%s: a held conversation freezes the crowd" % id)
		print("  %s: %d wanderers, %d strolled in 2 min" % [id, wanderers.size(), moved.size()])
		_pip.position = Vector3(c.x, 0, c.y)
	_check(total_npcs > 0 and total_moving > 0, "somebody wanders (%d of %d moved)" % [total_moving, total_npcs])
	_check(npc_wander.registered > 0, "wanderers registered")
	print("PROBE one tick costs about %.0f us for the busiest square (headless, software); %d steps refused by the walk area" % [worst_us, npc_wander.refused])
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails.slice(0, 8))])
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails.append(what)


## Walk probes mark every story trigger's cutscene as played, so a welcome scene doesn't hold Pip mid-route
## (the --story probe tests the cutscenes themselves).
func _skip_story_triggers() -> void:
	_story.links_on = false
	_react.greets = false
	for t: Dictionary in _story.read_triggers():
		var cs: String = t.get("cutscene", "")
		if cs != "":
			GameState.set_flag("cutscene:" + cs)


func _wait_ready(ids: Array[String], timeout_s := 120.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < timeout_s * 1000.0:
		var all := true
		for id in ids:
			if not _chunks.has(id) or _chunks[id]["state"] != "ready":
				all = false
		if all:
			return true
		await get_tree().process_frame
		_update_stream()
	return false


## The autopilot's eyes: the wanted direction, or the nearest turn of it that is free a step ahead.
func _steer(pp: Vector2, want: Vector2) -> Vector2:
	for deg in [0.0, 25.0, -25.0, 50.0, -50.0, 80.0, -80.0, 110.0, -110.0]:
		var d := want.rotated(deg_to_rad(deg))
		if _free(pp + d * 0.8, pp) and _free(pp + d * 0.1, pp):
			return d
	return want


## Walks Pip along waypoints at the walking speed with a fixed 1/60 s step a frame, streaming as it goes.
## Records: the longest stretch with a chunk under Pip not ready, stuck waypoints, scenery density near Pip.
func _walk(route: Array[Vector2], label: String, stats: Dictionary) -> void:
	_auto = true
	var delta := 1.0 / 60.0
	var t := 0.0
	var dist := 0.0
	var last := Vector2(_pip.position.x, _pip.position.z)
	for wp in route:
		var stuck := 0.0
		var arrive := 1.0  # a waypoint inside a round blocker (a fountain) counts as reached at its rim
		for b: Dictionary in _active_blockers:
			if b.has("r") and wp.distance_to(b["c"]) < float(b["r"]):
				arrive = maxf(arrive, float(b["r"]) + (b["c"] as Vector2).distance_to(wp) + 1.0)
		while true:
			var pp := Vector2(_pip.position.x, _pip.position.z)
			var to := wp - pp
			if to.length() < arrive:
				break
			_auto_dir = _steer(pp, to.normalized())
			_stream_timer = 1.0
			await get_tree().physics_frame
			await get_tree().process_frame
			t += delta
			var now := Vector2(_pip.position.x, _pip.position.z)
			dist += now.distance_to(last)
			if now.distance_to(last) < 0.2 * (WALK_SPEED * speed_scale * delta):
				stuck += delta
			else:
				stuck = 0.0
			last = now
			# any chunk whose footprint holds Pip must be ready
			for def in _defs():
				if _def_dist(def, now) < 0.0:
					var ch: Dictionary = _chunks.get(def["id"], {})
					if ch.get("state", "none") != "ready":
						stats["unready_s"] = float(stats.get("unready_s", 0.0)) + delta
			stats["max_resident"] = maxi(int(stats.get("max_resident", 0)), _chunks.size())
			stats["max_nodes"] = maxi(int(stats.get("max_nodes", 0)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
			# density: dressing nodes (houses, stalls, props, people) within 22 m of Pip
			if int(t * 60.0) % 30 == 0:
				var near := 0
				for b: Dictionary in _active_blockers:
					if now.distance_to(b["c"]) < 22.0:
						near += 1
				for n: Dictionary in _active_npcs:
					if now.distance_to(Vector2(n["pos"].x, n["pos"].z)) < 22.0:
						near += 1
				(stats["density"] as Array).append(near)
			if stuck > 3.0:
				var near_b := ""
				for b: Dictionary in _active_blockers:
					if now.distance_to(b["c"]) < 3.0:
						near_b += " " + str(b)
				print("  stuck at ", now, " going to ", wp, " ground ok ", _walkable_ground(now), " blockers near:", near_b)
				stats["stuck"] = String(stats.get("stuck", "")) + "%s@(%.0f,%.0f) " % [label, wp.x, wp.y]
				break
			if walk_trace and int(t * 60.0) % 1800 == 0:
				print("  walk %s: %.0f s at (%.0f, %.0f) heading for (%.0f, %.0f)" % [label, t, now.x, now.y, wp.x, wp.y])
			if t > 900.0:
				break
	stats["seconds"] = float(stats.get("seconds", 0.0)) + t
	stats["dist"] = float(stats.get("dist", 0.0)) + dist
	_auto_dir = Vector2.ZERO
