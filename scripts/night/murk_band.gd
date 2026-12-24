class_name MurkBand
extends Node3D
## The band that gets together round Pip while he plays the murk down (NightPiano with a `foe`, the finale's `== murk_push`).
## He starts alone. The notes the player lands pull the next one in, on the first beat of a bar; a miss never sends anyone home, it
## makes everybody stumble and the next one wait. The whole song, five minutes of it, and it can't be lost.
## Every part is a file of its own, all playing from the start and all silent until their player arrives. The files are private
## (local_music/choir/band_*, tools/music/band_from_midi.py); without them the fight is the short one on the piano alone.
## How-to: docs/recipes/night-piano.md, "The band".

const DIR := "res://local_music/choir/band_%s.ogg"
const SONG := "res://local_music/choir/band_song.json"
## In the order of the streams: what the player's own part is, what is under it, then the band.
const PARTS: Array[String] = ["tune", "under", "bass", "cello", "drum", "viola", "flute", "choir", "organ"]
const BEAT := 0.6
const BAR := 2.4
## Who comes, the bar they are ready to come in on, and what is said of it. `at` is on the stage: the piano is at the middle, we are
## at +z and the murk is at -z.
const PLAYERS: Array[Dictionary] = [
	{"part": "bass", "bar": 8, "name": "Bass", "say": "A frog has turned up with a bass.", "colour": Color("7fd6a0"),
		"who": ["frog", "bulratha", 1.15], "at": Vector2(-2.7, -1.0), "yaw": 28.0},
	{"part": "cello", "bar": 16, "name": "Cello", "say": "The heron. Nobody asked. Very good, though.", "colour": Color("9fc4ff"),
		"who": ["teeterlow", "", 1.67], "at": Vector2(2.5, -1.7), "yaw": -24.0},
	{"part": "drum", "bar": 24, "name": "Drum", "say": "The toad stamps. A badger finds something to hit.", "colour": Color("ffb27a"),
		"who": ["badger", "", 1.15], "at": Vector2(-3.7, 0.5), "yaw": 48.0},
	{"part": "viola", "bar": 32, "name": "Viola", "say": "The goat has had a viola this whole time.", "colour": Color("ff8f8f"),
		"who": ["goat", "", 1.2], "at": Vector2(3.6, -0.1), "yaw": -44.0},
	{"part": "flute", "bar": 40, "name": "Pipe", "say": "And one very small pipe.", "colour": Color("ffe07a"),
		"who": ["mouse_child", "", 0.8], "at": Vector2(1.65, 0.45), "yaw": -34.0},
	{"part": "choir", "bar": 48, "name": "Everybody", "say": "Everyone who can't play anything SINGS.", "colour": Color("f3a6c8")},
	{"part": "organ", "bar": 80, "name": "The Organ", "say": "The Organ is still asleep. It's snoring in tune.", "colour": Color("c9a8ff")},
]
const SINGERS: Array[Array] = [["frog", "croaksworth"], ["squirrel", "nutley"], ["frog", "spawnbury"], ["otter", ""], ["squirrel", "twitch"], ["hedgehog", ""]]
## Nobody is kept waiting longer than this many bars, however it goes.
const PATIENCE := 4
## The share of the notes since the last arrival that brings the next one in on time.
const ENOUGH := 0.55
## The easy windows: how near a note a press may be, and how near is dead on.
const NEAR := 0.24
const DEAD_ON := 0.1
## Where the parts of the song begin, in bars.
const STAMP := 72
const PEAK := 88
const DARK := 96
const BACK := 100
const ALL := 108
const STILL := 124
const LAST := 132
## How strong the murk is by the bar, before how well it is going is counted in: 1 all of it, 0 beaten.
const TIDE: Array[Vector2] = [Vector2(0, 1.0), Vector2(16, 0.92), Vector2(40, 0.72), Vector2(48, 0.62), Vector2(64, 0.5), Vector2(72, 0.62),
	Vector2(80, 0.55), Vector2(95.5, 0.22), Vector2(96.3, 1.12), Vector2(100, 1.05), Vector2(108, 0.8), Vector2(112, 0.5), Vector2(123.5, 0.12), Vector2(124, 0.0)]
