class_name Cinema3D
extends Node3D
## The showpiece kit for cutscenes in a 3D square (THE-243): planned camera shots, black bars, light that changes over
## seconds, the band's music and a beat to cut to, lanterns that catch one by one, people brought in for a scene, and the murk.
## Story3D makes one and hands it every step it doesn't know itself, so a cinematic stays a plain-text script in
## lines/cutscenes.txt (steps and examples at the top of that file; how-to in docs/recipes/cinematics-3d.md).
##
## Nothing here changes the story: flags, quests and wakes stay in Story3D. `end` puts back whatever a scene moved or hid.

const TRACK := "res://assets/music/gisa/festival.json"
const BPM := 80.3566
const GLOW := preload("res://scripts/kit_glow.gdshader")
const POOL := preload("res://scripts/fairy_pool.gdshader")
const WARM := Color("ffb868")
const LAMP_REACH := 160.0     ## lamps further than this from the scene's middle are left alone: past what the camera can see
const READY_REACH := 35.0     ## `ready` waits for streets that start nearer than this
const MURK_MUSIC := 45.0       ## and the murk's own track starts again when he comes back this near
const MUSIC_REACH := 60.0     ## once a scene is over its music fades when Pip has gone this far from where it played
const VISITORS_AT := Vector2(60, -15)   ## the visitors' music: from the Lantern Market to the Bandstand
const VISITORS_REACH := 260.0
const KEEP_REACH := 45.0      ## and people a scene left behind go when he is this far off and can't see them go
## The marsh finale's place: where the murk stands while the push is on (metres, the Organ's courtyard).
const MURK_AT := Vector2(0, 190)
## C minor pentatonic, the band's key: lanterns chime up and down it as they catch.
## The bandstand on the Green: its middle, the way it faces and how far out its posts are. The festival hangs lights from it.
const STAGE := Vector2(258.54, -12.0)
const STAGE_YAW := 60.0
const STAGE_POST := 2.3
const CHIMES := [72, 75, 77, 79, 82, 84, 87, 89, 91, 94]
const MARCH_GROUPS := [1, 3, 2, 3, 1, 2]   ## how the visitors come: in ones, twos and threes
const CROWD_KINDS := [["frog", "croaksworth"], ["squirrel", "twitch"], ["frog", "bulratha"], ["squirrel", "nutley"],
		["frog", "spawnbury"], ["squirrel", "pellicott"]]

## Who comes to watch (`crowd`): creature and skin, frogs and squirrels first because it's their village.
const AUDIENCE := [["frog", "croaksworth"], ["squirrel", "nutley"], ["otter", ""], ["frog", "spawnbury"], ["squirrel", "twitch"],
		["hedgehog", ""], ["frog", "bulratha"], ["goose", ""], ["squirrel", "pellicott"], ["badger", ""], ["mouse_child", ""]]
const CROWD_GAP := 1.45   ## metres between neighbours, and between rows
const CROWD_ROW := 1.5
const CROWD_ROOM := 1.0   ## how close Pip gets before they step aside

var host: Node3D
var story: Node               # Story3D: asked for points, never the other way about
var beat := 0.0               ## beats since the scene began, held to the music when it plays
var free_beat := DisplayServer.get_name() == "headless"   ## probes and stills run faster than the music plays: count time only
var on := false               ## the bars are up: a scene is playing
var murk: MurkWall

var _cam_tw: Tween
var _view := {}               # the shot the camera is on: focus, dist, yaw, pitch, fov
var _shake := 0.0
var _bars: Array[ColorRect] = []
var _bar_layer: CanvasLayer
var _hidden: Array[Node] = []
var _light_t := -1.0
var _light_was := ""   # the light the scene found, for `light back`
var _light_len := 1.0
var _light_from := {}
var _light_to := {}
var _lamp_plan: Array[Dictionary] = []   # {"node", "bulb", "string", "beat", "lit", "halo", "k"}
var _dark := false
var _lamp_at := Vector3.INF     # the middle of the lamps that are out, while a scene has them
var _late_t := 0.0
var _cast := {}               # id -> Node3D
var _hover: Array[String] = []   # the cast who fly (cast ... fly=1)
var _keep: Array[String] = []
var _march: Array[Dictionary] = []
var _march_path := PackedVector3Array()
var _march_speed := 1.0
var _march_s := 0.0
var _dancers: Array[Dictionary] = []
var _dance_k := 0.0
var _dance_on := false
var _dance_look := Vector3.INF
var _stomper: Dictionary = {}
var _acting: Array[Node3D] = []
var _aside: Array[Node3D] = []   # passers-by left out of the picture while a scene is on (`aside`)
var _aside_shot: Array[Node3D] = []   # and those only in the way of the shot that is up
var _parting := false
var _off_for := 0.0     # seconds since the last scene let go of the place
var _leavers: Array[Dictionary] = []   # {"node", "to", "speed", "t"}: walking off (`leave`), scene or no scene
var _floaters: Array[Dictionary] = []    # sky lanterns: {"mm", "seeds", "t", "at"}
var _drink: Dictionary = {}
var _glows := {}              # cast id -> halo material
var _spot: OmniLight3D
var _strung: Array[Node3D] = []
var _music_home := Vector2.INF   # where the music that is on belongs, INF when it isn't ours
var _reach := MUSIC_REACH
var _poll := 0.0
var _fight_level := -1.0   # where the murk fight has the music, on the ladder of stems
var _visitor_level := -1.0    # how far up the band's moods the visitors' music is, below 0 when it isn't on
var _visitors_heard := -1
var _sounds := {}
var _players: Array[AudioStreamPlayer] = []
const MELT := 0.7              ## seconds somebody takes to fade out of the picture, or back into it
const REST_BLEND := 0.8        ## seconds from the last dance step to standing
const REST_SPREAD := 0.7       ## and how far apart the first and the last of them stop
const DREAM_RADIUS := 7.2      ## metres of bluebells, as in the village's glade
const DREAM_SEED := 245

var night: NightPiano         # Pip's piano, while its scene is on
var dream: BluebellGlade      # the glade Pip sees with his eyes shut, while he does
var _rester: PipRester        # his shut eyes and his leaf (`rest`), once a scene has asked for them
var lair: LowmereGlimpse      # the bottom of Lowmere, while the general is on (THE-295)
var room: MomentSet           # a room built for one moment, while the scene is in it (`room`)
var _room_was := {}           # what the village had before: Pip's place, whether the streets were loading
var _scene := 0               # goes up when a scene ends, so nothing it left running carries on
var _held: Node3D             # what Pip carries for a scene (`hold`)
var _bends: Array[BoneBend] = []
var _breather: Dictionary = {}   # the Organ, while it breathes (`breathe`)
var _dream_made := false      # brought in for the dream, not one the village has already


func setup(host_: Node3D, story_: Node) -> void:
	name = "Cinema3D"
	host = host_
	story = story_
	process_priority = 50   # after the district has placed its people, sun and camera for the frame
	_bar_layer = CanvasLayer.new()
	_bar_layer.layer = 40   # over the map and the HUD, under the dialogue box
	add_child(_bar_layer)
	for i in 2:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.anchor_right = 1.0
		r.anchor_top = float(i)
		r.anchor_bottom = float(i)
		_bar_layer.add_child(r)
		_bars.append(r)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = GameSettings.bus("Effects")
		add_child(p)
		_players.append(p)


# --- Steps ----------------------------------------------------------------------------------------------------

## One step of a cutscene. Returns when it is over (a step with `&` isn't waited for).
func run(verb: String, args: PackedStringArray) -> void:
	var opt := {}
	var plain := PackedStringArray()
	for a in args:
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
		else:
			plain.append(a)
	match verb:
		"bars":
			await _bars_to(plain.size() == 0 or plain[0] != "off", _num(plain, 1, 0.8))
		"shot":
			await _shot(plain, opt)
		"behind":   # behind <yaw>: which side of Pip the game's own camera will be on when the scene gives it back
			host.set("_cam_yaw", deg_to_rad(_num(plain, 0, 0.0)))
		"shake":
			_shake = maxf(_shake, _num(plain, 0, 12.0) * 0.02)
		"light":
			await _light(plain)
		"music":
			_music(plain)
		"track":
			if not plain.is_empty():
				play_own(plain[0])
		"beat":
			await _to_beat(_num(plain, 0, 1.0))
		"ready":
			await _built()
		"lamps":
			await _lamps(plain)
		"cast":
			_cast_step(plain, opt)
		"uncast":
			for id in plain:
				_uncast(id)
		"crowd":
			_crowd_step(plain, opt)
		"leave":
			_leave(plain)
		"keep":
			for id in plain:
				for who: String in (_crowd_ids() if id == "crowd" else [id]):
					if not _keep.has(who):
						_keep.append(who)
		"place":
			_place(plain)
		"move":
			await _move(plain)
		"march":
			_march_step(plain)
		"dance":
			_dance_step(plain)
		"aside":
			_parting = true
			_aside = _passers_by(_point("Pip") + Vector3(0.6, 0, 0), _point("Pip") - Vector3(0.6, 0, 0), _num(plain, 0, 3.0))
		"act":
			await _act(plain)
		"stomp":
			await _stomp(plain, opt)
		"murk":
			await _murk_step(plain, opt)
		"drink":
			await _drink_step(plain)
		"glow":
			await _glow_step(plain)
		"spot":
			_spot_step(plain, opt)
		"festoon":
			_festoon()
		"sky":   # sky moth: what is still asleep crosses the stars, if that is how the player told it (TaleSky)
			(host.get_node(^"TaleSky") as TaleSky).cross()
		"skylanterns":
			_sky_lanterns(plain)
		"fireworks":
			await _fireworks(plain, opt)
		"piano":
			await _piano_step(plain, opt)
		"dream":
			_dream_step(plain)
		"rest":
			await _rest_step(plain)
		"lair":
			await _lair_step(plain)
		"room":
			await _room_step(plain)
		"bend":
			await _bend_step(plain)
		"tap":
			_tap_step(plain)
		"lean":
			await _lean_step(plain)
		"hold":
			_hold_step(plain)
		"sound":
			if not plain.is_empty():
				_play(plain[0], _num(plain, 1, -10.0))
		"breathe":
			_breathe_step(plain)
		"item":
			for id in plain:
				if GameState.item_count(id) == 0:
					Inventory.ensure_started()
					GameState.add_item(id)


static func _num(args: PackedStringArray, i: int, fallback: float) -> float:
	return float(args[i]) if args.size() > i and args[i].is_valid_float() else fallback


func _point(text: String) -> Vector3:
	var p: Vector3 = story.call("_point", text)
	var set_ := _away(p)
	if set_ != null and not _cast.has(text):
		p.y = set_.position.y
	return p


## The far-off set a point is in (the basin, or a moment's room), or null in the village.
func _away(p: Vector3) -> Node3D:
	if is_instance_valid(lair) and lair.holds(p):
		return lair
	return room if is_instance_valid(room) and room.holds(p) else null


## The ground a scene stands on: the district's, or a far-off set's own floor while a cutaway is there.
func _floor(x: float, z: float) -> float:
	var set_ := _away(Vector3(x, 0, z))
	return set_.position.y if set_ != null else float(host.call("stand_y", x, z))


