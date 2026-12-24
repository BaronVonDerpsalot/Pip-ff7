class_name NodOff3D
extends StageGame3D
## What Keep the Band Awake and The Frog Choir share: performers spread round an open stage, each with an energy bar that
## runs down as they play, and Pip running between them to fart them awake. Two things run out at once: everyone's
## energy, faster and faster, and Pip's gas, which comes back slowly.
## The crowd is the measure: it warms and dances while everybody plays, stands about while somebody sleeps, and walks off
## one by one. Pip wins if anyone is still there when the set ends, and can carry on for an encore, which has no end but
## an empty green. The score is how long they all played together.
## A game gives the cast (`_cast`), the music (`_start_music`, `_mix`, `_beat`, `set_seconds`), what each fart does (`_hit`) and its words.
## Controls: move_* run; hold fart to charge, let go to fart; talk starts and plays again; ui_cancel leaves from the
## cards (held, it leaves at any time: MinigameLink).

const SNORE_SOUND := preload("res://assets/pip/snore.wav")
## How near Pip may come to a performer.
const ELBOW := 0.95
## How warm the crowd is at the end of a set that the host has special words for (0..1).
const GREAT_CROWD := 0.9
const WATCHERS := [["frog", "croaksworth"], ["squirrel", "nutley"], ["otter", ""], ["frog", "spawnbury"], ["squirrel", "twitch"], ["hedgehog", ""],
		["frog", "bulratha"], ["newt", ""], ["squirrel", "pellicott"], ["badger", ""], ["frog", "toad_grump"]]
const STAND_WOOD := Color(0.36, 0.24, 0.15)

## How fast Pip runs, in metres per second.
@export var pip_speed := 6.6
## How much longer everyone's energy lasts than their own `lasts` (easy mode turns this up).
@export var stamina := 1.0
## How much faster everything gets by the end of the set (1 = no faster).
@export var final_speed := 1.7
## How much faster still each minute of the encore makes it.
@export var encore_speed_up := 1.0
## Gas back per second, while he isn't clenching.
@export var gas_refill := 1.2
## Above this, somebody counts as playing properly.
@export_range(0.0, 1.0) var playing_from := 0.35
## How warm the crowd is when a set starts (0..1), and what it gains each second everybody plays.
@export_range(0.0, 1.0) var crowd_start := 0.6
@export var crowd_gain := 0.03
## What the crowd loses each second with one, two, three... of them not playing properly.
@export var crowd_loss: Array[float] = [0.025, 0.06, 0.1, 0.15]
## Seconds they fumble for their music after a mega knocks the stands over, and how loud they play meanwhile.
@export var fumble_seconds := 2.5
@export_range(0.0, 1.0) var fumble_gain := 0.3
## How far each fart reaches, in metres.
@export var toot_reach := 2.5
@export var blast_reach := 5.4
## Seconds the autopilot takes to notice things.
@export var autopilot_reaction := 0.4

## Where Pip may run: a box on the stage (x across, z toward the camera).
var bounds := Rect2(-8.5, -8.0, 17.0, 10.4)
## Each performer: {name, colour, skin, at (Vector3), height, instrument, lasts (seconds from full to asleep), snore (pitch)}.
var cast: Array[Dictionary] = []
var awake: Array[float] = []       # the energy bars
var _fumble: Array[float] = []
var _gain: Array[float] = []       # how loud each part is
var _snore_at: Array[float] = []
var _bodies: Array[KitCreature] = []
var _movers: Array[BeatFrog] = []
var _bands: Array[KitBand] = []
var _stands: Array[Node3D] = []
var _watchers: Array[Dictionary] = []  # {body, home, out, gone (0 here, 1 away), at (the crowd they stay for), mood}
var _coming: Array[Dictionary] = []    # those still to be made
var _best_flag := ""
var _encore := false
var _crowd := 0.6
var _last_beat := 0
var _t := 0.0
var _together := 0.0               # the score: seconds they all played
var _best := 0
var _charging := false
var _held := 0.0
var _fart_time := 10.0
var _meter := GasMeter.new()
var _gauge: GasGauge
var _label: Label
var _notes: Array[Dictionary] = []   # {pos, colour, age}: one drifts up from everyone playing properly
var _reach_ring: MeshInstance3D
var _reach_mat: StandardMaterial3D
var _auto_wait := 0.0
var _auto_level := -1


