class_name MurkFight
extends Node3D
## The murk fight in the Organ Courtyard (THE-205, the user's play notes of 22 Dec; docs/recipes/murk-fight.md): nine people stand
## round the pond, the murk keeps knocking them out, and Pip runs between them and lets one off to keep them going until the
## tune has got through three verses. The sums are in MurkFightRules; this places the people, shows them and plays the sounds.
## On from the murk's arrival (flag murk_arrived) until the Organ's three villagers are `woken`, which starts the push.
## Finished verses are kept in the flag murk_verses. Added by the district (District3D), which hands it Pip's farts.

const ORGAN: Array[String] = ["organ_1", "organ_2", "organ_3"]   ## the three with a story id, from the hand file
## The rest of the ring, metres from the middle of the pond.
const EXTRAS: Array[Dictionary] = [
	{"at": Vector2(3.8, -10.4), "creature": "squirrel", "skin": "twitch", "hue": 0.0},
	{"at": Vector2(9.0, -6.3), "creature": "frog", "skin": "croaksworth", "hue": 0.0},
	{"at": Vector2(11.0, 0.4), "creature": "squirrel", "skin": "nutley", "hue": 0.62},
	{"at": Vector2(5.5, 9.6), "creature": "frog", "skin": "bulratha", "hue": 0.45},
	{"at": Vector2(-3.6, 10.7), "creature": "squirrel", "skin": "pellicott", "hue": 0.0},
	{"at": Vector2(-10.9, 1.5), "creature": "frog", "skin": "spawnbury", "hue": 0.7},
]
const CHAPTER := "ch:wk_murk"
const WORLD_SCALE := 1.15  ## District3D.KIT_WORLD_SCALE
const AWAY := Vector2(1.0e5, 1.0e5)
const VERSES_FLAG := "murk_verses"
const NEAR := 70.0          ## the extras are there while Pip is this close
const FIELD := 27.0         ## the fight waits while he is further off than this
## The fight's view: it draws back this far, no flatter than this, and looks this much of the way from Pip to the pond, so the
## whole ring is on the screen. Turning it is still the player's.
const VIEW_FAR := 25.0
const VIEW_PITCH := 0.72
const VIEW_IN := 0.6
const WALL_R := 21.0        ## where a blob comes out of the murk
const BLOB_TALL := 0.85
const CHEER_S := 2.4        ## from the last note to the push
const OFFER_AFTER := 2      ## surges before easy mode and the skip are offered
const LONG_VERSE := 110.0   ## or this many seconds stuck on one verse
const CHIMES := [64, 67, 69, 71, 74, 76, 79, 81, 83]
const WAKING := ["Oh, fiddlesticks.", "Was I singing?", "I'm up! I'm up!", "What is that SMELL?", "Entirely awake!", "Hm? Yes! Music!",
	"Not the wall again.", "I wasn't asleep."]

var rules: MurkFightRules
var fighting := false
var _view := 0.0             # 0 the usual camera, 1 the fight's

var _host: Node3D
var _people: Array[Dictionary] = []   # {node, state, until, mist, npc}
var _blobs := {}                      # person -> Node3D
var _hud: MurkFightHud
var _reach_ring: MeshInstance3D
var _poll := 0.0
var _winning := false
var _live := false
var _offered := 0
var _verse_t := 0.0            # seconds on this verse, from his first fart: someone still looking round isn't stuck
var _begun := false
var _ran := false              # whether he was running before the fight


func setup(host: Node3D) -> void:
	name = "MurkFight"
	_host = host


## 0 to 1: how much of the ring is awake (the music and the murk's edge follow it).
func strength() -> float:
	return float(rules.awake()) / maxf(rules.spots.size(), 1.0) if rules != null else 0.0


## The extra people, for a scene that wants everyone dancing (Cinema3D).
func extras() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for p in _people:
		if not p.has("npc") and is_instance_valid(p["node"]):
			out.append(p["node"])
	return out


## Pip has let one off. True when the fight took it, so nobody is sick over it.
func farted(at: Vector2) -> bool:
	if not fighting or _winning:
		return false
	_begun = true
	rules.fart(at - Cinema3D.MURK_AT)
	return true