## Where someone brought in for the scene stands, or Vector3.INF.
func cast_position(id: String) -> Vector3:
	return (_cast[id] as Node3D).position if _cast.has(id) and is_instance_valid(_cast[id]) else Vector3.INF


## How many people brought in for scenes are still about (kept ones too).
func people() -> int:
	return _cast.size() + _march.size()


## The scene is over: everything it moved, hid or brought in goes back, except the music and whoever it asked to `keep`.
func end() -> void:
	_scene += 1
	stop_camera()
	_end_acting_kit()
	_dance_on = false
	_dance_k = 0.0
	_rest_dancers()
	_end_lamps()
	_light_t = -1.0
	_light_was = ""
	_march_clear()
	for id: String in _cast.keys():
		if not _keep.has(id):
			var going: Variant = _cast[id]
			_cast.erase(id)
			_uncast(id)
			if is_instance_valid(going):
				_melt(going, true)
	for id: String in _glows.keys():
		if not _cast.has(id):
			(_glows[id][1] as Node).queue_free()
			_glows.erase(id)
	if _spot != null:
		_spot.queue_free()
		_spot = null
	_end_night()
	_end_dream()
	_end_lair()
	_end_room()
	_parting = false
	for node: Node3D in _aside + _aside_shot:
		if is_instance_valid(node):
			_see(node, true)
			_melt(node, false)   # the camera is on its way home by now, looking right at them
	_aside.clear()
	_aside_shot.clear()
	for node: Node3D in _acting.duplicate():
		_stop_acting(node)
	if on:
		_bars_to(false, 0.6)


## Somebody the player can see goes, or comes back, over MELT seconds and not between two frames. The see-through part needs
## Forward+; under the compatibility renderer they still go at once, at the end of it.
func _melt(body: Node3D, away: bool) -> void:
	var tw := body.create_tween().set_parallel()
	for g: GeometryInstance3D in body.find_children("*", "GeometryInstance3D", true, false):
		g.transparency = 0.0 if away else 1.0
		tw.tween_property(g, "transparency", 1.0 if away else 0.0, MELT)
	tw.tween_interval(MELT)
	if away:
		tw.chain().tween_callback(body.queue_free)


## Lets go of the camera (a slow `shot ... &` may still be running), so Story3D can glide it home.
func stop_camera() -> void:
	if _cam_tw != null:
		_cam_tw.kill()
		_cam_tw = null
	_shake = 0.0
	var cam: Camera3D = host.get("_cam")
	if cam != null:
		cam.h_offset = 0.0
		cam.v_offset = 0.0


# --- Bars -----------------------------------------------------------------------------------------------------

func _bars_to(up: bool, secs: float) -> void:
	on = up
	var h := get_viewport().get_visible_rect().size.y * 0.1
	if up:
		_hide_signs()
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_bars[0], "offset_bottom", h if up else 0.0, maxf(secs, 0.01))
	tw.tween_property(_bars[1], "offset_top", -h if up else 0.0, maxf(secs, 0.01))
	await tw.finished
	if not up and not on:
		_show_signs()


## The map, the hints and the names over heads aren't part of the picture.
func _hide_signs() -> void:
	for n in ["_map_hud", "_hint_label", "_spot_label", "_label", "_bark3d"]:
		_hide(host.get(n) as Node)
	for l: Label3D in host.find_children("*", "Label3D", true, false):
		if not l.has_meta("painted"):   # the words on a board are
			_hide(l)
	for sp: Dictionary in host.get("_active_spots"):   # the rings on the ground round the minigame hosts
		if is_instance_valid(sp.get("ring")):
			_hide(sp["ring"])
	for ring in get_tree().get_nodes_in_group(&"marker_rings"):   # and round the marked places
		_hide(ring)


func _hide(n: Node) -> void:
	if n != null and is_instance_valid(n) and n.get("visible") == true and not _hidden.has(n):
		n.set("visible", false)
		_hidden.append(n)


func _show_signs() -> void:
	for n: Variant in _hidden:
		if is_instance_valid(n):
			n.set("visible", true)
	_hidden.clear()


## A button hint in the corner of the top bar.
func add_hint(hint: Control) -> void:
	hint.anchor_left = 1.0
	hint.anchor_right = 1.0
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.offset_right = -36.0
	hint.offset_top = 26.0
	_bar_layer.add_child(hint)


# --- Camera ---------------------------------------------------------------------------------------------------

## shot <point> <dist> <yaw> <pitch> [seconds] [up=1] [fov=46] [ease=both|in|out|none]. The camera looks at a point `up` metres over
## the ground there, from `dist` metres away. Yaw 0 is from the south, 90 from the east. No seconds, or 0, is a cut.
func _shot(args: PackedStringArray, opt: Dictionary) -> void:
	if args.size() < 4:
		return
	var p := _point(args[0])
	if p == Vector3.INF:
		return
	var goal := {"focus": p + Vector3(0, float(opt.get("up", "1")), 0), "dist": float(args[1]), "yaw": deg_to_rad(float(args[2])),
			"pitch": deg_to_rad(float(args[3])), "fov": float(opt.get("fov", "46"))}
	var secs := _num(args, 4, 0.0)
	var from := _view_now()
	if _parting:
		_part(goal, secs > 0.0)
	if _cam_tw != null:
		_cam_tw.kill()
		_cam_tw = null
	if secs <= 0.0:
		_aim(goal)
		return
	goal["yaw"] = float(from["yaw"]) + angle_difference(from["yaw"], goal["yaw"])
	_cam_tw = create_tween()
	match String(opt.get("ease", "both")):
		"none":
			_cam_tw.set_trans(Tween.TRANS_LINEAR)
		"in":
			_cam_tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		"out":
			_cam_tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_:
			_cam_tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cam_tw.tween_method(func(t: float) -> void:
		_aim({"focus": (from["focus"] as Vector3).lerp(goal["focus"], t), "dist": lerpf(from["dist"], goal["dist"], t),
				"yaw": lerpf(from["yaw"], goal["yaw"], t), "pitch": lerpf(from["pitch"], goal["pitch"], t),
				"fov": lerpf(from["fov"], goal["fov"], t)}), 0.0, 1.0, secs)
	await _cam_tw.finished


## aside [metres]: passers-by that near Pip are left out of the picture until the scene is over, and so is anyone who would
## stand between the camera and what a shot looks at. Story people stay, and so
## does whoever the shot is of.
func _part(goal: Dictionary, moving: bool) -> void:
	var yaw: float = goal["yaw"]
	var focus: Vector3 = goal["focus"]
	var cam := focus + Vector3(sin(yaw), 0.0, cos(yaw)) * float(goal["dist"]) * cos(float(goal["pitch"]))
	var out := _passers_by(cam, focus, 1.3)
	if moving:   # a move starts from the shot before it, so whoever was out of that stays out
		out.append_array(_aside_shot)
	for node in _aside_shot:
		if is_instance_valid(node) and not out.has(node) and not _aside.has(node):
			_see(node, true)
	_aside_shot = out


