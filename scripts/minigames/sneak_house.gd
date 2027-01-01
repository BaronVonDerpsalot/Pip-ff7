class_name SneakHouse
extends SneakTest
## The second grey test of the Cypress Banks sneak (THE-407): breaking into Croaksworth's. A bank outside, two rooms and a drain that
## joins them, each with a camera of its own that never moves (SneakRooms has the layouts). The rules are SneakTest's, and:
##   - Talk opens a closet, a manhole or a box. In a closet nobody can see him, but he sees out through the slats.
##   - A manhole lid clanks, at both ends. One lid only opens from above: once he has, it is a way back in.
##   - Under a box he is slow. Moving, he is seen; still, he is a box. Somebody who saw it move comes to look.
##   - They learn: after BOX_WISE looks at the box they lift it, and after CLOSET_WISE hidings they open closets near a noise.
##   - Caught, he is locked in the coal cellar (SneakRooms.CELL). The door works as the wash house's does; and there is a grating in
##     the floor, which he can only get up while whoever is outside is busy with something else: a pebble goes out through the bars.
##     Out, he is back at the start of the room he was caught in. What he has opened stays open.
##   godot --headless --path . res://tests/run_tests.tscn -- only=sneak
##   xvfb-run -a godot --path . --rendering-method gl_compatibility res://scenes/grey/cypress_break_in.tscn -- --shot=<dir>

const CLANK := 6.0
const BOX_WISE := 3
const CLOSET_WISE := 5
const CARD := Color(0.72, 0.55, 0.36)
const OI_WORDS := ["Oi. Leave that.", "I can HEAR you, sir.", "That's load-bearing, that."]
const BOX_WORDS := ["Was that box there before?", "Did that box just...?", "Hello, box."]
const LIFT_WORDS := ["Aha. Not a box.", "It's never a box."]
const CLOSET_WORDS := ["He's always in the closets.", "Let's try the closets."]

## Which way through the autopilot takes.
var bot_way := "door"
var closet := -1                   ## the one he is in
var boxed := false
var box_looks := 0                 ## times somebody has come to look at the box
var closet_uses := 0
var opened := {}                   ## stuck lids he has opened, by place
var _over: Node3D                  ## the box he is under
var _box_lies: Node3D              ## the one on the floor here
var _still := 0.0                  ## seconds since he moved
var _glance := 0.0                 ## seconds till somebody may wonder about the box again
var _was_at := Vector3.ZERO
var _ahead := false                ## the autopilot is running copies: he is on the move


func _flag() -> String:
	return "cypress_break_in_done"


func _title() -> String:
	return "The break-in"


func _levels() -> Array[Dictionary]:
	return SneakRooms.PLACES


func _view() -> Dictionary:
	if in_cell:
		return super()
	var v: Dictionary = _spec.get("view", SneakRooms.PLACES[0].view)
	return {"position": v.from, "look_at": v.at, "fov": v.fov, "glide": 1.2}


func _where() -> String:
	return _spec.name


func _card(move: String) -> String:
	return ("Croaksworth has a stash, and there are two ways into his house. Get to the gold ring in the study.\nMove with %s. %s opens closets, manholes and the box. Under the box, only move when nobody's looking.\n"
			+ "Running is heard: %s to creep. If they half see you, they come looking.\nHold %s and let go: fart, and everyone goes to look. %s: whistle, and the nearest one comes.\nHold %s, aim, let go: throw a pebble. What you've opened stays open.\n%s: start%s") \
			% [move, _button(&"talk"), _how_to_creep(), _button(&"fart"), _button(WHISTLE), _button(PEBBLE), _button(&"talk"), _leave_words()]


# --- The set ------------------------------------------------------------------------------------------------------------------

func _build() -> void:
	super()
	_over = _make_box()
	add_child(_over)
	_over.visible = false


func _make_box() -> Node3D:
	var box := Node3D.new()
	_box(box, Vector3(1.05, 0.95, 1.05), Vector3(0, 0.5, 0), _lit(CARD))
	_box(box, Vector3(0.18, 0.02, 1.06), Vector3(0, 0.99, 0), _lit(CARD.lightened(0.35)))
	_box(box, Vector3(0.5, 0.09, 0.02), Vector3(0, 0.62, 0.53), _glow(DARK))
	return box