func view_from(focus: Vector3) -> Vector3:
	var mid := Vector3(Cinema3D.MURK_AT.x, focus.y, Cinema3D.MURK_AT.y)
	return focus.lerp(mid, VIEW_IN * smoothstep(0.0, 1.0, _view))


func view_distance(usual: float) -> float:
	return lerpf(usual, maxf(usual, VIEW_FAR), smoothstep(0.0, 1.0, _view))


func view_pitch(usual: float) -> float:
	return lerpf(usual, maxf(usual, VIEW_PITCH), smoothstep(0.0, 1.0, _view))


func _process(delta: float) -> void:
	var pip: Node3D = _host.get("_pip")
	if pip == null:
		return
	var at := Vector2(pip.position.x, pip.position.z) - Cinema3D.MURK_AT
	_poll -= delta
	if _poll <= 0.0:
		_poll = 0.3
		_manage(at.length())
	var story: Story3D = _host.get("_story")
	var live: bool = fighting and not story.busy and at.length() < FIELD and not bool(_host.get("debug_frozen"))
	_view = move_toward(_view, 1.0 if live else 0.0, delta / 1.4)
	if live != _live:
		_live = live
		# he runs: walking, the last verse can't be won. The run button still works, and his own choice comes back after
		if live:
			_ran = _host.get("_run")
			_host.set("_run", true)
		else:
			_host.set("_run", _ran)
		if _host.get("_map_hud") != null:
			_host.get("_map_hud").set("visible", not live)   # everyone is in view, and it would cover their bars
	if _hud != null:
		_hud.visible = live
	if _reach_ring != null:
		_reach_ring.visible = live
		_reach_ring.position = pip.position + Vector3(0, 0.12, 0)
	if live and not _winning:
		rules.easy = MinigameAssist.easy()
		if _begun:
			_verse_t += delta
		rules.step(delta)
		if _verse_t > LONG_VERSE:
			_verse_t = 0.0
			_offer()
	for i in _people.size():
		if is_instance_valid(_people[i]["node"]):
			_show_person(i, delta, story.busy)
	_step_blobs()


# --- Who is there -------------------------------------------------------------------------------------------------

func _manage(away: float) -> void:
	mend()
	var here: bool = GameState.get_flag(CHAPTER) == true and away < NEAR \
			and (GameState.get_flag("wickwater_done") != true or not _people.is_empty())
	if here and not _people.is_empty() and not is_instance_valid(_people[0]["node"]):
		_clear()   # the square was put away and built again
	if here and _people.is_empty():
		_gather()
	elif not here and not _people.is_empty():
		_clear()
	var due: bool = not _people.is_empty() and GameState.get_flag("murk_arrived") == true \
			and VillagerTracker.woken_count("Organ") < VillagerTracker.total("Organ")
	if not _people.is_empty() and (due or GameState.get_flag("murk_arrived") != true):
		_send_off()
	if due and not fighting:
		_begin()
	elif not due and fighting and not _winning:
		_end()


## A fart could once wake the three before the murk came, which left no fight to win and the murk push stuck (THE-422). Only
## the fight wakes them, so: before the murk, anyone awake goes back to sleep; after the push, the verses count as played.
static func mend() -> void:
	if GameState.get_flag("wickwater_done") == true:
		if int(GameState.get_flag(VERSES_FLAG, 0)) < MurkFightRules.VERSES:
			GameState.set_flag(VERSES_FLAG, MurkFightRules.VERSES)
	elif GameState.get_flag("murk_arrived") != true:
		for id in ORGAN:
			if GameState.get_npc_flag(id, "woken") == true:
				GameState.set_npc_flag(id, "woken", false)


func _entry(id: String) -> Dictionary:
	for n: Dictionary in _host.get("_active_npcs"):
		if n.get("story", "") == id and n.has("swirl_node") and is_instance_valid(n["swirl_node"]):
			return n
	return {}


