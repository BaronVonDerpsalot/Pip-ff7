class_name InTrouble
extends Node3D
## People in trouble (THE-383, docs/recipes/in-trouble.md), any number in a town, one shouting at a time. As Pip gets near he hears them, with the words in a bubble at the edge of
## the screen on their side; then he sees them, waving a big red spotted handkerchief; close up a green handkerchief hangs over them. Walk past
## and they give up after a couple of shouts, until next time. Once they are helped they wear the handkerchief round their neck.
## A town adds one with `add`, and says how to tell whether Pip has asked and helped: nothing is kept here.

const HEARD_FROM := 26.0     ## metres: further than he can see, so the shout comes first
const LOUD := 9.0            ## and full volume from here
const MARK_FROM := 10.0
const OVER_MARK := 3.0        ## metres over their feet: the words go above the mark, not across it
const GONE := 34.0           ## out of here they have a fresh go when he comes back, and if he had asked, it goes on his list
const SHOUTS := 2
const SHOUT_SECS := 2.6
const GAP := 1.8
const CLOTH := 0.72          ## a side of the handkerchief, in metres, on somebody one metre tall
const WAVE_SPEED := 7.5
const BUS := &"CallOut"
const INK := Color("4a3520")

var folk: TownFolk
var people: Array[Dictionary] = []   ## {id, lines, asked, helped, quest, at (next shout), left (shouts before giving up), cloth, worn}
var caller := {}                     ## whoever is shouting
var _t := 0.0
var _babble := Babble.new()
var _pan := AudioEffectPanner.new()
var _bus := -1
var _bubble := Bubble.new()


## The words, with a tail towards whoever said them.
class Bubble extends PanelContainer:
	var tip := Vector2.ZERO          ## where the tail points, on the screen
	var words := Label.new()

	func _init() -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("fff6d8")
		box.border_color = INK
		box.set_border_width_all(3)
		box.set_corner_radius_all(18)
		box.set_content_margin_all(14)
		box.content_margin_left = 22
		box.content_margin_right = 22
		add_theme_stylebox_override("panel", box)
		words.add_theme_font_size_override("font_size", 30)
		words.add_theme_color_override("font_color", INK)
		add_child(words)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func _draw() -> void:
		var to := tip - position
		var root := to.clamp(Vector2(34, 0), Vector2(size.x - 34, size.y))
		if to.x < 0.0 or to.x > size.x:   # out of a side
			root = Vector2(clampf(to.x, 2.0, size.x - 2.0), clampf(to.y, 24.0, size.y - 24.0))
		else:
			root.y = 2.0 if to.y < size.y * 0.5 else size.y - 2.0
		var way := (to - root).limit_length(26.0)
		if way.length() < 6.0:
			return
		var side := way.normalized().orthogonal() * 11.0
		draw_colored_polygon(PackedVector2Array([root - side, root + way, root + side]), Color("fff6d8"))
		draw_polyline(PackedVector2Array([root - side, root + way, root + side]), INK, 3.0, true)


func _init(for_folk: TownFolk) -> void:
	folk = for_folk
	name = "InTrouble"


func _ready() -> void:
	_babble.rank = SoundMix.Rank.CALL
	add_child(_babble)
	_bus = AudioServer.get_bus_index(BUS)
	if _bus < 0:   # a bus of its own, so that it comes from their side
		_bus = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(_bus, BUS)
		AudioServer.set_bus_send(_bus, GameSettings.bus("Voice"))
		AudioServer.add_bus_effect(_bus, _pan)
	else:
		_pan = AudioServer.get_bus_effect(_bus, 0)
	for p in _babble._players:
		p.bus = BUS
	var layer := CanvasLayer.new()
	layer.layer = 12
	add_child(layer)
	layer.add_child(_bubble)