func _build_place() -> void:
	_box_lies = null
	if in_cell:
		_build_cell()
		return
	_pieces.clear()
	for f: Array in _spec.floors:
		_pieces.append({"rect": Rect2(f[0], f[1], f[2], f[3]), "front": 0.0, "back": 0.0})
		_deck(Rect2(f[0] - 0.4, f[1] - 0.4, f[2] + 0.8, f[3] + 0.8), 0.0, DECK[1] if _spec.inside else DECK[0])
	for w: Array in _spec.walls:
		_box(_set, Vector3(w[2], w[4], w[3]), Vector3(w[0], w[4] * 0.5, w[1]), _lit(HOUSE.darkened(0.1)))
	for t: Array in _spec.things:
		_solids.append(Rect2(t[0] - t[2] * 0.5, t[1] - t[3] * 0.5, t[2], t[3]))
		_box(_set, Vector3(t[2], t[4], t[3]), Vector3(t[0], t[4] * 0.5, t[1]), _lit(Color(0.5, 0.45, 0.42)))
	for c: Array in _spec.closets:
		_build_closet(c)
	for h: Dictionary in _spec.hatches:
		var lid := CylinderMesh.new()
		lid.top_radius = 0.62
		lid.bottom_radius = 0.7
		lid.height = 0.08
		lid.radial_segments = 20
		_part(_set, lid, Vector3(h.at[0], 0.04, h.at[1]), _lit(Color(0.35, 0.36, 0.4) if not _stuck(h) else Color(0.55, 0.3, 0.26)))
		_part(_set, _ring_mesh(0.72, 0.07), Vector3(h.at[0], 0.07, h.at[1]), _glow(HID))
	for d: Dictionary in _spec.doors:
		_box(_set, Vector3(1.5, 0.05, 1.0), Vector3(d.at[0], 0.03, d.at[1]), _glow(LIT.darkened(0.25)))
	if _spec.has("door_in_wall"):   # the door itself, dark in the lit wall
		_box(_set, Vector3(1.5, 2.3, 0.1), Vector3(0.3, 1.15, -5.0), _glow(DARK))
	if _spec.has("box") and not boxed:
		_lay_box(Vector3(_spec.box[0], 0, _spec.box[1]))
	if _spec.has("goal"):
		_part(_set, _ring_mesh(0.8, 0.14), Vector3(_spec.goal[0], 0.06, _spec.goal[1]), _glow(GOLD))
		_box(_set, Vector3(0.9, 0.6, 0.6), Vector3(_spec.goal[0] + 0.1, 0.3, _spec.goal[1]), _glow(GOLD))


func _build_closet(c: Array) -> void:
	var back := Vector3(c[0], 1.1, float(c[1]) - 0.25)
	_box(_set, Vector3(1.5, 2.2, 0.7), back, _lit(HOUSE.lightened(0.3)))
	for k in 6:
		_box(_set, Vector3(1.1, 0.1, 0.03), back + Vector3(0, 0.7 - k * 0.24, 0.36), _glow(DARK))
	_solids.append(Rect2(float(c[0]) - 0.75, float(c[1]) - 0.6, 1.5, 0.6))


func _lay_box(at: Vector3) -> void:
	_box_lies = _make_box()
	_box_lies.position = at
	_set.add_child(_box_lies)


func _stuck(h: Dictionary) -> bool:
	return h.stuck and not opened.has(level)


# --- Getting about ------------------------------------------------------------------------------------------------------------

