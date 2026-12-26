class_name DevlogCredits
extends Node3D
## The credits dev log, rough version (THE-179): the creator beats his head on a wall in time to the music, once for every
## stupid thing in mistakes.txt, harder each time, until the head resigns. Real counts from stats.json fill up beside him.
## Then Pip dropkicks him, the villagers stomp on what's left (party.gd), and after the credits Pip flies off (pilot.gd). How it works and what's fake: docs/recipes/devlog-credits.md. Opened from the title's Extras, and after
## the ending; Esc or B leaves at any time, and it goes back to where it came from by itself at the end.
##
## Watch it: run the scene (F6). `-- --track=kawaii` picks the music, `--shots=<dir> --at=16,80,144` saves pictures at
## those beats without playing sound, and `--quit` closes it at the end, for recording with --write-movie.

const HERE := "res://assets/devlog/"
const Maker := preload("maker.gd")
const Party := preload("party.gd")
const Pilot := preload("pilot.gd")
const Claude := preload("claude.gd")
const PIP := preload("res://assets/pip/live3d/pip_live.glb")
const PIP_BODY := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const PIP_BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const PIP_TOON := preload("res://scripts/pip_toon.gdshader")
const PIP_HULL := preload("res://scripts/pip_hull.gdshader")
const LOLLY := preload("res://assets/creatures/props/mega_lolly.glb")
const FAT := preload("res://assets/fonts/fredoka/Fredoka.ttf")
const PIXEL := preload("res://assets/fonts/pressstart2p/PressStart2P.ttf")
const PIP_SCALE := 0.27
const PAIN_WIDE := 330.0
const INKY := Color(0.03, 0.17, 0.14)
const PINK := Color(0.95, 0.24, 0.3)
const YELLOW := Color(1.0, 0.84, 0.35)
const MINT := Color(0.45, 0.92, 0.6)
const CLAY := Color(0.8, 0.38, 0.24)
## Camera: from, to, lens. One per mistake, in turn.
const VIEWS := [
	[Vector3(-1.0, 1.5, 3.5), Vector3(-0.45, 1.15, 0.0), 42.0],
	[Vector3(-0.3, 1.8, 2.3), Vector3(-0.42, 1.42, 0.0), 40.0],
	[Vector3(-1.7, 0.55, 2.4), Vector3(-0.3, 1.2, 0.0), 44.0],
	[Vector3(-0.12, 2.2, 2.6), Vector3(-0.5, 1.25, 0.0), 44.0],
]
const BEHIND := [Vector3(-4.6, 1.8, 1.6), Vector3(-0.2, 1.15, 0.0), 42.0]
const PARADES := [[Vector3(-5.0, 1.7, 1.2), Vector3(-1.0, 0.75, 0.1), 40.0], [Vector3(-3.4, 0.45, 2.3), Vector3(-1.0, 0.75, 0.0), 46.0],
	[Vector3(-4.2, 3.3, 2.4), Vector3(-1.0, 0.55, 0.1), 46.0]]
## Where he ends up, and what the villagers think, by landing.
const REST := Vector3(-1.15, 0.0, 0.0)
const FEEDBACK := {0: ["26 Dec", "The villagers would like a word."], 5: ["Community feedback", "\"Bouncy.\""],
	10: ["Release notes", "Improved floor."], 15: ["Known issue", "He keeps doing this."], 22: ["Final review", "Approved, with stomping."]}
## Claude goes last, eight beats before the credits, and asks first.
const CLAUDE_BEFORE := 8.0
## Beats after the song for one last look at him, and where on him (facing +x, from his feet) it all comes out.
const CODA := 24.0
const ARSE := Vector3(-0.18, 0.91, 0.0)
const CLAUDE_WAITS := Vector3(-0.7, 0.0, -0.3)
const CLAUDE_VIEW := [Vector3(-4.7, 1.25, 0.5), Vector3(-1.1, 0.8, -0.45), 38.0]
const CHANGELOG := {
	"forehead": "Changed: forehead", "hat": "Removed: Christmas spirit", "beard": "Removed: beard", "cans": "Dispensing: Irn-Bru Zero", "ears": "Removed: ears (both)", "teeth": "Fixed: too many teeth",
	"back": "Breaking change: back",
	"hair": "Deprecated: hair", "face": "Known issue: face", "head": "BREAKING: head", "body": "Uninstalled: creator", "claude": "Co-Stomped-By: Claude"}

@export var track_name := "denpa"
## Where it goes when it ends or is skipped, when it was opened from the game.
@export_file("*.tscn") var after_scene := "res://scenes/extras.tscn"

## Set just before changing to this scene to go somewhere else when it ends (the ending does). Used once, then cleared.
static var return_to := ""

var track: Dictionary
var mistakes: Array[Dictionary] = []
var hits: Array[Dictionary] = []
var beat := -99.0
var thumps := 0
var _music := AudioStreamPlayer.new()
var _clock := BeatClock.new()
var _sfx := {}
var _maker := Maker.new()
var _wall_mat := ShaderMaterial.new()
var _camera := Camera3D.new()
var _view: Array = VIEWS[0]
var _shake := 0.0
var _env := Environment.new()
var _next_hit := 0
var _current := -1
var _wall_damage := 0.0
var _dust: CPUParticles3D
var _confetti: CPUParticles3D
var _crt := Node3D.new()
var _crt_face: Node3D
var _crt_cables: Array[Node3D] = []
var _lolly: Node3D
var _party := Party.new()
var _pilot := Pilot.new()
var _claude := Claude.new()
var _asked := false
var _stomped := false
var _coda := false
var _next_can := 0.0
var _fade := ColorRect.new()
var _roll := Label.new()
var _credits := ""
var _gag := Control.new()
var _pip: Node3D
var _pip_anim: AnimationPlayer
var _kicked := false
var _speed_mat := ShaderMaterial.new()
var _hud := CanvasLayer.new()
var _caption := Label.new()
var _when := Label.new()
var _band := ColorRect.new()
var _harm := Control.new()
var _pain_bar: ColorRect
var _pain_text := Label.new()
var _cost := Control.new()
var _cost_bar: ColorRect
var _cost_text := Label.new()
var _log := VBoxContainer.new()
var _log_back := ColorRect.new()
var _rows: Array[Dictionary] = []
var _title := Label.new()
var _shots: PackedFloat64Array = []
var _shot_dir := ""
var _quit := false
var _left := false