## Somebody in the town (`who`, from `person`) is in trouble. `lines`: the conversation their shouts are in. `asked` and `helped` say how far Pip has got.
## `quest`: goes on his list if he has asked and walks off without helping; "" for one that never does. `waves`: with a handkerchief.
func add(who: String, lines: String, asked: Callable, helped: Callable, quest := "", waves := true) -> void:
	var words := PackedStringArray()
	var speaker := ""
	for l in DialogueBox.load_conversation(lines, folk.file_of(lines)):
		words.append(l["text"])
		speaker = l["speaker"]
	people.append({"id": who, "words": words, "speaker": speaker, "asked": asked, "helped": helped, "quest": quest, "waves": waves, "at": 0, "left": SHOUTS})
	look()


## They are nobody's worry after all: the story has been started again.
func drop(who: String) -> void:
	for p in people.filter(func(q: Dictionary) -> bool: return q["id"] == who):
		for piece: Node3D in p.get("worn", []):
			piece.queue_free()
		if p.has("cloth"):
			(p["cloth"] as Node3D).queue_free()
		people.erase(p)
	if caller.get("id", "") == who:
		_babble.stop()
		_bubble.visible = false
		caller = {}


## Does `who` still need help?
func needs(who: String) -> bool:
	return people.any(func(p: Dictionary) -> bool: return p["id"] == who and not p["helped"].call())


## Handkerchiefs where they belong: in the hand, or round the neck.
func look() -> void:
	for p in people:
		var n := folk.who(p["id"])
		if n.is_empty():
			continue
		var body: KitCreature = n["body"]
		var helped: bool = p["helped"].call()
		if helped and not p.has("worn"):
			p["worn"] = KitOutfit.wear(body, "neckerchief")
		elif not helped and p.has("worn"):   # the story has been started again
			for piece: Node3D in p["worn"]:
				piece.queue_free()
			p.erase("worn")
		if not helped and p["waves"] and not p.has("cloth"):
			p["cloth"] = _make_cloth(body.height * float(body.scale.x))
			p["hand"] = Vector3.INF
			p["fly"] = Vector3.UP
		elif helped and p.has("cloth"):
			(p["cloth"] as Node3D).queue_free()
			p.erase("cloth")