## How brightly the stage is lit, from which bar: up in the big parts, out when the murk takes the lanterns.
const BLAZE: Array[Array] = [[0, 0.0], [44, 2.0], [48, 4.5], [64, 1.2], [72, 2.2], [80, 4.5], [88, 7.0], [96, 0.0], [104, 1.5], [108, 8.0], [116, 4.5], [120, 7.0], [124, 1.5]]
## What is said as each part of the song begins.
const SAYINGS := {
	STAMP: "All together now. One button, on the beat.",
	PEAK: "Now. Everything you've got.",
	DARK: "It's swallowed the lanterns.",
	98: "Keep playing. They know it now.",
	ALL: "ALL of them!",
}
## The camera, from bar to bar: where from and to, looking at what from and to, how wide. A new one is a cut, on the bar.
const VIEWS: Array[Array] = [
	[0, Vector3(0.7, 1.3, 5.0), Vector3(0.3, 1.2, 3.9), Vector3(-0.2, 1.5, 0.0), Vector3(-0.35, 1.2, 0.0), 52.0],
	[8, Vector3(-0.9, 1.3, 4.6), Vector3(-1.5, 1.2, 4.0), Vector3(-1.1, 1.2, -0.4), Vector3(-1.3, 1.1, -0.5), 50.0],
	[12, Vector3(0.2, 1.2, 5.2), Vector3(0.6, 1.3, 5.6), Vector3(-0.2, 1.5, 0.0), Vector3(0.0, 1.6, 0.0), 52.0],
	[16, Vector3(0.6, 1.4, 4.4), Vector3(1.1, 1.2, 4.0), Vector3(0.9, 1.4, -0.6), Vector3(1.2, 1.4, -0.8), 52.0],
	[20, Vector3(-2.4, 1.6, 5.0), Vector3(-0.6, 1.5, 5.8), Vector3(-0.2, 1.4, 0.0), Vector3(-0.1, 1.5, 0.0), 52.0],
	[24, Vector3(-1.5, 1.2, 4.7), Vector3(-2.0, 1.1, 4.3), Vector3(-1.8, 1.1, 0.0), Vector3(-1.9, 1.1, 0.0), 52.0],
	[28, Vector3(1.6, 1.8, 6.4), Vector3(0.0, 1.7, 6.2), Vector3(-0.2, 1.4, 0.0), Vector3(-0.2, 1.5, 0.0), 52.0],
	[32, Vector3(1.6, 1.3, 5.2), Vector3(2.2, 1.2, 4.6), Vector3(2.3, 1.2, -0.2), Vector3(2.6, 1.2, -0.3), 52.0],
	[36, Vector3(-0.6, 1.2, 5.6), Vector3(0.6, 1.3, 6.2), Vector3(-0.2, 1.5, 0.0), Vector3(0.0, 1.6, 0.0), 54.0],
	[40, Vector3(1.0, 1.0, 4.4), Vector3(0.7, 1.0, 4.0), Vector3(0.7, 1.0, 0.0), Vector3(0.6, 1.0, 0.0), 52.0],
	[44, Vector3(0.0, 1.4, 5.4), Vector3(0.0, 2.2, 7.4), Vector3(0.0, 1.4, 0.0), Vector3(0.0, 1.9, -0.5), 54.0],
	[48, Vector3(-2.6, 1.3, 5.8), Vector3(0.0, 1.4, 6.2), Vector3(-0.3, 1.6, -0.6), Vector3(0.0, 1.6, -0.6), 54.0],
	[52, Vector3(2.8, 1.2, 5.0), Vector3(1.6, 1.3, 5.6), Vector3(1.0, 1.4, -0.8), Vector3(0.4, 1.5, -0.8), 52.0],
	[56, Vector3(-3.0, 1.2, 4.6), Vector3(-2.0, 1.3, 5.4), Vector3(-1.4, 1.3, -0.6), Vector3(-0.8, 1.5, -0.6), 52.0],
	[60, Vector3(0.0, 1.4, 5.6), Vector3(0.0, 2.6, 7.6), Vector3(0.0, 1.6, -0.8), Vector3(0.0, 2.0, -0.8), 56.0],
	[64, Vector3(-0.4, 1.2, 4.6), Vector3(0.3, 1.2, 4.0), Vector3(-0.3, 1.2, 0.0), Vector3(-0.4, 1.1, 0.0), 50.0],
	[72, Vector3(0.0, 0.8, 5.0), Vector3(0.0, 1.0, 6.2), Vector3(0.0, 1.4, 0.0), Vector3(0.0, 1.7, 0.0), 56.0],
	[76, Vector3(-3.6, 0.9, 5.2), Vector3(-2.2, 1.0, 5.8), Vector3(-0.8, 1.4, -0.4), Vector3(-0.5, 1.6, -0.4), 56.0],
	[80, Vector3(3.6, 1.0, 5.6), Vector3(1.4, 1.4, 6.8), Vector3(0.4, 1.6, -0.6), Vector3(0.1, 1.8, -0.6), 56.0],
	[84, Vector3(-1.0, 1.4, 6.0), Vector3(0.4, 2.0, 7.6), Vector3(0.0, 1.7, -0.6), Vector3(0.0, 1.9, -0.6), 56.0],
	[88, Vector3(3.0, 1.2, 6.0), Vector3(-0.4, 1.4, 6.4), Vector3(0.2, 2.2, -1.0), Vector3(0.0, 2.2, -1.0), 58.0],
	[92, Vector3(0.0, 1.0, 5.4), Vector3(0.0, 3.4, 9.4), Vector3(0.0, 1.8, -0.8), Vector3(0.0, 2.1, -0.8), 58.0],
	[96, Vector3(0.7, 1.15, 3.4), Vector3(0.35, 1.15, 2.7), Vector3(-0.4, 1.1, -0.1), Vector3(-0.5, 1.05, -0.1), 46.0],
	[102, Vector3(-1.4, 1.3, 4.4), Vector3(-0.6, 1.4, 5.2), Vector3(-0.8, 1.2, -0.2), Vector3(-0.4, 1.4, -0.2), 52.0],
	[108, Vector3(0.0, 1.2, 5.4), Vector3(0.6, 1.5, 6.8), Vector3(0.0, 1.6, -0.6), Vector3(0.0, 2.6, -1.0), 58.0],
	[114, Vector3(-3.6, 1.6, 7.0), Vector3(-1.0, 1.6, 6.2), Vector3(0.0, 1.7, -0.6), Vector3(0.0, 1.6, -0.6), 56.0],
	[118, Vector3(2.8, 1.2, 5.4), Vector3(1.0, 1.4, 6.0), Vector3(0.3, 1.5, -0.4), Vector3(0.0, 1.6, -0.4), 54.0],
	[121, Vector3(0.0, 1.6, 6.4), Vector3(0.0, 2.4, 8.4), Vector3(0.0, 1.8, -0.8), Vector3(0.0, 2.2, -1.0), 58.0],
	[124, Vector3(1.6, 1.3, 4.8), Vector3(0.5, 1.15, 3.2), Vector3(-0.1, 1.5, -0.2), Vector3(-0.5, 1.0, -0.1), 48.0],
]
## Metres round the piano kept clear for them.
const ROOM := 5.2
## Where the fireworks and the paper lanterns go up, over the houses behind him.
const SKY := Vector3(0, 0, -11)
const BUS := &"PipBand"