func _cast() -> Array[Dictionary]:
	return []


func _start_music() -> void:
	pass


## From the top, for another go.
func _restart_music() -> void:
	pass


func _mix(_delta: float) -> void:
	pass


## Where the music is, in beats.
func _beat() -> float:
	return 0.0


## How fast it goes, for the crowd's dancing.
func _bpm() -> float:
	return 110.0


func set_seconds() -> float:
	return 90.0


## What a fart costs here.
func fart_cost(level: int) -> float:
	return FartMoves.cost(level)


## Whether a fart at `level` from where Pip stands gets to performer k.
func reaches(level: int, k: int) -> bool:
	match level:
		FartMoves.Level.DUD:
			return false
		FartMoves.Level.MEGA:
			return true
	return _far(k) <= (toot_reach if level == FartMoves.Level.TOOT else blast_reach)


## A fart at `level` got to performer k.
func _hit(_level: int, _k: int) -> void:
	pass


func _step_extra(_delta: float) -> void:
	pass


## How long the lot of them last, and other things the subclass wants on the ground.
func _build_extra() -> void:
	pass


func _ready_extra() -> void:
	pass


func _far(k: int) -> float:
	var at: Vector3 = cast[k].at
	return Vector2(at.x - pip_at.x, at.z - pip_at.z).length()


func _view() -> Dictionary:
	# Follows him a little, so the far ends of the stage aren't at the edge of the picture.
	var x := pip_at.x * 0.1
	return {"position": Vector3(x, 5.4, 10.2), "look_at": Vector3(x, 0.6, -3.4), "fov": 45.0, "glide": 1.3}


func _build() -> void:
	_arena_floor()
	_best = int(GameState.get_flag(_best_flag, 0))
	cast = _cast()
	for k in cast.size():
		var c := cast[k]
		awake.append(1.0)
		_fumble.append(0.0)
		_gain.append(0.0)
		_snore_at.append(0.0)
		var at: Vector3 = c.at
		var turn := atan2(-at.x, 9.0 - at.z) * 0.6  # angled in, like a band facing its crowd
		var kc := _creature("frog", c.skin, c.height, at, turn, func(f: KitCreature) -> void:
			if c.has("instrument"):
				f.instrument = c.instrument
				f.action = "idle_2")
		var mover := BeatFrog.new()
		kc.add_child(mover)
		_bodies.append(kc)
		_movers.append(mover)
		_bands.append(_band_of(kc))
		_stands.append(_music_stand(at + Vector3(0, 0, 0), turn))
	_plan_watchers()
	_reach_mat = _glow(Color.WHITE, true)
	_reach_ring = _part(self, _ring_mesh(1.0, 0.05), Vector3.ZERO, _reach_mat)
	_reach_ring.visible = false

	_label = _make_label(40, 12)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label.position = Vector2(48, 30)
	_hud_layer.add_child(_label)
	_gauge = GasGauge.new()
	_gauge.meter = _meter
	_hud_layer.add_child(_gauge)
	_gauge.custom_minimum_size = Vector2(420, 58)
	_gauge.size = _gauge.custom_minimum_size
	_gauge.position = Vector2(48, 96)
	_build_extra()
	_start_music()
	_ready_cast()


func _band_of(kc: KitCreature) -> KitBand:
	for c in kc.get_children(true):
		if c is KitBand:
			return c
	return null