## What Talk would do here: {what, say, ...}, or {}.
func beside() -> Dictionary:
	if in_cell:
		return {"what": "grate", "say": "lift the grating"} if _spec.has("grate") and _locked_in(pip_at) and _near(_spec.grate, 1.1) else {}
	if closet >= 0:
		return {"what": "out", "say": "step out"}
	for h: Dictionary in _spec.hatches:
		if _near(h.at, 1.1):
			return {"what": "hatch", "hatch": h, "say": "stuck from above" if _stuck(h) else "leave the box and climb in" if boxed else "climb through"}
	for i in (_spec.closets as Array).size():
		if _near([_spec.closets[i][0], float(_spec.closets[i][1]) + 0.5], 1.0):
			return {"what": "closet", "i": i, "say": "leave the box and hide" if boxed else "hide in the closet"}
	if boxed:
		return {"what": "unbox", "say": "get out of the box"}
	if _box_lies != null and _near([_box_lies.position.x, _box_lies.position.z], 1.2):
		return {"what": "box", "say": "get under the box"}
	return {}


func _near(p: Array, r: float) -> bool:
	return Vector2(pip_at.x - p[0], pip_at.z - p[1]).length() < r


func _use() -> void:
	if _aiming or _charging:
		return
	var it := beside()
	match String(it.get("what", "")):
		"out":
			closet = -1
			_play(preload("res://assets/audio/rooms/creak.ogg"), 1.2, -10.0)
		"closet":
			var c: Array = _spec.closets[it.i]
			if c[2] != "":
				_popup(c[2], Vector3(c[0], 2.6, c[1]), HID, 1.8)
				_play(preload("res://assets/audio/rooms/knock.ogg"), 0.9, -8.0)
				return
			if boxed:
				_drop_box()
			closet = it.i
			closet_uses += 1
			_play(preload("res://assets/audio/rooms/creak.ogg"), 1.0, -10.0)
		"hatch":
			var h: Dictionary = it.hatch
			if _stuck(h):
				_popup("It only opens from the other side.", over_pip(1.7), Color(0.9, 0.85, 0.8), 1.8)
				return
			if boxed:
				_drop_box()
			_clank()
			if h.has("frees"):
				opened[h.frees] = true
			_go(h.to, h.land, true)
		"box":
			_box_lies.queue_free()
			_box_lies = null
			boxed = true
			_still = 0.0
			_play(preload("res://assets/audio/pokes/rustle.ogg"), 1.0, -6.0)
		"unbox":
			_drop_box()
		"grate":
			_lift_grate()


## Out through the floor, if whoever is outside has their mind on something else. If not, they come in to see.
func _lift_grate() -> void:
	var g: Dictionary = guards[0]
	_play(preload("res://assets/audio/pokes/gong.ogg"), 1.7, -10.0, 0.0, 0.5)
	if g.state == "beat":
		_popup(OI_WORDS[_rng.randi() % OI_WORDS.size()], g.at + Vector3(0, 2.2, 0), WATCH.lightened(0.5), 1.8)
		noise(pip_at, INF, [], guards, "bells")
		return
	_popup("down the hole", over_pip(1.7), HID)
	_up()


func _talk() -> void:
	if _state == "won":   # another go starts knowing nothing
		opened.clear()
		box_looks = 0
		closet_uses = 0
		boxed = false
	super()


func _drop_box() -> void:
	boxed = false
	_lay_box(pip_at)
	_play(preload("res://assets/audio/pokes/rustle.ogg"), 1.2, -6.0)


func _clank() -> void:
	_play(preload("res://assets/audio/pokes/gong.ogg"), 1.7, -10.0, 0.0, 0.5)
	_popup("clank", pip_at + Vector3(0, 1.8, 0), GOLD)
	_shockwave(pip_at + Vector3(0, 0.12, 0), GOLD, CLANK, 0.4)
	_heard(noise(pip_at, CLANK, lights, guards, "bells"))


## Through a door or a lid to another place.
func _go(to: int, land: Array, by_lid: bool) -> void:
	_busy = true
	_charging = false
	_aiming = false
	var ghost := glimpsed == _room_glimpsed and to > level and not guards.is_empty()
	for g in _loot:   # through a door, what he has is his
		if g.held:
			loot_got["%d:%d" % [level, g.i]] = true
	await _fade(1.0)
	if _state == "leaving":
		return
	var gas := _meter.gas
	open_level(to)
	_meter.gas = gas
	pip_at = Vector3(land[0], 0, land[1])
	_was_at = pip_at
	_safe = 0.8
	_busy = false
	if by_lid:
		_clank()
	if ghost:
		_praise()