## For the tests: a song to go by, played in silence, since the real one isn't in the repo. {"off": true} is no band at all.
static var rehearsal := {}

var night: NightPiano
var tight := 0.6            # 0..1: how well they are holding together
var sag := 0.0              # 1 on a miss, gone again in half a second or so
var bar := 0.0              # bars into the song
var _song := {}
var _in: Array[float] = []      # for each player: the bar they come in on, INF until it's settled
var _landed: Array[bool] = []
var _next := 0
var _pull := 0.0            # 0..1: how near the next one is
var _need := 1.0            # notes that make up a whole pull
var _bodies: Array[Node3D] = []      # each player's, null for those who are everybody
var _tools: Array[Dictionary] = []
var _lamps: Array[OmniLight3D] = []  # each player's own light, up once they play
var _singers: Array[Node3D] = []
var _volume: Array[float] = []
var _low: AudioEffectLowPassFilter
var _plonks: AudioStreamOggVorbis
var _plonk_free := 0.0
var _said := -1
var _blaze: OmniLight3D     # the whole stage's, for the big parts
var _hop := 0.0             # 1 on a note caught, falling
var _wrong: Array[float] = [0, 0, 0, 0, 0, 0, 0, 0]   # each lane's shake after a miss
var _quick: Array[KitCreature] = []   # dancers moved from the festival's tempo to this song's


## Whether every file is on this machine.
static func ready_to_play() -> bool:
	if not rehearsal.is_empty():
		return not rehearsal.has("off")
	for part in PARTS + (["plonks"] as Array[String]):
		if not ResourceLoader.exists(DIR % part) and not FileAccess.file_exists(DIR % part):
			return false
	return FileAccess.file_exists(SONG)


static func bring(to: NightPiano) -> MurkBand:
	var band := MurkBand.new()
	band.name = "MurkBand"
	band.night = to
	to.add_child(band)
	return band


