extends RhythmStage3D
## Dance-off with the hypnotised mole, in the open at Lantern Launch. Solid arrows run down a floor of four lanes between
## the dancers; press the matching direction (d-pad, stick, arrows or WASD) as each one reaches the row at the front.
## Pip strikes that move; the mole, swirly and entranced, dances every one perfectly, and four hypnotised frogs copy
## him. Out-dancing him wakes him up, for good. A perfect goes off like a firework.
## The crowd is the measure, and stands where it leans: every move Pip lands brings people over to his side, every miss
## sends them to the mole. Pip wins if most of it is with him when the song ends, and loses it all early if he stops
## dancing. A win offers an encore, made up as it goes, that gets busier and less forgiving until the crowd has gone.
## How hard: Easy, Normal or Hard, picked on the first card with left and right and remembered. Easy mode
## (MinigameAssist) also widens the timing (BeatClock) and softens the misses.
## The music is the market's own tune from local_music/ (private, docs/recipes/music.md); without it, a made-up groove.
## Started by the toad at Lantern Launch (data/minigames/spots.json), or open the scene and run it (F6).
## Controls: move_* dance; talk starts and plays again; ui_cancel leaves from the cards (held, it leaves at any time:
## MinigameLink).

const LANES := ["left", "down", "up", "right"]
const LANE_COLOURS := [Color(0.95, 0.45, 0.7), Color(0.4, 0.8, 1.0), Color(0.5, 1.0, 0.55), Color(1.0, 0.75, 0.3)]
const MOLE_PURPLE := Color(0.66, 0.42, 0.92)
## The floor: how far apart the lanes are, where the row is, how far off the arrows come in, and how high they float.
const LANE_GAP := 1.12
const ROW_Z := 4.0
const FAR_Z := -12.0
const ARROW_Y := 0.34
const PIP_SPOT := Vector3(-4.3, 0, 2.4)
const MOLE_SPOT := Vector3(4.5, 0, 2.2)
## A press this many beats from any note is just Pip dancing; nearer than that but too far off to count, it's a slip.
const FREE_BEATS := 1.5

const MOLE := preload("res://assets/mole/live3d/mole_live.glb")
const PLOP := preload("res://assets/audio/skim/plop.ogg")
## "Mushroom Picker Dance": 90.02 beats a minute throughout, the first bar at 1.187 s. An encore goes round 32 bars of it.
const TUNE := "res://local_music/tracks/market/main.ogg"
const TUNE_BPM := 90.02
const TUNE_FIRST := 1.187
const TUNE_ROUND := 128
const TUNE_TURN := 156
## The best score, kept in the save: one for each level.
const BEST_FLAG := "dance_off_best"
const LEVEL_FLAG := "dance_off_level"

## Pip's share of the crowd at the end that the Toad has special words for, as he has for any win on Hard.
const GREAT_CROWD := 0.9
## Easy, Normal, Hard: metres an arrow travels per beat, and what the losses are multiplied by.
const LEVELS := [
	{"name": "Easy", "say": "A step every other beat", "speed": 2.1, "loss": 0.75},
	{"name": "Normal", "say": "Steps on the beat, and some between", "speed": 2.6, "loss": 1.0},
	{"name": "Hard", "say": "Hardly time to breathe", "speed": 3.3, "loss": 0.85},
]
## One string per bar of four beats, one character per eighth note: L D U R, or "." for nothing. Easy dances the first
## and third beats of it.
const CHART := [
	"L...R...", "L...R...", "U...D...", "U...D...",
	"L.R.....", "U.D.....", "L.R.U.D.", "L...L...",
	"R.U.R.U.", "D...D.L.", "U.D.U.D.", "L.R.L.R.",
	"U...R.D.", "L...U.R.", "D.D.U.U.", "L.R.D.U.",
	"L.LR....", "D.DU....", "L.R.UDU.", "R.L.DUD.",
	"L.R.L.R.", "U.U.D.D.", "LR.LUD.U", "L.R.U...",
]
const HARD_CHART := [
	"L.R.U.D.", "L.R.U.D.", "L.LRR.RL", "U.UDD.DU",
	"LR.LR.U.", "UD.UD.R.", "L.RLU.DU", "LRLR....",
	"R.URU.D.", "D.LDL.U.", "UDU.DUD.", "LRL.RLR.",
	"LDUR....", "RUDL....", "L.LRU.UD", "R.RLD.DU",
	"LRUDL.R.", "UDLRU.D.", "LL.RR.UD", "UU.DD.LR",
	"LDURL.R.", "RUDLR.L.", "LRLRUDUD", "LDUR....",
]
## Bars the encore is made from, easiest first, with the lanes shuffled each time.
const ENCORE_BARS := ["L.R.U.D.", "L.L.R.R.", "L.R.LRL.", "L.UDU.R.", "LR.LUD.U", "L.RLRL.R", "LRL.UDU.", "LURDLURD"]