## A little music stand, knocked flat by a mega.
func _music_stand(at: Vector3, turn: float) -> Node3D:
	var stand := Node3D.new()
	stand.position = at + Vector3(sin(turn + 0.75), 0, cos(turn + 0.75)) * 0.95
	stand.position.y = ground(stand.position.x, stand.position.z)
	stand.rotation.y = turn + PI + 0.3
	add_child(stand)
	var wood := _flat(STAND_WOOD)
	_box(stand, Vector3(0.05, 0.7, 0.05), Vector3(0, 0.35, 0), wood)
	_box(stand, Vector3(0.4, 0.04, 0.06), Vector3(0, 0.02, 0), wood)
	_box(stand, Vector3(0.06, 0.04, 0.4), Vector3(0, 0.02, 0), wood)
	var sheet := _box(stand, Vector3(0.5, 0.34, 0.03), Vector3(0, 0.82, 0), _flat(Color(0.96, 0.93, 0.82)))
	sheet.rotation.x = 0.35
	return stand


## The crowd the bar at the top counts: heads along the front, both sides, and faces at the back. Nobody stands in a wall.
## They come in a couple a frame, so the game opens without a hitch, and walk on from outside the picture.
func _plan_watchers() -> void:
	var spots: Array[Vector3] = []
	for i in 9:
		spots.append(Vector3(-7.2 + 1.8 * i, 0, 4.1 + 0.2 * sin(i * 2.3)))
	for side: float in [-1.0, 1.0]:
		for i in 6:
			spots.append(Vector3(side * (9.4 + 0.35 * i + 0.3 * sin(i * 4.1 + side)), 0, -1.4 - 1.35 * i))
	for i in 9:
		spots.append(Vector3(-8.0 + 2.0 * i, 0, -10.0 - 0.9 * (i % 2)))
	for i in spots.size():
		var at := spots[i]
		if host != null and host.has_method("ground_free") and not host.call("ground_free", to_global(at)):
			continue
		# Who goes first is spread all round the green, so it thins evenly.
		_coming.append({"at": at, "stays_to": 0.05 + 0.9 * fposmod(i * 0.618, 1.0), "n": i})


func _add_watcher(plan: Dictionary) -> void:
	var n: int = plan.n
	var home: Vector3 = plan.at
	var who: Array = WATCHERS[n * 7 % WATCHERS.size()]
	var out := home + (Vector3(signf(home.x + 0.01) * 5.0, 0, 5.0) if home.z > 3.0 else Vector3(signf(home.x + 0.01) * 7.0, 0, -2.0))
	var kc := _creature(who[0], who[1], [0.95, 1.08, 0.86, 1.0, 0.9][n % 5], out, atan2(-home.x, -3.5 - home.z), func(f: KitCreature) -> void:
		f.action = ["idle", "idle_2", "chat"][n % 3]
		f.walking = true
		if who[0] == "frog":   # greens, browns and teals
			f.hue_turn = fposmod(fmod(n * 0.23, 0.3) - 0.12, 1.0))
	kc.visible = false
	_watchers.append({"body": kc, "home": home, "out": out, "gone": 1.0, "away": true, "yaw": kc.rotation.y, "at": plan.stays_to, "n": n, "mood": ""})


func _step_watchers(delta: float) -> void:
	for i in mini(2, _coming.size()):
		_add_watcher(_coming.pop_back())
	var mood := "cheer" if _state == "won" else ("dance" if _state == "playing" and _all_playing() else "")
	for w in _watchers:
		var body: KitCreature = w.body
		# Everyone is in for the end of a good set; otherwise as many as the bar says.
		var away: bool = _state != "won" and _crowd < w.at - (0.0 if w.away else 0.05)
		if away != w.away:
			w.away = away
			w.mood = "walk"
			body.play_clip("walk", 1.2)
			var d: Vector3 = (w.out - w.home) * (1.0 if away else -1.0)
			body.rotation.y = atan2(d.x, d.z)
		var was: float = w.gone
		w.gone = move_toward(was, 1.0 if away else 0.0, delta / 3.0)
		if w.gone != was:
			body.position = (w.home as Vector3).lerp(w.out, w.gone)
			body.position.y = ground(body.position.x, body.position.z)
			body.visible = w.gone < 1.0
		elif w.gone <= 0.0 and w.mood != mood:
			w.mood = mood
			body.rotation.y = w.yaw
			match mood:
				"cheer":
					body.play_clip("cheer", 1.0, 0.13 * (w.n % 7))
				"dance":
					body.dance(w.n, _beat(), _bpm())
				_:
					body.play_clip("")


