class_name VisitorGroups
extends Node
## Swirl-eyed villagers who stand about in ones, twos and threes and wake together (THE-203, the user's play notes of 22 Dec). A
## "kit" placement with a story id is the leader, its "party" the ones beside it. While their npc block's `here:` checks fail
## they aren't there at all. Until they are woken they sway out of time in purple mist; a fart near any of them wakes them all, the
## mist blows off, and they join the dancing until the visitors' chapter is over. Added by the district (District3D).

const MIST_FROM := 48.0   ## mist and swaying only this near Pip (metres)
const CHEER := 2.4        ## seconds of waking up before they dance
const DANCE_WHILE := "visitors_woken"   ## they stop dancing once this flag is set
const AWAY := Vector2(1.0e5, 1.0e5)

var _host: Node3D
var _tick := 0.0


func setup(host: Node3D) -> void:
	name = "VisitorGroups"
	_host = host


## Every member of an entry's group, the leader first.
static func members(n: Dictionary) -> Array:
	return [n["swirl_node"]] + (n.get("party", []) as Array)


## How far `at` is from the nearest of them.
static func distance(n: Dictionary, at: Vector2) -> float:
	var best := at.distance_to(Vector2(n["pos"].x, n["pos"].z))
	if n.has("group_away"):
		return INF
	for v: Variant in n.get("party", []):
		if is_instance_valid(v):
			var p := (v as Node3D).global_position
			best = minf(best, at.distance_to(Vector2(p.x, p.z)))
	return best


func _process(delta: float) -> void:
	var pip: Node3D = _host.get("_pip")
	if pip == null:
		return
	var pp := Vector2(pip.position.x, pip.position.z)
	_tick -= delta
	var due := _tick <= 0.0
	if due:
		_tick = 0.25
	for n: Dictionary in _host.get("_active_npcs"):
		if not n.has("swirl_node") or not is_instance_valid(n["swirl_node"]) or n.has("juggled"):   # MurkFight has those
			continue
		if due:
			_check(n, pp)
		if n.has("mist"):
			_sway(n)


func _check(n: Dictionary, pp: Vector2) -> void:
	var story: Story3D = _host.get("_story")
	var def := story.npc_def(n["story"])
	if def.has("here"):
		var here := NpcTurns.is_here(def)
		if here == n.has("group_away"):
			_show(n, here)
		if not here:
			return
	var woken: bool = GameState.get_npc_flag(n["story"], "woken") == true
	var near := distance(n, pp) < MIST_FROM
	if not woken and near and not n.has("mist"):
		var list := []
		for kc: Node3D in members(n):
			var m := PurpleMist.make(0.9, 9)
			kc.add_child(m)
			list.append(m)
		n["mist"] = list
	elif not near and n.has("mist"):
		_clear_mist(n, false)
	if woken and not n.has("waking") and not n.has("reacting"):
		var dancing: bool = near and n.has("joins") and GameState.get_flag(DANCE_WHILE) != true
		if dancing != n.get("dancing", false):
			n["dancing"] = dancing
			_dance(n, dancing)


## They come and go together: out of sight, out of reach and out of the way.
func _show(n: Dictionary, here: bool) -> void:
	if here:
		n["pos"] = n["group_away"]
		n.erase("group_away")
	else:
		n["group_away"] = n["pos"]
		n["pos"] = Vector3(AWAY.x, 0.0, AWAY.y)
	for kc: Node3D in members(n):
		kc.visible = here
		kc.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED
	for b: Dictionary in n.get("group_blockers", []):
		if here:
			b["c"] = b["home"]
		else:
			b["home"] = b["c"]
			b["c"] = AWAY


## Half a beat behind everyone else, each of them to their own drum.
func _sway(n: Dictionary) -> void:
	var i := 0
	for kc: Node3D in members(n):
		kc.rotation.z = 0.11 * sin(KitBand.beat * PI * 0.41 + i * 0.5)
		i += 1


## Pip has woken them (District3D.wake_visual).
func wake(n: Dictionary) -> void:
	_clear_mist(n, true)
	n["waking"] = true
	var i := 0
	for kc: KitCreature in members(n):
		kc.swirl_eyes = false
		kc.rotation.z = 0.0
		kc.play_clip.call_deferred(["hit", "jump", "victory"][i % 3])
		i += 1
	await get_tree().create_timer(CHEER).timeout
	n.erase("waking")
	if not n.get("dancing", false):
		_dance(n, false)


func _dance(n: Dictionary, on: bool) -> void:
	var i := hash(n["story"]) % 3
	for v: Variant in members(n):
		if not is_instance_valid(v):
			continue
		var kc := v as KitCreature
		if on:
			kc.dance(i, KitBand.beat, Cinema3D.BPM)
		else:
			kc.play_clip("")
		i += 1


func _clear_mist(n: Dictionary, blown: bool) -> void:
	for v: Variant in n.get("mist", []):
		if is_instance_valid(v):
			if blown:
				(v as PurpleMist).burst()
			else:
				(v as PurpleMist).queue_free()
	n.erase("mist")
	for kc: Node3D in members(n):
		kc.rotation.z = 0.0