func _ready() -> void:
	seed(179)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--track="):
			track_name = a.trim_prefix("--track=")
		elif a.begins_with("--shots="):
			_shot_dir = a.trim_prefix("--shots=")
		elif a.begins_with("--at="):
			_shots = a.trim_prefix("--at=").split_floats(",")
		elif a == "--quit":
			_quit = true
	track = JSON.parse_string(FileAccess.get_file_as_string(HERE + "audio/%s.json" % track_name))
	_read_mistakes()
	_plan_hits()
	_build_set()
	_build_hud()
	if Music.current() != null:
		Music.current().silence()
	var hints := ButtonHints.new()
	hints.at_foot()
	hints.show_hints([[ButtonHints.BACK, "Skip"]])
	_hud.add_child(hints)
	create_tween().tween_property(hints, "modulate:a", 0.0, 2.0).set_delay(5.0)
	for s: String in ["bonk", "crack", "squelch", "pop", "whistle"]:
		_sfx[s] = _player(load(HERE + "audio/sfx_%s.ogg" % s))
	_sfx["fart"] = _player(PipSounds.fart_stream())
	_maker.lost.connect(_on_lost)
	add_child(_music)
	add_child(_clock)
	if _shot_dir != "":
		DirAccess.make_dir_recursive_absolute(_shot_dir)
		RenderingServer.render_loop_enabled = false
		beat = 0.0
	else:
		_music.stream = load(HERE + "audio/" + str(track["file"]))
		_music.volume_db = -5.0
		_music.play()
		_clock.follow(_music, track["bpm"])
		_clock.first_beat = track["first_beat"]


# --- the plan ---------------------------------------------------------------------------------------------------------

func _read_mistakes() -> void:
	for line in FileAccess.get_file_as_string(HERE + "mistakes.txt").split("\n"):
		line = line.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var parts := line.trim_prefix("!").split("|")
		if parts.size() < 4:
			push_warning("mistakes.txt: needs 'when | what | pain | damage | proof': " + line)
			continue
		var cost := parts[3].strip_edges()
		var number := cost.get_slice(" ", 0)
		mistakes.append({"when": parts[0].strip_edges(), "what": parts[1].strip_edges(), "head": line.begins_with("!"),
			"pain": clampf(float(parts[2]), 1.0, 10.0), "cost": cost, "count": float(number) if number.is_valid_float() else -1.0,
			"decimal": "." in number, "unit": cost.substr(number.length())})


## Shares the bars out: the mistakes before "!" up to the drop, the rest from the drop to the kick.
func _plan_hits() -> void:
	var bang := mistakes.size() - 1
	for i in mistakes.size():
		if mistakes[i]["head"]:
			bang = i
	var first: int = track["first_bar"]
	var drop: int = track["drop_bar"]
	var end: int = track["end_bar"]
	for i in mistakes.size():
		var before := i < bang
		var from := first if before else drop
		var room := (drop - first) if before else (end - drop)
		var share := bang if before else mistakes.size() - bang
		var k := i if before else i - bang
		mistakes[i]["beat"] = 4.0 * (from + roundi(room * k / float(share)))
		mistakes[i]["damage"] = (i + 1.0) / bang if before else 1.0
	for i in mistakes.size():
		var m := mistakes[i]
		var until: float = mistakes[i + 1]["beat"] if i + 1 < mistakes.size() else end * 4.0
		var pain: float = m["pain"] / 10.0
		var force := lerpf(0.25, 1.0, m["damage"]) * lerpf(0.7, 1.25, pain)
		if i == bang:
			hits.append({"beat": m["beat"], "force": 1.6, "m": i, "head": true})
			_add_hits(m["beat"] + 8.0, until, 2.0, 0.7, i)
		elif i > bang:
			_add_hits(m["beat"], until, 1.0, lerpf(0.35, 1.3, pain), i)
		elif i == bang - 1:  # one, then a very long think about it, until the drop
			_add_hits(m["beat"], m["beat"] + 3.0, 2.0, force, i)
		else:
			_add_hits(m["beat"], until, 4.0 if i == 0 else 2.0, force, i)
			if i >= 2:  # and a flurry to finish the bar
				_add_hits(until - 1.0, until, 2.0, force * 0.8, i)
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["beat"] < b["beat"])


func _add_hits(from: float, until: float, step: float, force: float, i: int) -> void:
	var b := from
	while b < until - 0.01:
		hits.append({"beat": b, "force": force * (1.15 if b == from else 1.0), "m": i, "head": false})
		b += step