func _ready() -> void:
	_song = rehearsal if not rehearsal.is_empty() else JSON.parse_string(FileAccess.get_file_as_string(SONG))
	_plonks = RhythmStage3D.recorded(DIR % "plonks")
	for i in PLAYERS.size():
		_in.append(INF)
		_landed.append(false)
		_bodies.append(null)
		_tools.append({})
		_lamps.append(null)
	for part in PARTS:
		_volume.append(0.0)
	_make_bus()
	_blaze = OmniLight3D.new()
	_blaze.light_color = Color("ffcf8a")
	_blaze.omni_range = 14.0
	_blaze.omni_attenuation = 0.7
	_blaze.light_energy = 0.0
	_blaze.shadow_enabled = false
	add_child(_blaze)
	_blaze.position = Vector3(0, 4.2, 2.6)
	_next_need()


func _exit_tree() -> void:
	for kc in _quick:
		if is_instance_valid(kc):
			kc.clip_speed /= 100.0 / Cinema3D.BPM
	var at := AudioServer.get_bus_index(BUS)
	if at >= 0:
		AudioServer.remove_bus(at)


## The song goes through a bus of its own that muffles for a moment on a miss.
func _make_bus() -> void:
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		var at := AudioServer.bus_count - 1
		AudioServer.set_bus_name(at, BUS)
		AudioServer.set_bus_send(at, GameSettings.bus("Music"))
	_low = AudioEffectLowPassFilter.new()
	_low.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(BUS), _low)


# --- The song -------------------------------------------------------------------------------------------------

func streams() -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	for part in PARTS:
		if not rehearsal.is_empty():
			out.append(AudioStreamWAV.new())
			continue
		var s := RhythmStage3D.recorded(DIR % part)
		s.loop = false
		out.append(s)
	return out


## The song as NightPiano knows one. Nothing has to be listened for: the file says when everything is.
func chart() -> SongChart:
	var c := SongChart.new()
	c.seconds = _song.seconds
	var b := 0.0
	while b < c.seconds:
		c.beats.append(b)
		b += BEAT
	for s: Array in _song.strikes:
		c.strikes.append({"t": float(s[0]), "high": 440.0 * pow(2.0, (float(s[1]) - 69.0) / 12.0), "hard": float(s[2]), "part": 1 - int(s[3])})
	for n: Dictionary in _song.notes:
		c.notes.append({"t": float(n.t), "lane": int(n.lane), "hard": 0.6})
	return c


func seconds() -> float:
	return LAST * BAR + 2.4


## How loud a part is written at this bar, 0 to 1.
func _written(part: String, at: float) -> float:
	var now := 0.0
	for step: Array in _song.plays[part]:
		if float(step[0]) <= at:
			now = step[1]
	return now


## The band is about to begin: those already dancing pick up the song's own tempo.
func begin() -> void:
	for kc: Node in night.world.find_children("*", "KitCreature", true, false):
		var c := kc as KitCreature
		if c.global_position.distance_to(night.global_position) < 40.0 and c._anim != null and c._anim.current_animation.contains("dance"):
			c.clip_speed *= 100.0 / Cinema3D.BPM
			_quick.append(c)
	for n: Node3D in night.world.call("stage_bodies", night.global_position, ROOM):   # the stage is theirs
		if n.visible and not night.is_ancestor_of(n) and n != night:
			n.visible = false
			night._hidden.append(n)
	while _next < PLAYERS.size() and PLAYERS[_next].bar * BAR < night.from_seconds:   # a film from half way: they are here already
		_make(_next) if PLAYERS[_next].has("who") else _call_singers(0.05)
		_in[_next] = PLAYERS[_next].bar
		_next += 1
	bar = night.from_seconds / BAR
	_next_need()


# --- What the player does -------------------------------------------------------------------------------------

func caught(lane: int, dead_on: bool) -> void:
	tight = minf(1.0, tight + (0.09 if dead_on else 0.06))
	sag = minf(sag, 0.2)
	_hop = 1.0
	_pull = minf(1.0, _pull + 1.0 / _need)
	_wrong[lane] = 0.0
	# the next one is on the other end of it
	if _next < PLAYERS.size() and bar > PLAYERS[_next].bar - 9 and _bodies[_next] != null and is_inf(_in[_next]):
		_bodies[_next].set_meta("tug", 1.0)


## A note went by: the tune drops out, everyone trips over the gap, and the murk leans in. It is over in half a second.
func missed(lane: int) -> void:
	tight = maxf(0.0, tight - 0.14)
	sag = 1.0
	_wrong[lane] = 1.0
	night.foe.jolt(-1.6)
	_plonk(-9.0)
	Feel.rumble(&"hit", 0.35)


## A press with no note near it. Nothing is lost by it, but it sounds like what it was.
func wrong(lane: int) -> void:
	_wrong[lane] = maxf(_wrong[lane], 0.5)
	_plonk(-15.0)