func _gather() -> void:
	var leaders: Array[Dictionary] = []
	for id in ORGAN:
		var n := _entry(id)
		if n.is_empty():
			return   # their square isn't built yet
		leaders.append(n)
	var asleep := VillagerTracker.woken_count("Organ") < VillagerTracker.total("Organ")
	for n in leaders:
		if asleep:
			n["juggled"] = true   # VisitorGroups and a plain fart leave them to the fight
			(n["swirl_node"] as KitCreature).show_swirl(true)
		_people.append({"node": n["swirl_node"], "npc": n, "state": &"stare", "until": 0.0})
	if not asleep:
		return
	var chunk := _chunk_with(leaders[0])
	for i in EXTRAS.size():
		var e := EXTRAS[i]
		var p: Vector2 = Cinema3D.MURK_AT + e["at"]
		var kc := KitCreature.new()
		kc.creature = e["creature"]
		kc.skin = e["skin"]
		kc.hue_turn = e["hue"]
		kc.height = [1.0, 1.08, 0.94][i % 3]
		kc.action = "idle_2"
		kc.walking = true
		kc.swirl_eyes = true
		kc.scale = Vector3.ONE * WORLD_SCALE
		kc.position = Vector3(p.x, float(_host.call("stand_y", p.x, p.y)), p.y)
		kc.rotation.y = atan2(-e["at"].x, -e["at"].y)
		add_child(kc)
		_people.append({"node": kc, "state": &"stare", "until": 0.0})
		if chunk.has("blockers"):
			(chunk["blockers"] as Array).append({"c": p, "r": 0.5, "murk": true})
	_host.call("_refresh_active")


## Everyone who only strolls there has run from the murk: they would stand in Pip's way, and nobody could tell who matters.
func _send_off() -> void:
	for n: Dictionary in _host.get("_active_npcs"):
		if n.has("fled") or n.has("swirl_node") or String(n.get("story", "")) != "" or not is_instance_valid(n.get("node")) \
				or Vector2(n["pos"].x, n["pos"].z).distance_to(Cinema3D.MURK_AT) > FIELD:
			continue
		n["fled"] = {"pos": n["pos"], "shown": (n["node"] as Node3D).visible}
		var own := _blocker_of(n)
		if not own.is_empty():
			n["fled"]["at"] = own["c"]
			own["c"] = AWAY
		n["pos"] = Vector3(AWAY.x, 0.0, AWAY.y)
		_show(n["node"], false)


func _fetch_back() -> void:
	for ch: Dictionary in (_host.get("_chunks") as Dictionary).values():
		for n: Dictionary in ch.get("npcs", []):
			if not n.has("fled"):
				continue
			var was: Dictionary = n["fled"]
			n.erase("fled")
			n["pos"] = was["pos"]
			if was.has("at"):
				_blocker_of(n)["c"] = was["at"]
			if is_instance_valid(n["node"]):
				_show(n["node"], was["shown"])


func _blocker_of(n: Dictionary) -> Dictionary:
	return n["blk"] if n.has("blk") else (n.get("wander", {}) as Dictionary).get("blocker", {})


func _show(node: Node3D, on: bool) -> void:
	node.visible = on
	var blob: Variant = node.get_meta("blob") if node.has_meta("blob") else null
	if blob != null and is_instance_valid(blob):
		(blob as Node3D).visible = on


## The built square an npc entry belongs to.
func _chunk_with(n: Dictionary) -> Dictionary:
	for ch: Dictionary in (_host.get("_chunks") as Dictionary).values():
		if ch["state"] == "ready" and (ch["npcs"] as Array).has(n):
			return ch
	return {}


func _clear() -> void:
	_end()
	_fetch_back()
	for p in _people:
		_mist(p, false)
		if p.has("npc"):
			(p["npc"] as Dictionary).erase("juggled")
		elif is_instance_valid(p["node"]):
			(p["node"] as Node).queue_free()
	_people.clear()
	for ch: Dictionary in (_host.get("_chunks") as Dictionary).values():
		if ch["state"] == "ready":
			ch["blockers"] = (ch["blockers"] as Array).filter(func(b: Dictionary) -> bool: return not b.has("murk"))
	_host.call("_refresh_active")


# --- The fight ----------------------------------------------------------------------------------------------------

func _begin() -> void:
	fighting = true
	_winning = false
	_offered = 0
	_verse_t = 0.0
	_begun = false
	rules = MurkFightRules.new()
	rules.rng.randomize()
	var at: Array[Vector2] = []
	for p in _people:
		var q := (p["node"] as Node3D).global_position
		at.append(Vector2(q.x, q.z) - Cinema3D.MURK_AT)
	rules.setup(at, int(GameState.get_flag(VERSES_FLAG, 0)))
	rules.happened.connect(_on_happened)
	var layer := CanvasLayer.new()
	layer.name = "MurkFightLayer"
	layer.layer = 11
	add_child(layer)
	_hud = MurkFightHud.new()
	layer.add_child(_hud)
	_hud.setup(self, _host)
	_reach_ring = _make_reach_ring()


