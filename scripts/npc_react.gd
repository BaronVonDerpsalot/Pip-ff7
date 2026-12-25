class_name NpcReact
extends Node
## How the people of a 3D district react to Pip (docs/recipes/hello.md): his hellos, in three levels of cheek (THE-251), and his
## farts, which make anyone near go green and be sick. Added by the district (district_3d.gd), which hands it `_active_npcs` entries.
##
## A hello makes them jump, and then they may or may not answer. Answered, the next one is chirpy again (level 1); ignored,
## it gets cheekier (2), then insolent and insistent (3). Level 3 always gets through: they fall over, or something as
## daft, and say hello in the end. Whoever is reacting (`reacting` in their entry) is left alone by NpcWander,
## NpcRoutines, StallKeepers and NpcTurns until they are done. A fart cuts in on a hello: each new thing is another `turn` in their
## entry, and the one it cut off stops at its next `_still`. What happens on the floor, and the other ways of taking a fart: FartFolk.

signal replied(n: Dictionary)

const HELLO_RANGE := 3.8        ## metres (the shopkeepers' windows are the far ones)
const ANSWER_CHANCE := 0.5      ## at levels 1 and 2
const FALL_CHANCE := 0.65       ## at level 3; the rest do one of SHOCKS
const FALL := "knock_down"      ## flat on their back ("faint" only sits down)
const SHOCKS: Array[String] = ["jump", "stomp", "cast", "victory", "dance_swing", "dance_arms"]
const SHOCK_S := 2.6            ## a shock that goes on longer than this is cut short
const GREET_AGAIN_S := 90.0     ## someone with something to say is only greeted first when it's been this long
const GREET_S := 0.6            ## and how long that holds up the talk: at least this,
const GREET_MOST_S := 1.8       ## and at most this, when he has more to say
const FART_WORDS := 0.75        ## how often he owns up when somebody near has caught it
const SICK_RANGE := 5.0         ## metres from Pip's fart
const SICK_MAX := 6             ## the nearest few, so a full square doesn't stall the game
const FOES: Array[String] = ["murk", "grunt", "foreman", "general", "warden", "warrior"]

const ANSWERS := [
	"Hello!", "Oh! Hello, dear.", "Hello, hello.", "Evening! Morning! One of those.", "Hello yourself!", "Well, hello!",
	"Ooh, you made me jump. Hello!", "And a good hello to you.", "Hello, ears!", "Hello! Do I know you? I do now.",
	"Oh, it's you! Hello!", "Hello! Mind my foot.", "Hello, small one.", "Hello! I was miles away.",
	"Hello, love. Lovely shouting.", "Hello! I've got my mouth full.", "Hello! Sorry. Wrong way round. Hello!",
	"Hello! Is it me you want?", "Hello! That's a big voice.", "Hello! You again! Good!",
	"Hello! I thought you were a bird.", "Hello, hello. Who's died? Nobody? Good.",
	"Hello! I was hoping somebody would.", "Hello! I've been saving that one.", "Ooh, a hello! Hello!",
	"Hello, dear. You've got leaf on you.", "Hello! Say it again, I liked it.", "Hello! Nice ears. Both of them.",
	"Hello! I'd wave, but I am waving.", "Hello! What a morning. Is it morning?", "Hello! I nearly said it first.",
	"Hello, sunshine.", "Hello! Don't tell me your name, I'll lose it."
]
const IGNORES := [
	"...", "...", "Hm?", "(looks the other way)", "(pretends to be a post)", "(studies the sky)",
	"(is suddenly very busy)", "(looks behind, to see who you mean)", "(hums)", "(counts own fingers)",
	"(goes on tiptoe, for no reason)", "(shuts one eye)", "Was that the wind?", "(finds something in an ear)",
	"(reads own hand)", "Mm.", "(waits for it to stop)", "(admires a cobble)"
]
const AT_LAST := [
	"All right, all right! Hello!", "Ow. ...Hello.", "HELLO! There! Happy?", "I heard you the first time. Hello.",
	"My heart! ...Hello.", "Hello. Goodness me. Hello.", "Hello! HELLO! Hello. There's three.",
	"I was asleep standing up! Hello!", "You could wake a pond! Hello.",
	"Hello! My hat's gone! I haven't got a hat! Hello!", "All right! Hello! You win!",
	"Hello. I'll just stay down here a minute.", "Hello! They heard that in the next village!",
	"Hello! I've swallowed something. Hello.", "Yes! Hello! What a set of lungs!", "Hello. I'd like to sit down now."
]
const GASPS := ["Waaah!", "Eek!", "Gaaah!", "Aaagh!"]
const SICK_WORDS := [
	"Oh no. Oh n-", "What IS that?", "I don't feel...", "My eyes!", "Not again.", "Is that... HRRK.", "Is it a drain?",
	"Who did- oh no.", "It's in my MOUTH.", "I can hear it.", "Tell my wife I-", "It's got a taste!",
	"Open a window! We're outside!", "Oh, that's ripe.", "My knees have gone.", "What did you EAT?"
]