func _plonk(db: float) -> void:
	if _plonk_free > 0.0 or _plonks == null:
		return
	_plonk_free = 0.16
	night._play(_plonks, 1.0, db, 0.5 * (randi() % 4), 0.45)


# --- Coming in ------------------------------------------------------------------------------------------------

## How many notes there are between the last one in and the next: ENOUGH of them is a whole pull.
func _next_need() -> void:
	if _next >= PLAYERS.size():
		return
	var from := maxf(float(PLAYERS[_next - 1].bar) if _next > 0 else 0.0, bar)
	var till := float(PLAYERS[_next].bar) - 1.0
	var many := 0
	for n: Dictionary in _song.notes:
		if n.t >= from * BAR and n.t < till * BAR:
			many += 1
	_need = maxf(many * ENOUGH, 1.0)
	_pull = 0.0


func _step_arrivals() -> void:
	if _next < PLAYERS.size():
		var p := PLAYERS[_next]
		if _bodies[_next] == null and p.has("who") and bar > p.bar - 7.0:
			_make(_next)
		# settled a bar ahead, so they can come up and land on the beat
		var line := ceilf(bar)
		if line - bar < 0.9 and line >= float(p.bar) and (_pull >= 1.0 or line >= p.bar + PATIENCE):
			_in[_next] = line
			_come(_next, (line - bar) * BAR)
			_next += 1
			_next_need()
	for i in PLAYERS.size():
		if not _landed[i] and bar >= _in[i]:
			_landed[i] = true
			_land(i)


func _place(i: int, out := 1.0) -> Vector3:
	var at: Vector2 = PLAYERS[i].at * out
	return Vector3(at.x, night.ground(at.x, at.y), at.y)


## Waiting at the edge of the light with it under one arm.
func _make(i: int) -> void:
	var p := PLAYERS[i]
	var kc := night._creature(p.who[0], p.who[1], p.who[2], Vector3.ZERO, deg_to_rad(p.yaw), func(k: KitCreature) -> void:
		k.walking = true
		k.action = "idle_2" if p.who[0] != "teeterlow" else "own"   # the kit's clips don't fit a heron
		k.instrument = {"drum": "drum", "flute": "pipe"}.get(p.part, "none"))
	kc.position = _place(i, 1.75)
	_bodies[i] = kc
	var lamp := OmniLight3D.new()
	lamp.light_color = (p.colour as Color).lerp(Color("ffd9ae"), 0.45)
	lamp.omni_range = 4.5
	lamp.light_energy = 0.0
	lamp.shadow_enabled = false
	kc.add_child(lamp)
	lamp.position = Vector3(0, 1.7, 1.1)
	_lamps[i] = lamp
	match p.part:
		"bass":
			_tools[i] = _stand_fiddle(kc, 1.9, Vector3(0.52, 0.0, 0.3))
		"cello":
			_tools[i] = _stand_fiddle(kc, 1.55, Vector3(0.42, 0.0, 0.62))
		"viola":
			_tools[i] = _stand_fiddle(kc, 1.15, Vector3(-0.3, 0.0, 0.6))


## A fiddle grown up: stood on its end beside whoever has it, strings our way, with a bow that needs no hand (the heron hasn't any).
func _stand_fiddle(kc: KitCreature, tall: float, at: Vector3) -> Dictionary:
	var stand := Node3D.new()
	kc.add_child(stand)
	stand.position = at
	var body := (load("res://assets/creatures/props/fiddle.glb") as PackedScene).instantiate() as Node3D
	stand.add_child(body)
	kc.dress_prop(body)
	var s := tall / 0.57
	body.transform = Transform3D(Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT).scaled(Vector3.ONE * s), Vector3(0, 0.17 * s + 0.08, 0))
	var bow := (load("res://assets/creatures/props/fiddle_bow.glb") as PackedScene).instantiate() as Node3D
	stand.add_child(bow)
	kc.dress_prop(bow)
	bow.scale = Vector3.ONE * s * 0.8
	return {"stand": stand, "bow": bow, "size": tall / 1.55}


## Up to the piano in two hops, down on the first beat of the bar.
func _come(i: int, secs: float) -> void:
	if PLAYERS[i].part == "choir":
		_call_singers(secs)
	var kc := _bodies[i]
	if kc == null:
		return
	var from := kc.position
	var to := _place(i)
	var tw := kc.create_tween()
	tw.tween_method(func(k: float) -> void: kc.position = from.lerp(to, k) + Vector3(0, 0.45 * absf(sin(k * TAU)), 0), 0.0, 1.0, maxf(secs, 0.05))