func _passers_by(a: Vector3, b: Vector3, reach: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n: Dictionary in host.get("_active_npcs"):
		var at := Vector2(n["pos"].x, n["pos"].z)
		if n.get("story", "") != "" or at.distance_to(Vector2(b.x, b.z)) < 0.5 or at.distance_to(Geometry2D.get_closest_point_to_segment(at, Vector2(a.x, a.z), Vector2(b.x, b.z))) > reach:
			continue
		var body := _body_of(n)
		if body != null and body.visible:
			out.append(body)
	return out


func _see(body: Node3D, seen: bool) -> void:
	body.visible = seen
	if body.has_meta("blob") and is_instance_valid(body.get_meta("blob")):
		(body.get_meta("blob") as Node3D).visible = seen


## The camera as a shot, wherever the game or another step left it.
func _view_now() -> Dictionary:
	var cam: Camera3D = host.get("_cam")
	var focus: Vector3 = host.get("_cam_focus")
	if focus == Vector3.INF:
		focus = cam.position - cam.basis.z * 10.0
	var d := cam.position - focus
	return {"focus": focus, "dist": d.length(), "yaw": atan2(d.x, d.z), "pitch": asin(clampf(d.y / maxf(d.length(), 0.01), -1.0, 1.0)), "fov": cam.fov}


func _aim(v: Dictionary) -> void:
	var cam: Camera3D = host.get("_cam")
	var yaw: float = v["yaw"]
	var pitch: float = v["pitch"]
	var at: Vector3 = (v["focus"] as Vector3) + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * float(v["dist"])
	at.y = maxf(at.y, _floor(at.x, at.z) + 0.35)
	cam.position = at
	cam.fov = v["fov"]
	cam.look_at(v["focus"], Vector3.UP)
	host.set("_cam_focus", v["focus"])


# --- Light ----------------------------------------------------------------------------------------------------

## light <name> [seconds]: the sky, sun and lamps go over to another time of day, at once or over some seconds. `light back` is
## the light the scene found.
func _light(args: PackedStringArray) -> void:
	if args.is_empty():
		return
	var secs := _num(args, 1, 0.0)
	_light_from = _light_now()
	if args[0] != "back" and _light_was == "":
		_light_was = host.get("_light_name")
	var to := _light_was if args[0] == "back" else args[0]
	if args[0] == "back":
		_light_was = ""
	if to == "":
		return
	host.call("_apply_light", to)
	if _dark:
		_lamps_dark()
	if secs <= 0.0:
		_light_t = -1.0
		return
	_light_to = _light_now()
	_light_t = 0.0
	_light_len = secs
	_step_light(0.0)
	await get_tree().create_timer(secs).timeout


func _light_now() -> Dictionary:
	var sun: DirectionalLight3D = host.get("_sun")
	var env: Environment = host.get("_env")
	var sky: ProceduralSkyMaterial = host.get("_sky_mat")
	var pip: Node3D = host.get("_pip")
	return {"sun": sun.light_color, "energy": sun.light_energy, "off": sun.position - pip.position, "ambient": env.ambient_light_color,
			"amb_e": env.ambient_light_energy, "fog": env.fog_light_color, "top": sky.sky_top_color, "hor": sky.sky_horizon_color}


func _step_light(delta: float) -> void:
	if _light_t < 0.0:
		return
	_light_t += delta
	var k := smoothstep(0.0, 1.0, _light_t / _light_len)
	var sun: DirectionalLight3D = host.get("_sun")
	var env: Environment = host.get("_env")
	var sky: ProceduralSkyMaterial = host.get("_sky_mat")
	var pip: Node3D = host.get("_pip")
	sun.light_color = (_light_from["sun"] as Color).lerp(_light_to["sun"], k)
	sun.light_energy = lerpf(_light_from["energy"], _light_to["energy"], k)
	env.ambient_light_color = (_light_from["ambient"] as Color).lerp(_light_to["ambient"], k)
	env.ambient_light_energy = lerpf(_light_from["amb_e"], _light_to["amb_e"], k)
	env.fog_light_color = (_light_from["fog"] as Color).lerp(_light_to["fog"], k)
	sky.sky_top_color = (_light_from["top"] as Color).lerp(_light_to["top"], k)
	sky.sky_horizon_color = (_light_from["hor"] as Color).lerp(_light_to["hor"], k)
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = env.fog_light_color
	# the district has just put the sun where the new light wants it: come round to that from where it was
	var off := sun.position - pip.position
	sun.look_at_from_position(pip.position + (_light_from["off"] as Vector3).slerp(off, k), pip.position, Vector3.UP)
	if k >= 1.0:
		_light_t = -1.0


# --- Music and the beat ---------------------------------------------------------------------------------------

## music <mood> [fade beats]: the band's stems, from `silent` through `murk`, `reed`, `string`, `chimes` to `band` (all four).
## music off [seconds].
func _music(args: PackedStringArray) -> void:
	if args.is_empty():
		return
	var m := Music.ensure(self)
	if args[0] == "off":
		drop_music(_num(args, 1, 2.0))
		return
	_take_music(MUSIC_REACH)
	if m.track_path != TRACK:
		m.play_track_once(TRACK, 0.4)
	_set_mood(args[0], _num(args, 1, 1.0))


## track <id>: a whole recorded track (screen_music.json) in place of the band's stems, crossfading. The recordings are private,
## so when this one isn't on the machine nothing changes and this is false. `reach` is how far Pip can go before it stops.
func play_own(id: String, reach := MUSIC_REACH) -> bool:
	var path: String = ScreenMusic.data().get("tracks", {}).get(id, "")
	if path == "" or not FileAccess.file_exists(path):
		return false
	_take_music(reach)
	Music.ensure(self).play_track_once(path, 2.0)
	return true


## Gives the music back to the districts (DistrictMusic), if a scene or the race has it.
func drop_music(fade := 2.0) -> void:
	if _music_home == Vector2.INF:
		return
	_music_home = Vector2.INF
	Music.ensure(self).silence(fade)
	(host.get("district_music") as DistrictMusic).held = false


func _take_music(reach: float) -> void:
	var pip: Node3D = host.get("_pip")
	_music_home = Vector2(pip.position.x, pip.position.z)
	_reach = reach
	(host.get("district_music") as DistrictMusic).held = true


func _set_mood(mood: String, fade := 2.0) -> void:
	var m := Music.ensure(self)
	if m.track_path == TRACK and m.current_mood() != mood:
		m.set_mood(mood, "beat", fade)


## beat [n]: waits for the nth beat from now, so what comes next lands on the music.
func _to_beat(n: float) -> void:
	var goal := floorf(beat) + n
	while beat < goal:
		await get_tree().process_frame
		if not is_inside_tree():
			return  # the scene was left meanwhile


func _step_beat(delta: float) -> void:
	beat += delta * BPM / 60.0
	var song := night.song_beat() if night != null else -1.0
	if song >= 0.0:   # they dance to Pip's piano while he plays
		beat += wrapf(song - beat, -0.5, 0.5) * minf(1.0, delta * 6.0)
	KitBand.beat = beat
	var m := get_tree().root.get_node_or_null("Music") as Music
	if free_beat or m == null or m.track == null or m.track_path != TRACK:
		return
	var heard := m.heard_beat()
	if heard > 0.0:
		beat += wrapf(heard - beat, -0.5, 0.5) * minf(1.0, delta * 3.0)


# --- Lanterns -------------------------------------------------------------------------------------------------

## ready: waits (a few seconds at most) for the streets round Pip to be built, so a scene that starts the moment he lands has its
## lamps and its crowd. Use it under a fade.
func _built() -> void:
	var left := 8.0
	var idle := 0.0
	while left > 0.0 and idle < 0.4:   # the district looks for new streets five times a second
		await get_tree().process_frame
		if not is_inside_tree():
			return  # the scene was left meanwhile
		var dt := get_process_delta_time()
		left -= dt
		var pip: Node3D = host.get("_pip")
		var waiting := false
		for ch: Dictionary in (host.get("_chunks") as Dictionary).values():
			if ch["state"] != "ready" and float(host.call("_def_dist", ch["def"], Vector2(pip.position.x, pip.position.z))) < READY_REACH:
				waiting = true
		idle = 0.0 if waiting else idle + dt


## lamps dark <point>: every lamp and fairy string round the point goes out.
## lamps catch <beats>: they come back one after another on the half beat, nearest first, each with a chime.
## lamps some <how many> <beats>: only the nearest few of those still out, one at a time over the beats (a player comes in).
## Once lit, lamps swell in turn, every other one on every other beat, while the scene lasts.
func _lamps(args: PackedStringArray) -> void:
	if args.size() < 2:
		return
	if args[0] == "dark":
		var p := _point(args[1])
		if p != Vector3.INF:
			_find_lamps(p)
			_dark = true
			_lamps_dark()
	elif args[0] == "catch":
		var beats := float(args[1])
		var steps := maxi(int(beats * 2.0), 1)
		var first := floorf(beat) + 1.0
		var out := _lamp_plan.filter(func(l: Dictionary) -> bool: return l.get("beat", 0.0) == INF)
		for i in out.size():
			# a few at first, then more and more of them on every half beat
			var k := sqrt(float(i) / maxf(out.size() - 1, 1.0))
			out[i]["beat"] = first + roundf(k * steps) * 0.5
		_dark = false
		while beat < first + beats:
			await get_tree().process_frame
			if not is_inside_tree():
				return  # the scene was left meanwhile
	elif args[0] == "some":
		var few := _lamp_plan.filter(func(l: Dictionary) -> bool: return l.get("beat", 0.0) == INF).slice(0, int(args[1]))
		for i in few.size():
			few[i]["beat"] = floorf(beat) + 1.0 + roundf(_num(args, 2, 2.0) * 2.0 * i / few.size()) * 0.5


func _find_lamps(p: Vector3) -> void:
	_end_lamps()
	_lamp_at = p
	_gather_lamps()


## Adds every lamp and string round the point that isn't in the plan yet. Called again while the scene runs, because parts of
## the village may still be building when the lights go out, and theirs came on by themselves (LPR-10).
func _gather_lamps() -> Array[Dictionary]:
	var p := _lamp_at
	var known := {}
	for l in _lamp_plan:
		known[l["id"]] = true
	var found: Array[Dictionary] = []
	var bulbs: Array[MeshInstance3D] = []
	var shared: Material = host.call("_mat", 0, Color("ffd9a0"), Color.WHITE, 1.0, 0.9)
	var lights: Array = (host.get("_lamp_lights") as Array).filter(func(v: Variant) -> bool:
		return is_instance_valid(v) and not known.has((v as Node).get_instance_id()) and (v as Node3D).global_position.distance_to(p) <= LAMP_REACH)
	for mi: MeshInstance3D in host.find_children("*", "MeshInstance3D", true, false) if not lights.is_empty() else []:
		if mi.material_override == shared or mi.get_surface_override_material(0) == shared if mi.get_surface_override_material_count() > 0 else false:
			bulbs.append(mi)
	for om: OmniLight3D in lights:
		var d := om.global_position.distance_to(p)
		var mine: MeshInstance3D = null
		for b in bulbs:
			if b.global_position.distance_to(om.global_position) < 0.6:
				mine = b
		found.append({"id": om.get_instance_id(), "light": om, "energy": om.light_energy, "bulb": mine, "at": om.global_position, "d": d})
	var fairy: Node = host.get("_fairy")
	if fairy != null:
		for s: Dictionary in fairy.call("_live"):
			var bulbs_at: PackedVector3Array = s["bulbs"]
			if bulbs_at.is_empty() or known.has((s["node"] as Node).get_instance_id()):
				continue
			var at: Vector3 = (s["node"] as Node3D).global_position + bulbs_at[bulbs_at.size() / 2]
			if at.distance_to(p) < LAMP_REACH:
				found.append({"id": (s["node"] as Node).get_instance_id(), "string": s["node"], "at": at, "d": at.distance_to(p)})
	_lamp_plan.append_array(found)
	_lamp_plan.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
	return found


## Lamps built since the lights went out: out they go too, to catch along with the ones about as far away.
func _late_lamps(delta: float) -> void:
	_late_t -= delta
	if _lamp_at == Vector3.INF or _late_t > 0.0:
		return
	_late_t = 0.25
	var had := _lamp_plan.duplicate()
	var late := _gather_lamps()
	_put_out(late)
	if _dark:
		return
	for l in late:
		var at := beat
		for o: Dictionary in had:
			if float(o["d"]) <= float(l["d"]):
				at = maxf(at, float(o["beat"]))
		l["beat"] = at


func _lamps_dark() -> void:
	_put_out(_lamp_plan)


func _put_out(lamps: Array[Dictionary]) -> void:
	for l in lamps:
		l["beat"] = INF
		l["k"] = 0.0
		if l.has("string") and is_instance_valid(l["string"]):
			(l["string"] as Node3D).visible = false
		elif l.has("light") and is_instance_valid(l["light"]):
			l["energy"] = maxf((l["light"] as OmniLight3D).light_energy, 0.01)
			(l["light"] as OmniLight3D).visible = false
			var b: Variant = l["bulb"]
			if b != null and is_instance_valid(b):
				if not l.has("mat"):
					l["was"] = (b as MeshInstance3D).material_override
					l["mat"] = (host.call("_mat", 0, Color("ffd9a0"), Color.WHITE, 1.0, 0.9) as ShaderMaterial).duplicate()
				(l["mat"] as ShaderMaterial).set_shader_parameter("colour", Color("4a4540"))
				(l["mat"] as ShaderMaterial).set_shader_parameter("emit", 0.0)
				(b as MeshInstance3D).material_override = l["mat"]


func _step_lamps(delta: float) -> void:
	_late_lamps(delta)
	for i in _lamp_plan.size():
		var l := _lamp_plan[i]
		if not l.has("beat") or beat < float(l["beat"]):
			continue
		var k: float = l["k"]
		if k >= 1.0 and not l.has("halo"):
			continue
		if k <= 0.0:
			_catch(l, i)
		k = minf(k + delta / 0.5, 1.0)
		l["k"] = k
		var level := k + 1.6 * sin(k * PI) + k * 0.5 * exp(-3.0 * fposmod(beat - i % 2, 2.0))
		if l.has("light") and is_instance_valid(l["light"]):
			(l["light"] as OmniLight3D).light_energy = float(l["energy"]) * level
		if l.has("mat"):
			(l["mat"] as ShaderMaterial).set_shader_parameter("emit", 0.9 * level)
		if l.has("halo"):
			(l["halo_mat"] as ShaderMaterial).set_shader_parameter("strength", 0.7 * level * (0.94 + 0.06 * sin(beat * TAU + i)))


func _catch(l: Dictionary, i: int) -> void:
	if i % 2 == 0 or _lamp_plan.size() < 20:
		var n: int = CHIMES[[0, 2, 4, 3, 5, 7, 6, 8, 9, 7, 5, 4][i % 12]]
		_play("chime%d" % n, -17.0)
	if l.has("string"):
		if is_instance_valid(l["string"]):
			(l["string"] as Node3D).visible = true
		return
	if is_instance_valid(l["light"]):
		(l["light"] as OmniLight3D).visible = true
	if l.has("mat"):
		(l["mat"] as ShaderMaterial).set_shader_parameter("colour", Color("ffe2a8"))
	var m := ShaderMaterial.new()
	m.shader = GLOW
	m.set_shader_parameter("colour", WARM)
	m.set_shader_parameter("strength", 0.0)
	l["halo_mat"] = m
	l["halo"] = _quad(m, l["at"], 7.5)


func _quad(m: ShaderMaterial, at: Vector3, size: float, parent: Node = self) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	parent.add_child(mi)
	return mi


func _end_lamps() -> void:
	_dark = false
	_lamp_at = Vector3.INF
	for l in _lamp_plan:
		if l.has("halo"):
			var h: MeshInstance3D = l["halo"]
			var m: ShaderMaterial = l["halo_mat"]
			var tw := create_tween()
			tw.tween_property(m, "shader_parameter/strength", 0.0, 2.5)
			tw.tween_callback(h.queue_free)
		if l.has("string") and is_instance_valid(l["string"]):
			(l["string"] as Node3D).visible = (host.get("_fairy") as Node).get("night")
		if l.has("light") and is_instance_valid(l["light"]) and l.has("beat"):
			(l["light"] as OmniLight3D).visible = true
			(l["light"] as OmniLight3D).light_energy = l["energy"]
		if l.has("mat") and is_instance_valid(l["bulb"]):
			(l["bulb"] as MeshInstance3D).material_override = l["was"]
	_lamp_plan.clear()


# --- People brought in for a scene ----------------------------------------------------------------------------

## cast <id> <creature>[:skin] <point> <yaw> [h=1] [act=idle] [prop=log_drum] [plays=fiddle|pipe|drum] [y=0.8] [swirl=1] [glow=0.8] [lift=0] [hue=0] [fly=1]
func _cast_step(args: PackedStringArray, opt: Dictionary) -> void:
	if args.size() < 3:
		return
	_uncast(args[0])
	var at := _point(args[2])
	if at == Vector3.INF:
		return
	var kc := _creature(args[1].get_slice(":", 0), args[1].get_slice(":", 1) if args[1].contains(":") else "", opt)
	at.y = _floor(at.x, at.z) + float(opt.get("y", "0"))
	kc.position = at
	kc.rotation_degrees.y = _num(args, 3, 0.0)
	_cast[args[0]] = kc
	if lair != null:
		lair.dress(kc)
	if opt.has("fly"):
		_hover.append(args[0])


func _creature(kind: String, skin: String, opt: Dictionary) -> KitCreature:
	var kc := KitCreature.new()
	kc.creature = kind
	kc.skin = skin
	kc.height = float(opt.get("h", "1"))
	kc.hue_turn = float(opt.get("hue", "0"))
	kc.action = String(opt.get("act", "own"))
	kc.walking = true
	kc.swirl_eyes = opt.has("swirl")
	kc.glow = float(opt.get("glow", "0"))
	kc.lift = float(opt.get("lift", "0"))
	kc.instrument = String(opt.get("plays", "none"))
	if opt.has("prop"):
		var p := KitProp.new()
		p.prop = String(opt["prop"])
		var props: Array[KitProp] = [p]
		kc.props = props
	kc.scale = Vector3.ONE * 1.15
	add_child(kc)
	return kc


func _uncast(id: String) -> void:
	_keep.erase(id)
	_hover.erase(id)
	_glows.erase(id)
	if _cast.has(id) and is_instance_valid(_cast[id]):
		(_cast[id] as Node).queue_free()
	_cast.erase(id)


## crowd <how many> <point> <yaw> <from> <to> [arc=140]: villagers in curved rows, `from` to `to` metres off the point on the `yaw`
## side of it, all looking at it. Nobody stands in a wall, on Pip or on anyone cast before them. `dance` gets them dancing,
## `keep crowd` leaves them standing afterwards (they make way for Pip), crowd off sends them home.
func _crowd_step(args: PackedStringArray, opt: Dictionary) -> void:
	for id in _crowd_ids():
		_uncast(id)
	if args.size() < 5:
		return
	var mid := _point(args[1])
	if mid == Vector3.INF:
		return
	var arc := deg_to_rad(float(opt.get("arc", "140")))
	var taken: Array[Vector3] = [_point("Pip")]
	for id: String in _cast:
		taken.append(cast_position(id))
	var made := 0
	var r := float(args[3])
	var row := 0
	while r <= float(args[4]) and made < int(args[0]):
		var places := maxi(int(arc * r / CROWD_GAP), 2)
		for k in places:
			if made >= int(args[0]):
				break
			var jog := sin(row * 5.1 + k * 2.3)   # nobody lines up like fence posts
			var a := deg_to_rad(float(args[2])) + arc * ((k + 0.5 * (row % 2)) / float(places - 1) - 0.5) + jog * 0.25 / r
			var at := mid + Vector3(sin(a), 0, cos(a)) * (r + cos(row * 3.7 + k * 4.1) * 0.3)
			if taken.any(func(t: Vector3) -> bool: return Vector2(t.x - at.x, t.z - at.z).length() < 1.05) or not host.call("_free", Vector2(at.x, at.z)):
				continue
			var kind: Array = AUDIENCE[(made * 7 + row) % AUDIENCE.size()]
			var look := {"act": ["idle", "idle_2", "chat"][made % 3], "h": "%.2f" % [0.95, 1.08, 0.86, 1.0, 0.8][made % 5],
					"hue": "%.2f" % (fmod(made * 0.23, 1.0) if kind[0] == "frog" or kind[0] == "squirrel" else 0.0)}
			if made % 4 == 1:
				look["prop"] = ["boater_hat", "bead_necklace", "round_glasses"][(made / 4) % 3]
			var kc := _creature(kind[0], kind[1], look)
			at.y = _floor(at.x, at.z)
			kc.position = at
			kc.rotation.y = a + PI + jog * 0.2
			_cast["crowd_%d" % made] = kc
			made += 1
		r += CROWD_ROW
		row += 1


func _crowd_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in _cast:
		if id.begins_with("crowd_"):
			out.append(id)
	return out


## Those who stayed on after the scene step out of Pip's way as he comes through, and out of the way of whoever is leaving.
func _make_way(delta: float) -> void:
	var coming: Array[Node3D] = []
	if not on:
		coming.append(host.get("_pip"))
	for l in _leavers:
		if is_instance_valid(l["node"]):
			coming.append(l["node"])
	for id in _keep:
		if not id.begins_with("crowd_") or not is_instance_valid(_cast.get(id)):
			continue
		var node := _cast[id] as Node3D
		for who in coming:
			var off := Vector2(node.position.x - who.position.x, node.position.z - who.position.z)
			if off.length() >= CROWD_ROOM:
				continue
			# a shuffle for a heron, or for a Pip who was standing among them as the scene ended; a hop aside once he is running
			var haste := 1.5 if on or who != host.get("_pip") else lerpf(1.0, 9.0, clampf(_off_for / 2.5, 0.0, 1.0))
			var to := off.normalized() * (CROWD_ROOM - off.length()) * minf(1.0, delta * haste)
			if host.call("_free", Vector2(node.position.x, node.position.z) + to):
				node.position += Vector3(to.x, 0, to.y)


## place <Pip | cast id> <x,z> [yaw]: puts someone somewhere at once (under a cut or a fade).
func _place(args: PackedStringArray) -> void:
	if args.size() < 2:
		return
	var who: Node3D = host.get("_pip") if args[0].to_lower() == "pip" else _cast.get(args[0]) as Node3D
	var at := _point(args[1])
	if who == null or at == Vector3.INF:
		return
	who.position = at
	if args.size() > 2:
		who.rotation_degrees.y = float(args[2])


## move <Pip | cast id> <point> <seconds> [y]: glides or walks someone there, facing the way they go.
func _move(args: PackedStringArray) -> void:
	var is_pip := args.size() > 0 and args[0].to_lower() == "pip"
	if args.size() < 3 or not (is_pip or _cast.has(args[0])):
		return
	var who: Node3D = host.get("_pip") if is_pip else _cast[args[0]] as Node3D
	var at := _point(args[1])
	if at == Vector3.INF:
		return
	at.y += _num(args, 3, 0.0)
	var d := at - who.position
	if Vector2(d.x, d.z).length() > 0.1:
		who.rotation.y = atan2(d.x, d.z)
	if is_pip:
		await _walk_pip(who, at, maxf(float(args[2]), 0.01))
		return
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(who, "position", at, float(args[2]))
	await tw.finished


## Pip walks a planned line in a planned time, wherever the district would let him tread.
func _walk_pip(pip: Node3D, to: Vector3, secs: float) -> void:
	var from := pip.position
	var mine := _scene
	var anim: AnimationPlayer = host.get("_pip_anim")
	if anim != null:
		var gait: Array = PipLoops.gait(from.distance_to(to) / secs / pip.scale.x, false)
		anim.play(gait[0])
		anim.speed_scale = gait[1]
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if mine != _scene:
			break
		t += get_process_delta_time()
		var p := from.lerp(to, minf(t / secs, 1.0))
		pip.position = Vector3(p.x, _floor(p.x, p.z), p.z)
	if anim != null:
		anim.play("pip_idle")
		anim.speed_scale = 1.0


## march <how many> <seconds> <x,z> <x,z> ...: swirl-eyed visitors along a path in ones, twos and threes, purple mist leading them
## and hanging round them. march off sends them away.
func _march_step(args: PackedStringArray) -> void:
	if args.size() == 2 and args[0] == "to":
		_march_s = float(args[1])
		_step_march(0.0)
		return
	_march_clear()
	if args.size() < 4:
		return
	_march_path.clear()
	var length := 0.0
	for i in range(2, args.size()):
		var p := _point(args[i])
		if not _march_path.is_empty():
			length += p.distance_to(_march_path[-1])
		_march_path.append(p)
	_march_speed = length / maxf(float(args[1]), 0.1)
	_march_s = 0.0
	var back := 0.0
	var i := 0
	var g := 0
	while i < int(args[0]):
		var size: int = MARCH_GROUPS[g % MARCH_GROUPS.size()]
		for j in mini(size, int(args[0]) - i):
			var kind: Array = CROWD_KINDS[(i * 5 + g) % CROWD_KINDS.size()]
			var opt := {"swirl": "1", "act": "walk", "h": "%.2f" % [1.0, 1.12, 0.92, 1.05, 0.86][i % 5], "hue": "%.2f" % fmod(i * 0.17, 1.0)}
			if i % 3 == 0:
				opt["prop"] = ["boater_hat", "bead_necklace", "round_glasses"][(i / 3) % 3]
			var kc := _creature(kind[0], kind[1], opt)
			var side: float = (j - (size - 1) * 0.5) * 1.35 + [0.5, -0.7, 0.1, 0.9, -0.3][g % 5]
			_march.append({"node": kc, "back": back + [0.0, 1.1, 0.4][j], "side": side, "phase": i * 1.7})
			i += 1
		var m := PurpleMist.make(1.3, 14)
		add_child(m)
		_march.append({"node": m, "back": back + 0.5, "side": 0.0, "phase": g * 2.1, "mist": true})
		back += [3.4, 4.6, 3.0, 5.2][g % 4]
		g += 1
	for lead in 3:   # the mist goes first, feeling its way
		var m := PurpleMist.make(1.0, 22, 0.36)
		add_child(m)
		_march.append({"node": m, "back": -2.4 - lead * 1.7, "side": 0.0, "phase": lead * 1.1, "mist": true, "wind": 1.3})
	_step_march(0.0)


func _step_march(delta: float) -> void:
	if _march.is_empty():
		return
	_march_s += delta * _march_speed
	for m in _march:
		var node: Node3D = m["node"]
		var s: float = _march_s - float(m["back"])
		var seg := 0
		var left := maxf(s, 0.0)
		while seg < _march_path.size() - 2 and left > _march_path[seg].distance_to(_march_path[seg + 1]):
			left -= _march_path[seg].distance_to(_march_path[seg + 1])
			seg += 1
		var a := _march_path[seg]
		var b := _march_path[seg + 1]
		var dir := (b - a).normalized()
		var p := a + dir * minf(left, a.distance_to(b)) if s >= 0.0 else a + dir * s
		# nobody quite holds the line, and the mist at the front winds from side to side
		p += Vector3(dir.z, 0, -dir.x) * (float(m["side"]) + float(m.get("wind", 0.25)) * sin(_march_s * 0.45 + float(m["phase"])))
		p.y = float(host.call("stand_y", p.x, p.z))
		if delta <= 0.0:
			node.rotation.y = atan2(dir.x, dir.z)
		node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 5.0))
		node.position = p