var folk := FartFolk.new()
var rng := RandomNumberGenerator.new()
## Off in the probes that press Talk and expect the conversation there and then.
var greets := true
var hellos := 0
var sick := 0
var _host: Node3D
var _pip_label: Label3D
var _labels: Array[Label3D] = []
var _babble: Babble
var _fart_quiet := 0.0
var _fart_no := 0
var _caught_at := -10000   # when a fart last made somebody sick


func setup(host: Node3D) -> void:
	name = "NpcReact"
	_host = host
	rng.randomize()
	_babble = Babble.new()
	add_child(_babble)
	folk.setup(self, host)
	add_child(folk)


## Their body in the world, or null for a thing to read, an enemy, and anyone who isn't there just now.
static func body_of(n: Dictionary) -> Node3D:
	if n.has("inside") or n.has("away") or n.has("group_away"):
		return null
	for key: String in ["swirl_node", "body", "node"]:
		var v: Variant = n.get(key)
		if v != null and is_instance_valid(v) and (v as Node3D).is_visible_in_tree():
			var kind := (v as KitCreature).creature if v is KitCreature else (v as Node3D).scene_file_path.get_file()
			return null if FOES.any(func(f: String) -> bool: return kind.begins_with(f)) or kind.begins_with("wheelbarrow") else v as Node3D
	return null


## Says hello to the nearest one. False when nobody is near enough (or they are still busy with the last one).
func hello_near(pip: Vector2) -> bool:
	var best: Dictionary = {}
	var bd := HELLO_RANGE
	for n: Dictionary in _host.get("_active_npcs"):
		var d := pip.distance_to(Vector2(n["pos"].x, n["pos"].z)) + (1.2 if n.has("stays") else 0.0)   # anybody on their feet first
		if d < bd and body_of(n) != null:
			bd = d
			best = n
	if FartFolk.is_down(best):
		return folk.greeted(best)
	if best.is_empty() or best.has("reacting"):
		return false
	hello(best)
	return true


## One hello, start to finish.
func hello(n: Dictionary) -> void:
	var level := int(n.get("hello", 1))
	var body := body_of(n)
	if body == null or n.has("reacting"):
		return
	var turn := _begin(n, "hello")
	n["greeted"] = Time.get_ticks_msec()
	hellos += 1
	var secs := _say_hello(n, level)
	await _wait(0.35)
	if not _still(n, body, turn):
		return
	_face_pip(body)
	if level < 3:
		await _startle(body)
		await _wait(secs - 1.2)   # let him finish
		if not _still(n, body, turn):
			return
		if rng.randf() < ANSWER_CHANCE:
			await _answer(n, body, ANSWERS, turn)
		else:
			n["hello"] = level + 1
			_label(body, _one(IGNORES), 1.1)
			await _wait(1.3)
	else:
		_label(body, _one(GASPS), 1.2, 1.4)
		if not await _shock(n, body, turn):
			return
		await _answer(n, body, AT_LAST, turn)
		if _still(n, body, turn):
			_over_pip(PipVoice.say_for(self, "answered"))
	_done(n, body, turn)


## Someone with something to say gets a hello first, then the talk opens. How long to wait for that, in seconds.
func greet(n: Dictionary) -> float:
	var body := body_of(n)
	if not greets or body == null or n.has("reacting") or Time.get_ticks_msec() - int(n.get("greeted", -1000000)) < GREET_AGAIN_S * 1000.0:
		return 0.0
	n["greeted"] = Time.get_ticks_msec()
	hellos += 1
	var secs := _say_hello(n, 1)
	_greeted(n, body)
	return clampf(secs, GREET_S, GREET_MOST_S)