## Whether every one of them is playing properly just now.
func _all_playing() -> bool:
	for k in cast.size():
		if awake[k] < playing_from or _fumble[k] > 0.0:
			return false
	return true


## Everyone awake, the crowd in and the clock back to nothing, for a new set.
func _ready_cast() -> void:
	_t = 0.0
	_together = 0.0
	_crowd = crowd_start
	_encore = false
	_meter.fill()
	_notes.clear()
	for k in cast.size():
		awake[k] = _fresh(k)
		_fumble[k] = 0.0
	_ready_extra()


## What somebody starts a set with: staggered, so they don't all go at once.
func _fresh(k: int) -> float:
	return 0.7 + 0.3 * float((k * 2 + 1) % cast.size()) / maxf(cast.size() - 1, 1)


func _talk() -> void:
	match _state:
		"idle", "over":
			var again := _state == "over"
			_ready_cast()
			if again:
				_restart_music()
			_state = "playing"
			_say("")
		"won":
			_encore = true
			_crowd = maxf(_crowd, crowd_start)
			for k in cast.size():
				awake[k] = _fresh(k)
			_state = "playing"
			_say("")


func _press_event(event: InputEvent) -> void:
	if event.is_action_pressed("fart") and _state == "playing" and _pip_here:
		_charging = true
		_held = 0.0


## How far through the set, 0 to 1.
func progress() -> float:
	return clampf(_t / set_seconds(), 0.0, 1.0)


## How much faster they tire now than at the start.
func speed() -> float:
	return lerpf(1.0, final_speed, progress()) + encore_speed_up * maxf(0.0, _t - set_seconds()) / 60.0


## The strongest fart the gas will pay for, up to `wanted`.
func affordable(wanted: int) -> int:
	var level := wanted
	while level > FartMoves.Level.DUD and not _meter.can_afford(fart_cost(level)):
		level -= 1
	return level


func _release() -> void:
	_charging = false
	var level := affordable(FartMoves.level_for_hold(_held))
	_gauge.preview_cost = 0.0
	if level == FartMoves.Level.DUD:
		_gauge.flash_dry()
		_popup("pfft...", over_pip(), FartMoves.colour(level))
		return
	_meter.spend(fart_cost(level))
	fart(level)


## Pip farts at `level` (FartMoves.Level) where he stands, at whoever it reaches.
func fart(level: int) -> void:
	var power := FartMoves.power(level)
	_fart_time = 0.0
	pip_fart_again()
	var behind := Vector3(-sin(pip_yaw), 0, -cos(pip_yaw))
	_puff(pip_at + Vector3(0, 0.45 + ground(pip_at.x, pip_at.z), 0) + behind * 0.25, behind, power)
	var reach := {FartMoves.Level.TOOT: toot_reach, FartMoves.Level.BLAST: blast_reach, FartMoves.Level.MEGA: 14.0}
	_shockwave(pip_at + Vector3(0, 0.1, 0), FartMoves.colour(level), reach.get(level, 1.0), 0.3 + 0.3 * power)
	_fart_sound(lerpf(1.3, 0.75, power) * _rng.randf_range(0.95, 1.05), lerpf(-8.0, 2.0, power))
	if rumble > 0.0:
		Feel.vibrate(0.5 * rumble * power, rumble * power, 0.1 + 0.3 * power)
	_popup(FartMoves.fart_name(level) + "!", over_pip(1.7), FartMoves.colour(level))
	for k in cast.size():
		if reaches(level, k):
			_hit(level, k)


## Gives performer k `amount` of energy and a jolt.
func _wake(k: int, amount := 1.0) -> void:
	awake[k] = minf(1.0, awake[k] + amount)
	_movers[k].strike("up")
	_movers[k].sing(1.0)
	_popup("!", _head(k) + Vector3(0, 0.5, 0), cast[k].colour, 0.8)


