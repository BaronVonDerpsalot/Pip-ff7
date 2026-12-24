extends Room3D
## Behind the bandstand: the decks nobody is on. Each direction brings one part of the band in or out, on the next beat;
## a fart is the drop. All four at once and the tent goes off.

const TRACK := "res://assets/music/rap/rap_%s.ogg"   # tools/music/rap_beat.py
const BPM := 88.0
## The rap's own takes, a verse each (rap_0 to rap_9): how fast, and how many semitones up. The same numbers are in rap_beat.py.
const SPEEDS: Array[float] = [84.0, 88.0, 94.0, 101.0, 109.0, 118.0, 128.0, 139.0, 150.0, 162.0]
const UP: Array[int] = [0, 0, 0, 1, 1, 2, 2, 3, 4, 5]
const TAKE := 16.0        # beats in one
const MUSIC_DB := -6.0
## Which way brings in what, and the light it switches on.
const PARTS: Array[Dictionary] = [
	{"key": &"move_left", "stem": "bass", "says": "tuba", "colour": Color("ff6fa8")},
	{"key": &"move_up", "stem": "plucks", "says": "plucky bits", "colour": Color("ffc24a")},
	{"key": &"move_right", "stem": "drums", "says": "drums", "colour": Color("5fd0ff")},
	{"key": &"move_down", "stem": "bells", "says": "bells", "colour": Color("9be36a")},
]
const DECKS := Vector3(0, 0, -0.7)
const OFF_DB := -60.0

var town_music_db := -60.0   # RoomHost: the town's music gives way to his

var _on: Array[bool] = [false, false, false, false]
var _level: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _mix := AudioStreamSynchronized.new()
var _player: AudioStreamPlayer
var _takes: Array[AudioStreamPlayer] = []   # two, so one take can go out under the next
var _verses: Array[AudioStreamOggVorbis] = []
var _verse := -1              # which take is on, -1 for the decks
var _from := 0.0              # the beat of the song it came in on
var _rounds := 0              # times it has been round
var _was := 0.0
var _late := 0.0
var _lights: Array[SpotLight3D] = []
var _beams: Array[StandardMaterial3D] = []
var _buttons: Array[MeshInstance3D] = []
var _discs: Array[Node3D] = []
var _cones: Array[MeshInstance3D] = []
var _crowd: Array[KitCreature] = []
var _dropping := false
var _dancing := -1
var _rap: RapSet


func _init() -> void:
	size = Vector2(8.4, 6.0)
	ambient = Color(0.52, 0.42, 0.62)
	ambient_strength = 0.6
	backdrop = Color(0.06, 0.03, 0.08)
	arrival = "tent_hello"
	arrival_shot = {"at": Vector3(0.4, 2.3, 6.4), "look": Vector3(-0.7, 0.9, 0.6), "fov": 38.0}