func _greeted(n: Dictionary, body: Node3D) -> void:
	var turn := _begin(n, "hello")
	await _wait(0.2)
	if _still(n, body, turn):
		_face_pip(body)
		await _startle(body)
	_done(n, body, turn)


## Which hellos suit them (the `when`s in PipVoice.LINES).
func suits(n: Dictionary, body: Node3D) -> Array[String]:
	var out: Array[String] = []
	var id := String(n.get("story", ""))
	if id != "" and GameState.get_npc_flag(id, "met") == true:   # he knows their name now
		out.append("id:" + id)
	if n.has("greeted_before"):
		out.append("again")
	if n.has("stall"):
		out.append("shop")
	if not (n.get("party", []) as Array).is_empty():
		out.append("group")
	var kind := _kind(body)
	for k: String in ["frog", "squirrel", "goose"]:
		if kind.begins_with(k):
			out.append(k)
	return out


## Says it and shows it. How long it takes, in seconds.
func _say_hello(n: Dictionary, level: int) -> float:
	var pip: Node3D = _host.get("_pip")
	var to: Vector3 = n["pos"] - pip.position
	pip.rotation.y = atan2(to.x, to.z)
	var said := PipVoice.hello(self, level, suits(n, body_of(n)))
	n["greeted_before"] = true
	PipFace.say_aloud(0.5 + 0.35 * level, &"happy", true)
	_over_pip(said, 1.1 + 0.2 * level, 0.9 + 0.3 * level)
	return float(said.get("secs", 0.0))


## The words of what he has just said (PipVoice.say_for), over his head for as long as he says it.
func _over_pip(said: Dictionary, secs := 1.1, size := 1.1) -> void:
	if said.is_empty():
		return
	if _pip_label == null or not is_instance_valid(_pip_label):
		_pip_label = _make_label()
	_show_label(_pip_label, _host.get("_pip"), PipVoice.shown(said["say"]), maxf(secs, float(said["secs"]) + 0.2), size, 1.45)


## What he has to say about a fart: `when` is "fart", "fart_big" or "fart_near". Not over himself, and not every time.
func fart_words(when: String, chance: float, rest: float) -> void:
	var at := Time.get_ticks_msec() / 1000.0
	if at < _fart_quiet or PipVoice.talking() or rng.randf() >= chance:
		return
	_fart_quiet = at + rest
	_over_pip(PipVoice.say_for(self, when, -2.0))