func _call_singers(secs: float) -> void:
	for i in SINGERS.size():
		var a := lerpf(-0.95, 0.62, i / (SINGERS.size() - 1.0))
		var to := Vector3(sin(a) * 5.2, 0, -cos(a) * 4.6 + 0.2)
		var kc := night._creature(SINGERS[i][0], SINGERS[i][1], [1.0, 0.92, 1.1][i % 3], to, -a * 0.6, func(k: KitCreature) -> void:
			k.walking = true
			k.action = "cheer")
		to = kc.position
		_singers.append(kc)
		var tw := kc.create_tween()
		tw.tween_method(func(k: float) -> void: kc.position = to + Vector3(sin(a) * 3.0 * (1.0 - k), 0.5 * absf(sin(k * TAU)), 0), 0.0, 1.0, maxf(secs, 0.05))


func _land(i: int) -> void:
	var p := PLAYERS[i]
	var at := _place(i) if p.has("at") else NightPiano.PIANO_AT
	night._shockwave(at + Vector3(0, 0.08, 0), p.colour, 9.0 if not p.has("at") else 4.0, 0.7)
	night._burst(at + Vector3(0, 1.0, 0), p.colour, 34, 5.0, 0.08)
	night._tell([p.say], 4.2)
	night.foe.jolt(4.5 if p.has("at") else 7.0)
	night.shake(0.25)
	Feel.rumble(&"heavy" if not p.has("at") else &"hit", 0.8)
	night._warm_to = minf(1.0, night._warm_to + 0.12)


# --- Every frame ----------------------------------------------------------------------------------------------

func step(delta: float, now: float) -> void:
	bar = now / BAR
	sag = maxf(0.0, sag - delta * 1.9)
	_hop = maxf(0.0, _hop - delta * 4.0)
	_plonk_free = maxf(0.0, _plonk_free - delta)
	for i in 8:
		_wrong[i] = maxf(0.0, _wrong[i] - delta * 2.6)
	_step_arrivals()
	_step_words()
	_step_sound(delta)
	_step_murk()
	_step_bodies(delta, now)


func _step_words() -> void:
	for b: int in SAYINGS:
		if bar >= b and _said < b:
			_said = b
			night._tell([SAYINGS[b]], 3.4)
			if b == DARK:   # everything they won, back over them at once
				night.foe.jolt(-5.0)
				night.shake(1.0)
				Feel.rumble(&"heavy")
				night._warm_to = 0.08
			elif b == ALL:
				night.foe.jolt(8.0)
				night._shockwave(NightPiano.PIANO_AT + Vector3(0, 0.08, 0), NightPiano.GOLD, 16.0, 1.2)
				night.shake(0.6)
				Feel.rumble(&"heavy")
				night._warm_to = 1.0
				_sky_lights(14, true)
			elif b == PEAK:
				_sky_lights(12, false)
	if bar >= STILL and _said < STILL:
		_said = STILL
		night._row_to = 0.0
		night._beaten()


## Lanterns go up from behind the band, and fireworks burst over it, low enough for the camera by the pond to see.
func _sky_lights(rockets: int, lanterns: bool) -> void:
	if night.cinema == null:
		return
	var over := night.to_global(SKY)
	var at := "%.1f,%.1f" % [over.x, over.z]
	if lanterns:
		night.cinema._sky_lanterns(PackedStringArray(["90", at, "13"]))
	night.cinema._fireworks(PackedStringArray([str(rockets), at]), {"up": "9", "spread": "10"})


## Those who are in are heard, together as they are; a miss muffles the lot and takes the tune away.
func _step_sound(delta: float) -> void:
	var loose := lerpf(-3.5, 0.0, smoothstep(0.0, 0.6, tight))
	for k in PARTS.size():
		var want := 0.0
		if k == 0:
			want = -20.0 if night._thin > 0.0 else 0.0
		elif k == 1:
			want = -3.0 * sag
		else:
			want = loose - 5.0 * sag if _landed[k - 2] else -80.0
		var quick := 400.0 if want < _volume[k] or _volume[k] < -40.0 else 60.0
		_volume[k] = move_toward(_volume[k], want, delta * quick)
		night._together.set_sync_stream_volume(k, _volume[k])
	_low.cutoff_hz = lerpf(20000.0, 900.0, pow(sag, 0.6)) if sag > 0.0 else 20000.0