# --- every frame ------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var end: float = track["bars"] * 4.0
	if _shot_dir != "" or beat >= end:  # past the song there's no clock to follow
		beat += delta * track["bpm"] / 60.0
	else:
		beat = _clock.beat_now()
		if not _music.playing and beat < 1.0 and thumps > 0:
			beat = end
	while _next_hit < hits.size() and beat >= hits[_next_hit]["beat"]:
		_hit(hits[_next_hit])
		_next_hit += 1
	_swing()
	_maker.fall(delta)
	_bleed()
	_ending(delta)
	_afters(delta)
	_party.twinkle(beat)
	_look(delta)
	_encore()
	_fill_bars()
	_fill_harm()
	if _shots.size() > 0 and beat >= _shots[0]:
		for i in 2:
			RenderingServer.force_draw()
		get_viewport().get_texture().get_image().save_png("%s/beat_%05.1f.png" % [_shot_dir, _shots[0]])
		_shots.remove_at(0)
		if _shots.is_empty():
			get_tree().quit()
	if beat > end + CODA:
		if _quit:
			get_tree().quit()
		elif _shot_dir == "":
			_leave()


func _unhandled_input(event: InputEvent) -> void:
	if MenuNav.is_back(event):
		get_viewport().set_input_as_handled()
		_leave()


func _leave() -> void:
	if _left or after_scene == "":
		return
	_left = true
	if return_to != "":
		after_scene = return_to
		return_to = ""
	get_tree().change_scene_to_file(after_scene)


func _hit(h: Dictionary) -> void:
	var force: float = h["force"]
	if h["m"] != _current:
		_announce(h["m"])
	thumps += 1
	_maker.damage = mistakes[h["m"]]["damage"]
	_maker.hit(force)
	_wall_damage = minf(_wall_damage + force * 1.8 / hits.size(), 1.0)
	_maker.dent = _wall_damage * 0.16
	_wall_mat.set_shader_parameter("damage", _wall_damage)
	var stump := _maker.headless
	_wall_mat.set_shader_parameter("dent_a", Vector4(1.6, 0.0, _wall_damage * 0.17, 0.2 + _wall_damage * 0.12))
	_shake = maxf(_shake, force * (0.5 if stump else 1.0))
	if h["head"]:
		_maker.lose_head()
		_play("crack", 4.0, 0.8)
		_play("whistle", 0.0)
		_view = [Vector3(-1.5, 1.35, 4.6), Vector3(-0.6, 1.55, 0.0), 46.0]
	elif stump:
		_play("squelch", -3.0, randf_range(0.9, 1.15))
	else:
		_play("crack" if force > 0.7 else "bonk", lerpf(-6.0, 3.0, force), randf_range(0.92, 1.08))
	var burst := _confetti if stump else _dust
	burst.position = Vector3(-0.06, 1.42 if stump else 1.6, 0.0)
	burst.amount = int(10 + 50 * minf(force, 1.0))
	burst.restart()
	if stump:
		_cans(1 if force < 0.8 else 2)
	if stump and h["head"]:
		_dust.restart()


## Out of the back of him, away from the wall.
func _cans(how_many: int) -> void:
	if _maker.cans == 0:
		_on_lost("cans")
	for i in how_many:
		_maker.dispense(Vector3(randf_range(-2.4, -0.9), randf_range(2.6, 4.8), randf_range(-0.9, 0.5)))
		_play("pop", -9.0, randf_range(0.7, 1.4))


## Where in the swing he is, worked out from the hits either side of now.
func _swing() -> void:
	if _kicked:
		return
	var last: float = hits[_next_hit - 1]["beat"] if _next_hit > 0 else -99.0
	var next: float = hits[_next_hit]["beat"] if _next_hit < hits.size() else 9999.0
	var force: float = hits[_next_hit]["force"] if _next_hit < hits.size() else 0.2
	var since := beat - last
	var left := next - beat
	var gap := minf(next - last, 16.0)
	var back := minf(0.15 + 0.35 * force * minf(gap, 4.0) / 2.0, 0.8)
	if gap >= 8.0:  # the big one: further and further back
		back = clampf(0.15 + since / gap * 0.9, 0.0, 1.0)
	var recoil := minf(gap * 0.4, 0.8)
	var strike := minf(gap * 0.35, 0.5)
	var k := lerpf(1.0, -back, smoothstep(0.08 * minf(gap, 1.0), recoil, since))
	if left < strike:
		k = lerpf(-back, 1.0, pow(1.0 - left / strike, 2.5))
	if next > 9000.0 or last < 0.0 and left > 4.0:
		k = -0.06 + 0.03 * sin(beat * PI / 2)
	_maker.swing(k, 0.02 if gap >= 8.0 and left > strike and since > 4.0 else 0.0)
	# The machine headbutts too, half a beat behind, in solidarity.
	var c := fposmod(beat + 0.5, 2.0)
	var working: bool = beat > 4.0 * track["first_bar"]
	_crt.rotation.z = -0.3 * (1.0 - smoothstep(0.0, 0.7, c) + smoothstep(1.6, 2.0, c)) if working else 0.0


func _announce(i: int) -> void:
	_current = i
	var m := mistakes[i]
	_when.text = str(m["when"]).to_upper()
	_caption.text = m["what"]
	_caption.add_theme_font_size_override("font_size", 50 if m["head"] else 46)
	_band.color = PINK if m["head"] else INKY
	_caption.scale = Vector2(1.0, 1.0) * lerpf(1.04, 1.16, m["pain"] / 10.0)
	for n: CanvasItem in [_when, _caption, _band, _harm]:
		n.visible = true
	_cost.visible = m["cost"] != ""
	_title.visible = false
	_view = VIEWS[i % VIEWS.size()]
	_crt_face.rotation.z = randf_range(-0.7, 0.7)  # it winces, the only way a starburst can
	if _maker.headless:
		_crt_face.rotation.z = 0.0
	elif i > 0 and not _crt_cables.is_empty():
		_maker.throw(_crt_cables.pop_back(), Vector3(randf_range(-2.0, -1.0), 2.4, randf_range(0.4, 1.2)))