@export_group("Crowd")
## Pip's share of the crowd at the start of a set (0..1). He wins with `win_share` or more at the end.
@export_range(0.0, 1.0) var crowd_start := 0.5
@export_range(0.0, 1.0) var win_share := 0.5
## What each perfect or good move wins of the crowd, and what a miss or a slip (a press off the beat) loses.
@export var perfect_gain := 0.022
@export var good_gain := 0.014
@export var miss_loss := 0.03
@export var slip_loss := 0.012
## What easy mode multiplies the losses by.
@export var easy_loss := 0.5
## How much dearer misses get with each eight bars of the encore.
@export var encore_loss_up := 0.35
@export_group("")
## Beats of the mole showing off before the first arrow lands: the first time, and on another go.
@export var intro_beats := 8
@export var retry_beats := 4
## Moves in a row between toots of triumph.
@export var toot_every := 15


## A move being struck: how far into it, and the pose it makes.
class Move extends RefCounted:
	var kind := ""
	var age := 10.0  # beats since it was struck
	var yaw := 0.0
	var lean := 0.0
	var tall := 1.0
	var hop := 0.0

	func strike(new_kind: String) -> void:
		kind = new_kind
		age = 0.0

	func step(beat: float, beats_gone: float) -> void:
		age += beats_gone
		var held := clampf(age / 0.08, 0.0, 1.0) * (1.0 - clampf((age - 0.45) / 0.5, 0.0, 1.0))
		yaw = 0.3 * sin(beat * PI * 0.5)
		lean = -0.05 * sin(beat * PI)
		tall = 1.0 + 0.05 * absf(sin(beat * PI)) - 0.02
		hop = 0.0
		if held <= 0.0:
			return
		match kind:
			"left":
				yaw = -1.25 * held
				lean = 0.28 * held
			"right":
				yaw = 1.25 * held
				lean = -0.28 * held
			"up":
				hop = 0.55 * sin(clampf(age / 0.8, 0.0, 1.0) * PI)
				tall = 1.0 + 0.16 * held
			"down":
				tall = 1.0 - 0.32 * held
			"slump":
				yaw = 0.5
				tall = 1.0 - 0.15 * held
				lean = -0.12 * held


var _encore := false
var _level := 1
var _crowd := 0.5
var _notes: Array[Dictionary] = []  # {beat, lane, state: "" (waiting), "hit", "miss" or "skip", danced: by the mole, node}
var _start_beat := 0.0  # where in the song the first bar of this set falls
var _count_from := 0.0  # where its showing off began
var _end_beat := 0.0
var _encore_bar := 0
var _last := 0.0        # the beat last frame
var _shown_off := -1    # the last beat the mole showed off on
var _played_before := false
var _best := 0
var _new_best := false
var _real_tune := false
var _pip_move := Move.new()
var _mole_move := Move.new()
var _farting := 0.0
var _mole: Node3D
var _mole_mats: Array[ShaderMaterial] = []
var _entranced: Array[KitCreature] = []   # the four behind him
var _awake := false
var _backing_frogs: Array[BeatFrog] = []
var _watchers: Array[Dictionary] = []   # {body, x (where he is), side (-1 with Pip, 1 with the mole)}
var _row: Array[Node3D] = []
var _row_mats: Array[StandardMaterial3D] = []
var _bars: Array[MeshInstance3D] = []
var _edge_mat: StandardMaterial3D
var _lane_flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _kick := 0.0                        # the camera's nod at a perfect
var _arrow: ArrayMesh
var _arrow_back: ArrayMesh
var _paints: Array[ShaderMaterial] = []
var _ink: StandardMaterial3D
var _missed_paint: ShaderMaterial


func _init() -> void:
	_done_flag = "dance_off_done"


func _view() -> Dictionary:
	return {"position": Vector3(0, 4.7, 10.4 - 0.12 * _kick), "look_at": Vector3(0, 0.75, -1.4), "fov": 46.0 - 0.8 * _kick, "glide": 1.4}


func _build() -> void:
	_arena_floor(Color(0.5, 0.46, 0.42))
	_level = clampi(int(GameState.get_flag(LEVEL_FLAG, 0 if MinigameAssist.easy() else 1)), 0, LEVELS.size() - 1)
	_best = int(GameState.get_flag(_best_name(), 0))
	_build_floor()
	_build_mole()
	for f: Array in [[Vector3(3.6, 0, -2.0), 1.0, "croaksworth"], [Vector3(5.6, 0, -2.8), 1.1, "spawnbury"],
			[Vector3(6.4, 0, -0.6), 1.05, ""], [Vector3(7.6, 0, -2.4), 1.15, "toad_grump"]]:
		var frog := _creature("frog", f[2], f[1], f[0], atan2(-f[0].x * 0.3, 8.0 - f[0].z), func(kc: KitCreature) -> void: kc.swirl_eyes = true)
		if frog is KitCreature:
			_entranced.append(frog as KitCreature)
		var mover := BeatFrog.new()
		frog.add_child(mover)
		_backing_frogs.append(mover)
	_build_watchers()
	if GameState.get_flag(_done_flag, false):
		_wake_up()   # he came to the last time Pip won: this is for the fun of it
	pip_yaw = 0.0
	var tune := recorded(TUNE)
	_real_tune = tune != null
	if _real_tune:
		tune.loop = false  # `_go_round` turns it, on the beat
		clock.use_track(tune, TUNE_BPM, TUNE_FIRST)
		clock.loop_length = TUNE_ROUND * clock.seconds_per_beat()
	else:
		clock.use_song(_song())
	clock.start()  # the band warms up behind the first card
	_last = clock.beat_now()
	_say("Out-dance the mole!")


