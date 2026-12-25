class_name WishingWell
extends Node3D
## The wells answer back (THE-308). Pip shouts HELLO down one and gets an echo; the echo turns out to have opinions, a break and
## thirty years of other people's spoons. It is all one well: there are just a lot of holes in it, so it goes on with the
## conversation at whichever one he tries next. If he farts beside one it answers that too, lower, and the third time it means it.
## Words: lines/wells.txt. Every "well" of the new models (NewModels.EXTRAS) gets one of these from the district (`_extra`).
## Flags: `well_talks` is how far the conversation has got, `well_last` where it last was, `well_farted` once the spout has paid out.

const PREFIX := "well:"
const FILE := "res://lines/wells.txt"
const TALKS := 5
const AFTERS := 3
const SPOONS := 4                 ## the talk about the spoon
const HEARS := 5.0                ## metres from which it hears a fart
const RIM := 0.95                 ## metres up to the water's edge
const PEBBLES := 30
const ECHO_S := 0.85
const REPLIES: Array[String] = ["...pffrrt.", "...Pardon?", "I'VE BEEN SAVING THAT."]
const PITCHES: Array[float] = [0.8, 0.6, 0.42]

static var _answers := 0          ## farts it has answered, wherever: it is all one well

var id := ""
var _host: Node3D
var _farts := 0
var _label: Label3D
var _voice := AudioStreamPlayer3D.new()
var busy := false


## What the well says next, and notes that it has.
static func conversation(well: String) -> String:
	var meet := GagMeets.take("well")
	if meet != "":
		return meet
	var n := int(GameState.get_flag("well_talks", 0))
	var last := String(GameState.get_flag("well_last", ""))
	GameState.set_flag("well_last", well)
	# the third talk is the one about its being the other well, so it waits until this one is
	if n == 2 and last == well:
		return "well_wait"
	if n == SPOONS - 1:
		return "well_spoon"      # counted once a spoon has been handed over (`answered`)
	if n < TALKS:
		GameState.set_flag("well_talks", n + 1)
		return "well_%d" % (n + 1)
	var turn := int(GameState.get_flag("well_afters", 0))
	GameState.set_flag("well_afters", turn + 1)
	return "well_after_%d" % (turn % AFTERS + 1)


## Which spoon Pip said was his.
static func answered(choice: String) -> void:
	if choice != "well_spoon_honest" and choice != "well_spoon_gold" and choice != "well_spoon_silver":
		return
	GameState.set_flag("well_talks", SPOONS)
	Inventory.ensure_started()
	GameState.add_item("golden_spoon" if choice == "well_spoon_honest" else "wooden_spoon")


static func attach(host: Node3D, square: String, at: Vector3, yaw: float) -> WishingWell:
	var w := WishingWell.new()
	w.id = PREFIX + square
	w._host = host
	w.position = at
	w.rotation.y = yaw
	host.add_child(w)
	return w


func _ready() -> void:
	name = "WishingWell"
	_label = Label3D.new()
	_label.add_to_group(&"speech")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 64
	_label.pixel_size = 0.006
	_label.outline_size = 18
	_label.modulate = Color("cfeaf2")
	_label.outline_modulate = Color("1f2b3a")
	_label.position.y = 1.5
	_label.visible = false
	add_child(_label)
	_voice.unit_size = 7.0
	_voice.position.y = RIM
	_voice.bus = GameSettings.bus("Effects")
	add_child(_voice)
	_farts = int(_host.get("farts_let"))


# --- Talking --------------------------------------------------------------------------------------------------

func prompt() -> String:
	return "Well (shout down it)"


func talk(box_top: bool) -> void:
	var pip: Node3D = _host.pip_node()
	var mid := global_position.lerp(pip.global_position, 0.45)
	var way := (pip.global_position - global_position) * Vector3(1, 0, 1)
	var view := BinDweller.clear_view(_host, mid, way.normalized())
	_host.set("cam_scene", {"at": mid + Vector3(0.0, 0.75, 0.0), "yaw": view.x, "pitch": deg_to_rad(18.0), "dist": view.y + 1.4})
	var conv := conversation(id)
	var box := DialogueBox.open(get_tree(), conv, box_top, GagMeets.file_of(conv, FILE))
	if box != null:
		box.line_shown.connect(_on_line.bind(box))
		box.chose.connect(func(_i: int, conv: String) -> void: answered(conv))
		_on_line(0, box)
		await box.finished
	_host.set("cam_scene", {})