func _march_clear() -> void:
	for m in _march:
		if m.has("mist"):
			(m["node"] as PurpleMist).fade()
		else:
			(m["node"] as Node).queue_free()
	_march.clear()


# --- Dancing and stamping -------------------------------------------------------------------------------------

## dance on [point]: everyone near dances to the beat (and turns to the point): three dances between them, each stretched to whole
## beats (SharedClips.DANCES). Players keep playing, and those with no legs for it bob. dance off.
func _dance_step(args: PackedStringArray) -> void:
	_dance_on = args.is_empty() or args[0] != "off"
	if not _dance_on:
		return
	_dance_look = _point(args[1]) if args.size() > 1 else Vector3.INF
	_drop_dancers()
	var mid: Vector3 = host.get("_cam_focus")
	var seen: Array[Node3D] = []
	for n: Dictionary in host.get("_active_npcs"):
		for key: String in ["node", "swirl_node"]:
			var v: Variant = n.get(key)
			if v == null or not is_instance_valid(v) or seen.has(v):
				continue
			if key == "swirl_node" and (v as KitCreature).swirl_eyes:
				continue
			var node := v as Node3D
			if node.global_position.distance_to(mid) < 48.0:
				seen.append(node)
				_dancers.append({"node": node, "y": node.position.y, "scale": node.scale, "npc": true})
	for node: Node3D in (host.get("murk_fight") as MurkFight).extras() if host.get("murk_fight") != null else []:
		_dancers.append({"node": node, "y": node.position.y, "scale": node.scale, "npc": true})
	for id: String in _cast:
		if id != "firefly" and is_instance_valid(_cast[id]):
			var c := _cast[id] as Node3D
			_dancers.append({"node": c, "y": c.position.y, "scale": c.scale, "npc": false})
	var pip: Node3D = host.get("_pip")
	_dancers.append({"node": pip, "y": pip.position.y, "scale": pip.scale, "npc": false})
	var i := 0
	for d in _dancers:
		i += 1
		if d["node"] == pip:
			d["steps"] = host.get("_pip_anim")
			PipLoops.dance(d["steps"], beat, BPM)
			continue
		var kc := d["node"] as KitCreature
		if kc != null:
			if kc.instrument == "none" and not kc.swirl_eyes and kc.can_dance():
				kc.dance(i, beat, BPM)
				d["steps"] = kc
			continue
		var anim := (d["node"] as Node).find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim != null and SharedClips.dance(anim, i, beat, BPM):
			anim.set_meta("speed_was", anim.speed_scale)
			anim.speed_scale = 1.0
			d["steps"] = anim