func _on_lost(what: String) -> void:
	if what == "back":
		_play("crack", 4.0, 0.6)
	elif what != "forehead":
		_play("pop", -2.0)
	var line := Label.new()
	line.text = CHANGELOG[what]
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style(line, PIXEL, 20, PINK if what in ["head", "body"] else CLAY.lightened(0.25) if what == "claude" else Color.WHITE)
	_log.add_child(line)
	_log_back.visible = true
	_log_back.size = Vector2(550, 24 + 32.5 * _log.get_child_count())


## How much the mistake on show hurt, and what it cost, counting up over its first two and a half beats.
func _fill_harm() -> void:
	if _current < 0 or not _harm.visible:
		return
	var m := mistakes[_current]
	var t := clampf((beat - float(m["beat"])) / 2.5, 0.0, 1.0)
	t = 1.0 - pow(1.0 - t, 3.0)
	_pain_bar.size.x = PAIN_WIDE * t * float(m["pain"]) / 10.0
	_pain_text.text = "PAIN %d" % roundi(t * float(m["pain"]))
	var count: float = m["count"]
	_cost_bar.size.x = _cost.size.x * t
	_cost_text.text = m["cost"] if count < 0.0 else (("%.1f" % (count * t)) if m["decimal"] else _commas(roundi(count * t))) + str(m["unit"])


## Pip has watched quite enough of this. Then so has everybody else.
func _ending(delta: float) -> void:
	if _coda:
		return
	var k: float = beat - track["end_bar"] * 4.0
	if _lolly.visible:
		_lolly.rotation.y += delta * 1.2
	if k < -26.0:
		return
	_party.invite_one()
	if k < -5.0:
		return
	if k < -1.0:
		_pip.visible = true
		_view = BEHIND
		_pip.position = Vector3(lerpf(-6.0, -2.4, (k + 5.0) / 4.0), 0.0, 0.0)
		_pip_step("pip_run", 1.3 * PipLoops.beat("pip_run"), delta)
	elif k < 0.0:  # airborne, feet first
		var t := k + 1.0
		_pip.position = Vector3(lerpf(-2.4, -0.62 + _maker.dent, t), 1.1 * sin(t * PI / 2), 0.0)
		_pip.rotation.z = lerpf(-0.2, PI / 2, smoothstep(0.0, 0.7, t))
	else:
		if not _kicked:
			_kick()
		var t := minf(k / 1.8, 1.0)
		_pip.position = Vector3(lerpf(-0.62, -1.5, t), maxf(0.0, 1.1 + 1.6 * t - 2.7 * t * t), lerpf(0.0, -1.55, t))
		_pip.rotation.z = lerpf(PI / 2, 0.0, smoothstep(0.1, 0.9, t))
		_pip.rotation.y = lerpf(PI / 2, -0.9, smoothstep(2.0, 3.5, k))
		_pip_step("pip_idle", 1.0, delta)
		_stomping(k, delta)


## He peels off the wall, lies down, and is walked on. `k` is beats since the kick.
func _stomping(k: float, delta: float) -> void:
	var down := smoothstep(2.0, 3.2, k)
	var flat_out := Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT)
	_maker.basis = Basis(Quaternion.IDENTITY.slerp(flat_out.get_rotation_quaternion(), down * down))
	_maker.position = Vector3(0.0, 0.0, 0.0).lerp(REST + Vector3(0.0, 0.17, -1.0), down)
	var since := k - 8.0
	var claude := _claude_beat()
	_claude.home = Vector3(_crt.position.x, 0.0, _crt.position.z)
	var flat := maxf(_party.parade(since, REST), _claude.perform(claude, CLAUDE_WAITS, REST + Vector3(0.0, 0.2, 0.2)))
	_crt.visible = not _claude.visible
	_maker.scale = Vector3(1.0 - 0.45 * flat - 0.25 * smoothstep(0.0, 50.0, since) - 0.15 * float(_stomped), 1.0, 1.0)
	_maker.arms[0].rotation.z = 0.5 * flat
	_maker.arms[1].rotation.z = -0.4 * flat
	while _party.stomps < Party.CAST.size() and since >= Party.landing(_party.stomps):
		var n := _party.stomps
		_party.stomps += 1
		_shake = maxf(_shake, 0.75)
		_party.splash(REST + Vector3(0.0, 0.3, 0.1), 70)
		_party.pool(REST + Vector3(0.0, 0.0, 0.5), 0.09)
		_play("squelch", 2.0, randf_range(0.7, 1.0))
		_play("bonk", -4.0, randf_range(0.7, 0.9))
		_wall_mat.set_shader_parameter("blood", 0.35 + 0.5 * n / float(Party.CAST.size()))
		_cans(1)
		if FEEDBACK.has(n):
			_view = PARADES[FEEDBACK.keys().find(n) % PARADES.size()]
			_say(FEEDBACK[n][0], FEEDBACK[n][1], PINK)
	if not _asked and claude >= -7.0:
		_asked = true
		_view = CLAUDE_VIEW
		for line in _log.get_children():  # the list of what he's lost is in the way of the hat
			_log.remove_child(line)
			line.queue_free()
		_log_back.visible = false
		_say("Claude", "You're absolutely right. I should stomp you.", CLAY)
	if not _stomped and claude >= 0.0:
		_stomped = true
		_shake = 2.0
		_party.splash(REST + Vector3(0.0, 0.3, 0.1), 160)
		_party.pool(REST + Vector3(0.0, 0.0, 0.5), 0.6)
		_wall_mat.set_shader_parameter("blood", 1.0)
		_play("crack", 5.0, 0.6)
		_play("squelch", 4.0, 0.6)
		_on_lost("claude")
		_cans(14)
		_say("Claude", "Stomped. Would you like me to add tests?", CLAY)