func _furnish() -> void:
	_tent()
	_decks()
	for sx: float in [-1.0, 1.0]:
		_speakers(Vector3(sx * 2.75, 0, -2.25), -sx * 14.0)
	model("res://assets/new_models/crate.glb", 0.75, Vector3(-3.6, 0, 1.2), 20.0)
	model("res://assets/new_models/festival_drum.glb", 1.0, Vector3(3.55, 0, 0.6), -30.0)
	hide_lost(Vector3(3.6, 0, -0.55), 0.0, 1.0)
	for i in PARTS.size():
		var light := SpotLight3D.new()
		light.light_color = PARTS[i]["colour"]
		light.spot_range = 9.0
		light.spot_angle = 24.0
		light.light_energy = 0.0
		light.position = Vector3(-2.7 + i * 1.8, 4.2, -2.2)
		add_child(light)
		_lights.append(light)
		_beam(light)
		_mix.stream_count = i + 1
		var stem := (load(TRACK % PARTS[i]["stem"]) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		stem.loop = true
		_mix.set_sync_stream(i, stem)
		_mix.set_sync_stream_volume(i, OFF_DB)
	lamp(Vector3(0, 3.0, 1.0), Color(1.0, 0.8, 0.6), 0.9, 6.0, true)
	(get_node("Key") as DirectionalLight3D).light_energy = 0.3
	_player = AudioStreamPlayer.new()
	_player.stream = _mix
	_player.bus = GameSettings.bus("Music")
	_player.volume_db = MUSIC_DB
	add_child(_player)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = _player.bus
		add_child(p)
		_takes.append(p)
	for i in SPEEDS.size():
		var take := (load(TRACK % str(i)) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		take.loop = true
		_verses.append(take)
	_late = AudioServer.get_output_latency()
	var who := [["frog", "", 1.0, Vector3(-2.3, 0, 0.9), 55.0], ["frog", "spawnbury", 0.9, Vector3(-1.2, 0, 1.7), 20.0], ["newt", "", 1.05, Vector3(1.4, 0, 1.6), -24.0], ["otter", "", 1.1, Vector3(2.4, 0, 0.8), -55.0]]
	for w: Array in who:
		var c := creature(w[0], w[1], w[2], w[3], 180.0 - float(w[4]), "idle_2")
		shadow_under(c, 0.45)
		_crowd.append(c)
		blockers.append({"c": Vector2(c.position.x, c.position.z), "r": 0.3})
	spots.append({"at": DECKS + Vector3(0, 0, 0.95), "r": 0.9, "words": "get on the decks", "call": _start})
	spots.append({"at": Vector3(-3.0, 0, 1.2), "r": 0.7, "words": "read the set list", "call": say.bind("tent_list")})
	_rap = RapSet.new(self)
	add_child(_rap)


## The light you can see in the air: a soft cone down the spotlight.
func _beam(light: SpotLight3D) -> void:
	var fade := GradientTexture2D.new()
	fade.fill_from = Vector2(0, 0)
	fade.fill_to = Vector2(0, 0.5)   # the cone's side is the top half of its texture
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color.WHITE)
	fade.gradient.set_color(1, Color(1, 1, 1, 0))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = fade
	mat.albedo_color = Color(light.light_color, 0.0)
	mat.no_depth_test = false
	KitForms.tube(light, 1.5, 0.08, 4.6, mat, Vector3(0, 0, -4.6), Vector3(PI / 2.0, 0, 0), 24)
	_beams.append(mat)


func _tent() -> void:
	var a := KitForms.paint(Color("c9434a"), 0.0)
	var b := KitForms.paint(Color("f3dfb8"), 0.0)
	var w := size.x
	var d := size.y
	shell(Color("f3dfb8"), Color("7a4632"), Color("9c7048"))
	var n := 14
	for i in n:   # the canvas, over the plaster
		var x := -w / 2.0 + (i + 0.5) * w / n
		box(Vector3(w / n, WALL_HIGH, 0.05), a if i % 2 == 0 else b, Vector3(x, 0.98, -d / 2.0 + 0.02))
		KitForms.ball(_set, w / n / 2.0, b if i % 2 == 0 else a, Vector3(x, WALL_HIGH + 0.16, -d / 2.0 + 0.18), Vector3(1, 0.9, 0.3))
	for i in 10:
		for sx: float in [-1.0, 1.0]:
			box(Vector3(0.05, WALL_HIGH, d / 10.0), a if i % 2 == 0 else b, Vector3(sx * (w / 2.0 - 0.0), 0.98, -d / 2.0 + (i + 0.5) * d / 10.0))
	var bulb := [KitForms.paint(Color("ffd98a"), 0.0, 1.8), KitForms.paint(Color("ff9ac0"), 0.0, 1.6), KitForms.paint(Color("9fe0ff"), 0.0, 1.6)]
	for i in 19:   # a sagging string of bulbs
		var t := i / 18.0
		KitForms.ball(_set, 0.075, bulb[i % 3], Vector3(lerpf(-w / 2.0, w / 2.0, t), 2.95 - 0.55 * sin(PI * fmod(t * 2.0, 1.0)), -d / 2.0 + 0.4))


func _decks() -> void:
	var top := KitForms.paint(Color("4a3a52"), INK_LINE)
	var side := KitForms.paint(Color("ffcf5c"), INK_LINE)
	box(Vector3(2.5, 0.62, 0.72), side, DECKS)
	box(Vector3(2.64, 0.08, 0.86), top, DECKS + Vector3(0, 0.62, 0))
	for i in 6:   # scallops on the front
		KitForms.ball(_set, 0.2, KitForms.paint(Color("c9434a"), INK_LINE), DECKS + Vector3(-1.04 + i * 0.416, 0.56, 0.36), Vector3(1, 0.8, 0.3))
	block(Rect2(DECKS.x - 1.3, DECKS.z - 0.42, 2.6, 0.84))
	for sx: float in [-1.0, 1.0]:
		var disc := Node3D.new()
		disc.position = DECKS + Vector3(sx * 0.82, 0.71, 0)
		disc.rotation.x = 0.0
		add_child(disc)
		KitForms.tube(disc, 0.33, 0.33, 0.03, KitForms.paint(Color("231c28"), 0.012), Vector3.ZERO, Vector3.ZERO, 28)
		KitForms.tube(disc, 0.12, 0.12, 0.04, KitForms.paint(Color("ff6fa8") if sx < 0 else Color("5fd0ff"), 0.0), Vector3.ZERO, Vector3.ZERO, 18)
		box(Vector3(0.03, 0.045, 0.2), KitForms.paint(Color("fbf3dc"), 0.0), Vector3(0, 0, 0.2), 0.0, disc)
		_discs.append(disc)
	for i in PARTS.size():   # laid out like the pad: left, up, right, down
		var at: Vector3 = [Vector3(-0.17, 0, 0), Vector3(0, 0, -0.17), Vector3(0.17, 0, 0), Vector3(0, 0, 0.17)][i]
		_buttons.append(KitForms.tube(self, 0.075, 0.075, 0.06, KitForms.paint((PARTS[i]["colour"] as Color).darkened(0.5), 0.01), DECKS + at + Vector3(0, 0.7, 0)))


func _speakers(at: Vector3, yaw: float) -> void:
	var case := KitForms.paint(Color("3a3042"), INK_LINE)
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	for i in 2:
		box(Vector3(1.05, 1.12, 0.75), case, at + Vector3(0, i * 1.14, 0), yaw)
		var cone := KitForms.tube(self, 0.4, 0.3, 0.06, KitForms.paint(Color("77688a"), INK_LINE), at + turn * Vector3(0, 0.56 + i * 1.14, 0.38), Vector3(PI / 2.0, deg_to_rad(yaw), 0), 22)
		_cones.append(cone)
		KitForms.ball(cone, 0.14, KitForms.paint(Color("231c28"), 0.0), Vector3(0, 0.02, 0), Vector3(1, 0.5, 1))
	block(Rect2(at.x - 0.6, at.z - 0.45, 1.2, 0.9))


func _start() -> void:
	captive = true
	put(DECKS + Vector3(0, 0, -0.72), 0.0)
	clip("pip_idle")
	shot = {"at": Vector3(0, 3.7, 6.9), "look": Vector3(0, 1.0, -0.9), "fov": 40.0}
	if not GameState.get_flag("room_decks_met"):
		GameState.set_flag("room_decks_met", true)
		await say("tent_decks")
	if not _player.playing:
		_player.play()


func _stop() -> void:
	captive = false
	shot = {}
	put(DECKS + Vector3(0, 0, 1.0), 0.0)


func _press(action: StringName) -> void:
	if _rap.on:
		_rap.press(action)
		return
	if action in [&"talk", &"cancel"]:
		_stop()
		return
	if action == &"fart":
		_drop()
		return
	for i in PARTS.size():
		if PARTS[i]["key"] == action:
			_switch(i)


func _switch(i: int) -> void:
	_on[i] = not _on[i]
	play("res://assets/audio/stack/turn.ogg", -10.0)
	if _on[i]:
		float_word(String(PARTS[i]["says"]) + "!", Vector3(-1.5 + i * 1.0, 1.9, -0.6), PARTS[i]["colour"])
	if _on.count(true) == 4 and not GameState.get_flag("room_decks_full"):
		GameState.set_flag("room_decks_full", true)
		for c in _crowd:
			c.play_clip("cheer")
		await wait(2.0)
		_dancing = -1


## What the rap wants playing behind it, in the order of PARTS.
func band(parts: Array) -> void:
	_on.assign(parts)
	if not _player.playing:
		_player.play()


## Brings in the rap's take number `n` at `beat` of the song, which has just gone by; -1 goes back to the decks.
func verse(n: int, beat := 0.0) -> void:
	var over := song() - beat
	if _takes[0].playing:
		create_tween().tween_property(_takes[0], "volume_db", OFF_DB, 0.05)
		create_tween().tween_callback(_takes[0].stop).set_delay(0.06)
		_takes.reverse()
	_verse = n
	_dancing = -1
	_from = beat
	_rounds = 0
	_was = 0.0
	_player.volume_db = MUSIC_DB if n < 0 else OFF_DB
	if n < 0:
		return
	_takes[0].stream = _verses[n]
	_takes[0].volume_db = MUSIC_DB
	_takes[0].play(clampf(over, 0.0, TAKE - 1.0) * 60.0 / SPEEDS[n])


## Where the music has got to, in beats, by what is coming out of the speakers. It never goes back while the same thing is on.
func song() -> float:
	var on: AudioStreamPlayer = _player if _verse < 0 else _takes[0]
	if not on.playing:
		return clock * 1.2
	var at := _heard(on) * tempo() / 60.0
	var whole := TAKE * (2.0 if _verse < 0 else 1.0)
	if at < _was - whole / 2.0:
		_rounds += 1
	_was = at
	return _from + _rounds * whole + at


func _heard(p: AudioStreamPlayer) -> float:
	return maxf(p.get_playback_position() + AudioServer.get_time_since_last_mix() - _late, 0.0)


func tempo() -> float:
	return BPM if _verse < 0 else SPEEDS[_verse]


## One of her words has landed in the rap.
func cheer_word(colour: Color) -> void:
	burst(Vector3(randf_range(-0.4, 3.6), 2.2, -1.4), colour, 26, 3.4, 0.05)
	_crowd.pick_random().play_clip("cheer")
	_dancing = -1


## Everything cuts out, the tent holds its breath, he lets one go, and it all comes back at once.
func _drop() -> void:
	if _dropping:
		return
	_dropping = true
	float_word("wait for it...", Vector3(0, 2.1, -0.7))
	await wait(60.0 / BPM * 2.0)
	let_fart()
	await wait(FART_RELEASE + 0.25)
	_dropping = false
	for i in 4:
		_on[i] = true
	for i in 4:
		burst(Vector3(-2.7 + i * 1.8, 2.6, -1.6), PARTS[i]["colour"], 34, 4.0, 0.06)
	for c in _crowd:
		c.play_clip("cheer")
	await wait(1.6)
	_dancing = -1


func _step(delta: float) -> void:
	var parts := _on.count(true)
	var beat := song()
	if _verse >= 0:
		_takes[0].volume_db = OFF_DB if _dropping else MUSIC_DB
	var thump := pow(1.0 - fposmod(beat, 1.0), 2.5)
	for i in 4:
		_level[i] = move_toward(_level[i], 1.0 if _on[i] and not _dropping else 0.0, delta * 5.0)
		_mix.set_sync_stream_volume(i, linear_to_db(maxf(_level[i], 0.001)))
		_lights[i].light_energy = _level[i] * (9.0 + 12.0 * thump)
		_beams[i].albedo_color.a = _level[i] * (0.1 + 0.16 * thump)
		_lights[i].look_at(Vector3(sin(clock * 0.9 + i * 1.7) * 2.6, 0.2, 0.4 + cos(clock * 0.7 + i) * 0.9))
		(_buttons[i]).material_override = KitForms.paint(PARTS[i]["colour"], 0.01, 1.2) if _on[i] else KitForms.paint((PARTS[i]["colour"] as Color).darkened(0.5), 0.01)
	var loud := 0.0 if _dropping else parts / 4.0
	for cone in _cones:
		cone.scale = Vector3.ONE * (1.0 + 0.16 * thump * loud)
	for disc in _discs:
		disc.rotation.y -= delta * 3.4 * (1.0 if parts > 0 and not _dropping else 0.15)
	var want := parts if not _dropping else 0
	if want != _dancing:
		_dancing = want
		for i in _crowd.size():
			if want > i:
				_crowd[i].dance(i % 3, beat, tempo())
			else:
				_crowd[i].play_clip("idle_2")
	if captive and _rap.on:
		pip.position.y = 0.05 * absf(sin(beat * PI)) * loud
		pip.rotation.z = 0.05 * sin(beat * PI) * loud
	elif captive:
		pip.position.y = 0.09 * absf(sin(beat * PI)) * loud
		pip.rotation.z = 0.07 * sin(beat * PI) * loud
		if parts >= 3:
			_face.flash(&"happy", 0.4)
		if not busy:
			hint("{move_left} {move_up} {move_right} {move_down}: bring them in and out     {fart}: the drop     {talk}: step away")
	else:
		pip.rotation.z = 0.0
		pip.position.y = 0.0