func open_level(n: int) -> void:
	closet = -1
	super(n)


func _cell_spec() -> Dictionary:
	return SneakRooms.CELL


func _caught() -> void:
	closet = -1
	boxed = false
	super()


# --- Being seen, or not -------------------------------------------------------------------------------------------------------

func _unseen(at: Vector3) -> bool:
	if _locked_in(at):
		return true
	if _ahead:
		return false
	return closet >= 0 or (boxed and _still > 0.15)


func dash_works(path: PackedVector2Array, most := GLIMPSE * 0.9, share := 0.95, stay := 0.4) -> bool:
	_ahead = true
	var works := super(path, most, share, stay)
	_ahead = false
	return works


func _can_move() -> bool:
	return closet < 0


func _pace_now() -> float:
	return super() * (0.45 if boxed else 1.0)


func _press_event(event: InputEvent) -> void:
	if closet >= 0 and (event.is_action_pressed(PEBBLE) or event.is_action_pressed("fart")):
		_popup("not in here", over_pip(1.7), HID)
		return
	if boxed and event.is_action_pressed(PEBBLE):
		_popup("no arms", over_pip(1.7), HID)
		return
	super(event)


func _release() -> void:
	super()
	if boxed and _fart_time < 0.01:   # a terrible idea
		boxed = false
		_popup("It got out.", over_pip(2.3), CARD.lightened(0.4), 2.0)
		var fly := _make_box()
		_set.add_child(fly)
		fly.position = pip_at
		var tw := fly.create_tween().set_parallel()
		tw.tween_property(fly, "position", pip_at + Vector3(_rng.randf_range(-2, 2), 9.0, -3.0), 0.7).set_ease(Tween.EASE_OUT)
		tw.tween_property(fly, "rotation", Vector3(5, 3, 4), 0.7)
		tw.chain().tween_callback(fly.queue_free)


func _touch_things() -> void:
	super()
	hidden = closet >= 0 or (boxed and _still > 0.15)
	for d: Dictionary in _spec.get("doors", []):
		if _near(d.at, 0.75):
			_go(d.to, d.land, false)
			return


func _step(delta: float) -> void:
	if _state == "playing" and not _busy:
		_still = _still + delta if pip_at.distance_to(_was_at) < 0.005 else 0.0
		_glance = maxf(0.0, _glance - delta)
	_was_at = pip_at
	super(delta)
	if _state == "playing" and not _busy:
		_wonder()


## Somebody who saw the box move comes to look at it, and those who have learnt open what he hides in.
func _wonder() -> void:
	if boxed and _still > 0.15 and seen > 0.2 and _glance <= 0.0:
		var who := _nearest()
		if not who.is_empty():
			_glance = 8.0
			box_looks += 1
			var from := Vector2(who.at.x - pip_at.x, who.at.z - pip_at.z)
			var one: Array[Dictionary] = [who]
			var stand := from.normalized() * 1.2
			noise(pip_at + Vector3(stand.x, 0, stand.y), INF, [], one, "box")
			_popup(BOX_WORDS[_rng.randi() % BOX_WORDS.size()], who.at + Vector3(0, 2.2, 0), WATCH.lightened(0.5), 1.8)
	for g in guards:
		if g.state != "look" or g.t < 1.0:
			continue
		var near: bool = (g.at as Vector3).distance_to(pip_at) < 2.6
		if near and boxed and g.what == "box" and box_looks >= BOX_WISE:
			_found(g, LIFT_WORDS)
			return
		if near and closet >= 0 and closet_uses >= CLOSET_WISE:
			_found(g, CLOSET_WORDS)
			return


func _nearest() -> Dictionary:
	var who := {}
	for g in guards:
		if (g.at as Vector3).distance_to(pip_at) <= SIGHT + 1.0 and (who.is_empty() or g.at.distance_to(pip_at) < who.at.distance_to(pip_at)):
			who = g
	return who