## He was wide awake already: a glare, nothing more.
func _glare(k: int) -> void:
	_movers[k].stare(pip_at, _movers[k].beat + 2.0)
	_popup("I'm awake!", _head(k) + Vector3(0, 0.5, 0), Color(0.95, 0.9, 0.85), 0.9)


## Over performer k's head.
func _head(k: int) -> Vector3:
	var at: Vector3 = cast[k].at
	return Vector3(at.x, ground(at.x, at.z) + float(cast[k].height) + 0.3, at.z)


func _step(delta: float) -> void:
	_meter.refill_per_second = gas_refill  # easy mode may change it at any time
	var beat := _beat()
	KitBand.beat = beat
	for k in cast.size():
		_movers[k].beat = beat
	if int(beat) != _last_beat:
		_last_beat = int(beat)
		_on_beat()
	if _pip_here:
		_move_pip(delta)
	if _state == "playing":
		_t += delta
		if _charging:
			_held += delta
			_gauge.preview_cost = fart_cost(affordable(FartMoves.level_for_hold(_held)))
		else:
			_meter.tick(delta)
		# Asked here, not by the release event: that never comes if he let go behind the pause menu.
		if _charging and not autopilot and not Input.is_action_pressed("fart"):
			_release()
		_step_cast(delta)
		_step_extra(delta)
		if _crowd <= 0.0:
			_lose()
		elif progress() >= 1.0 and not _encore:
			_win()
	elif _state == "over":
		for k in cast.size():
			awake[k] = move_toward(awake[k], 0.0, delta / 1.5)
	_step_watchers(delta)
	for k in cast.size():
		_movers[k].dozing = clampf((playing_from + 0.25 - awake[k]) / (playing_from + 0.2), 0.0, 1.0)
		if _bands[k] != null:
			_bands[k].playing = awake[k] > 0.15 and _fumble[k] <= 0.0
		var flat := 1.0 if _fumble[k] > 0.0 else 0.0
		_stands[k].rotation.x = move_toward(_stands[k].rotation.x, 1.45 * flat, delta * (9.0 if flat > 0.0 else 3.0))
		if _state in ["playing", "over"] and awake[k] <= 0.08 and _clock >= _snore_at[k]:
			_snore_at[k] = _clock + _rng.randf_range(2.8, 3.6)
			_play(SNORE_SOUND, float(cast[k].snore) * _rng.randf_range(0.95, 1.05), -10.0)
	_mix(delta)
	_murmur_level = _crowd * 0.35 if _state in ["idle", "playing", "won"] else 0.0
	for n in _notes:
		n.age += delta
	_notes = _notes.filter(func(n: Dictionary) -> bool: return n.age < 1.6)
	_label.text = "%s: %d s%s" % [_score_name(), int(_together), "     Best: %d s" % _best if _best > 0 else ""]
	_show_reach()


func _score_name() -> String:
	return "All together"


func _move_pip(delta: float) -> void:
	var push := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if autopilot:
		push = _autopilot_push(delta) if _state == "playing" else Vector2.ZERO
	if _state != "playing":
		push = Vector2.ZERO
	var running := push.length() > 0.15
	if running:
		var slow := 0.35 if _charging else 1.0  # waddles while clenching
		var step := push.limit_length(1.0) * pip_speed * slow * delta
		pip_at.x = clampf(pip_at.x + step.x, bounds.position.x, bounds.end.x)
		pip_at.z = clampf(pip_at.z + step.y, bounds.position.y, bounds.end.y)
		for c in cast:  # round the performers, not through them
			var off := Vector2(pip_at.x - c.at.x, pip_at.z - c.at.z)
			if off.length() < ELBOW:
				off = off.normalized() * ELBOW if off.length() > 0.01 else Vector2(0, ELBOW)
				pip_at.x = c.at.x + off.x
				pip_at.z = c.at.z + off.y
		pip_yaw = atan2(push.x, push.y)
	elif not _charging and _state != "playing":
		pip_yaw = 0.0
	_fart_time += delta
	# The fart plays out if he stands; running, he's off again as soon as it's let go.
	if _fart_time < (0.2 if running else _pip_anim.get_animation("pip_fart").length):
		pip_play("pip_fart", 1.3)
	elif running:
		pip_play("pip_run", 0.6 if _charging else 1.1)
	else:
		pip_play("pip_idle")
	pip_tall = 1.0
	pip_lean = 0.0
	if _charging:
		var k := clampf(_held / FartMoves.INFO[FartMoves.Level.MEGA].hold, 0.0, 1.0)
		pip_tall = 1.0 - 0.14 * k
		pip_lean = _rng.randf_range(-1, 1) * (0.015 + 0.05 * k)