func _end() -> void:
	fighting = false
	_winning = false
	for b: Node3D in _blobs.values():
		b.queue_free()
	_blobs.clear()
	if _hud != null:
		_hud.get_parent().queue_free()
		_hud = null
	if _reach_ring != null:
		_reach_ring.queue_free()
		_reach_ring = null


func _on_happened(what: StringName, who: int) -> void:
	var cinema: Cinema3D = (_host.get("_story") as Story3D).cinema
	match what:
		&"woke":
			cinema.sound("chime%d" % CHIMES[clampi(rules.awake() - 1, 0, CHIMES.size() - 1)], -10.0)
			_act(who, "jump", 0.9)
			_say(who, WAKING[randi() % WAKING.size()])
		&"down":
			cinema.sound("thump", -6.0)
			Feel.rumble(&"hurt", 0.6)
		&"strike":
			_send_blob(who)
		&"hit":
			_lose_blob(who, false)
			cinema.sound("thump", -8.0)
			Feel.rumble(&"hit")
			_act(who, "hit", 0.8)
		&"burst":
			_lose_blob(who, true)
			cinema.sound("pop", -9.0)
			Feel.rumble(&"hit", 0.7)
		&"verse":
			GameState.set_flag(VERSES_FLAG, who)
			_verse_t = 0.0
			_push_back(6.0)
			_hud.shout("Verse %d of %d held!" % [who, MurkFightRules.VERSES], "The murk pushes harder.")
		&"surge":
			for k: int in _blobs.keys():
				_lose_blob(k, true)
			_push_back(-4.0)
			_hud.shout("Too many asleep!", "Firefly's flash gets them up. This verse starts again.")
			_verse_t = 0.0
			if rules.surges % OFFER_AFTER == 0:
				_offer()
		&"won":
			_win()


func _push_back(metres: float) -> void:
	var cinema: Cinema3D = (_host.get("_story") as Story3D).cinema
	cinema.sound("thump", -2.0)
	Feel.rumble(&"heavy")
	if cinema.murk != null:
		cinema.murk.jolt(metres)


## Every verse held: a cheer, and then the Organ's three count as woken, which is what the push waits for.
func _win() -> void:
	_winning = true
	for k: int in _blobs.keys():
		_lose_blob(k, true)
	_push_back(8.0)
	_hud.shout("The tune holds!", "Everyone's awake.")
	for i in _people.size():
		_act(i, "victory", CHEER_S)
	await get_tree().create_timer(CHEER_S).timeout
	if _winning:
		finish()


## Won or skipped.
func finish() -> void:
	var at_rest := _people.duplicate()
	_end()
	_fetch_back()
	GameState.set_flag(VERSES_FLAG, MurkFightRules.VERSES)
	for p: Dictionary in at_rest:
		if not is_instance_valid(p["node"]):
			continue
		_mist(p, true)
		p["state"] = &"rest"
		var kc := p["node"] as KitCreature
		kc.show_swirl(false)
		kc.rotation.z = 0.0
		kc.play_clip("")
		if p.has("npc"):
			(p["npc"] as Dictionary).erase("juggled")
	for id in ORGAN:
		GameState.set_npc_flag(id, "woken", true)


func _offer() -> void:
	_offered += 1
	MinigameAssist.open(get_tree(), "Stuck?", "Try again", "Skip this bit", finish)


# --- What they look like ------------------------------------------------------------------------------------------

## Plays a clip once, and what their energy says after `secs`.
func _act(i: int, clip: String, secs: float) -> void:
	var p := _people[i]
	if not is_instance_valid(p["node"]):
		return
	p["state"] = &"act"
	p["until"] = secs
	var kc := p["node"] as KitCreature
	kc.rotation.z = 0.0
	kc.show_swirl(false)
	kc.play_clip(clip)
	_mist(p, true)