## Pip steps over to his own side of the floor.
func pip_arrived() -> void:
	super()
	var tw := create_tween()
	tw.tween_property(self, "pip_at", Vector3(PIP_SPOT.x, 0, PIP_SPOT.z), 0.5 if place_pip != null else 0.01)


## A bouncy 110 bpm groove, 32 beats, looped, for when the recorded tune isn't there.
func _song() -> Dictionary:
	var bass := "c.c.C.c.|a.a.A.a.|f.f.F.f.|g.g.G.b.|a.a.A.a.|e.e.E.e.|f.f.F.f.|g.G.g.b.".replace("|", "")
	var lead := "e-g-c-e-|e-d-c-a.|c-a.f-a-|b-d-g-b-|C-b-a-e-|g-e-b-g.|a-C.a-f-|g-a-b-d-".replace("|", "")
	return {
		"bpm": 110, "beats": 32,
		"tracks": [
			{"wave": "kick", "vol": 0.6, "notes": ChipSynth.notes_from("x.".repeat(32), 0.5)},
			{"wave": "snare", "vol": 0.35, "notes": ChipSynth.notes_from("..x...x...x...x...x...x...x...xx".repeat(2), 0.5)},
			{"wave": "hat", "vol": 0.25, "notes": ChipSynth.notes_from(".x".repeat(32), 0.5)},
			{"wave": "tri", "vol": 0.45, "notes": ChipSynth.notes_from(bass, 0.5, 2)},
			{"wave": "pulse", "vol": 0.14, "notes": ChipSynth.notes_from(lead, 0.5, 5)},
		],
	}


## The recorded tune isn't a whole number of bars long, so near its end it goes back 32 bars to the same place in the
## phrase. BeatClock counts the turn as a loop, so the beat runs on.
func _go_round() -> void:
	if not _real_tune or not clock.player.playing:
		return
	var at := clock.player.get_playback_position()
	if at >= TUNE_FIRST + TUNE_TURN * clock.seconds_per_beat():
		clock.player.seek(at - clock.loop_length)


# --- The floor ---

func _build_floor() -> void:
	var wide := LANE_GAP * 4.0 + 0.3
	var length := ROW_Z + 0.9 - FAR_Z
	var middle := (ROW_Z + 0.9 + FAR_Z) * 0.5
	_box(self, Vector3(wide, 0.1, length), Vector3(0, 0.07, middle), _glow(Color(0.07, 0.05, 0.13, 0.82), true))
	_edge_mat = _glow(MOLE_PURPLE)
	for side: float in [-1.0, 1.0]:
		_box(self, Vector3(0.1, 0.16, length), Vector3(side * wide * 0.5, 0.1, middle), _edge_mat)
	var line := _glow(Color(1, 1, 1, 0.1), true)
	for k in 3:
		_box(self, Vector3(0.03, 0.02, length), Vector3((k - 1) * LANE_GAP, 0.14, middle), line)
	for i in 9:  # one for each beat, coming with the arrows
		_bars.append(_box(self, Vector3(wide - 0.2, 0.02, 0.05), Vector3(0, 0.14, -50), _glow(Color(1, 1, 1, 0.22), true)))
	_arrow = _arrow_mesh(0.44, 0.17)
	_arrow_back = _arrow_mesh(0.54, 0.1)
	_ink = _glow(INK)
	_missed_paint = _flat(Color(0.36, 0.33, 0.36))
	for k in 4:
		var paint := _flat(LANE_COLOURS[k])
		paint.set_shader_parameter("tone_dark", Color(0.72, 0.68, 0.78))
		_paints.append(paint)
		var mat := _glow(Color(LANE_COLOURS[k], 0.5), true)
		_row_mats.append(mat)
		var target := Node3D.new()
		target.position = _lane_pos(k) - Vector3(0, 0.12, 0)
		add_child(target)
		_part(target, _ring_mesh(0.5, 0.07), Vector3.ZERO, mat)
		var hole := _part(target, _arrow_mesh(0.4, 0.03), Vector3.ZERO, mat)
		hole.rotation.y = _turn(k)
		_row.append(target)


## Where an arrow in `lane` is when it lands.
func _lane_pos(lane: int) -> Vector3:
	return Vector3((lane - 1.5) * LANE_GAP, ARROW_Y, ROW_Z)