## The ring on the ground: how far the fart being charged would reach.
func _show_reach() -> void:
	_reach_ring.visible = _charging and _state == "playing"
	if not _reach_ring.visible:
		return
	var aim := affordable(FartMoves.level_for_hold(_held))
	var r := {FartMoves.Level.TOOT: toot_reach, FartMoves.Level.BLAST: blast_reach, FartMoves.Level.MEGA: 11.0}.get(aim, 0.6) as float
	_reach_ring.position = pip_at + Vector3(0, ground(pip_at.x, pip_at.z) + 0.08, 0)
	_reach_ring.scale = Vector3(r, 0.5, r)
	_reach_mat.albedo_color = Color(FartMoves.colour(aim), 0.6 + 0.3 * sin(_clock * 12.0))


func _step_cast(delta: float) -> void:
	var out := 0
	var fumbling := false
	for k in cast.size():
		_fumble[k] = maxf(0.0, _fumble[k] - delta)
		awake[k] = maxf(0.0, awake[k] - delta * speed() / (float(cast[k].lasts) * stamina))
		fumbling = fumbling or _fumble[k] > 0.0
		if awake[k] < playing_from:
			out += 1
	if out > 0:
		_crowd = maxf(0.0, _crowd - crowd_loss[out - 1] * delta)
	elif not fumbling:  # a mega's mess earns nothing, but costs nothing either: they came for a show
		_crowd = minf(1.0, _crowd + crowd_gain * delta)
		_together += delta
		if int(_together) > _best:
			_best = int(_together)
			GameState.set_flag(_best_flag, _best)


## On each beat: a note from everyone who's playing, and in the finale all their arms go up.
func _on_beat() -> void:
	for k in cast.size():
		if _state in ["idle", "playing", "won"] and awake[k] >= playing_from and _fumble[k] <= 0.0 and (_last_beat + k) % 2 == 0:
			_notes.append({"pos": _head(k) + Vector3(-0.95, -0.4, 0), "colour": cast[k].colour, "age": 0.0})
		if _state == "won" and (_last_beat + k) % 4 == 0:
			_movers[k].strike("up")
			_movers[k].sing(1.0)


func _stop_play(state: String) -> void:
	_state = state
	_charging = false
	_gauge.preview_cost = 0.0


func _win() -> void:
	_stop_play("won")
	MinigameLink.went("great" if _crowd >= GREAT_CROWD else "won", int(_together))
	GameState.set_flag(_done_flag)
	for k in cast.size():
		awake[k] = 1.0
		_fumble[k] = 0.0
	_burst(Vector3(0, 2.0, 0), GOLD, 60, 7.0, 0.08)
	WinFlourish.throw(self, false)
	Feel.rumble(&"heavy")


func _lose() -> void:
	_stop_play("over")
	MinigameLink.went("won" if _encore else "close" if progress() >= 0.6 else "low", int(_together))


## Runs to whoever is worst off and farts, a moment late each time, as a player would.
func _autopilot_push(delta: float) -> Vector2:
	if _charging:
		if _held >= FartMoves.INFO[_auto_level].hold + 0.03:
			_release()
			_auto_wait = autopilot_reaction
		return Vector2.ZERO
	_auto_wait -= delta
	if _auto_wait > 0.0:
		return Vector2.ZERO
	var plan := _autopilot_plan()
	if plan.is_empty():
		return Vector2.ZERO
	var d: Vector3 = plan.to - pip_at
	var gap := Vector2(d.x, d.z)
	if gap.length() > float(plan.near):
		return gap.normalized()
	if plan.has("level"):
		_auto_level = plan.level
		_charging = true
		_held = 0.0
	return Vector2.ZERO