## Beats from Claude's landing.
func _claude_beat() -> float:
	return beat - (track["credits_bar"] * 4.0 - CLAUDE_BEFORE)


func _kick() -> void:
	_kicked = true
	_play("crack", 5.0, 0.7)
	_shake = 1.8
	_wall_mat.set_shader_parameter("hole", 1.0)
	_wall_mat.set_shader_parameter("blood", 0.35)
	_maker.bend(0.0)
	for i in 2:  # arms out, for the shape he leaves
		_maker.arms[i].rotation = Vector3(2.2 * (1.0 if i == 0 else -1.0), 0.0, 0.0)
	_dust.amount = 90
	_dust.position = Vector3(-0.1, 1.2, 0.0)
	_dust.restart()
	_on_lost("body")
	_say("25 Dec", "Pip closes the ticket.", Color(0.1, 0.5, 0.42))


## The blood: a fountain from the neck that jumps with the beat, from the moment there's a neck to speak of.
func _bleed() -> void:
	var off: float = beat - track["drop_bar"] * 4.0
	if off < 0.0 or _coda:
		return
	var pulse := 0.6 + 0.4 * exp(-3.0 * fposmod(beat, 1.0 if off < 8.0 or _kicked else 2.0))
	var k: float = beat - track["end_bar"] * 4.0
	var hurt := lerpf(0.2, 0.6, float(mistakes[maxi(_current, 0)]["pain"]) / 10.0)
	var power := pulse * (1.0 if off < 7.0 else hurt if k < 0.0 else 1.25)
	if k > 0.0 and _claude_beat() > -7.5:  # it drops to a dribble while Claude asks, out of respect
		power = 0.3 if _claude_beat() < 0.0 else 1.5 * pulse
	var up: Vector3 = _maker.spine.global_basis.y.normalized()
	var at: Vector3 = _maker.spine.to_global(Vector3(0.0, 0.72, 0.0))
	_party.fountain(at, (up * (1.0 if k < 2.0 else 0.35) + Vector3(-0.12, 0.25 if k < 2.0 else 1.0, 0.0)).normalized(), power)


## The credits list, "coming soon", and the sky pilot.
func _afters(delta: float) -> void:
	var a: float = track["credits_bar"] * 4.0
	var soon: float = track["soon_bar"] * 4.0
	var pilot: float = track["pilot_bar"] * 4.0
	var end: float = track["bars"] * 4.0
	if beat < a - 2.0 or beat >= end:
		return
	if beat < pilot:
		_fade.color = Color(INKY.darkened(0.5), smoothstep(a - 2.0, a, beat))
		if not _roll.visible and beat > a and beat < soon:
			_roll.text = "- THE MAKER -\n%d headbutts\n%d cans of Irn-Bru Zero\n1 dropkick\n%d villagers\n1 Claude\n0 lessons learned\n\n- ALSO RESPONSIBLE -\nClaude\n(built the wall, wore the boots)\n\n%s" % [thumps, _maker.cans, _party.stomps, _credits]
			_roll.reset_size()
			_roll.size.x = 1920.0
		_roll.visible = beat > a and beat < soon
		_roll.position.y = lerpf(1080.0, -_roll.size.y, (beat - a) / (soon - a))
		_title.visible = beat > soon + 0.5
		_title.position.x = 330.0
		_title.text = "Coming soon"
		_title.position.y = 440.0
	else:
		if not _pilot.camera.current:
			_gag.visible = false
			_maker.visible = false
			_party.visible = false
			_claude.visible = false
			_party.process_mode = Node.PROCESS_MODE_DISABLED
			_pilot.visible = true
			_pilot.camera.current = true
			_env.background_color = Color(0.55, 0.78, 0.98)
		var k := beat - pilot
		var beats := end - pilot
		_pilot.fly(k, beats, delta)
		_fade.color = Color(INKY.darkened(0.5), 1.0 - smoothstep(0.0, 3.0, k) + smoothstep(beats - 3.0, beats, k))
		_title.visible = k > beats * 0.38 and k < beats - 1.0
		_title.text = "\"See you soon, sky pilot.\""
		_title.position.y = 900.0