func _step_dance(delta: float) -> void:
	if _dancers.is_empty():
		return
	_dance_k = move_toward(_dance_k, 1.0 if _dance_on else 0.0, delta / 1.2)
	for d in _dancers:
		if not is_instance_valid(d["node"]):
			continue
		var node := d["node"] as Node3D
		if not _stomper.is_empty() and _stomper["node"] == node:
			continue
		if d.has("steps"):   # a proper dance: only the turn toward the band is ours
			if node == host.get("_pip") and (d["steps"] as AnimationPlayer).current_animation == "pip_idle":
				PipLoops.dance(d["steps"], beat, BPM)   # he walked somewhere meanwhile
			_face_dance(d, node, delta)
			continue
		var hop := absf(sin(beat * PI)) * _dance_k * (0.35 if node is KitCreature and (node as KitCreature).instrument != "none" else 1.0)
		var land := pow(1.0 - absf(sin(beat * PI)), 4.0) * _dance_k   # a squash as they land, on the beat itself
		node.position.y = float(d["y"]) + hop * 0.2
		node.scale = (d["scale"] as Vector3) * Vector3(1.0 + land * 0.07, 1.0 - land * 0.1, 1.0 + land * 0.07)
		_face_dance(d, node, delta)
	if not _dance_on and _dance_k <= 0.0:
		_drop_dancers()


func _face_dance(d: Dictionary, node: Node3D, delta: float) -> void:
	if d["npc"] and _dance_look != Vector3.INF:
		var to := _dance_look - node.global_position
		node.rotation.y = lerp_angle(node.rotation.y, atan2(to.x, to.z), minf(1.0, delta * 5.0))


func _drop_dancers() -> void:
	for d in _dancers:
		var steps: Variant = d.get("steps")
		if steps != null and is_instance_valid(steps):
			if steps is KitCreature:
				(steps as KitCreature).play_clip("")
			elif d["node"] == host.get("_pip"):
				PipLoops.stop_dance(steps)
			else:
				(steps as AnimationPlayer).speed_scale = (steps as AnimationPlayer).get_meta("speed_was", 1.0)
				SharedClips.stop_dance(steps)
		if is_instance_valid(d["node"]):
			(d["node"] as Node3D).position.y = d["y"]
			(d["node"] as Node3D).scale = d["scale"]
	_dancers.clear()


## stomp <npc id | cast id> <beats> [push=3]: they jump and land on every beat, and the ground, the lamps and the murk feel it.
func _stomp(args: PackedStringArray, opt: Dictionary) -> void:
	if args.is_empty():
		return
	var node := _somebody(args[0])
	if node == null:
		return
	var y := node.position.y
	var push := float(opt.get("push", "2.5"))
	var first := floorf(beat) + 1.0
	var n_beats := int(_num(args, 1, 4.0))
	_stomper = {"node": node}
	var done := 0
	var mine := _scene
	while done < n_beats:
		await get_tree().process_frame
		if not is_inside_tree():
			return  # the scene was left meanwhile
		if not is_instance_valid(node):
			break
		if mine != _scene:   # skipped in mid-air
			node.position.y = y
			break
		var k := beat - (first + done - 1.0)       # 0 on the last landing, 1 on the next
		node.position.y = y + maxf(sin(clampf((k - 0.35) / 0.65, 0.0, 1.0) * PI), 0.0) * 0.8
		if k >= 1.0:
			done += 1
			node.position.y = y
			_land(Vector3(node.position.x, y, node.position.z), push)
	_stomper = {}


## The node a story npc is drawn with. One that never strolls isn't in the npc's entry, so look for the body at its spot.
func _body_of(n: Dictionary) -> Node3D:
	for key: String in ["node", "swirl_node"]:
		if n.get(key) != null and is_instance_valid(n[key]):
			return n[key]
	var best: Node3D = null
	var bd := 0.35
	for c: Node3D in host.find_children("*", "Node3D", true, false):
		if c.scene_file_path.contains("/creatures/"):
			var d := Vector2(c.global_position.x - n["pos"].x, c.global_position.z - n["pos"].z).length()
			if d < bd:
				bd = d
				best = c
	return best


func _land(at: Vector3, push: float) -> void:
	_play("thump", -3.0)
	_shake = maxf(_shake, 0.16)
	if murk != null:
		murk.jolt(push)
	for i in 2:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.86
		tm.outer_radius = 1.0
		tm.rings = 48
		tm.ring_segments = 6
		ring.mesh = tm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(1.0, 0.78, 0.42, 0.75)
		ring.material_override = m
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = at + Vector3(0, 0.12, 0)
		ring.scale = Vector3(0.4, 0.5, 0.4)
		add_child(ring)
		var reach := 13.0 + i * 7.0
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(ring, "scale", Vector3(reach, 0.5, reach), 0.95 + i * 0.25)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.95 + i * 0.25)
		tw.chain().tween_callback(ring.queue_free)


## face <npc id | cast id | crowd> <point> [seconds]: they turn to look that way, a crowd not quite all at once.
func turn(id: String, to: Vector3, secs: float) -> void:
	if id == "crowd":
		var all := _crowd_ids()
		for i in all.size():
			turn(all[i], to, secs * (0.6 + 0.4 * fmod(i * 0.618, 1.0)))
		if secs > 0.0:
			await get_tree().create_timer(secs).timeout
		return
	var node := _somebody(id)
	if node == null or to == Vector3.INF:
		return
	var d := to - node.global_position
	var yaw := node.rotation.y + angle_difference(node.rotation.y, atan2(d.x, d.z))
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "rotation:y", yaw, maxf(secs, 0.01))
	await tw.finished


## act <npc id | cast id> <clip>: one of the shared clips (SharedClips: wave, hit, jump, victory ...) once, for a body that has the
## bones for it, then back to standing.
func _act(args: PackedStringArray) -> void:
	var node := _somebody(args[0]) if args.size() > 1 else null
	if node == null:
		return
	var react: NpcReact = host.get("_react")
	_acting.append(node)
	await get_tree().create_timer(react._clip(node, args[1])).timeout
	_stop_acting(node)


func _stop_acting(node: Node3D) -> void:
	_acting.erase(node)
	if not is_instance_valid(node):
		return
	if node is KitCreature:
		(node as KitCreature).play_clip("")
	elif NpcReact._anim(node) != null:
		SharedClips.stop_act(NpcReact._anim(node))


## Someone brought in for the scene, or the body of a story npc. Null if neither is here.
func _somebody(id: String) -> Node3D:
	var node := _cast.get(id) as Node3D
	for n: Dictionary in host.get("_active_npcs"):
		if node == null and n.get("story", "") == id:
			node = _body_of(n)
	return node


# --- The murk -------------------------------------------------------------------------------------------------

## murk <rise 0..1> <lip metres> [seconds]: how high it stands over the wall, and how close to the middle its front has come.
## murk gone [seconds].
func _murk_step(args: PackedStringArray, _opt: Dictionary) -> void:
	if args.is_empty():
		return
	_ensure_murk()
	if args[0] == "gone":
		var tg := murk.go(0.0, MurkWall.FAR_LIP + 2.0, _num(args, 1, 3.0))
		if tg != null:
			await tg.finished
		return
	var tw := murk.go(float(args[0]), _num(args, 1, 17.0), _num(args, 2, 0.0))
	if tw != null:
		await tw.finished


func _ensure_murk() -> void:
	if murk == null:
		murk = MurkWall.new()
		murk.lamps = host.get("_lamp_lights")
		murk.position = Vector3(MURK_AT.x, float(host.call("_ground_y", MURK_AT.x, MURK_AT.y)), MURK_AT.y)
		add_child(murk)