## {to (Vector3), near (metres), level (FartMoves.Level, when he farts there)}, or {} to stand.
func _autopilot_plan() -> Dictionary:
	return {}


# --- Words and marks ---

func _draw_hud() -> void:
	if _label == null:
		return
	_draw_plate(Rect2(24.0, 18.0, maxf(580.0, _label.get_minimum_size().x + 48.0), 142.0))
	var aim := affordable(FartMoves.level_for_hold(_held)) if _charging else FartMoves.Level.DUD
	if _state != "idle":  # the first card is over them
		for k in cast.size():
			_draw_performer(k, aim)
	for n in _notes:
		var at := on_screen(n.pos)
		_draw_note(at + Vector2(sin(n.age * 4.0) * 12.0, -80.0 * n.age), Color(n.colour, 1.0 - n.age / 1.6), 0.8)
	if _state in ["playing", "won"]:
		_draw_crowd()
	if _charging:
		var k := clampf(_held / FartMoves.INFO[FartMoves.Level.MEGA].hold, 0.0, 1.0)
		var at := on_screen(over_pip(1.55))
		_hud.draw_arc(at, 34.0, 0.0, TAU, 32, INK, 15.0)
		_hud.draw_arc(at, 34.0, -PI / 2, -PI / 2 + TAU * k, 32, FartMoves.colour(aim), 9.0)


## A performer's energy bar over their head (ringed while the fart being charged would reach them), and Zzz.
func _draw_performer(k: int, aim: int) -> void:
	var at := on_screen(_head(k))
	if at.x < -900.0:
		return
	var col: Color = cast[k].colour
	var playing := awake[k] >= playing_from
	var bar := Rect2(at.x - 70.0, at.y - 26.0, 140.0, 18.0)
	if reaches(aim, k):
		_hud.draw_rect(bar.grow(9.0), FartMoves.colour(aim))
	var alarm := not playing and fmod(_clock, 0.4) < 0.2
	_draw_bar(bar, awake[k], Color.WHITE if alarm else (col if playing else Color(1.0, 0.36, 0.28)))
	var x := bar.position.x + bar.size.x * playing_from
	_hud.draw_line(Vector2(x, bar.position.y), Vector2(x, bar.end.y), INK, 3.0)
	_draw_words(cast[k].name, Vector2(at.x, bar.position.y - 12.0), 28, col if playing else Color(0.85, 0.82, 0.8))
	if awake[k] < 0.25:
		var s := 1.0 - awake[k] / 0.25
		for z in 3:
			var age := fmod(_clock * 0.6 + z / 3.0, 1.0)
			_draw_z(at + Vector2(60.0 + age * 60.0, 30.0 - age * 110.0), (18.0 + z * 5.0) * s, Color(1, 1, 1, (1.0 - age) * s))


## The crowd, top centre: how many are left, and under it how far through the set they are.
func _draw_crowd() -> void:
	var bar := Rect2(710.0, 62.0, 500.0, 30.0)
	_draw_words("Crowd", Vector2(960.0, 48.0), 36)
	var low := _crowd < 0.25 and fmod(_clock, 0.5) < 0.25
	var warm := Color(1.0, 0.36, 0.28).lerp(Color(1.0, 0.8, 0.35), clampf(_crowd * 2.0, 0.0, 1.0))
	_draw_bar(bar, _crowd, Color.WHITE if low else warm)
	if _encore:
		_draw_words("Encore!", Vector2(960.0, 140.0), 36, GOLD)
	if _encore or _state == "won":
		return
	var line := Rect2(bar.position.x, 108.0, bar.size.x, 8.0)
	_draw_bar(line, progress(), Color(0.75, 0.88, 1.0))
	_draw_note(Vector2(line.position.x + line.size.x * progress(), 116.0), Color.WHITE)


func _move_name() -> String:
	return "the stick or D-pad" if _pad else "the arrow keys"