## One more thing, after the plane has gone: he is still on the floor, face down, and there are cans left in him.
func _encore() -> void:
	var k: float = beat - track["bars"] * 4.0
	if k < 0.0:
		return
	if not _coda:
		_coda = true
		_pilot.visible = false
		_camera.current = true
		_env.background_color = Color(0.2, 0.3, 0.56)
		_title.visible = false
		for gone: Node3D in [_pip, _claude, _party, _lolly, _crt]:
			gone.visible = false
		_maker.clear_cans()  # the earlier ones would bury him
		_maker.visible = true
		_maker.basis = Basis(Vector3.DOWN, Vector3.BACK, Vector3.LEFT).scaled_local(Vector3(0.6, 1.0, 1.0))
		_maker.position = REST + Vector3(0.0, 0.17, -1.0)
		for side: float in [-1.0, 1.0]:  # only slightly bloodied
			var mark := _maker._ball(0.07, Party.BLOOD, ARSE + Vector3(-0.005, 0.015 * side, 0.07 * side))
			mark.scale = Vector3(0.3, 0.8 + 0.2 * side, 0.85)
			_maker.add_child(mark)
		_maker.most = _maker.cans + 100
		_next_can = 3.0
	_lolly.visible = false
	var arse := _maker.to_global(ARSE)
	_camera.look_at_from_position(arse + Vector3(-2.4, 1.6, 0.6), arse + Vector3(0.0, 0.5, 0.0))
	_camera.fov = 46.0
	_camera.h_offset = 0.0
	while k >= _next_can and k < CODA - 3.0:
		if _next_can == 3.0:
			_play("fart", 2.0)
		_next_can += 0.25
		var away := Vector2.from_angle(randf() * TAU) * randf_range(0.5, 1.6)
		_maker.dispense(Vector3(away.x, randf_range(3.6, 5.2), away.y), ARSE + Vector3(-0.1, 0.0, 0.0))
		_play("pop", -8.0, randf_range(0.7, 1.4))
	_fade.color = Color(INKY.darkened(0.5), 1.0 - smoothstep(0.0, 2.0, k) + smoothstep(CODA - 2.0, CODA, k))


func _say(when: String, what: String, colour: Color) -> void:
	_harm.visible = false
	_when.text = when.to_upper()
	_caption.text = what
	_caption.add_theme_font_size_override("font_size", 54)
	_band.color = colour
	_caption.scale = Vector2(1.12, 1.12)


func _pip_step(clip: String, speed: float, delta: float) -> void:
	if _pip_anim.current_animation != clip:
		_pip_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		_pip_anim.play(clip)
	_pip_anim.advance(delta * speed)


func _look(delta: float) -> void:
	_shake = maxf(_shake - delta * 4.5 * maxf(_shake, 0.25), 0.0)
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * 0.05 * _shake
	_camera.look_at_from_position((_view[0] as Vector3) + jolt, (_view[1] as Vector3) + jolt * 0.5)
	_camera.fov = float(_view[2]) - _shake * 2.5
	_camera.h_offset = -0.17 * (_view[0] as Vector3).distance_to(_view[1])
	_speed_mat.set_shader_parameter("power", clampf(_shake - 0.35, 0.0, 1.0))
	_speed_mat.set_shader_parameter("seed", floorf(beat * 4.0))
	_caption.scale = _caption.scale.lerp(Vector2.ONE, minf(delta * 10.0, 1.0))
	var party: bool = beat >= track["drop_bar"] * 4.0 and beat < track["credits_bar"] * 4.0
	_lolly.visible = beat >= track["drop_bar"] * 4.0
	if party:
		var colours := [PINK, YELLOW, MINT]
		_env.background_color = (colours[posmod(floori(beat), 3)] as Color).lerp(Color.WHITE, 0.45 * (1.0 - fposmod(beat, 1.0)))
	elif beat < track["pilot_bar"] * 4.0:
		_env.background_color = Color(0.2, 0.3, 0.56)


func _fill_bars() -> void:
	var from: float = track["first_bar"] * 4.0
	var share := clampf((beat - from) / (track["end_bar"] * 4.0 - from), 0.0, 1.0)
	var vitals := {"Head": 1.0 - (_maker.damage * 0.9 if not _maker.headless else 1.0), "Wall": 1.0 - _wall_damage * 0.8 if not _kicked else 0.0,
		"Dignity": maxf(1.0 - share * 2.2, 0.0), "Headbutts": thumps / float(hits.size()),
		"Villagers satisfied": _party.stomps / float(Party.CAST.size())}
	for row in _rows:
		var f := share
		var shown: String
		if row.has("vital"):
			f = vitals[row["vital"]]
			shown = "%d%%" % roundi(f * 100)
			if row["vital"] in ["Headbutts", "Villagers satisfied"]:
				shown = str(thumps if row["vital"] == "Headbutts" else _party.stomps)
		else:
			if row.has("days"):
				f = _days_share(row)
			shown = _commas(roundi(f * float(row["value"])))
		row["now"] = lerpf(row.get("now", 0.0), f, 0.2) if row.has("vital") else f
		(row["bar"] as ColorRect).size.x = 500.0 * float(row["now"])
		(row["number"] as Label).text = shown


## How full a dated count was by the date of the mistake on show, moving on to the next one's date as the beats pass.
func _days_share(row: Dictionary) -> float:
	if _current < 0:
		return 0.0
	var a := _count_on(row, mistakes[_current]["when"])
	var last := _current + 1 >= mistakes.size()
	var b := 1.0 if last else _count_on(row, mistakes[_current + 1]["when"])
	var until: float = track["end_bar"] * 4.0 if last else float(mistakes[_current + 1]["beat"])
	var from: float = mistakes[_current]["beat"]
	return lerpf(a, b, clampf((beat - from) / (until - from), 0.0, 1.0))


func _count_on(row: Dictionary, when: String) -> float:
	var bits := when.split(",")[0].split(" ")
	var day := "2026-%02d-%02d" % [11 if bits[1] == "Nov" else 12, int(bits[0])]
	var count := 0.0
	for entry: Array in row["days"]:
		if entry[0] <= day:
			count = entry[1]
	return count / float(row["value"])


# --- building it ------------------------------------------------------------------------------------------------------