## A start: up on their toes and down again, with the shared clips' flinch where they can.
func _startle(body: Node3D) -> void:
	_clip(body, "hit")
	var y := body.position.y
	var tw := body.create_tween()
	tw.tween_property(body, "position:y", y + 0.24, 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(body, "position:y", y, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await _wait(0.85)


func _answer(n: Dictionary, body: Node3D, from: Array, turn: int) -> void:
	n["hello"] = 1
	var line := _one(from)
	if _pip_label != null and is_instance_valid(_pip_label):
		_pip_label.hide()   # theirs now, so the two don't run into each other
	_label(body, line, 2.0)
	_babble.say(_voice(body), line)
	var takes := _clip(body, "wave")
	await _wait(clampf(takes, 1.4, 2.4))
	if _still(n, body, turn):
		replied.emit(n)


## Level 3: over they go and up they get, or something else nobody saw coming. False when they aren't going to say hello after
## it: something else has them by now, or Pip farted on them while they were down.
func _shock(n: Dictionary, body: Node3D, turn: int) -> bool:
	if rng.randf() < FALL_CHANCE or not _is_biped(body):
		return await folk.fall(n, body, turn)
	await _wait(minf(_clip(body, _one(SHOCKS)), SHOCK_S))
	return _still(n, body, turn)


## Leans a body with no bones over (radians, back is negative) and stands it up again.
func _tip(body: Node3D, by: float, over: float, held: float) -> void:
	await lean(body, by, over)
	await _wait(held)
	if is_instance_valid(body):
		await lean(body, 0.0, 0.4)


## Leans the whole of them to `by` from upright, over any lean they were in the middle of.
func lean(body: Node3D, by: float, over: float) -> void:
	if not body.has_meta(&"upright"):
		body.set_meta(&"upright", body.rotation.x)
	if body.has_meta(&"lean") and (body.get_meta(&"lean") as Tween).is_valid():
		(body.get_meta(&"lean") as Tween).kill()
	var tw := body.create_tween()
	body.set_meta(&"lean", tw)
	tw.tween_property(body, "rotation:x", float(body.get_meta(&"upright")) + by, over).set_ease(Tween.EASE_OUT) \
			.set_trans(Tween.TRANS_QUAD if by == 0.0 else Tween.TRANS_BACK)
	await _wait(over)


# --- Farts -------------------------------------------------------------------------------------------------------------

## Pip has let one off at `at`: the nearest few people take it one way or another, nearest first, and mostly they go green and are
## sick. Anybody lying down gets it full in the face. The swirl-eyed, whom it wakes instead, are spared this one.
func fart(at: Vector2, waking: Array[String] = [], size := 1.0) -> void:
	var near: Array = []
	var down: Array = []
	for n: Dictionary in _host.get("_active_npcs"):
		if waking.has(String(n.get("story", ""))) or n.has("waking") or (n.has("reacting") and not n.has("at_it")):
			continue   # (the clock has them dancing)
		var body := body_of(n)
		if body == null or (n.has("swirl_node") and GameState.get_npc_flag(n["story"], "woken") != true):
			continue
		var party: Array = n.get("party", [])
		if (not party.is_empty() or n.has("swirl_node")) and n.has("reacting") and not FartFolk.is_down(n):
			continue   # they do everything together, so they finish it first
		for b: Variant in [body] + party:
			if is_instance_valid(b):
				var p := (b as Node3D).global_position
				var d := at.distance_to(Vector2(p.x, p.z))
				if d <= SICK_RANGE * size:
					(down if FartFolk.is_down(n) else near).append([d, n, b])
	var by_distance := func(a: Array, b: Array) -> bool: return a[0] < b[0]
	near.sort_custom(by_distance)
	down.sort_custom(by_distance)
	var lot := mini(near.size(), roundi(SICK_MAX * minf(size, 1.5)))
	if lot > 0 or not down.is_empty():   # once they've had a moment to take it in
		_caught_at = Time.get_ticks_msec()
		create_tween().tween_callback(fart_words.bind("fart_near", FART_WORDS, 6.0)).set_delay(1.2)   # goes with the town if he leaves it first
	folk.lying_near(down)
	_fart_no += 1
	for i in lot:
		var one: Array = near[i]
		var speaks := i == 0 or (i == lot - 1 and lot > 2)   # one or two of them: a whole crowd's words land on top of each other
		folk.takes_it(one[1], one[2], _fart_no, speaks and (down.is_empty() or i > 0), 0.15 + float(one[0]) * 0.14 + rng.randf_range(0.0, 0.25), size)


## Green, and back up it comes. `words` is what they say first, "" for nothing.
func be_sick(n: Dictionary, body: Node3D, turn: int, words: String) -> void:
	sick += 1
	NpcSick.start(body, _tall(body), not n.has("stall"))   # a keeper is behind a counter
	if words != "":
		_label(body, words, 1.1)
	if _clip(body, "sick") <= 0.0:
		for h in SickClip.HEAVES:
			await _tip(body, 0.55, 0.3, 0.1)
			if not _still(n, body, turn):
				return
		await _wait(0.6)
	else:
		await _wait(SickClip.LENGTH)
	_done(n, body, turn)


# --- The small parts ---------------------------------------------------------------------------------------------------

func _wait(s: float) -> void:
	await get_tree().create_timer(maxf(s, 0.01)).timeout


## They are at something now (`what`), and whatever they were at is off.
func _begin(n: Dictionary, what: String) -> int:
	n["reacting"] = true
	n["at_it"] = what
	n["turn"] = int(n.get("turn", 0)) + 1
	return n["turn"]


## Whether they are still here and still at it. Their square may have been put away meanwhile, or something else have come over them.
func _still(n: Dictionary, body: Variant, turn: int) -> bool:
	if int(n.get("turn", 0)) != turn:
		return false
	if is_instance_valid(body) and (body as Node3D).is_inside_tree() and (body as Node3D).is_visible_in_tree():
		return true
	for key: String in ["reacting", "at_it", "floor"]:
		n.erase(key)
	return false


func _done(n: Dictionary, body: Variant, turn: int) -> void:
	if int(n.get("turn", 0)) != turn:
		return
	n.erase("reacting")
	n.erase("at_it")
	if not is_instance_valid(body):
		return
	if body is KitCreature:
		(body as KitCreature).play_clip("")
		if n.get("dancing", false):
			(_host.get("visitor_groups") as VisitorGroups)._dance(n, true)
		return
	var anim := _anim(body)
	if anim != null:
		SharedClips.stop_act(anim)


## Plays a shared clip on them once. How long it takes, 0.0 when this body can't.
func _clip(body: Node3D, clip: String, backwards := false) -> float:
	if body is KitCreature:
		var kc := body as KitCreature
		if not kc.can_dance():
			return 0.0
		kc.play_clip(clip, -1.0 if backwards else 1.0, -1.0 if backwards else 0.0)
		return kc.clip_length()
	var anim := _anim(body)
	if anim == null:
		return 0.0
	anim.speed_scale = 1.0   # the heaves keep time with NpcSick
	return SharedClips.act(anim, clip, backwards)


func _is_biped(body: Node3D) -> bool:
	if body is KitCreature:
		return (body as KitCreature).can_dance()
	var anim := _anim(body)
	return anim != null and SharedClips.ensure(body, anim, "hit") != ""


static func _anim(body: Node3D) -> AnimationPlayer:
	return body.find_child("AnimationPlayer", true, false) as AnimationPlayer


## How tall they stand in metres. The district notes it when it places a baked creature.
static func _tall(body: Node3D) -> float:
	if body is KitCreature:
		return (body as KitCreature).height * body.scale.y
	return float(body.get_meta("tall", 1.2))


## True just after one that somebody near has caught: what he says then is for them.
func just_caught() -> bool:
	return Time.get_ticks_msec() - _caught_at < 2000


static func _kind(body: Node3D) -> String:
	return (body as KitCreature).creature if body is KitCreature else body.scene_file_path.get_file()


func _voice(body: Node3D) -> String:
	var kind := _kind(body)
	return "squirrel" if kind.begins_with("squirrel") else "villager"


func _face_pip(body: Node3D) -> void:
	var pip: Node3D = _host.get("_pip")
	var to := pip.position - body.position
	var yaw := body.rotation.y + angle_difference(body.rotation.y, atan2(to.x, to.z))
	body.create_tween().tween_property(body, "rotation:y", yaw, 0.18)


func _one(from: Array) -> String:
	return String(from[rng.randi() % from.size()])


func _label(body: Node3D, text: String, secs: float, size := 1.0, up := 0.0) -> void:
	var l: Label3D = null
	for old in _labels:
		if old.visible and is_same(old.get_meta(&"who"), body.get_instance_id()):   # they haven't finished their last words: these are instead
			l = old
			break
		if not old.visible:
			l = old
	if l == null:
		l = _make_label()
		_labels.append(l)
	l.set_meta(&"who", body.get_instance_id())
	_show_label(l, body, text, secs, size, up if up > 0.0 else _tall(body) + 0.55)


func _show_label(l: Label3D, over: Node3D, text: String, secs: float, size: float, up: float) -> void:
	l.text = text
	l.visible = true
	l.global_position = Vector3(over.global_position.x, over.global_position.y + up, over.global_position.z)
	if l.has_meta("tw") and (l.get_meta("tw") as Tween).is_valid():
		(l.get_meta("tw") as Tween).kill()
	l.scale = Vector3.ONE * size * 0.4
	var tw := l.create_tween()
	l.set_meta("tw", tw)
	tw.tween_property(l, "scale", Vector3.ONE * size, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(secs)
	tw.tween_callback(l.hide)


func _make_label() -> Label3D:
	var l := Label3D.new()
	l.font_size = 40
	l.pixel_size = 0.0056
	l.width = 480.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 12
	l.outline_modulate = Color("2a1a10")
	l.modulate = Color("fff6d8")
	l.visible = false
	l.add_to_group(&"speech")
	_host.add_child(l)
	return l