## Between the two murk scenes the murk is really there: it stands over the houses, and its edge comes and goes with how many of
## the ring are awake (MurkFight). The band's tune thins and fills out with them too. A loaded save finds it the same way.
func _keep_murk() -> void:
	var pip: Node3D = host.get("_pip")
	var away := Vector2(pip.position.x, pip.position.z).distance_to(MURK_AT)
	var near := away < 130.0
	var due: bool = near and GameState.get_flag("murk_arrived") == true and GameState.get_flag("wickwater_done") != true
	var fight: MurkFight = host.get("murk_fight")
	if not due or not fight.fighting:
		_fight_level = -1.0
	if not due:
		if murk != null and (not near or GameState.get_flag("wickwater_done") == true):
			murk.queue_free()
			murk = null
		return
	var up := fight.strength() if fight.fighting else 1.0
	var want := 17.0 + up * 4.5
	if murk == null:
		_ensure_murk()
		murk.go(0.8, want, 0.0)
	elif absf(murk.lip - want) > 0.4 and (murk._tw == null or not murk._tw.is_running()):
		murk.go(0.92 - up * 0.2, want, 1.6)
	if away < MURK_MUSIC and fight.fighting:
		var m := Music.ensure(self)
		if _music_home == Vector2.INF or m.track_path != TRACK:   # the fight's own start, a loaded save, or back from a walk
			_take_music(MUSIC_REACH)
			m.play_track_once(TRACK, 2.0)
		_fight_level = 1.0 + 4.0 * up


## While the visitors are being woken the band's own tune plays all over the market, thin at first: each group that wakes lets
## more of it through, until the whole band is in (the stems of TRACK). Mistle's thanks hands the music back.
func _keep_visitors() -> void:
	var pip: Node3D = host.get("_pip")
	var near := Vector2(pip.position.x, pip.position.z).distance_to(VISITORS_AT) < VISITORS_REACH
	var due: bool = near and GameState.get_flag("visitors_asked") == true and GameState.get_flag("visitors_woken") != true
	if not due:
		if _visitor_level >= 0.0:
			_visitor_level = -1.0
			if _music_home != Vector2.INF and Music.ensure(self).track_path == TRACK:
				drop_music(5.0)
		return
	var total := VillagerTracker.total("Visitors") + 1
	var awake := VillagerTracker.woken_count("Visitors") + (1 if GameState.get_npc_flag("second_drummer", "woken") == true else 0)
	if _visitor_level < 0.0 or _music_home == Vector2.INF:
		_take_music(INF)
		var m := Music.ensure(self)
		if m.track_path != TRACK:
			m.play_track_once(TRACK, 3.0)
	_visitor_level = 1.0 + 4.0 * awake / maxf(total, 1.0)
	if awake > _visitors_heard and _visitors_heard >= 0:
		for i in 3:   # each group is a step further up
			_play_later("chime%d" % CHIMES[mini(awake - 1 + i, CHIMES.size() - 1)], i * 60.0 / BPM * 0.5)
	_visitors_heard = awake


func _play_later(id: String, secs: float) -> void:
	await get_tree().create_timer(maxf(secs, 0.01)).timeout
	_play(id, -13.0)


## drink <cast id> <seconds>: the murk streams off the wall in ribbons into someone (Firefly), who swells with light.
func _drink_step(args: PackedStringArray) -> void:
	if args.size() < 2 or not _cast.has(args[0]):
		return
	var n := 240
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sph := SphereMesh.new()
	sph.radius = 0.34
	sph.height = 0.68
	sph.radial_segments = 8
	sph.rings = 4
	mm.mesh = sph
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 60, 120))
	mi.position = Vector3(MURK_AT.x, 0, MURK_AT.y)
	add_child(mi)
	var secs := float(args[1])
	_drink = {"mm": mm, "mi": mi, "who": args[0], "t": 0.0, "secs": secs}
	if murk != null:
		murk.go(0.0, MurkWall.FAR_LIP, secs * 0.92)
	await get_tree().create_timer(secs).timeout


func _step_drink(delta: float) -> void:
	if _drink.is_empty():
		return
	_drink["t"] = float(_drink["t"]) + delta
	var t: float = _drink["t"]
	var secs: float = _drink["secs"]
	var mm: MultiMesh = _drink["mm"]
	var to := cast_position(_drink["who"])
	if t > secs or to == Vector3.INF:
		(_drink["mi"] as Node).queue_free()
		_drink = {}
		return
	to += Vector3(0, 0.35, 0) - (_drink["mi"] as Node3D).position
	const FLIGHT := 2.0
	for i in mm.instance_count:
		var born := fmod(i * 0.61803, 1.0) * maxf(secs - FLIGHT, 0.1)
		var k := (t - born) / FLIGHT
		if k <= 0.0 or k >= 1.0:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		var arm := (i % 7) * TAU / 7.0 + born * 0.35
		var from := Vector3(sin(arm), 0.0, cos(arm)) * 24.0 + Vector3(0, 1.0 + 6.0 * fmod(i * 0.37, 1.0), 0)
		var e := k * k * (3.0 - 2.0 * k)
		var p := from.lerp(to, e)
		var side := Vector3(cos(arm), 0.0, -sin(arm))
		p += side * sin(k * PI) * 6.0 + Vector3(0, sin(k * PI) * 3.0, 0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * lerpf(1.5, 0.15, e)), p))
		mm.set_instance_color(i, Color("1d2a18").lerp(Color("b9d84a"), e * e))


## glow <cast id | npc id> <strength> [seconds] [size]: a soft light round someone.
func _glow_step(args: PackedStringArray) -> void:
	var where := _point(args[0]) if args.size() > 1 else Vector3.INF
	if where == Vector3.INF:
		return
	var secs := _num(args, 2, 1.0)
	var size := _num(args, 3, 2.4)
	var m: ShaderMaterial
	if _glows.has(args[0]):
		m = _glows[args[0]][0]
	else:
		m = ShaderMaterial.new()
		m.shader = GLOW
		m.set_shader_parameter("colour", Color("e8ff8a"))
		m.set_shader_parameter("strength", 0.0)
		_glows[args[0]] = [m, _quad(m, Vector3(0, 0.3, 0), 1.0, _cast[args[0]]) if _cast.has(args[0]) else _quad(m, where + Vector3(0, float(host.call("_ground_y", where.x, where.z)) - where.y + 0.6, 0), 1.0)]
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(m, "shader_parameter/strength", float(args[1]), maxf(secs, 0.01))
	tw.tween_property(_glows[args[0]][1], "scale", Vector3.ONE * size, maxf(secs, 0.01))
	await tw.finished


## spot <point> <energy> [seconds] [y=2.2] [range=7]: one warm light, a candle or a stage lamp, that goes when the scene does.
func _spot_step(args: PackedStringArray, opt: Dictionary) -> void:
	var p := _point(args[0]) if args.size() > 1 else Vector3.INF
	if p == Vector3.INF:
		return
	if _spot == null:
		_spot = OmniLight3D.new()
		_spot.light_color = WARM
		_spot.light_energy = 0.0
		_spot.omni_attenuation = 1.2
		add_child(_spot)
	_spot.omni_range = float(opt.get("range", 7.0))
	_spot.position = Vector3(p.x, _floor(p.x, p.z) + float(opt.get("y", 2.2)), p.z)
	create_tween().tween_property(_spot, "light_energy", float(args[1]), maxf(_num(args, 2, 0.0), 0.01))


## festoon: the festival's lights go up on the bandstand, round its posts and out to the nearest lamps. They stay up while the
## Green is loaded, and go up again with it once the festival has been (`festival_over`).
func _festoon() -> void:
	_strung.assign(_strung.filter(func(n: Variant) -> bool: return is_instance_valid(n)))
	var fairy: Node = host.get("_fairy")
	if not _strung.is_empty() or fairy == null:
		return
	var lamps: Array[Vector3] = []
	for v: Variant in host.get("_lamp_lights"):
		if is_instance_valid(v):
			var at := (v as Node3D).global_position
			var far := Vector2(at.x, at.z).distance_to(STAGE)
			if far > 7.0 and far < 24.0:
				lamps.append(Vector3(at.x, float(host.call("_ground_y", at.x, at.z)), at.z))
	if lamps.is_empty():
		return   # the Green isn't built yet
	var ground := Callable(host, "_ground_y")
	var posts: Array[Vector3] = []
	var turn := deg_to_rad(STAGE_YAW)
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var q := STAGE + (c * STAGE_POST).rotated(-turn)
		posts.append(Vector3(q.x, float(host.call("_ground_y", q.x, q.y)), q.y))
	_strung.append(fairy.call("add_string", self, posts, 3.6, true, ground))
	var used := {}
	for i in posts.size() * 2:
		var post := posts[i % posts.size()]
		var best := -1
		for j in lamps.size():
			if not used.has(j) and (best < 0 or lamps[j].distance_to(post) < lamps[best].distance_to(post)):
				best = j
		if best >= 0 and lamps[best].distance_to(post) < 20.0:
			used[best] = true
			var line: Array[Vector3] = [post, lamps[best]]
			_strung.append(fairy.call("add_string", self, line, 3.7, false, ground))


# --- Pip's piano ------------------------------------------------------------------------------------------------

## piano set <x,z> [turn=degrees] [murk]: a piano on the ground there, everyone gone to bed and the music off; with `murk`, nobody
## goes to bed and it is the murk he plays against. `turn` is where it is watched from, 0 the south. Then, in order: piano look (is anyone
## up?), piano sit, piano play (the song: with `murk`, the player's part), piano gaze (straight at us), piano wave, piano down (off the
## stool), piano gone. NightPiano.
func _piano_step(args: PackedStringArray, opt: Dictionary) -> void:
	if args.is_empty():
		return
	if args[0] == "set":
		var at := _point(args[1]) if args.size() > 1 else Vector3.INF
		if at == Vector3.INF:
			return
		_end_night()
		_take_music(INF)
		Music.ensure(self).silence(2.0)
		var against := args.has("murk")
		if against:
			_ensure_murk()
		night = NightPiano.bring(host, at, _song_seconds(), float(opt.get("turn", "0")), murk if against else null)
		night.autopilot = night.only_seconds > 0.0
		night.cinema = self
		night.from_seconds = _song_option("from", 0.0)
		night.speed = _song_option("speed", 1.0)
		night.fumble = int(_song_option("fumble", 0.0))
		return
	if night == null:
		push_warning("Cinema3D: 'piano %s' before 'piano set'" % args[0])
		return
	match args[0]:
		"look":
			await night.look()
		"sit":
			await night.sit()
		"play":
			await night.play()
		"gaze":
			await night.gaze()
		"wave":
			await night.wave()
		"down":
			await night.down()
		"gone":
			_end_night()


## Probes hear a few seconds of the song, played for them; so does a film, or as much as `--song=<seconds>` says.
func _song_seconds() -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--song="):
			return float(a.trim_prefix("--song="))
	return 6.0 if free_beat else 0.0


## For films of the band: `--song-from=<seconds>`, `--song-speed=<times>`, `--song-fumble=<every so many notes>` (NightPiano).
func _song_option(which: String, otherwise: float) -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--song-%s=" % which):
			return float(a.get_slice("=", 1))
	return otherwise


func _end_night() -> void:
	if night == null:
		return
	night.gone()
	night = null
	drop_music(1.0)


# --- The dream --------------------------------------------------------------------------------------------------