func _build_set() -> void:
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.85, 0.82, 0.95)
	_env.ambient_light_energy = 0.42
	var world := WorldEnvironment.new()
	world.environment = _env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	add_child(sun)
	_wall_mat.shader = preload("wall.gdshader")
	var plane := PlaneMesh.new()
	plane.orientation = PlaneMesh.FACE_X
	plane.size = Vector2(7.0, 3.4)
	plane.subdivide_width = 160
	plane.subdivide_depth = 90
	var wall := MeshInstance3D.new()
	wall.mesh = plane
	wall.rotation.y = PI
	wall.position.y = 1.7
	wall.material_override = _wall_mat
	add_child(wall)
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(12.0, 0.2, 7.0)
	var ground := MeshInstance3D.new()
	ground.mesh = floor_mesh
	ground.position = Vector3(-6.0, -0.1, 0.0)
	ground.material_override = Maker.paint(Color(0.93, 0.96, 1.0))
	add_child(ground)
	add_child(_party)
	_claude.visible = false
	add_child(_claude)
	_maker.position.x = -0.74
	add_child(_maker)
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(_camera)
	_dust = _puff([Color(1.0, 0.95, 0.86), Color(0.86, 0.45, 0.34)], 0.035)
	_confetti = _puff([PINK, YELLOW, MINT], 0.045)
	_build_crt()
	_lolly = LOLLY.instantiate()
	_lolly.position = Vector3(-0.42, 0.0, -1.15)
	_lolly.scale = Vector3.ONE * 2.2
	add_child(_lolly)
	_pip = Node3D.new()
	var model: Node3D = PIP.instantiate()
	model.scale = Vector3.ONE * PIP_SCALE
	_pip.add_child(model)
	_pip.rotation.y = PI / 2
	_pip.rotation_order = EULER_ORDER_ZYX
	_pip.visible = false
	add_child(_pip)
	_dress_pip(model)
	_pip_anim = model.find_child("AnimationPlayer", true, false)
	PipLoops.learn(_pip_anim, false)
	_pip_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_pilot.position = Vector3(0.0, 60.0, 0.0)
	_pilot.visible = false
	add_child(_pilot)
	var second: Node3D = PIP.instantiate()
	second.scale = Vector3.ONE * PIP_SCALE
	_dress_pip(second)
	var holder := Node3D.new()
	holder.add_child(second)
	_pilot.setup(holder)
	_camera.current = true


## The other one in this. It has cables where he has hair.
func _build_crt() -> void:
	_crt.position = Vector3(-0.42, 0.0, 0.78)
	add_child(_crt)
	var beige := Color(0.93, 0.87, 0.74)
	var case := BoxMesh.new()
	case.size = Vector3(0.36, 0.34, 0.4)
	var turned := Node3D.new()
	turned.rotation.y = -deg_to_rad(62.0)
	turned.position.y = 0.55
	_crt.add_child(turned)
	turned.add_child(_maker._mesh(case, beige, Vector3.ZERO))
	var glass := BoxMesh.new()
	glass.size = Vector3(0.02, 0.24, 0.31)
	turned.add_child(_maker._mesh(glass, Color(0.1, 0.16, 0.2), Vector3(0.18, 0.02, 0.0)))
	_crt_face = Claude.starburst()
	_crt_face.scale = Vector3.ONE * 0.27
	_crt_face.position = Vector3(0.2, 0.02, 0.0)
	_crt_face.rotation.y = PI / 2
	turned.add_child(_crt_face)
	for side: float in [-1.0, 1.0]:
		_crt.add_child(_maker._capsule(0.03, 0.42, Color(0.3, 0.28, 0.36), Vector3(0.0, 0.2, side * 0.09)))
	var colours := [PINK, YELLOW, MINT, Color(0.4, 0.6, 1.0), Color.WHITE, Color(1.0, 0.55, 0.25), Color(0.7, 0.5, 1.0)]
	for i in colours.size():
		var cable := _maker._capsule(0.014, 0.34, colours[i], Vector3(-0.14 + 0.03 * i, 0.27 + 0.03 * (i % 3), -0.12 + 0.045 * i))
		cable.rotation = Vector3(0.9 * sin(i * 2.1), 0.0, 0.9 * cos(i * 1.7))
		turned.add_child(cable)
		_crt_cables.append(cable)