func _show_person(i: int, delta: float, scene: bool) -> void:
	var p := _people[i]
	var kc := p["node"] as KitCreature
	p["until"] = maxf(float(p["until"]) - delta, 0.0)
	if not fighting:
		if p["state"] == &"stare":   # before the murk comes: swaying out of time, swirl-eyed
			_mist(p, true, true)
			kc.rotation.z = 0.11 * sin(KitBand.beat * PI * 0.41 + i * 0.5)
		return
	if scene or p["until"] > 0.0 or _winning:
		return
	var e := rules.energy[i]
	var want: StringName = &"awake" if e >= MurkFightRules.DROWSY else &"drowsy"
	if e <= 0.0:
		want = &"stare" if p["state"] == &"stare" else &"down"
	if want != p["state"]:
		p["state"] = want
		match want:
			&"awake":
				kc.rotation.z = 0.0
				kc.dance(i, KitBand.beat, Cinema3D.BPM)
			&"drowsy":
				kc.play_clip("idle_2", 0.6)
			&"down":
				kc.rotation.z = 0.0
				kc.show_swirl(true)
				kc.play_clip("faint")
				_mist(p, true, true)
	if want == &"drowsy" or want == &"stare":
		kc.rotation.z = (0.17 if want == &"drowsy" else 0.11) * sin(KitBand.beat * PI * 0.41 + i * 0.5)
	if want == &"stare":
		_mist(p, true, true)


## Puts the purple mist round somebody, or takes it off them (`blown`: it bursts).
func _mist(p: Dictionary, blown: bool, on := false) -> void:
	var had: bool = p.get("mist") != null and is_instance_valid(p["mist"])
	if on and not had and is_instance_valid(p["node"]):
		var m := PurpleMist.make(0.9, 9)
		(p["node"] as Node3D).add_child(m)
		p["mist"] = m
	elif not on and had:
		if blown:
			(p["mist"] as PurpleMist).burst()
		else:
			(p["mist"] as Node).queue_free()
		p.erase("mist")


func _say(i: int, text: String) -> void:
	if is_instance_valid(_people[i]["node"]):
		(_host.get("_react") as NpcReact).call("_label", _people[i]["node"], text, 1.5)


## Something of the murk's comes out of the wall behind them.
func _send_blob(who: int) -> void:
	var b := Node3D.new()
	var kc := KitCreature.new()
	kc.creature = "murk_blob"
	kc.action = "own"
	kc.walking = true
	kc.height = BLOB_TALL
	b.add_child(kc)
	b.add_child(PurpleMist.make(0.5, 14, 0.45))
	add_child(b)
	_blobs[who] = b
	_step_blobs()


func _step_blobs() -> void:
	if rules == null:
		return
	for b: Dictionary in rules.blobs:
		var node: Node3D = _blobs.get(b["who"])
		if node == null:
			continue
		var to: Vector2 = rules.spots[b["who"]]
		var from := to.normalized() * maxf(WALL_R, to.length() + 6.0)
		var at := Cinema3D.MURK_AT + from.lerp(to + to.normalized() * 0.7, b["t"])
		var hop := absf(sin(float(b["t"]) * TAU * 2.5))
		node.position = Vector3(at.x, float(_host.call("stand_y", at.x, at.y)) + hop * 0.45, at.y)
		node.rotation.y = atan2(-to.x, -to.y)
		node.scale = Vector3(1.0 + (1.0 - hop) * 0.18, 0.85 + hop * 0.2, 1.0 + (1.0 - hop) * 0.18)


func _lose_blob(who: int, blown: bool) -> void:
	var b: Node3D = _blobs.get(who)
	if b == null:
		return
	_blobs.erase(who)
	b.get_child(0).queue_free()
	if blown:
		(b.get_child(1) as PurpleMist).burst()
	else:
		(b.get_child(1) as PurpleMist).fade()
	b.create_tween().tween_callback(b.queue_free).set_delay(5.2)


## How far a fart reaches, on the ground round Pip: standing so it takes in two people is the trick of it.
func _make_reach_ring() -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = MurkFightRules.REACH - 0.09
	tm.outer_radius = MurkFightRules.REACH
	tm.rings = 64
	tm.ring_segments = 4
	ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.72, 1.0, 0.42, 0.55)
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	return ring


## For the HUD: where person `i` stands and how they are.
func head_of(i: int) -> Vector3:
	return (_people[i]["node"] as Node3D).global_position + Vector3(0, 1.75, 0)


func there(i: int) -> bool:
	return i < _people.size() and is_instance_valid(_people[i]["node"])