func _step_murk() -> void:
	var t := TIDE[-1].y
	for i in TIDE.size() - 1:
		if bar < TIDE[i + 1].x:
			t = remap(bar, TIDE[i].x, TIDE[i + 1].x, TIDE[i].y, TIDE[i + 1].y)
			break
	if bar < STILL and (bar < DARK or bar > BACK):
		var due := 0
		for p in PLAYERS:
			due += 1 if bar >= p.bar else 0
		var late := due - _landed.count(true)
		t += 0.1 * late + 0.22 * (0.7 - tight)
	night.foe_left = clampf(t, 0.0, 1.15)


func _step_bodies(delta: float, now: float) -> void:
	var beat := now / BEAT
	var on := pow(absf(cos(beat * PI * 0.5)), 4.0)   # down with the drum, twice a bar
	var lean := sin(beat * PI * 0.25)                # and over to one side and back, everyone the same way
	var blaze := 0.0
	for b: Array in BLAZE:
		if bar >= b[0]:
			blaze = b[1]
	blaze *= (0.75 + 0.25 * on) * (0.5 + 0.5 * tight) * (1.0 - 0.6 * sag) * (_landed.count(true) / float(PLAYERS.size()))
	_blaze.light_energy = lerpf(_blaze.light_energy, blaze, minf(1.0, delta * 10.0))
	for i in PLAYERS.size():
		var kc := _bodies[i] as KitCreature
		if kc == null:
			continue
		var playing := _landed[i] and _written(PLAYERS[i].part, bar) > 0.0 and bar < STILL
		var trip := sag * sin(now * 31.0 + i * 1.7)
		kc.rotation.z = 0.16 * trip + (0.07 * lean if playing else 0.0)
		kc.scale = Vector3(1.0 + 0.02 * on, 1.0 - 0.03 * on, 1.0 + 0.02 * on) if playing else Vector3.ONE
		if playing:
			kc.position.y = _place(i).y
		elif not _landed[i] and is_inf(_in[i]):   # not in yet: each note lands on them, and they edge nearer
			var tug: float = move_toward(kc.get_meta("tug", 0.0), 0.0, delta * 3.0)
			kc.set_meta("tug", tug)
			var to := _place(i, lerpf(1.75, 1.3, _pull))
			kc.position = kc.position.lerp(to + Vector3(0, 0.22 * sin(tug * PI), 0), minf(1.0, delta * 6.0))
		var up := (1.6 + 1.2 * on + 0.8 * _hop) * (1.0 - 0.8 * sag) if playing else 0.0
		_lamps[i].light_energy = lerpf(_lamps[i].light_energy, up, minf(1.0, delta * 14.0))
		for old in kc.get_children(true):
			if old is KitBand:
				(old as KitBand).playing = playing and sag < 0.3
		_step_tool(i, beat if sag < 0.3 else floorf(beat), playing)
	for i in _singers.size():
		var kc := _singers[i]
		var up := bar < DARK or bar >= ALL and bar < STILL
		kc.scale = Vector3(1.0 + 0.02 * on, 1.0 - 0.03 * on, 1.0 + 0.02 * on) if up else Vector3.ONE
		kc.rotation.z = (0.1 * lean if up else 0.0) + 0.14 * sag * sin(now * 29.0 + i)


## The bows: one long stroke a bar, all together, and the body leans with it.
func _step_tool(i: int, beat: float, playing: bool) -> void:
	var t := _tools[i]
	if t.is_empty():
		return
	var stroke := 0.5 - 0.5 * cos(beat * PI * 0.25) if playing else 0.5
	var size: float = t.size
	var bow: Node3D = t.bow
	bow.rotation = Vector3(0, 0, 0.14 * sin(beat * PI * 0.125))
	bow.position = Vector3(lerpf(-1.0, -0.28, stroke), 0.55, 0.15) * size
	(t.stand as Node3D).rotation.z = lerpf(-0.04, 0.04, stroke)


# --- The picture ----------------------------------------------------------------------------------------------

func film(view_t: float, from: Array) -> void:
	var i := 0
	while i + 1 < VIEWS.size() and bar >= VIEWS[i + 1][0]:
		i += 1
	var v := VIEWS[i]
	var till := float(VIEWS[i + 1][0]) if i + 1 < VIEWS.size() else float(LAST)
	var k := clampf((bar - v[0]) / (till - v[0]), 0.0, 1.0)
	if i == VIEWS.size() - 1:
		k = smoothstep(0.0, 1.0, k)
	var at: Vector3 = (v[1] as Vector3).lerp(v[2], k)
	var on: Vector3 = (v[3] as Vector3).lerp(v[4], k)
	var wide: float = v[5]
	if i == 0:   # out of wherever the scene left the camera
		var out := smoothstep(0.0, 1.0, view_t / 3.0)
		at = (from[0] as Vector3).lerp(at, out)
		on = (from[1] as Vector3).lerp(on, out)
		wide = lerpf(from[2], wide, out)
	# a big beat pushes in a little, and a miss knocks it
	wide -= 1.2 * night._on_beat * (1.0 if bar > STAMP and bar < DARK or bar >= ALL and bar < STILL else 0.0)
	at += Vector3(0.05 * sag * sin(view_t * 43.0), 0.04 * sag * sin(view_t * 37.0), 0)
	night._look_from(at, on, wide)