## Pip's shout is his own hello, and the first thing back is the same one from further down.
func _on_line(i: int, box: DialogueBox) -> void:
	if box.speaker_at(i) == "Pip" and box.text_at(i).begins_with("HELLO"):
		box.hush()  # not the gibberish as well
		PipVoice.play(_host, ["hello_l3"], 1.0, 0.0)   # one everybody can hear is a hello, as the well sends it back
		await get_tree().create_timer(ECHO_S).timeout
		PipVoice.play(_host, ["hello_l3"], 0.72, -7.0)


# --- The other conversation -----------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	var let: int = _host.get("farts_let")
	if let == _farts:
		return
	_farts = let
	var pip: Node3D = _host.pip_node()
	if busy or pip == null or pip.global_position.distance_to(global_position) > HEARS or _host._story.busy:
		return
	_answer()


func _answer() -> void:
	busy = true
	var n := _answers % REPLIES.size()
	_answers += 1
	await get_tree().create_timer(1.7).timeout
	_voice.stream = PipSounds.fart_stream()
	_voice.pitch_scale = PITCHES[n]
	_voice.volume_db = [-4.0, 0.0, 5.0][n]
	_voice.play()
	if n == REPLIES.size() - 1:
		_spout()
	_label.text = REPLIES[n]
	_label.visible = true
	await get_tree().create_timer(1.4 if n == REPLIES.size() - 1 else 2.6).timeout   # then the frog has something to say
	_label.visible = false
	busy = false


## Everything that was down there comes up: the water, some pebbles the first time, and a frog who was minding his own business.
func _spout() -> void:
	var drops := CPUParticles3D.new()
	drops.position.y = RIM
	drops.amount = 160
	drops.lifetime = 1.3
	drops.one_shot = true
	drops.explosiveness = 0.35
	drops.direction = Vector3(0.0, 1.0, 0.9)   # it has a roof: out of the front
	drops.spread = 14.0
	drops.initial_velocity_min = 4.0
	drops.initial_velocity_max = 7.5
	drops.gravity = Vector3(0, -11.0, 0)
	drops.scale_amount_min = 0.5
	drops.scale_amount_max = 1.5
	var ball := SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.14
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = _host._mat(0, Color("8fd0e6"))
	drops.mesh = ball
	add_child(drops)
	drops.emitting = true
	drops.finished.connect(drops.queue_free)
	var frog := KitCreature.new()
	frog.creature = "frog_slim"
	frog.height = 0.85
	frog.action = "idle_2"
	frog.walking = true
	add_child(frog)
	var floor_y: float = _host.stand_y(global_position.x, global_position.z) - global_position.y
	var out := Vector3(1.9, floor_y, 1.7)   # beside Pip, not on him
	var down := Vector3(0.0, RIM - 0.7, 0.0)
	var hop := func(k: float, from: Vector3, to: Vector3, up: float) -> void:
		frog.position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * up
	var tween := create_tween()
	tween.tween_method(hop.bind(down, out, 1.1), 0.0, 1.0, 0.75)
	tween.parallel().tween_property(frog, "rotation:x", TAU, 0.75)
	tween.tween_interval(3.2)
	tween.tween_callback(func() -> void: frog.rotation = Vector3(0.0, PI, 0.0))
	tween.tween_method(hop.bind(out, down, 1.0), 0.0, 1.0, 0.6)
	tween.tween_callback(frog.queue_free)
	var says := _label.duplicate() as Label3D
	says.text = "Do you MIND?"
	says.position = Vector3(0.0, 1.3, 0.0)
	says.modulate = Color("e6f5c8")
	says.visible = false
	frog.add_child(says)
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		if is_instance_valid(says):
			says.visible = true)
	if not GameState.get_flag("well_farted"):
		GameState.set_flag("well_farted")
		GameState.pebbles += PEBBLES