func _dress_pip(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var called := src.resource_name if src else ""
			var mat := ShaderMaterial.new()
			mat.shader = PIP_TOON
			if called.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false)
				mat.set_shader_parameter("flat_tone", true)
				mat.set_shader_parameter("base_colour", (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE)
			else:
				mat.set_shader_parameter("base_tex", PIP_BROW if called == "pip_brow" else PIP_BODY)
				if called != "pip_brow":
					mat.next_pass = ShaderMaterial.new()
					(mat.next_pass as ShaderMaterial).shader = PIP_HULL
			mi.set_surface_override_material(i, mat)
	for child in node.get_children():
		_dress_pip(child)


func _puff(colours: Array, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	box.material = mat
	p.mesh = box
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.9
	p.direction = Vector3(-1.0, 0.6, 0.0)
	p.spread = 55.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 3.2
	p.angular_velocity_max = 500.0
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.5
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	ramp.offsets = range(colours.size()).map(func(i: int) -> float: return i / float(colours.size()))
	ramp.colors = PackedColorArray(colours)
	p.color_initial_ramp = ramp
	add_child(p)
	return p


func _build_hud() -> void:
	add_child(_hud)
	_hud.add_child(_gag)
	var speed := ColorRect.new()
	speed.set_anchors_preset(Control.PRESET_FULL_RECT)
	_speed_mat.shader = preload("lines.gdshader")
	speed.material = _speed_mat
	_gag.add_child(speed)
	_box(Rect2(0, 0, 580, 1080), Color(INKY, 0.9))
	var y := 28.0
	y = _heading("COUNTED", y, MINT)
	for s: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(HERE + "stats.json")) as Dictionary)["stats"]:
		y = _row(s, y, MINT)
	y = _heading("NOT COUNTED VERY CAREFULLY", y + 14.0, PINK)
	for v: String in ["Head", "Wall", "Dignity", "Headbutts", "Villagers satisfied"]:
		y = _row({"label": v, "vital": v}, y, PINK)
	_band.position = Vector2(620, 850)
	_band.size = Vector2(1260, 190)
	_gag.add_child(_band)
	_when.position = Vector2(650, 868)
	_style(_when, PIXEL, 20, YELLOW)
	_gag.add_child(_when)
	_caption.position = Vector2(650, 900)
	_caption.size = Vector2(1200, 130)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.pivot_offset = Vector2(600, 65)
	_style(_caption, FAT, 46, Color.WHITE)
	_gag.add_child(_caption)
	for n: CanvasItem in [_when, _caption, _band]:
		n.visible = false
	_build_harm()
	_log_back.color = Color(INKY, 0.9)
	_log_back.position = Vector2(1330, 20)
	_log_back.visible = false
	_gag.add_child(_log_back)
	_log.position = Vector2(1250, 36)
	_log.size = Vector2(600, 400)
	_log.add_theme_constant_override("separation", 12)
	_gag.add_child(_log)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(INKY, 0.0)
	_hud.add_child(_fade)
	_build_roll()
	_title.position = Vector2(620, 830)
	_title.size = Vector2(1260, 200)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.text = "How this was made\n(a short film about a wall)"
	_style(_title, FAT, 72, Color.WHITE)
	_title.add_theme_constant_override("outline_size", 22)
	_title.add_theme_color_override("font_outline_color", INKY)
	_hud.add_child(_title)


## The strip over the caption: how much it hurt, and the damage.
func _build_harm() -> void:
	_harm.position = Vector2(620, 786)
	_harm.visible = false
	_gag.add_child(_harm)
	_pain_bar = _strip(_harm, Vector2(590, 58), PINK, Rect2(236, 14, 0, 30))
	_pain_text.position = Vector2(24, 18)
	_style(_pain_text, PIXEL, 24, Color.WHITE)
	_harm.add_child(_pain_text)
	_cost.position = Vector2(602, 0)
	_cost.size = Vector2(658, 58)
	_harm.add_child(_cost)
	_cost_bar = _strip(_cost, _cost.size, PINK.darkened(0.25), Rect2(0, 0, 0, 58))
	_cost_text.size = _cost.size
	_cost_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cost_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style(_cost_text, FAT, 36, Color.WHITE)
	_cost.add_child(_cost_text)


func _strip(on: Control, size: Vector2, colour: Color, bar: Rect2) -> ColorRect:
	var back := ColorRect.new()
	back.size = size
	back.color = Color(INKY, 0.9)
	on.add_child(back)
	var fill := ColorRect.new()
	fill.position = bar.position
	fill.size = bar.size
	fill.color = colour
	on.add_child(fill)
	return fill


## The real credits, as the game's own ending reads them.
func _build_roll() -> void:
	var text := PackedStringArray()
	for line in FileAccess.get_file_as_string("res://lines/credits.txt").split("\n"):
		if line.begins_with("## "):
			text.append("- %s -" % line.trim_prefix("## ").to_upper())
		elif not line.begins_with("#"):
			text.append(line)
	_roll.text = "\n".join(text).strip_edges()
	_credits = _roll.text
	_roll.size.x = 1920.0
	_roll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style(_roll, FAT, 34, Color.WHITE)
	_roll.visible = false
	_hud.add_child(_roll)


func _heading(text: String, y: float, colour: Color) -> float:
	var l := Label.new()
	l.text = text
	l.position = Vector2(40, y)
	_style(l, PIXEL, 18, colour)
	_gag.add_child(l)
	return y + 34.0


func _row(data: Dictionary, y: float, colour: Color) -> float:
	var name_ := Label.new()
	name_.text = data["label"]
	name_.position = Vector2(40, y)
	_style(name_, FAT, 27, Color.WHITE)
	_gag.add_child(name_)
	var number := Label.new()
	number.position = Vector2(340, y)
	number.size = Vector2(200, 34)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style(number, FAT, 27, colour)
	_gag.add_child(number)
	_box(Rect2(40, y + 36, 500, 12), Color(1, 1, 1, 0.14))
	data["bar"] = _box(Rect2(40, y + 36, 0, 12), colour)
	data["number"] = number
	_rows.append(data)
	return y + 60.0


func _box(at: Rect2, colour: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = at.position
	r.size = at.size
	r.color = colour
	_gag.add_child(r)
	return r


func _style(l: Label, font: Font, size: int, colour: Color) -> void:
	if font == FAT:
		var bold := FontVariation.new()
		bold.base_font = FAT
		bold.variation_opentype = {"wght": 600}
		font = bold
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)


func _player(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.max_polyphony = 4
	p.bus = GameSettings.bus("Effects")
	add_child(p)
	return p


func _play(what: String, db: float, pitch := 1.0) -> void:
	if _shot_dir != "":
		return
	var p: AudioStreamPlayer = _sfx[what]
	if what == "fart":
		p.stream = PipSounds.fart_stream()
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


func _commas(n: int) -> String:
	var s := str(n)
	for i in range(s.length() - 3, 0, -3):
		s = s.insert(i, ",")
	return s