func shake_of(lane: int) -> Vector2:
	return Vector2(14.0 * _wrong[lane] * sin(night._clock * 60.0), 0)


func hurt(lane: int) -> float:
	return _wrong[lane]


## Night coming down over everything but him.
func draw_dark(shown: float) -> void:
	var k := smoothstep(DARK - 0.1, DARK + 0.4, bar) * (1.0 - smoothstep(BACK, ALL, bar)) * shown
	if k <= 0.0:
		return
	var mid := night.on_screen(night.pip_at + Vector3(0.3, 0.8, 0))
	var near := Color(0.02, 0.03, 0.05, 0.0)
	var far := Color(0.02, 0.03, 0.05, 0.93 * k)
	for i in 48:
		var a := Vector2.from_angle(TAU * i / 48.0)
		var b := Vector2.from_angle(TAU * (i + 1) / 48.0)
		night._hud.draw_polygon(PackedVector2Array([mid + a * 170.0, mid + b * 170.0, mid + b * 620.0, mid + a * 620.0]), PackedColorArray([near, near, far, far]))
		night._hud.draw_polygon(PackedVector2Array([mid + a * 620.0, mid + b * 620.0, mid + b * 2600.0, mid + a * 2600.0]), PackedColorArray([far, far, far, far]))


## The band along the top on one rope: pulled tight when they are together, slack when they aren't. Who is in is lit; who is next fills up.
func draw_band(shown: float) -> void:
	var hud := night._hud
	var many := PLAYERS.size() + 1
	var left := 960.0 - 66.0 * (many - 1)
	var slack := 46.0 * (1.0 - tight) + 26.0 * sag
	var place := func(i: float) -> Vector2:
		var x := i / (many - 1.0)
		return Vector2(left + 132.0 * i, 78.0 + slack * 4.0 * x * (1.0 - x) + 10.0 * sag * sin(night._clock * 40.0 + i * 2.0))
	var rope := PackedVector2Array()
	for k in 61:
		rope.append(place.call(k / 60.0 * (many - 1)))
	hud.draw_polyline(rope, Color(NightPiano.INK, 0.8 * shown), 11.0, true)
	hud.draw_polyline(rope, Color(Color("e8c98a").lerp(Color("d8705a"), sag), shown), 5.0, true)
	for i in many:
		var at: Vector2 = place.call(float(i))
		var pip := i == 0
		var in_now := pip or _landed[i - 1]
		var colour: Color = Color("ffd98a") if pip else PLAYERS[i - 1].colour
		var lit := in_now and (pip or _written(PLAYERS[i - 1].part, bar) > 0.0)
		var size := 25.0 + (5.0 * night._on_beat + 4.0 * _hop if lit else 0.0)
		hud.draw_circle(at, size + 5.0, Color(NightPiano.INK, 0.9 * shown), true, -1.0, true)
		if lit:
			hud.draw_circle(at, size + 14.0, Color(colour, (0.12 + 0.2 * _hop) * shown), true, -1.0, true)
			hud.draw_circle(at, size, Color(colour.lerp(Color(0.45, 0.4, 0.5), 0.6 * sag), shown), true, -1.0, true)
			night._draw_note(at + Vector2(-5, 9), Color(NightPiano.INK, shown), 0.62)
		elif in_now:
			hud.draw_circle(at, size, Color(colour.darkened(0.65), shown), true, -1.0, true)
		else:
			hud.draw_arc(at, size - 2.0, 0, TAU, 40, Color(0.6, 0.6, 0.7, 0.35 * shown), 3.0, true)
		if i - 1 == _next:
			hud.draw_arc(at, size - 1.0, -PI / 2.0, -PI / 2.0 + TAU * _pull, 40, Color(colour, shown), 7.0, true)
		if in_now or i - 1 == _next:
			night._draw_words("Pip" if pip else PLAYERS[i - 1].name, at + Vector2(0, 66), 24, Color(colour if in_now else Color(0.8, 0.8, 0.85), (1.0 if in_now else 0.6) * shown), 8)