## dream <x,z>: the bluebell glade there with the woman in it, whatever the story has planted (THE-245). The village's own
## glade is used when it is up; its square may have been built before its chapter, without one. dream off: she goes.
func _dream_step(args: PackedStringArray) -> void:
	_end_dream()
	if args.is_empty() or args[0] == "off":
		return
	var at := _point(args[0])
	if at == Vector3.INF:
		return
	for n: Node in get_tree().get_nodes_in_group(&"bluebell_glades"):
		if (n as Node3D).global_position.distance_to(at) < 12.0:
			dream = n
	if dream == null:
		dream = BluebellGlade.new()
		_dream_made = true
		host.add_child(dream)
		dream.setup(host, at, DREAM_RADIUS, DREAM_SEED)
	story.set("shows", 0.0)
	dream.dreamt = true
	for n: Node in host.find_children("*", "Node3D", true, false):
		if n is DriftLight:   # the light that leads him to her by day has nothing to do here
			_hide(n)


func _end_dream() -> void:
	if is_instance_valid(dream):
		dream.dreamt = false
		if _dream_made:
			dream.queue_free()
	dream = null
	_dream_made = false


## rest on [secs]: Pip shuts his eyes where he stands and keeps a leaf in the air; rest off [secs]: he opens them and it drops.
## He never sleeps (DECISIONS, 2026-12-23), so this is what a scene uses wherever anybody else would.
func _rest_step(args: PackedStringArray) -> void:
	var on := not args.is_empty() and args[0] == "on"
	if _rester == null:
		if not on:
			return
		_rester = PipRester.give(host.get("_pip"))
	var secs := _num(args, 1, 0.9)
	_rester.leaf.on = false
	if secs > 0.0:
		var tw := create_tween()
		tw.tween_property(_rester.pose, "doze", 1.0 if on else 0.0, secs)
		await tw.finished
	_rester.pose.doze = 1.0 if on else 0.0
	_rester.leaf.on = on


## lair on: Lowmere's basin, far outside the village, with its middle at 0,2600 (LowmereGlimpse); do it under a fade, before the
## people in it are cast. lair shape <x,z from the middle> <yaw> [secs]: the smoke makes a little Pip there. lair burst: it is
## trodden out. lair eyes <secs>: the dark behind opens its eyes. lair off. Pip and the village stay where they are.
func _lair_step(args: PackedStringArray) -> void:
	if args.is_empty() or args[0] == "off":
		_end_lair()
	elif args[0] == "on":
		_end_lair()
		lair = LowmereGlimpse.new()
		host.add_child(lair)
		lair.setup(host.get("_cam"), float(host.call("_ground_y", LowmereGlimpse.AT.x, LowmereGlimpse.AT.y)))
	elif lair == null:
		return
	elif args[0] == "shape" and args.size() > 1:
		var xz := args[1].split_floats(",")
		await lair.show_shape(Vector2(xz[0], xz[1]), _num(args, 2, 0.0), _num(args, 3, 1.5))
	elif args[0] == "burst":
		lair.burst_shape()
		_play("thump", -1.0)
		_shake = maxf(_shake, 0.2)
	elif args[0] == "eyes":
		await lair.open_eyes(_num(args, 1, 3.0))


func _end_lair() -> void:
	if is_instance_valid(lair):
		lair.free()   # at once, so the camera has the village's air back before the next picture
	lair = null


# --- A moment's own room, and what is acted in it ---------------------------------------------------------------

## room on <toad | chamber | baths>: an indoor set far outside the village with its middle at 0,2600 (MomentSet). Do it under a fade,
## before anyone in it is cast; `place Pip 0,2602` brings him in too. Other `room` steps are the set's own (MomentSet.effect):
## room mist <0..1> [secs] (how far the murk has crept in at the toad's), room papers, room steam <0..1> <secs>, room wake, room splash. room off: Pip is back where he stood.
func _room_step(args: PackedStringArray) -> void:
	if args.is_empty() or args[0] == "off":
		_end_room()
	elif args[0] == "on":
		_end_room()
		if args.size() < 2 or not MomentSet.knows(args[1]):
			push_warning("Cinema3D: no room called '%s'" % " ".join(args))
			return
		var pip: Node3D = host.get("_pip")
		_room_was = {"at": pip.position, "yaw": pip.rotation.y, "frozen": host.get("stream_frozen")}
		host.set("stream_frozen", true)   # or the village packs itself away while he is out
		room = TaleSet.new() if args[1] == "tale" else MomentSet.new()
		room.kind = args[1]
		host.add_child(room)
		room.setup(host.get("_cam"), host.get("_sun"), float(host.call("_ground_y", MomentSet.AT.x, MomentSet.AT.y)))
		_pip_by_lamplight(false)
	elif is_instance_valid(room):
		await room.effect(args, _cast)


## Out of doors after dark Pip is painted in the night's colour (FairyLights); in a lit room he is himself.
func _pip_by_lamplight(night_out: bool) -> void:
	var fairy: Node = host.get("_fairy")
	if fairy != null and fairy.get("night") == true:
		for m: ShaderMaterial in fairy.get("_pip_mats"):
			m.set_shader_parameter("ambient_mix", 1.0 if night_out else 0.0)


func _end_room() -> void:
	if not is_instance_valid(room):
		room = null
		return
	var pip: Node3D = host.get("_pip")
	if room.holds(pip.position):
		pip.position = _room_was["at"]
		pip.rotation.y = _room_was["yaw"]
	for id: String in _cast.keys():
		if room.holds(cast_position(id)):
			_uncast(id)
	host.set("stream_frozen", _room_was["frozen"])
	room.free()   # at once, so the camera has the village's air back before the next picture
	room = null
	_pip_by_lamplight(true)
	drop_music(2.0)


## The scene is over: they stop dancing one by one, each easing to a stand, and not the whole square on one frame.
func _rest_dancers() -> void:
	var pip: Node3D = host.get("_pip")
	for d in _dancers:
		var node: Variant = d["node"]
		if not is_instance_valid(node):
			continue
		if node == pip:
			if d.has("steps") and is_instance_valid(d["steps"]):
				PipLoops.stop_dance(d["steps"])
			continue
		var tw := (node as Node3D).create_tween()
		tw.tween_property(node, "position:y", float(d["y"]), 0.3)
		tw.parallel().tween_property(node, "scale", d["scale"], 0.3)
		if d.has("steps"):
			var wait := (node as Node3D).create_tween()
			wait.tween_interval(maxf(randf() * REST_SPREAD, 0.01))
			wait.tween_callback(_rest_one.bind(d))
	_dancers.clear()


func _rest_one(d: Dictionary) -> void:
	var steps: Variant = d["steps"]
	if not is_instance_valid(steps) or _dancers.any(func(o: Dictionary) -> bool: return is_same(o["node"], d["node"])):
		return   # gone, or dancing again already
	if steps is KitCreature:
		(steps as KitCreature).play_clip("", 1.0, 0.0, REST_BLEND)
	else:
		(steps as AnimationPlayer).speed_scale = (steps as AnimationPlayer).get_meta("speed_was", 1.0)
		SharedClips.stop_dance(steps, REST_BLEND)


## leave <cast id> <x,z> <metres a second> [how fast the clip runs]: walks off to there on their own feet (the creature's `walk`), whatever the scene does
## next, and fades out at the end of it. Those who were kept make way. Any bend eases out as they go.
func _leave(args: PackedStringArray) -> void:
	var node := _cast.get(args[0]) as KitCreature if args.size() >= 2 else null
	var to := _point(args[1]) if node != null else Vector3.INF
	if to == Vector3.INF:
		return
	_cast.erase(args[0])
	_uncast(args[0])
	_leavers.append({"node": node, "to": to, "speed": maxf(_num(args, 2, 1.0), 0.1), "t": 0.0})
	for bend in _bends.duplicate():
		if is_instance_valid(bend) and bend.body == node:
			_bends.erase(bend)
			for bone in bend.turned():
				create_tween().set_trans(Tween.TRANS_SINE).tween_method(bend.set_turn.bind(bone), bend.turn_of(bone), Vector3.ZERO, 2.2)
	node.play_clip("walk", _num(args, 3, 1.0), 0.0, 0.5)


func _step_leavers(delta: float) -> void:
	for l in _leavers.duplicate():
		if not is_instance_valid(l["node"]):
			_leavers.erase(l)
			continue
		var node := l["node"] as Node3D
		l["t"] += delta
		var to := (l["to"] as Vector3) - node.position
		to.y = 0.0
		var step := float(l["speed"]) * minf(float(l["t"]) / 0.8, 1.0) * delta
		if to.length() <= step:
			_leavers.erase(l)
			_melt(node, true)
			continue
		node.rotation.y = lerp_angle(node.rotation.y, atan2(to.x, to.z), minf(1.0, delta * 3.0))
		node.position += to.normalized() * step
		node.position.y = _floor(node.position.x, node.position.z)


func _bent(id: String) -> BoneBend:
	var who: Node3D = host.get("_pip") if id.to_lower() == "pip" else _somebody(id)
	var bend := BoneBend.on(who) if who != null else null
	if bend != null and not _bends.has(bend):
		_bends.append(bend)
	return bend


static func _degrees(text: String) -> Vector3:
	var f := text.split_floats(",")
	return Vector3(f[0], f[1], f[2]) if f.size() == 3 else Vector3.ZERO


## bend <Pip | cast id | npc id> <bone> <x,y,z> [seconds]: turns one bone by so many degrees on top of the clip, and it stays. In the body's
## own frame: x tips it forward, y round, z to the side. 0,0,0 lets go. Creatures: Head, LeftArm, RightForeArm, RightFoot ...; Pip: head,
## upper_arm.R, forearm.L ...
func _bend_step(args: PackedStringArray) -> void:
	var bend := _bent(args[0]) if args.size() >= 3 else null
	if bend == null:
		return
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(bend.set_turn.bind(args[1]), bend.turn_of(args[1]), _degrees(args[2]), maxf(_num(args, 3, 0.0), 0.01))
	await tw.finished


## tap <cast id> <bone> <x,y,z | off>: that bone lifts by so many degrees between beats and comes down on each one.
func _tap_step(args: PackedStringArray) -> void:
	var bend := _bent(args[0]) if args.size() >= 3 else null
	if bend != null:
		bend.set_tap(_degrees(args[2]), args[1])


## lean <cast id> <degrees> [seconds]: the whole body tips, back for less than 0, without a bone of theirs bending.
func _lean_step(args: PackedStringArray) -> void:
	var who := _somebody(args[0]) if args.size() >= 2 else null
	if who == null:
		return
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(who, "rotation:x", deg_to_rad(float(args[1])), maxf(_num(args, 2, 0.0), 0.01))
	await tw.finished


## hold <prop> (a model in assets/creatures/props): Pip carries it before him in both arms, until the scene is over. hold off.
func _hold_step(args: PackedStringArray) -> void:
	if is_instance_valid(_held):
		_held.queue_free()
		for bone in ["upper_arm.L", "upper_arm.R"]:
			_bent("Pip").set_turn(Vector3.ZERO, bone)
	_held = null
	var path := "res://assets/creatures/props/%s.glb" % (args[0] if not args.is_empty() else "")
	if args.is_empty() or args[0] == "off" or not ResourceLoader.exists(path):
		return
	_held = KitForms.model(path, 2.0)   # Pip's own units: he stands about 4.4 high
	_held.position = Vector3(0, 1.0, 1.35)
	(host.get("_pip") as Node3D).add_child(_held)
	for bone in ["upper_arm.L", "upper_arm.R"]:
		_bent("Pip").set_turn(Vector3(-65, 0, 0), bone)