func _found(g: Dictionary, words: Array) -> void:
	_popup(words[_rng.randi() % words.size()], g.at + Vector3(0, 2.2, 0), WATCH.lightened(0.5), 1.8)
	_caught()


# --- What is seen -------------------------------------------------------------------------------------------------------------

func _show(delta: float) -> void:
	super(delta)
	if _over == null:
		return
	_over.visible = boxed and not _under_arm
	pip.visible = _under_arm or not (boxed or closet >= 0)
	var going := _still < 0.05
	_over.position = pip_at + Vector3(0, 0.12 + 0.05 * absf(sin(_clock * 14.0)) if going else 0.0, 0)
	_over.rotation = Vector3(0, pip_yaw, 0.04 * sin(_clock * 14.0) if going else 0.0)


func _draw_hud() -> void:
	if closet >= 0 and _state == "playing":   # out through the slats
		for k in 13:
			_hud.draw_rect(Rect2(-200, k * 90.0 - 20.0, SIZE.x + 400, 56.0), Color(0.05, 0.05, 0.08, 0.93))
	super()
	if _state == "playing" and not _busy and not _charging and not _aiming:
		var it := beside()
		if not it.is_empty():
			_draw_words("%s: %s" % [_button(&"talk"), it.say], on_screen(over_pip(2.5)), 34, GOLD)


# --- The autopilot ------------------------------------------------------------------------------------------------------------

func _stops() -> Array:
	return (_spec.get("bots", {}) as Dictionary).get(bot_way, [])


## In a closet it waits for a dash to its next stop that would work, then steps out.
func _bot(delta: float) -> Vector2:
	if _bot_path.is_empty() and not _charging and _bot_wait <= delta and _bot_i < _stops().size() and String(_stops()[_bot_i][0] if _stops()[_bot_i][0] is String else "") == "leave":
		var next: Array = _stops()[_bot_i + 1]
		if next[0] is String:   # out to do something: long enough to do it
			if dash_works(PackedVector2Array(), GLIMPSE * 0.6, 1.0, 1.8):
				_use()
				_bot_i += 1
			else:
				_bot_wait = 0.15
		else:
			var way := _way_to(next)
			if _can_dash(way):
				_use()
				_bot_i += 1
				_bot_wait = 0.0
			else:
				_bot_wait = 0.15
		return Vector2.ZERO
	return super(delta)


# --- Pictures -----------------------------------------------------------------------------------------------------------------

func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(2.0).timeout
	await _snap(dir, "card")
	_talk()
	for n in _levels().size():
		open_level(n)
		_safe = 9.0
		await get_tree().create_timer(0.8).timeout
		await _snap(dir, "place_%d" % n)
	open_level(SneakRooms.KITCHEN)
	pip_at = Vector3(-3.0, 0, -4.0)
	_use()
	await get_tree().create_timer(0.4).timeout
	await _snap(dir, "closet")
	_use()
	open_level(SneakRooms.KITCHEN)
	pip_at = Vector3(-6.6, 0, 1.9)
	boxed = true
	_box_lies.visible = false
	seen = 0.5
	guards[0].at = Vector3(-2.5, 0, 1.9)
	guards[0].yaw = -PI / 2
	await get_tree().create_timer(0.5).timeout
	await _snap(dir, "box")
	boxed = false
	open_level(SneakRooms.STUDY)
	_safe = 9.0
	pip_at = Vector3(-2.0, 0, -3.4)
	pip_yaw = PI / 2
	autopilot = true
	_start_aim()
	_aim = Vector2(4.5, -0.5)
	await get_tree().create_timer(0.3).timeout
	await _snap(dir, "aim")
	_aiming = false
	autopilot = false
	await _begin("cell:4")
	pip_at = Vector3(-2.4, 0, 1.7)
	_heard(noise(Vector3(6.5, 0, 0), PEBBLE_REACH, lights, guards, "pebble"))
	await get_tree().create_timer(1.6).timeout
	await _snap(dir, "cellar")
	get_tree().quit()