## Which way an arrow lies: up points away from the camera.
func _turn(lane: int) -> float:
	return {"up": 0.0, "right": -PI / 2.0, "down": PI, "left": PI / 2.0}[LANES[lane]]


## A solid arrow lying on the floor, pointing away from the camera, `size` from its middle to its tip.
func _arrow_mesh(size: float, thick: float) -> ArrayMesh:
	var flat := PackedVector2Array([Vector2(0, -1), Vector2(0.95, 0.05), Vector2(0.4, 0.05), Vector2(0.4, 0.9),
		Vector2(-0.4, 0.9), Vector2(-0.4, 0.05), Vector2(-0.95, 0.05)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3(0, thick * 0.5, 0)
	var tris := Geometry2D.triangulate_polygon(flat)
	for face: float in [1.0, -1.0]:
		st.set_normal(Vector3.UP * face)
		for i in range(0, tris.size(), 3):
			var order := [0, 1, 2]
			var a := flat[tris[i]]
			var b := flat[tris[i + 1]]
			var c := flat[tris[i + 2]]
			if ((b - a).cross(c - a) > 0.0) != (face > 0.0):
				order = [0, 2, 1]
			for k: int in order:
				var p := flat[tris[i + k]] * size
				st.add_vertex(Vector3(p.x, 0, p.y) + up * face)
	for i in flat.size():
		var a := flat[i] * size
		var b := flat[(i + 1) % flat.size()] * size
		var out := Vector3(b.y - a.y, 0, a.x - b.x).normalized()
		st.set_normal(out)
		var pts := [Vector3(a.x, 0, a.y) + up, Vector3(b.x, 0, b.y) + up, Vector3(b.x, 0, b.y) - up, Vector3(a.x, 0, a.y) - up]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(pts[k])
	var mesh := st.commit()
	return mesh


func _make_arrow(lane: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var back := _part(root, _arrow_back, Vector3(0, -0.06, 0), _ink)
	var face := _part(root, _arrow, Vector3.ZERO, _paints[lane])
	back.rotation.y = _turn(lane)
	face.rotation.y = _turn(lane)
	root.rotation.x = 0.42  # tipped up toward us, so it reads from a way off
	return root


## Puts every arrow and beat line where the song says.
func _move_floor(b: float) -> void:
	var speed: float = LEVELS[_level].speed
	for i in _bars.size():
		var z := ROW_Z - (ceilf(b) - b + i) * speed
		_bars[i].position.z = z
		_bars[i].visible = z > FAR_Z and _state == "playing"
	for n in _notes:
		var z: float = ROW_Z - (n.beat - b) * speed
		var show_it: bool = _state == "playing" and n.state != "hit" and z > FAR_Z and z < ROW_Z + 1.6
		if not show_it:
			if n.node != null:
				n.node.queue_free()
				n.node = null
			continue
		if n.node == null:
			n.node = _make_arrow(n.lane)
		var root: Node3D = n.node
		root.position = Vector3(_lane_pos(n.lane).x, ARROW_Y, z)
		root.scale = Vector3.ONE * clampf((z - FAR_Z) / 1.5, 0.05, 1.0)
		if n.state != "" and not root.has_meta("missed"):
			root.set_meta("missed", true)
			(root.get_child(1) as MeshInstance3D).material_override = _missed_paint
	for k in 4:
		_row[k].scale = Vector3.ONE * (1.0 + 0.1 * pulse + 0.3 * _lane_flash[k])
		_row_mats[k].albedo_color = Color((LANE_COLOURS[k] as Color).lerp(Color.WHITE, 0.6 * _lane_flash[k]), 0.45 + 0.2 * pulse + 0.35 * _lane_flash[k])
	# The edges burn gold on a run, and take the colour of whoever has the crowd otherwise.
	var edge := MOLE_PURPLE.lerp(GOLD, clampf((_crowd - 0.3) / 0.4, 0.0, 1.0))
	if combo >= 10:
		edge = Color.from_hsv(fmod(b * 0.125, 1.0), 0.45, 1.0)
	_edge_mat.albedo_color = edge.darkened(0.25 * (1.0 - pulse))


# --- The dancers and the crowd ---

func _build_mole() -> void:
	_mole = Node3D.new()
	_mole.position = MOLE_SPOT + Vector3(0, ground(MOLE_SPOT.x, MOLE_SPOT.z), 0)
	add_child(_mole)
	_shadow(_mole, 0.75)
	var body := MOLE.instantiate() as Node3D
	body.scale = Vector3.ONE * 0.86
	_mole.add_child(body)
	var hull := ShaderMaterial.new()
	hull.shader = HULL
	hull.set_shader_parameter("thickness", 0.022)
	# His eyes, as in scenes/mole.tscn.
	var eyes := {"eyes": [Vector3(-0.1485, 1.4488, 0.4814), Vector3(0.1497, 1.45, 0.48)],
		"facing": [Vector3(-0.31, 0.075, 0.948), Vector3(0.274, 0.059, 0.96)], "eye_size": 0.21}
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		KitEyes.bake(mi)
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			if src != null and src.albedo_texture != null:
				mat.set_shader_parameter("base_tex", src.albedo_texture)
			KitEyes.mark(mat, eyes)
			mat.set_shader_parameter("swirl", 1.0)
			_mole_mats.append(mat)
			mat.set_shader_parameter("swirl_ink", MOLE_PURPLE.darkened(0.3))
			mat.next_pass = hull
			mi.set_surface_override_material(i, mat)
	var anim := body.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null:
		for clip in anim.get_animation_list():
			if String(clip).contains("Boom_Dance"):
				anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				anim.play(clip)


## Out-danced, the mole comes to, and so do the frogs who were copying him: the swirls go from their eyes.
func _wake_up() -> void:
	_awake = true
	for mat in _mole_mats:
		mat.set_shader_parameter("swirl", 0.0)
	for frog in _entranced:
		frog.show_swirl(false)


## Six who come and go between the two sides, as the crowd leans.
func _build_watchers() -> void:
	const WHO := [["squirrel", ""], ["frog", "bulratha"], ["newt", ""], ["frog", "croaksworth"], ["rabbit", ""], ["frog", ""]]
	for i in WHO.size():
		var side := -1.0 if i < 3 else 1.0
		var body := _creature(WHO[i][0], WHO[i][1], 0.95 + 0.06 * (i % 3), _watch_spot(i, side), 0.0, func(kc: KitCreature) -> void:
			kc.action = "idle_2"
			kc.walking = true)
		_watchers.append({"body": body, "x": body.position.x, "side": side, "moving": false})


func _watch_spot(i: int, side: float) -> Vector3:
	return Vector3(side * (3.3 + 1.05 * (i % 3) + 0.4 * (i / 3)), 0, -4.4 - 1.1 * (i % 2) - 0.5 * (i / 3))


func _step_watchers(delta: float) -> void:
	for i in _watchers.size():
		var w := _watchers[i]
		var line := (i + 0.5) / _watchers.size()
		var side: float = w.side
		if _crowd > line + 0.03:
			side = -1.0
		elif _crowd < line - 0.03:
			side = 1.0
		w.side = side
		var body: KitCreature = w.body
		var to := _watch_spot(i, side)
		var gap := to.x - body.position.x
		var moving := absf(gap) > 0.05
		if moving != w.moving:
			w.moving = moving
			body.play_clip("walk" if moving else "", 1.6 if moving else 1.0)
		if moving:
			body.position.x = move_toward(body.position.x, to.x, 3.6 * delta)
			body.rotation.y = PI / 2.0 * signf(gap)
		else:
			body.rotation.y = atan2(side * 0.6, 3.0)
		body.position.y = ground(body.position.x, body.position.z) + (0.0 if moving else 0.12 * maxf(0.0, pulse - 0.4) * (1.0 if side < 0.0 or _state == "playing" else 0.0))


## The backing frogs strike the mole's move.
func _backing(dir: String) -> void:
	for m in _backing_frogs:
		m.strike(dir)


# --- The set ---

func _best_name() -> String:
	return BEST_FLAG + ["_easy", "", "_hard"][_level]


func _talk() -> void:
	if _state in ["idle", "over"]:
		_begin()
	elif _state == "won":
		_start_encore()


## A new set, with the song from the top: the mole shows off, then the chart.
func _begin() -> void:
	_encore = false
	_new_best = false
	_crowd = crowd_start
	_clear_score()
	clock.stop()
	clock.lead_in = 0.4
	clock.start()
	_last = clock.beat_now()
	_line_up(0.0, retry_beats if _played_before else intro_beats)
	_played_before = true
	var chart: Array = HARD_CHART if _level == 2 else CHART
	for bar in chart.size():
		var steps: String = chart[bar]
		if _level == 0:  # the first and third beats, and always a step on the first
			steps = (steps[0] if steps[0] != "." else steps[2]) + "..." + (steps[4] if steps[4] != "." else steps[6]) + "..."
		_add_bar(_start_beat + bar * 4, steps, [0, 1, 2, 3])
	_end_beat = _start_beat + chart.size() * 4


## They want more: bars made up as they come, until the crowd has gone. The score carries on.
func _start_encore() -> void:
	_encore = true
	_encore_bar = 0
	_line_up(maxf(0.0, ceilf(clock.beat_now() / 4.0) * 4.0), retry_beats)


func _line_up(from: float, beats: int) -> void:
	_clear_notes()
	_popups.clear()
	_count_from = from
	_start_beat = from + beats
	_shown_off = -1
	_state = "playing"
	_say("")


func _clear_notes() -> void:
	for n in _notes:
		if n.node != null:
			n.node.queue_free()
	_notes.clear()


## Adds a bar's notes at `from`; `lanes` says which lane each of L D U R lands in.
func _add_bar(from: float, steps: String, lanes: Array) -> void:
	for i in steps.length():
		var k := "LDUR".find(steps[i])
		if k >= 0:
			_notes.append({"beat": from + i * 0.5, "lane": lanes[k], "state": "", "danced": false, "node": null})


## Keeps the encore written two bars ahead: harder bars join in as it goes.
func _write_encore(b: float) -> void:
	while _start_beat + _encore_bar * 4 < b + 8.0:
		var hardest := mini(ENCORE_BARS.size(), 2 + _level + _encore_bar / 4)
		var lanes := [0, 1, 2, 3]
		lanes.shuffle()
		_add_bar(_start_beat + _encore_bar * 4, ENCORE_BARS[_rng.randi_range(maxi(0, hardest - 5), hardest - 1)], lanes)
		_encore_bar += 1
	_notes = _notes.filter(func(n: Dictionary) -> bool: return n.beat > b - 4.0 or n.node != null)


## Coming back from the pause menu, the arrows already on top of Pip don't count.
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED and _state == "playing" and clock != null:
		var b := clock.beat_now()
		for n in _notes:
			if n.state == "" and n.beat < b + 1.5:
				n.state = "skip"


func _step(delta: float) -> void:
	_go_round()
	for i in 4:
		_lane_flash[i] = maxf(0.0, _lane_flash[i] - delta * 4.0)
	_kick = maxf(0.0, _kick - delta * 5.0)
	_farting = maxf(0.0, _farting - delta)
	var b := clock.beat_now()
	if _state == "playing":
		_step_set(b)
	elif _state in ["won", "idle"] and int(floorf(b)) != int(floorf(_last)):
		# Between sets everyone keeps moving: the mole while he's the star, Pip once he's won.
		var move: String = LANES[posmod(int(floorf(b)), 4)]
		if _state == "won":
			_pip_move.strike(move)
			_backing("up")
		else:
			_mole_move.strike(move)
			_backing(move)
	for m in _backing_frogs:
		m.beat = b
	var gone := maxf(0.0, b - _last)
	_pip_move.step(b, gone)
	_mole_move.step(b, gone)
	_last = b
	_move_floor(b)
	_step_watchers(delta)
	if _pip_here:
		pip_yaw = _pip_move.yaw if _farting <= 0.0 else PI * 0.85
		pip_lean = _pip_move.lean
		pip_tall = _pip_move.tall
		pip_at.y = _pip_move.hop
		pip_play("pip_fart" if _farting > 0.0 else "pip_idle", 1.4)
	_mole.position.y = ground(MOLE_SPOT.x, MOLE_SPOT.z) + _mole_move.hop
	_mole.basis = Basis(Vector3.BACK, _mole_move.lean) * Basis(Vector3.UP, _mole_move.yaw) \
			* Basis.from_scale(Vector3(1.0 / sqrt(_mole_move.tall), _mole_move.tall, 1.0 / sqrt(_mole_move.tall)))
	# The band plays under the cards, and up for a set. The crowd murmurs as loud as it likes Pip.
	_duck(0.0 if _state == "playing" else 8.0, delta)
	_murmur_level = 0.05 + 0.3 * _crowd


func _step_set(b: float) -> void:
	if _encore:
		_write_encore(b)
	# Before the chart, the mole shows off on every beat.
	var since := int(floorf(b - _count_from))
	if b < _start_beat and since > _shown_off and b >= _count_from:
		_shown_off = since
		_mole_move.strike(LANES[posmod(since, 4)])
		_backing(LANES[posmod(since, 4)])
	var late := BeatClock.good_window() / clock.seconds_per_beat()
	for n in _notes:
		if n.beat > b:
			break
		if not n.danced:  # the mole hits every one dead on
			n.danced = true
			_mole_move.strike(LANES[n.lane])
			_backing(LANES[n.lane])
			if autopilot and n.state == "":
				_press(n.lane)
		if n.state == "" and b > n.beat + late:
			n.state = "miss"
			_miss(n.lane)
	if _crowd <= 0.0:
		_lose()
	elif not _encore and b > _end_beat:
		if _crowd >= win_share:
			_win()
		else:
			_lose()


func _press_event(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		_push_stick(event)
		return
	for k in 4:
		if event.is_action_pressed(ARROWS[k]):
			_direction(k)


## A way pressed: a dance move, or on a card another level.
func _direction(lane: int) -> void:
	if _state == "playing":
		_press(lane)
	elif _state in ["idle", "over"] and LANES[lane] in ["left", "right"]:
		_level = clampi(_level + (1 if LANES[lane] == "right" else -1), 0, LEVELS.size() - 1)
		GameState.set_flag(LEVEL_FLAG, _level)
		_best = int(GameState.get_flag(_best_name(), 0))
		_new_best = false
		MenuSound.play(MenuSound.Kind.MOVE)
		_refresh()


func _press(lane: int) -> void:
	if _state != "playing":
		return
	_lane_flash[lane] = 1.0
	_pip_move.strike(LANES[lane])
	# The nearest waiting note in this lane.
	var best := {}
	var best_err := INF
	var nearest := INF  # in any lane, answered or not
	var b := clock.beat_now()
	for n in _notes:
		var e := absf(n.beat - b)
		nearest = minf(nearest, e)
		if n.lane == lane and n.state == "" and e < best_err:
			best_err = e
			best = n
	var judged := "miss"
	if not best.is_empty():
		judged = "perfect" if autopilot else String(clock.judge(best.beat)[0])  # a probe's frames may be seconds long
	if judged == "miss":
		if nearest < FREE_BEATS:  # off the beat or the wrong way: the note can still be hit
			combo = 0
			_move_crowd(-slip_loss)
			_popup("Oops", _judge_pos(lane), Color(1.0, 0.7, 0.5), 0.7)
		return
	best.state = "hit"
	_count_judgement(judged)
	_move_crowd(perfect_gain if judged == "perfect" else good_gain)
	if judged == "perfect":
		_perfect(lane)
	else:
		_popup("Good", _judge_pos(lane), Color(0.6, 1.0, 0.6), 0.7)
		_burst(_lane_pos(lane), LANE_COLOURS[lane], 10, 3.0, 0.05)
	Feel.rumble(&"tick")
	if combo > 0 and combo % toot_every == 0:
		_toot()


## Dead on: the arrow bursts into sparks and a ring, the floor flashes, the picture nods, and Pip sparkles. The longer
## the run, the bigger it goes.
func _perfect(lane: int) -> void:
	var at := _lane_pos(lane)
	var col: Color = LANE_COLOURS[lane]
	var run := clampf(combo / 20.0, 0.0, 1.0)
	_popup("Perfect!", _judge_pos(lane), Color(1.0, 0.92, 0.35), 0.7)
	_burst(at, col, 18 + int(16 * run), 5.0 + 2.5 * run, 0.07)
	_burst(at, GOLD, 10, 6.5 + 2.0 * run, 0.045)
	_shockwave(at, col.lightened(0.3), 1.3 + 0.9 * run)
	_shockwave(pip_at + Vector3(0, 0.12, 0), GOLD, 1.0 + run, 0.4)
	var beam_mat := _glow(Color(col.lightened(0.35), 0.75), true)
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var tube := CylinderMesh.new()
	tube.top_radius = 0.36
	tube.bottom_radius = 0.42
	tube.height = 2.6 + 1.6 * run
	var beam := _part(self, tube, at + Vector3(0, tube.height * 0.5, 0), beam_mat)
	var tw := beam.create_tween().set_parallel()
	tw.tween_property(beam, "scale", Vector3(0.05, 1.15, 0.05), 0.28).set_ease(Tween.EASE_IN)
	tw.tween_property(beam_mat, "albedo_color:a", 0.0, 0.28)
	tw.chain().tween_callback(beam.queue_free)
	_kick = 1.0


func _miss(lane: int) -> void:
	_count_judgement("miss")
	_popup("Miss", _judge_pos(lane), Color(1.0, 0.45, 0.45), 0.7)
	shake(0.3)
	_move_crowd(-miss_loss)
	_pip_move.strike("slump")
	_play(PLOP, _rng.randf_range(0.7, 0.85), -8.0)


func _move_crowd(by: float) -> void:
	if by < 0.0:
		by *= float(LEVELS[_level].loss)
		if MinigameAssist.easy():
			by *= easy_loss
		if _encore:
			by *= 1.0 + encore_loss_up * floorf(_encore_bar / 8.0)
	elif _level == 0:
		by *= 1.7  # fewer steps to win them with
	elif _level == 2:
		by *= 0.7
	_crowd = clampf(_crowd + by, 0.0, 1.0)


## A run of moves in a row: Pip toots, and it's a hit.
func _toot() -> void:
	_let_one(0.4, _rng.randf_range(1.15, 1.35), -4.0)
	_popup("%d in a row!" % combo, over_pip(1.6), Color(0.8, 1.0, 0.45))


func _let_one(seconds: float, pitch: float, volume_db: float) -> void:
	_farting = seconds
	pip_fart_again()
	_fart_sound(pitch, volume_db)
	_puff(pip_at + Vector3(0, 0.45, 0), Vector3(0.6, 0, 0.4), 0.5)
	Feel.rumble(&"fart", 0.5)


func _win() -> void:
	MinigameLink.went("great" if _level == LEVELS.size() - 1 or _crowd >= GREAT_CROWD else "won", score)
	_state = "won"
	GameState.set_flag(_done_flag)
	_keep_best()
	_mole_move.strike("slump")
	_let_one(1.0, 0.8, 0.0)
	for x: float in [-5.0, -2.0, 1.0]:
		_burst(Vector3(x, 1.5, 0), LANE_COLOURS[int(x + 5.0) / 3], 40, 8.0, 0.08)
	if not _awake:
		_come_to()
	_voice.say("bulratha", "Encore! Encore!", "happy")
	Feel.rumble(&"heavy")
	WinFlourish.throw(self, false)
	_say("The crowd is yours!")


## The first win: a beat after he slumps his eyes clear, he jumps, and he wants to know what he has been doing.
func _come_to() -> void:
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(func() -> void:
		_wake_up()
		_mole_move.strike("up")
		_burst(MOLE_SPOT + Vector3(0, 1.5, 0), MOLE_PURPLE.lightened(0.3), 26, 4.0, 0.07)
		_popup("Eh? Where am I?", MOLE_SPOT + Vector3(0, 2.3, 0), Color(1.0, 0.95, 0.75), 2.6))


func _lose() -> void:
	MinigameLink.went("won" if _encore else "close" if _crowd >= win_share * 0.6 else "low", score)
	_state = "over"
	_keep_best()
	_pip_move.strike("slump")
	_voice.say("bulratha", "Two left feet, that one.", "grumpy")
	_say("Danced off your feet. What a night!" if _encore else "The mole wins this one.")


func _keep_best() -> void:
	if score > _best:
		_new_best = _best > 0
		_best = score
		GameState.set_flag(_best_name(), _best)


# --- Words and marks ---

## Where a press is judged: over its place in the row.
func _judge_pos(lane: int) -> Vector3:
	return _lane_pos(lane) + Vector3(0, 0.75, 0)


func _draw_hud() -> void:
	if _state in ["playing", "won"]:
		_draw_crowd()
	if _state == "playing":
		_draw_left("Score: %d" % score, Vector2(48, 66), 40)
		if combo > 1:
			_draw_left("%d in a row" % combo, Vector2(48, 116), 36, GOLD if combo >= 10 else Color.WHITE)
		var b := clock.beat_now()
		if b < _start_beat:
			var left := ceili(_start_beat - b)
			var at := on_screen(Vector3(0, 1.6, 0))
			if left > 4:
				_draw_words("The mole shows off...", at, 44, Color(1, 0.9, 0.6))
			else:
				_draw_words(str(left), at, 110, Color(1, 0.9, 0.6), 16)
	elif _state in ["idle", "over"]:
		_draw_levels()


## The three levels, under the card.
func _draw_levels() -> void:
	var y := 262.0 + (_hint.text.count("\n") + 1) * 50.0 + 70.0
	for i in LEVELS.size():
		var box := Rect2(960.0 - 390.0 + i * 270.0, y, 240.0, 70.0)
		var on := i == _level
		_hud.draw_rect(box.grow(6.0), GOLD if on else INK)
		_hud.draw_rect(box, Color(0.42, 0.26, 0.6) if on else Color(0.2, 0.17, 0.25))
		_draw_words(LEVELS[i].name, box.get_center() + Vector2(0, 14), 40, Color.WHITE if on else Color(0.7, 0.68, 0.74))
	_draw_words(LEVELS[_level].say, Vector2(960, y + 122.0), 32, Color(1, 0.93, 0.75))


## The crowd, top centre, pulled between Pip and the mole, and under it how far through the song they are.
func _draw_crowd() -> void:
	var bar := Rect2(660.0, 62.0, 600.0, 32.0)
	_draw_words("Crowd", Vector2(960.0, 48.0), 36)
	var low := _crowd < 0.2 and fmod(clock.beat_now(), 1.0) < 0.5
	_draw_bar(bar, _crowd, Color.WHITE if low else GOLD, MOLE_PURPLE)
	_draw_words("Pip", Vector2(bar.position.x - 60.0, 92.0), 40, GOLD)
	_draw_words("Mole", Vector2(bar.end.x + 70.0, 92.0), 40, MOLE_PURPLE.lightened(0.35))
	if _encore:
		_draw_words("Encore!", Vector2(960.0, 140.0), 36, GOLD)
		return
	# Where Pip needs it to be at the end.
	var line_x := bar.position.x + bar.size.x * win_share
	_hud.draw_line(Vector2(line_x, bar.position.y - 5.0), Vector2(line_x, bar.end.y + 5.0), INK, 5.0)
	var done := clampf((clock.beat_now() - _start_beat) / maxf(_end_beat - _start_beat, 1.0), 0.0, 1.0)
	_draw_bar(Rect2(bar.position.x, 112.0, bar.size.x, 8.0), done, Color(0.75, 0.88, 1.0))


func _words() -> String:
	var talk := _button(&"talk")
	var scored := "Score: %d     %s\n%s\n" % [score, "A new best!" if _new_best else "Best: %d" % _best, tally()]
	var pick := "     Left / right: how hard"
	match _state:
		"idle":
			return "Arrows run down the floor. Press the same way on %s just as each one reaches the front row.\nLand your moves and the crowd comes over to you. Have most of it by the end to win.\n%s: start%s%s" % [
				"the D-pad or stick" if _pad else "the arrow keys", talk, pick, _leave_words()]
		"won":
			return scored + "%s: dance an encore%s" % [talk, _leave_words()]
		"over":
			return scored + "%s: try again%s%s" % [talk, pick, _leave_words()]
	return ""