## Marks for the ones he is close enough to: as DivideQuest.targets().
func marks(pip: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in people:
		var n := folk.who(p["id"])
		if n.is_empty() or p["helped"].call() or (n["body"] as Node3D).position.distance_to(pip) > MARK_FROM:
			continue
		out.append({"at": (n["body"] as Node3D).position, "id": p["id"], "quest": p["quest"], "kind": "trouble"})
	return out


func _process(delta: float) -> void:
	look()
	var pip := folk._pip.global_position
	var free := not (folk.talking or folk.away or folk.quick or not folk.is_visible_in_tree() or bool(folk.town.get("held")) or bool(folk.town.get("asleep")))
	var best := {}
	var bd := HEARD_FROM
	for p in people:
		_wave(p, delta)
		var n := folk.who(p["id"])
		if n.is_empty() or p["helped"].call():
			continue
		var off := (n["body"] as Node3D).global_position.distance_to(pip)
		if off > GONE:
			p["left"] = SHOUTS
			if p["quest"] != "" and p["asked"].call() and folk.visible and not folk.quick:
				QuestLog.start(p["quest"])
		if folk.talking and n.has("faces"):
			p["left"] = 0   # he has heard all about it
		if off < bd and int(p["left"]) > 0:
			bd = off
			best = p
	if caller.is_empty() and free and not best.is_empty() and not SoundMix.wanted() and not get_tree().paused:
		_shout(best)
	if caller.is_empty():
		return
	_t += delta
	var c := folk.who(caller["id"])
	if not free or c.is_empty() or caller["helped"].call() or (c["body"] as Node3D).global_position.distance_to(pip) > GONE:
		_babble.stop()
		_bubble.visible = false
		caller = {}
		return
	var secs := maxf(SHOUT_SECS, RoadChat.reading_time(_bubble.words.text))
	_bubble.visible = _t < secs
	var at := (c["body"] as Node3D).global_position
	_place(at + Vector3.UP * (NpcReact._tall(c["body"]) + 0.55 if at.distance_to(pip) > MARK_FROM else OVER_MARK), pip)
	if _t > secs + GAP:   # the next one, or somebody else's turn
		caller = {}


func _shout(p: Dictionary) -> void:
	var words: PackedStringArray = p["words"]
	caller = p
	_t = 0.0
	_bubble.words.text = words[int(p["at"]) % words.size()]
	_bubble.reset_size()
	p["at"] = int(p["at"]) + 1
	p["left"] = int(p["left"]) - 1
	_babble.say(p["speaker"], _bubble.words.text)


## Over their head, or at the edge of the screen on their side, clear of the map and the words along the bottom.
func _place(head: Vector3, pip: Vector3) -> void:
	var cam := folk.town.get("cam") as Camera3D
	if cam == null or not cam.is_inside_tree():
		return
	var screen := _bubble.get_viewport_rect().size
	var seen := cam.global_transform.affine_inverse() * head
	var at := cam.unproject_position(head) if seen.z < -0.1 else screen * 0.5 + Vector2(seen.x, absf(seen.y) + absf(seen.z)).normalized() * screen.length()
	var in_view := cam.is_position_in_frustum(head)
	var size := _bubble.size
	var room := Rect2(Vector2(36, 90), screen - Vector2(72, 260))
	var spot := at - Vector2(size.x * 0.5, size.y + 26.0) if in_view else at - size * 0.5
	spot = spot.clamp(room.position, room.end - size)
	var map := Rect2(screen.x - 350.0, 0, 350, 560)   # the map and the strip under it
	if map.intersects(Rect2(spot, size)):
		spot.x = map.position.x - size.x - 12.0
	_bubble.position = spot
	_bubble.tip = at
	_bubble.queue_redraw()
	var off := head.distance_to(pip)
	_pan.pan = clampf(seen.x / maxf(off, 4.0), -1.0, 1.0) * 0.8
	AudioServer.set_bus_volume_db(_bus, lerpf(0.0, -12.0, clampf((off - LOUD) / (HEARD_FROM - LOUD), 0.0, 1.0)))


# --- The handkerchief --------------------------------------------------------------------------------------------------------------------

## A square held by one corner: it lies along +x from the hand, its middle line on the x axis.
func _make_cloth(tall: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 8
	var side := CLOTH * tall
	for i in N:
		for j in N:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var uv := Vector2(i + c.x, j + c.y) / N
				st.set_uv(uv)
				st.set_normal(Vector3.BACK)
				st.add_vertex(Vector3(uv.x + uv.y, uv.x - uv.y, 0) * side * 0.7071)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/towns/hanky.gdshader")
	m.set_shader_parameter("flap", side * 0.22)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.0
	add_child(mi)
	return mi


## It streams out behind the hand that waves it.
func _wave(p: Dictionary, delta: float) -> void:
	if not p.has("cloth"):
		return
	var n := folk.who(p["id"])
	var body: KitCreature = n["body"]
	var mi: MeshInstance3D = p["cloth"]
	mi.visible = body.is_visible_in_tree()
	var skel := body._skeleton
	var bone := skel.find_bone("RightHand") if skel != null else -1
	if not mi.visible or bone < 0:
		return
	p["up"] = move_toward(p.get("up", 1.0), 0.0 if n.has("faces") else 1.0, delta * 2.5)   # it comes down while they talk to him
	_arm_up(skel, p["up"])
	var hand := skel.global_transform * skel.get_bone_global_pose(bone).origin
	var was: Vector3 = p["hand"]
	p["hand"] = hand
	if was == Vector3.INF or delta <= 0.0:
		was = hand
	var blown := Vector3(0.35, 0.25, 0.1) - (hand - was) / maxf(delta, 0.001) * 0.9
	var fly: Vector3 = (p["fly"] as Vector3).lerp(blown.normalized(), 1.0 - exp(-9.0 * delta)).normalized()
	p["fly"] = fly
	var cam := folk.town.get("cam") as Camera3D
	var to_eye := (cam.global_position - hand).normalized() if cam != null else Vector3.BACK
	var up := to_eye.cross(fly)
	if up.length() < 0.05:
		return
	up = up.normalized()
	mi.global_transform = Transform3D(Basis(fly, up, fly.cross(up)), hand)


## Whatever the clip has the arm doing, it is up over their head, going from side to side. None of the bought waves goes high enough to be seen from the road.
func _arm_up(skel: Skeleton3D, much: float) -> void:
	if much <= 0.0:
		return
	var swing := sin(Time.get_ticks_msec() * 0.001 * WAVE_SPEED)
	for part: Array in [["RightArm", "RightForeArm", Vector3(-0.85 + 0.12 * swing, 0.7, 0.3)], ["RightForeArm", "RightHand", Vector3(0.65 * swing - 0.4, 1.0, 0.3)]]:
		var bone := skel.find_bone(part[0])
		var next := skel.find_bone(part[1])
		if bone < 0 or next < 0:
			return
		var pose := skel.get_bone_global_pose(bone)
		var along := (pose.basis * skel.get_bone_pose_position(next)).normalized()
		var turned := Basis(Quaternion.IDENTITY.slerp(Quaternion(along, (part[2] as Vector3).normalized()), much)) * pose.basis
		var above := skel.get_bone_global_pose(skel.get_bone_parent(bone)).basis
		skel.set_bone_pose_rotation(bone, (above.inverse() * turned).get_rotation_quaternion())


# --- Checking it -------------------------------------------------------------------------------------------------------------------------

## Somebody new in trouble beside Posy, and Pip walking past, coming back, asking, walking off and helping. `ok`: (good, what).
func check(ok: Callable) -> void:
	var pip := folk.town.get("pip") as TownWalker
	var posy := folk.who("posy")
	var home: Vector3 = posy["pos"]
	var away := Vector3(home.x + 90.0, pip.position.y, home.z)
	var both := {"asked": false, "helped": false}
	people = people.filter(func(p: Dictionary) -> bool: return p["id"] == "posy")
	folk.heard.erase("posy_stuck")
	folk.heard.erase("posy_out")
	(folk.get("posy") as PosyCart).stand()
	add("cuthbert", "posy_shouts", func() -> bool: return both["asked"], func() -> bool: return both["helped"])
	var c: Node3D = folk.who("cuthbert")["body"]
	var was := c.position
	var go := func(at: Vector3, secs: float) -> Dictionary:   # who shouted, in order, while he stood there
		pip.position = at
		var said: Array[String] = []
		var last := {}
		for i in int(secs * 60.0):
			await get_tree().process_frame
			if not caller.is_empty() and (last.is_empty() or _t < 0.02):
				said.append(caller["id"])
			last = caller
		return {"said": said}
	folk.quick = false
	await go.call(away, 1.0)
	c.position = home + Vector3(6, 0, 0)
	var one: Dictionary = await go.call(home + Vector3(12, 0, 0), 26.0)
	ok.call(one["said"].count("posy") == SHOUTS and one["said"].count("cuthbert") == SHOUTS, "each of two shouts %d times, one at a time, and gives up: %s" % [SHOUTS, one["said"]])
	ok.call(marks(away).is_empty() and marks(home).any(func(m: Dictionary) -> bool: return m["id"] == "posy") and marks(c.position).any(func(m: Dictionary) -> bool: return m["id"] == "cuthbert"), "the green mark is only there close up")
	ok.call(needs("posy") and not people[0].has("worn") and people[0].has("cloth"), "she has it in her hand")
	c.position = was
	await go.call(away, 1.0)
	ok.call(not QuestLog.is_active("divide_posy"), "nobody goes on the list who hasn't been asked")
	var two: Dictionary = await go.call(home + Vector3(12, 0, 0), 5.0)
	ok.call(two["said"].has("posy"), "she shouts again the next time he comes by")
	folk.heard["posy_stuck"] = 1
	await go.call(away, 1.0)
	ok.call(QuestLog.is_active("divide_posy"), "asked and left, she goes on the list")
	folk.heard["posy_out"] = 1
	(folk.get("posy") as PosyCart).stand()
	await go.call(home + Vector3(3, 0, 0), 5.0)
	ok.call(caller.is_empty() and marks(home).size() == 0 and people[0].has("worn") and not people[0].has("cloth"), "helped, she is quiet and wears it round her neck")
	people.pop_back()
	folk.quick = true