func _end_acting_kit() -> void:
	_hold_step(PackedStringArray())
	for b in _bends:
		if is_instance_valid(b):
			b.queue_free()
	_bends.clear()
	_breathe_step(PackedStringArray(["off"]))
	_rest_step(PackedStringArray(["off", "0"]))


## breathe hold: the Organ stops, mid-snore. breathe out: its side lifts and it lets go, once. breathe off.
func _breathe_step(args: PackedStringArray) -> void:
	if args.is_empty() or args[0] == "off":
		if not _breather.is_empty() and is_instance_valid(_breather["node"]):
			(_breather["node"] as Node3D).scale = _breather["scale"]
		_breather = {}
		return
	if _breather.is_empty():
		for n: Node3D in host.find_children("*", "Node3D", true, false):
			if n.scene_file_path.contains("bog_organ_asleep"):
				_breather = {"node": n, "scale": n.scale}
				break
	if _breather.is_empty():
		return
	var who: Node3D = _breather["node"]
	var was: Vector3 = _breather["scale"]
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if args[0] == "hold":
		tw.tween_property(who, "scale", was * Vector3(0.98, 0.94, 0.98), 0.6)
	else:
		tw.tween_property(who, "scale", was * Vector3(1.05, 1.13, 1.05), 1.1)
		tw.tween_property(who, "scale", was, 2.4)


## True while a scene moves Pip itself.
func holds_pip() -> bool:
	return night != null and night.drives_pip()


# --- The sky --------------------------------------------------------------------------------------------------

## skylanterns <how many> <point> [spread metres]: paper lanterns let go, rising and swaying over the roofs.
func _sky_lanterns(args: PackedStringArray) -> void:
	if args.size() < 2:
		return
	var at := _point(args[1])
	if at == Vector3.INF:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.34
	cyl.bottom_radius = 0.24
	cyl.height = 0.75
	cyl.radial_segments = 8
	cyl.rings = 1
	mm.mesh = cyl
	mm.instance_count = int(args[0])
	var rng := RandomNumberGenerator.new()
	rng.seed = 243
	var seeds: Array[Vector4] = []
	var spread := _num(args, 2, 16.0)
	for i in mm.instance_count:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * spread
		seeds.append(Vector4(sin(a) * r, cos(a) * r, rng.randf() * 5.0, rng.randf_range(0.75, 1.35)))
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		mm.set_instance_color(i, [Color("ffd27a"), Color("ffb258"), Color("ff9a5c"), Color("ffe6a6")][i % 4])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_color = Color(1.25, 1.2, 1.1)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-60, 0, -60), Vector3(120, 120, 120))
	mi.position = at
	add_child(mi)
	_floaters.append({"mm": mm, "mi": mi, "seeds": seeds, "t": 0.0})


func _step_floaters(delta: float) -> void:
	for id: String in _hover:
		if _cast.has(id) and is_instance_valid(_cast[id]):   # a flier never quite holds still
			(_cast[id] as Node3D).rotation.z = 0.1 * sin(beat * PI)
			(_cast[id] as Node3D).rotation.x = 0.07 * sin(beat * PI * 0.5)
	for f in _floaters:
		f["t"] = float(f["t"]) + delta
		var mm: MultiMesh = f["mm"]
		var seeds: Array[Vector4] = f["seeds"]
		for i in seeds.size():
			var s := seeds[i]
			var t := float(f["t"]) - s.z
			if t <= 0.0:
				continue
			var y := 2.2 + t * s.w * 1.5
			var sway := Vector3(sin(t * 0.7 + i), 0, cos(t * 0.55 + i * 2.0)) * 0.7
			var b := Basis(Vector3.FORWARD, sin(t * 0.9 + i) * 0.14).scaled(Vector3.ONE * minf(t * 1.6, 1.0) * clampf((52.0 - y) / 12.0, 0.0, 1.0))
			mm.set_instance_transform(i, Transform3D(b, Vector3(s.x + t * 0.35, y, s.y) + sway))
	for f in _floaters.duplicate():
		if float(f["t"]) > 60.0:
			(f["mi"] as Node).queue_free()
			_floaters.erase(f)


## fireworks <how many> <point> [up=24] [spread=16]: one goes off on every beat.
func _fireworks(args: PackedStringArray, opt: Dictionary) -> void:
	if args.size() < 2:
		return
	var at := _point(args[1])
	if at == Vector3.INF:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var spread := float(opt.get("spread", "16"))
	var recorded := Sfx.stream("fireworks") != null   # private: a real display, in place of the pops made here
	if recorded:
		Sfx.play(self, "fireworks", -8.0)
	var mine := _scene
	for i in int(args[0]):
		await _to_beat(1.0)
		if not is_inside_tree() or mine != _scene:
			return
		var p := at + Vector3(rng.randf_range(-spread, spread), float(opt.get("up", "24")) + rng.randf_range(-4, 5), rng.randf_range(-spread, spread) * 0.5)
		_burst(p, FairyLights.COLOURS[i % FairyLights.COLOURS.size()].lerp(Color.WHITE, 0.25))
		if not recorded:
			_play("pop", -9.0)


func _burst(p: Vector3, c: Color) -> void:
	for ring in 2:
		var cp := CPUParticles3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.32
		sm.radial_segments = 6
		sm.rings = 3
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c if ring == 0 else c.lerp(Color("fff2c8"), 0.7)
		sm.material = m
		cp.mesh = sm
		cp.amount = 80 if ring == 0 else 40
		cp.lifetime = 1.9
		cp.one_shot = true
		cp.explosiveness = 1.0
		cp.direction = Vector3.UP
		cp.spread = 180.0
		cp.initial_velocity_min = 8.5 if ring == 0 else 4.0
		cp.initial_velocity_max = 10.0 if ring == 0 else 5.0
		cp.damping_min = 3.5
		cp.damping_max = 4.0
		cp.gravity = Vector3(0, -2.2, 0)
		var fade := Curve.new()
		fade.add_point(Vector2(0, 1.0))
		fade.add_point(Vector2(0.55, 0.8))
		fade.add_point(Vector2(1, 0.0))
		cp.scale_amount_curve = fade
		cp.position = p
		add_child(cp)
		cp.emitting = true
		get_tree().create_timer(2.6).timeout.connect(cp.queue_free)
	var g := ShaderMaterial.new()
	g.shader = GLOW
	g.set_shader_parameter("colour", c)
	g.set_shader_parameter("strength", 0.9)
	var q := _quad(g, p, 16.0)
	var tw := create_tween()
	tw.tween_property(g, "shader_parameter/strength", 0.0, 0.7)
	tw.tween_callback(q.queue_free)


# --- Sounds, made here so nothing has to be licensed ------------------------------------------------------------

## One of the made-up sounds (chime<midi note>, thump, pop) for whoever else needs it.
func sound(id: String, db: float) -> void:
	_play(id, db)


func _play(sound: String, db: float) -> void:
	if not _sounds.has(sound):
		_sounds[sound] = _make_sound(sound)
	for p in _players:
		if not p.playing:
			p.stream = _sounds[sound]
			p.volume_db = db
			p.play()
			return


static func _make_sound(sound: String) -> AudioStreamWAV:
	const RATE := 22050
	var secs := 0.9
	if sound == "thump":
		secs = 0.5
	elif sound == "tick":
		secs = 0.12
	elif sound == "chord":
		secs = 6.0
	var n := int(secs * RATE)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var hz := 440.0 * pow(2.0, (float(sound.trim_prefix("chime")) - 69.0) / 12.0) if sound.begins_with("chime") else 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var phase := 0.0
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		var s := 0.0
		if sound == "chord":   # the Organ's pipes, C minor, swelling and dying away
			for note: float in [65.41, 130.81, 155.56, 196.0, 261.63, 392.0]:
				s += sin(TAU * note * t) + 0.4 * sin(TAU * note * 2.0 * t + 0.4) + 0.22 * sin(TAU * note * 3.003 * t)
			s *= 0.13 * minf(t / 0.35, 1.0) * exp(-maxf(t - 2.2, 0.0) * 0.9) * (1.0 + 0.06 * sin(TAU * 5.2 * t))
		elif sound == "tick":   # chalk on a slate
			low = lerpf(low, rng.randf() * 2.0 - 1.0, 0.7)
			s = low * exp(-t * 60.0) + 0.5 * sin(TAU * 1900.0 * t) * exp(-t * 90.0)
		elif hz > 0.0:
			s = (sin(TAU * hz * t) * exp(-t * 5.0) + 0.35 * sin(TAU * hz * 2.76 * t) * exp(-t * 11.0)) * minf(t / 0.003, 1.0) * 0.6
		else:
			var deep := sound == "thump"
			phase += (42.0 + (95.0 if deep else 60.0) * exp(-t * 26.0)) / RATE
			low = lerpf(low, rng.randf() * 2.0 - 1.0, 0.18 if deep else 0.35)
			s = sin(TAU * phase) * exp(-t * (9.0 if deep else 6.0)) * 0.85 + low * exp(-t * (22.0 if deep else 5.0)) * 0.7
		bytes.encode_s16(i * 2, int(clampf(s * minf((secs - t) / 0.03, 1.0), -1.0, 1.0) * 31000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav


# --- Every frame ----------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if host == null or host.get("_pip") == null:
		return
	_step_beat(delta)
	_step_light(delta)
	_step_lamps(delta)
	_step_march(delta)
	_step_dance(delta)
	_step_drink(delta)
	_step_floaters(delta)
	_step_leavers(delta)
	for b in _bends:
		if is_instance_valid(b):
			b.beat = beat
	if is_instance_valid(room):
		room.beat = beat
	for body: Node3D in _aside + _aside_shot:   # every frame, after whatever else moves them has had its say
		if is_instance_valid(body):
			_see(body, false)
	if _shake > 0.0:
		var cam: Camera3D = host.get("_cam")
		_shake = 0.0 if _shake < 0.004 else _shake * exp(-delta * 5.0)
		cam.h_offset = sin(beat * 71.0) * _shake
		cam.v_offset = cos(beat * 83.0) * _shake
	if _fight_level >= 0.0 and _music_home != Vector2.INF:
		Music.ensure(self).drive(_fight_level)
	if _visitor_level >= 0.0 and _music_home != Vector2.INF:
		Music.ensure(self).drive(_visitor_level)
	_off_for = 0.0 if on or story.get("busy") == true else _off_for + delta
	if (not on or not _leavers.is_empty()) and not _keep.is_empty():
		_make_way(delta)
	_poll -= delta
	if _poll > 0.0 or story.get("busy") == true:
		return
	_poll = 0.5
	_keep_murk()
	_keep_visitors()
	if bool(GameState.get_flag("festival_over")):
		_festoon()
	var pip: Node3D = host.get("_pip")
	var pp := Vector2(pip.position.x, pip.position.z)
	if _music_home != Vector2.INF and pp.distance_to(_music_home) > _reach:
		drop_music(4.0)
	for id: String in _keep.duplicate():
		var at := cast_position(id)
		if pp.distance_to(Vector2(at.x, at.z)) > KEEP_REACH:
			_uncast(id)
