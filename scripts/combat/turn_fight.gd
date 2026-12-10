class_name TurnFight
extends Node2D
## The combat spike's battle (scenes/combat/turn_based.tscn), FF7-style: the murk blob on the left, Pip on the
## right, both live 3D on the marsh painting, and blue windows along the bottom. Time gauges fill (ATB); when
## Pip's is full his command window opens: Bonk, Fart (a list of fart abilities that cost gas, GP), Item and
## Defend. Time stops while he's looking down a list, as FF7's Wait mode. Hits he takes fill his Limit bar, and a
## full one turns Bonk into his Limit Break. The blob slams, spits murk in his eyes (Bonk misses more), and
## sometimes swells up for a big burst on its next turn, which a Squeaker pops. Below 45% health it gets angry
## and quicker. All the numbers are in Combat.
##
## Pad first: up and down pick, A (`talk`) chooses, B (`combat_back`, Esc) backs out of a list. Throwaway, for
## the spike. Run it from the combat spike screen (it goes back there when the fight ends), or on its own with
## F6 (it starts again).

const BG := preload("res://assets/screens/marsh/marsh_willow_bg.jpg")
## Where a battle backdrop (Combat.backdrop_for) is centred and how big, so its clearing sits under both fighters.
const BACKDROP_CENTRE := Vector2(1060, 520)
const BACKDROP_SCALE := 1.14

## Where they stand (feet), how big they're drawn and which way they face (screen directions, down is toward
## the camera): the blob on the left looking across, Pip on the right looking back at it, as FF7's side view.
const PIP_AT := Vector2(1450, 690)
const PIP_SCALE := 1.55
const PIP_FACING := Vector2(-0.8, 0.6)
const FOE_AT := Vector2(520, 640)
const FOE_SCALE := 1.45
const FOE_FACING := Vector2(0.95, 0.4)
## Where Pip runs to for a Bonk, beside the blob.
const BONK_AT := FOE_AT + Vector2(250, 40)

enum Menu { NONE, COMMANDS, FARTS, ITEMS }

const COMMANDS := ["Bonk", "Fart", "Item", "Defend"]
const WHITE := Color(0.97, 0.97, 1.0)
const GREY := Color(0.55, 0.57, 0.68)
const GOLD := Color(1.0, 0.86, 0.35)

var pip_hp := Combat.max_hp()
var pip_gp := Combat.max_gp()
var pip_max := Combat.max_hp()
var gp_max := Combat.max_gp()
var limit := 0.0
var pip_atb := 0.45
## The foe this battle fights (Combat.foe_data: the spike's blob unless the battle lab picked another).
var foe: Dictionary = Combat.foe_data()
var foe_hp: int = foe["hp"]
var foe_max: int = foe["hp"]
var foe_scale: float = foe.get("scale", FOE_SCALE)
## Pip's fart abilities and items this battle (battle depth adds one of each).
var farts: Array = Combat.farts()
var item_rows: Array = Combat.items()
var foe_atb := 0.15
var items: Array[int] = []
## Seconds left on each status, in battle time.
var stinky := 0.0
var bubble := 0.0
var murky := 0.0
var defending := false
var swelling := false
var angry := false
var over := false

var menu := Menu.NONE
var cursor := 0
var sub_cursor := 0

var _busy := true
var _queue: Array[Callable] = []
var _foe_queued := false
var _stink_tick := 0.0
var _waiting_for_a := false

var _pip_live: PipLive3D
var _pip_sprite: Sprite2D
var _pip_gait := "idle"
var _pip_heading := PIP_FACING
var _foe_facing := FOE_FACING
var _foe_live: CombatFoeLive3D
var _foe_sprite: Sprite2D
var _music: Music
var _world: Node2D
var _ground: Node2D
var _bubble: Sprite2D
var _stink_fx: CPUParticles2D
var _pip_stink_fx: CPUParticles2D
var _swirl: BattleSwirl
## Battle depth's statuses (Combat.depth): seconds left of each, in battle time. Sleepy stops a gauge; a
## hypnotised Pip's turns play themselves; Stinky on Pip ticks like the foe's.
var pip_sleepy := 0.0
var pip_hypno := 0.0
var pip_stinky := 0.0
var foe_sleepy := 0.0
## The foe is under the murk's spell (the hypnotised frog): a big enough smell breaks it and ends the fight.
var foe_spell := false
var freed := false
var _pip_stink_tick := 0.0
var _zzz_tick := 0.0
var _rewards := {}

var _ui: CanvasLayer
var _banner: BattleWindow
var _banner_text: Label
var _help: BattleWindow
var _help_text: Label
var _foe_name: Label
var _foe_status: Label
var _foe_bar: BattleBar
var _pip_name: Label
var _pip_status: Label
var _hp_text: Label
var _gp_text: Label
var _hp_bar: BattleBar
var _gp_bar: BattleBar
var _limit_bar: BattleBar
var _time_bar: BattleBar
var _cmd_win: BattleWindow
var _cmd_labels: Array[Label] = []
var _list_win: BattleWindow
var _list_labels: Array[Label] = []
var _list_costs: Array[Label] = []
var _cursor: Label
var _end_win: BattleWindow
var _end_text: Label

signal _confirmed


func _ready() -> void:
	Combat.ensure_actions()
	if Combat.depth:
		Combat.fill_bag()
	for it: Dictionary in item_rows:
		items.append(int(Combat.bag.get(it["id"], 0)) if Combat.depth else int(it["count"]))
	foe_spell = foe.get("hypnotised", false)
	_music = Music.ensure(self)
	_build()
	_intro()


func _process(delta: float) -> void:
	if is_instance_valid(_music):
		_music.drive(3.0)
	_pip_live.step(_pip_heading, _pip_gait, 1.0, delta)
	_foe_live.step(_foe_facing, delta)
	_bubble.visible = bubble > 0.0
	_bubble.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.006)
	_stink_fx.emitting = stinky > 0.0 and foe_hp > 0
	_pip_stink_fx.emitting = pip_stinky > 0.0 and pip_hp > 0
	_swirl.visible = pip_hypno > 0.0
	_zzz_tick -= delta
	if _zzz_tick <= 0.0 and (pip_sleepy > 0.0 or foe_sleepy > 0.0):
		_zzz_tick = 0.9
		if pip_sleepy > 0.0:
			_float(PIP_AT + Vector2(randf_range(10, 60), -280), "z", Color(0.75, 0.85, 1.0), 44)
		if foe_sleepy > 0.0:
			_float(FOE_AT + Vector2(randf_range(10, 60), -300 * foe_scale / 1.45), "Z", Color(0.75, 0.85, 1.0), 52)
	if not over:
		if not _busy and menu != Menu.FARTS and menu != Menu.ITEMS:
			_tick(delta)
		if not _busy:
			if foe_hp <= 0 or pip_hp <= 0 or freed:
				_finish()
			elif not _queue.is_empty():
				_run_next()
	_refresh()


## Battle time passes: the gauges fill and statuses wear off.
func _tick(delta: float) -> void:
	if pip_atb < 1.0 and pip_sleepy <= 0.0:
		pip_atb = minf(pip_atb + delta / Combat.PIP_ATB, 1.0)
		if pip_atb >= 1.0:
			if pip_hypno > 0.0:
				# Hypnotised, his turn plays itself.
				pip_atb = 0.0
				_queue.append(_pip_hypnotised)
			else:
				_open_commands()
	_tick_depth(delta)
	if not _foe_queued and foe_sleepy <= 0.0:
		var fill: float = foe["atb_angry"] if angry else foe["atb"]
		foe_atb += delta / fill
		if foe_atb >= 1.0:
			_foe_queued = true
			_queue.append(_foe_turn)
	bubble = maxf(bubble - delta, 0.0)
	murky = maxf(murky - delta, 0.0)
	if stinky > 0.0:
		stinky = maxf(stinky - delta, 0.0)
		_stink_tick -= delta
		if _stink_tick <= 0.0:
			_stink_tick = Combat.STINKY_TICK
			var dmg := randi_range(Combat.STINKY_DMG.x, Combat.STINKY_DMG.y)
			_hurt_foe(dmg, Color(0.75, 0.95, 0.45), false)


## Battle depth's statuses wear off (they're never set while it's off).
func _tick_depth(delta: float) -> void:
	if pip_sleepy > 0.0:
		pip_sleepy = maxf(pip_sleepy - delta, 0.0)
		if pip_sleepy <= 0.0:
			_pip_wakes()
	if pip_hypno > 0.0:
		pip_hypno = maxf(pip_hypno - delta, 0.0)
		if pip_hypno <= 0.0:
			_float(PIP_AT + Vector2(0, -380), "Snapped out of it", WHITE, 38)
	if foe_sleepy > 0.0:
		foe_sleepy = maxf(foe_sleepy - delta, 0.0)
		if foe_sleepy <= 0.0:
			_foe_wakes()
	if pip_stinky > 0.0:
		pip_stinky = maxf(pip_stinky - delta, 0.0)
		_pip_stink_tick -= delta
		if _pip_stink_tick <= 0.0:
			_pip_stink_tick = Combat.STINKY_TICK
			var r := Combat.PIP_STINKY_DMG
			_hurt_pip(randi_range(r.x, r.y), Color(0.75, 0.95, 0.45), false)


func _run_next() -> void:
	_busy = true
	var act: Callable = _queue.pop_front()
	await act.call()
	_busy = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if _waiting_for_a:
		if event.is_action_pressed("talk"):
			get_viewport().set_input_as_handled()
			_confirmed.emit()
		return
	if menu == Menu.NONE or over:
		return
	var step := 0
	if event.is_action_pressed("move_up"):
		step = -1
	elif event.is_action_pressed("move_down"):
		step = 1
	if step != 0:
		get_viewport().set_input_as_handled()
		if menu == Menu.COMMANDS:
			cursor = wrapi(cursor + step, 0, COMMANDS.size())
		else:
			sub_cursor = wrapi(sub_cursor + step, 0, _list_size())
		_show_menus()
		return
	if event.is_action_pressed("combat_back") and menu != Menu.COMMANDS:
		get_viewport().set_input_as_handled()
		menu = Menu.COMMANDS
		_show_menus()
		return
	if event.is_action_pressed("talk"):
		get_viewport().set_input_as_handled()
		_choose()


func _choose() -> void:
	match menu:
		Menu.COMMANDS:
			match cursor:
				0:
					_commit(_pip_limit if limit >= 1.0 else _pip_bonk)
				1:
					menu = Menu.FARTS
					sub_cursor = 0
					_show_menus()
				2:
					menu = Menu.ITEMS
					sub_cursor = 0
					_show_menus()
				3:
					_commit(_pip_defend)
		Menu.FARTS:
			var f: Dictionary = farts[sub_cursor]
			if pip_gp < int(f["cost"]):
				_flash_help("Not enough gas!")
				return
			_commit(_pip_fart.bind(sub_cursor))
		Menu.ITEMS:
			if items[sub_cursor] <= 0:
				_flash_help("None left!")
				return
			_commit(_pip_item.bind(sub_cursor))


## Pip's choice is made: the windows close, his gauge empties and the move waits its turn.
func _commit(act: Callable) -> void:
	menu = Menu.NONE
	pip_atb = 0.0
	defending = false
	_queue.append(_pip_go.bind(act))
	_show_menus()


## Pip's chosen move, unless he's dropped off (or been hypnotised) while it waited its turn.
func _pip_go(act: Callable) -> void:
	if pip_sleepy > 0.0 or pip_hypno > 0.0 or pip_hp <= 0:
		return
	await act.call()


func _open_commands() -> void:
	menu = Menu.COMMANDS
	cursor = 0
	_show_menus()


func _list_size() -> int:
	return farts.size() if menu == Menu.FARTS else item_rows.size()


# --- Pip's moves ---

func _pip_bonk() -> void:
	# He runs over, headbutts it, and runs back.
	_pip_heading = (FOE_AT - PIP_AT).normalized()
	_pip_gait = "run"
	await _move(_pip_sprite, BONK_AT, 0.38)
	_pip_gait = "idle"
	var t := create_tween()
	t.tween_property(_pip_sprite, "position", BONK_AT + Vector2(-60, -10), 0.08)
	t.tween_property(_pip_sprite, "position", BONK_AT, 0.12)
	await get_tree().create_timer(0.08).timeout
	var hit: float = Combat.MURKY_HIT if murky > 0.0 else Combat.ATTACK["hit"]
	if foe_sleepy > 0.0:
		hit = 1.0
	if randf() < hit:
		var r: Vector2i = Combat.ATTACK["dmg"]
		var dmg := randi_range(r.x, r.y) + Combat.bonk_bonus()
		if foe_sleepy > 0.0:
			dmg = roundi(dmg * Combat.RUDE_AWAKENING)
			_float(FOE_AT + Vector2(0, -400), "Rude awakening!", GOLD, 40)
		_hurt_foe(dmg)
	else:
		_float(FOE_AT + Vector2(0, -300), "Miss", WHITE)
	await t.finished
	_pip_heading = (PIP_AT - FOE_AT).normalized()
	_pip_gait = "run"
	await _move(_pip_sprite, PIP_AT, 0.38)
	_pip_gait = "idle"
	_pip_heading = PIP_FACING
	await _pause(0.25)


func _pip_fart(i: int) -> void:
	var f: Dictionary = farts[i]
	pip_gp -= int(f["cost"])
	await _announce(f["name"])
	var id: String = f["id"]
	var colour := Color(0.72, 0.8, 0.4, 0.7)
	match id:
		"stink":
			colour = Color(0.55, 0.75, 0.2, 0.8)
		"squeak":
			colour = Color(0.95, 0.9, 0.6, 0.6)
		"bubble":
			colour = Color(0.6, 0.85, 1.0, 0.6)
	await _fart_at(id != "bubble", colour, 1.0)
	var r: Vector2i = f["dmg"]
	match id:
		"toot":
			_hurt_foe(randi_range(r.x, r.y))
		"stink":
			_hurt_foe(randi_range(r.x, r.y))
			stinky = Combat.STINKY_TIME
			_stink_tick = Combat.STINKY_TICK
			_float(FOE_AT + Vector2(0, -380), "Stinky!", Color(0.75, 0.95, 0.45), 40)
		"squeak":
			_hurt_foe(randi_range(r.x, r.y))
			if swelling:
				swelling = false
				foe_atb = 0.0
				_float(FOE_AT + Vector2(0, -380), "Popped!", GOLD, 44)
				await _deflate()
			else:
				foe_atb = maxf(foe_atb - 0.6, 0.0)
				_float(FOE_AT + Vector2(0, -380), "Startled!", GOLD, 40)
		"bubble":
			bubble = Combat.BUBBLE_TIME
			_float(PIP_AT + Vector2(0, -330), "Bubble", Color(0.6, 0.85, 1.0), 40)
		"snooze":
			if foe_sleepy > 0.0:
				_float(FOE_AT + Vector2(0, -380), "Already asleep", WHITE, 40)
			elif randf() < float(foe.get("sleep_resist", 0.0)):
				_float(FOE_AT + Vector2(0, -380), "Shrugged it off", WHITE, 40)
			else:
				_foe_falls_asleep()
	# A big enough smell breaks the murk's spell: Stink cloud always, the others now and then.
	if foe_spell and id != "bubble" and id != "snooze" and foe_hp > 0:
		if id == "stink" or randf() < Combat.UNSPELL_CHANCE:
			await _pause(0.4)
			await _break_spell()
		else:
			_float(FOE_AT + Vector2(0, -440), "Its eyes flicker…", Color(0.8, 0.6, 1.0), 36)
	await _pause(0.7)
	_end_announce()


func _pip_item(i: int) -> void:
	var it: Dictionary = item_rows[i]
	items[i] -= 1
	if Combat.depth:
		Combat.bag[it["id"]] = items[i]
	await _announce(it["name"])
	_flash(_pip_sprite, Color(1.4, 2.0, 1.4))
	if it.has("heal"):
		var gain := mini(int(it["heal"]), pip_max - pip_hp)
		pip_hp += gain
		_float(PIP_AT + Vector2(0, -300), str(gain), Color(0.5, 1.0, 0.55))
	if it.has("cure"):
		_cure_pip()
	if it.has("gas"):
		var gas := mini(int(it["gas"]), gp_max - pip_gp)
		pip_gp += gas
		_float(PIP_AT + Vector2(0, -300), "%d GP" % gas, Color(0.55, 0.8, 1.0))
	await _pause(0.9)
	_end_announce()


func _pip_defend() -> void:
	defending = true
	var t := create_tween()
	t.tween_property(_pip_sprite, "scale", Vector2(PIP_SCALE * 1.08, PIP_SCALE * 0.9), 0.12)
	t.tween_property(_pip_sprite, "scale", Vector2.ONE * PIP_SCALE, 0.2)
	_float(PIP_AT + Vector2(0, -300), "Defend", WHITE, 38)
	await t.finished
	await _pause(0.3)


## The Limit Break: Pip turns his back on the blob and lets go of everything, in three blasts.
func _pip_limit() -> void:
	limit = 0.0
	await _announce(Combat.LIMIT["name"])
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 0.9, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(flash)
	var r: Vector2i = Combat.LIMIT["dmg"]
	var total := randi_range(r.x, r.y)
	for blast in 3:
		var ft := create_tween()
		ft.tween_property(flash, "color:a", 0.55, 0.06)
		ft.tween_property(flash, "color:a", 0.0, 0.3)
		Combat.rumble(1.0, 1.0, 0.45)
		_shake_world(22.0, 0.5)
		await _fart_at(true, Color(0.8, 0.85, 0.35, 0.85), 1.8, blast == 2)
		var share := floori(total / 3.0)
		_hurt_foe(total - share * 2 if blast == 2 else share)
		await _pause(0.15)
	flash.queue_free()
	await _pause(0.6)
	_end_announce()


# --- The blob ---

func _foe_turn() -> void:
	_foe_queued = false
	foe_atb = 0.0
	if foe_hp <= 0 or freed:
		return
	if foe_sleepy > 0.0:
		# It dropped off while its turn was waiting.
		return
	if not angry and foe_hp <= ceili(foe_max * float(foe["angry_at"])):
		angry = true
		await _announce("The %s seethes!" % String(foe["name"]).to_lower())
		_foe_sprite.self_modulate = Color(1.2, 0.78, 0.85)
		await _wobble()
		await _pause(0.4)
		_end_announce()
	if foe.has("moves"):
		await _foe_move(_pick_move())
		return
	if swelling:
		swelling = false
		await _foe_attack(Combat.BURST, 220.0, true)
		await _deflate()
		return
	var roll := randf()
	if roll < (0.32 if angry else 0.16):
		swelling = true
		await _announce("Swell")
		var t := create_tween()
		t.tween_property(_foe_sprite, "scale", Vector2.ONE * foe_scale * 1.22, 0.6).set_trans(Tween.TRANS_ELASTIC)
		await t.finished
		_float(FOE_AT + Vector2(0, -420), "It's swelling up!", GOLD, 40)
		await _pause(0.8)
		_end_announce()
		return
	if roll < 0.68:
		await _foe_attack(Combat.SLAM, 160.0)
	else:
		await _foe_attack(Combat.SPIT, 60.0)


## The blob lunges (or spits) at Pip: [name, damage range, chance to hit].
func _foe_attack(move: Array, reach: float, big := false) -> void:
	await _announce(move[0])
	var t := create_tween()
	t.tween_property(_foe_live, "squash", -0.25, 0.18)
	t.tween_property(_foe_live, "squash", 0.3, 0.1)
	await t.finished
	if move == Combat.SPIT:
		_puff(FOE_AT + Vector2(80, -150), (PIP_AT - FOE_AT).normalized(), Color(0.3, 0.15, 0.4, 0.85), 30, 900.0,
				12.0)
	await _lunge(_foe_sprite, (PIP_AT - FOE_AT).normalized() * reach)
	_foe_live.squash = 0.0
	if big:
		_shake_world(26.0, 0.6)
		_puff(PIP_AT + Vector2(0, -120), Vector2.UP, Color(0.3, 0.12, 0.4, 0.8), 70, 700.0, 180.0)
	if randf() >= float(move[2]):
		_float(PIP_AT + Vector2(0, -300), "Miss", WHITE)
	else:
		var r: Vector2i = move[1]
		var dmg := float(randi_range(r.x, r.y))
		if bubble > 0.0:
			dmg *= 0.5
		if defending:
			dmg *= 0.5
		_hurt_pip(maxi(roundi(dmg), 1))
		if move == Combat.SPIT and murky <= 0.0:
			murky = Combat.MURKY_TIME
			_float(PIP_AT + Vector2(0, -380), "Murky!", Color(0.8, 0.6, 1.0), 40)
	await _pause(0.6)
	_end_announce()


func _deflate() -> void:
	var t := create_tween()
	t.tween_property(_foe_sprite, "scale", Vector2.ONE * foe_scale, 0.35).set_trans(Tween.TRANS_BACK)
	await t.finished


# --- Battle depth: the other foes and the statuses (Combat.depth) ---

## Picks a move by weight (angry_weight once it's angry).
func _pick_move() -> Dictionary:
	var moves: Array = foe["moves"]
	var total := 0.0
	for m: Dictionary in moves:
		total += float(m.get("angry_weight", m["weight"]) if angry else m["weight"])
	var roll := randf() * total
	for m: Dictionary in moves:
		roll -= float(m.get("angry_weight", m["weight"]) if angry else m["weight"])
		if roll <= 0.0:
			return m
	return moves[0]


## A depth foe's move: it lunges at Pip or casts from where it stands, then the damage and the effect.
func _foe_move(move: Dictionary) -> void:
	await _announce(move["name"])
	var clip: String = move.get("clip", "")
	if clip != "":
		_foe_live.play(clip)
	var t := create_tween()
	t.tween_property(_foe_live, "squash", -0.2, 0.16)
	t.tween_property(_foe_live, "squash", 0.25, 0.1)
	await t.finished
	var effect: String = move.get("effect", "")
	if move["kind"] == "cast":
		var colour := Color(0.45, 0.2, 0.6, 0.8)
		if effect == "stinky":
			colour = Color(0.45, 0.6, 0.15, 0.85)
		_puff(FOE_AT + Vector2(80, -200 * foe_scale / 1.45), (PIP_AT - FOE_AT).normalized(), colour, 40, 800.0, 16.0)
		await _pause(0.35)
	else:
		await _lunge(_foe_sprite, (PIP_AT - FOE_AT).normalized() * 170.0)
	_foe_live.squash = 0.0
	var r: Vector2i = move["dmg"]
	if randf() >= float(move["hit"]):
		_float(PIP_AT + Vector2(0, -300), "Miss", WHITE)
	else:
		if r.y > 0:
			var dmg := float(randi_range(r.x, r.y))
			if bubble > 0.0:
				dmg *= 0.5
			if defending:
				dmg *= 0.5
			_hurt_pip(maxi(roundi(dmg), 1))
		if effect != "" and pip_hp > 0 and randf() < float(move.get("chance", 1.0)):
			_apply_to_pip(effect)
		elif r.y == 0 and effect == "":
			_float(PIP_AT + Vector2(0, -300), "…", WHITE)
	_back_to_idle()
	await _pause(0.6)
	_end_announce()


## A foe's effect lands on Pip. Bubble guff keeps the sleep and the swirls out.
func _apply_to_pip(effect: String) -> void:
	match effect:
		"sleepy", "hypno":
			if bubble > 0.0:
				_float(PIP_AT + Vector2(0, -380), "The bubble keeps it out!", Color(0.6, 0.85, 1.0), 36)
				return
			if effect == "sleepy":
				pip_sleepy = Combat.SLEEPY_TIME
				pip_hypno = 0.0
				_pip_live.rest = PipLive3D.Rest.SLEEP
				_float(PIP_AT + Vector2(0, -380), "Sleepy!", Color(0.75, 0.85, 1.0), 40)
			else:
				pip_hypno = Combat.HYPNO_TIME
				_float(PIP_AT + Vector2(0, -380), "Hypnotised!", Color(0.8, 0.6, 1.0), 40)
			# Whatever he was about to pick, he isn't now.
			if menu != Menu.NONE:
				menu = Menu.NONE
				pip_atb = 0.0
				_show_menus()
		"stinky":
			pip_stinky = Combat.STINKY_TIME
			_pip_stink_tick = Combat.STINKY_TICK
			_float(PIP_AT + Vector2(0, -380), "Stinky!", Color(0.75, 0.95, 0.45), 40)
		"gas":
			var took := mini(Combat.LICK_GAS, pip_gp)
			pip_gp -= took
			_float(PIP_AT + Vector2(0, -380), "-%d GP" % took, Color(0.55, 0.8, 1.0), 40)


## A hypnotised Pip's turn: he bonks the foe, bonks himself, or just stares at the swirls.
func _pip_hypnotised() -> void:
	if pip_hp <= 0 or pip_hypno <= 0.0:
		return
	var roll := randf()
	if roll < Combat.HYPNO_BONK:
		await _announce("Pip lurches forward…")
		await _pip_bonk()
		_end_announce()
	elif roll < Combat.HYPNO_BONK + Combat.HYPNO_SELF:
		await _announce("Pip bonks himself!")
		var t := create_tween()
		t.tween_property(_pip_sprite, "rotation", deg_to_rad(-14.0), 0.1)
		t.tween_property(_pip_sprite, "rotation", 0.0, 0.25).set_trans(Tween.TRANS_ELASTIC)
		var r: Vector2i = Combat.ATTACK["dmg"]
		# His own bump doesn't snap him out of it.
		_hurt_pip(maxi(roundi(randi_range(r.x, r.y) * 0.5), 1), WHITE, false)
		await _pause(0.8)
		_end_announce()
	else:
		await _announce("Pip stares at the swirls…")
		await _pause(0.9)
		_end_announce()


func _pip_wakes() -> void:
	_pip_live.rest = PipLive3D.Rest.STAND
	_float(PIP_AT + Vector2(0, -380), "Woke up!", WHITE, 38)


## Pond mint: Stinky and Murky go.
func _cure_pip() -> void:
	pip_stinky = 0.0
	murky = 0.0
	_float(PIP_AT + Vector2(0, -380), "Fresh!", Color(0.6, 1.0, 0.8), 40)


func _foe_falls_asleep() -> void:
	foe_sleepy = Combat.SLEEPY_TIME
	foe_atb = minf(foe_atb, 0.5)
	_float(FOE_AT + Vector2(0, -380), "Sleepy!", Color(0.75, 0.85, 1.0), 40)
	_foe_live.play("sleep")
	_foe_live.wobble = 0.25
	var t := create_tween()
	t.tween_property(_foe_live, "squash", -0.12, 0.6).set_trans(Tween.TRANS_SINE)


func _foe_wakes() -> void:
	_foe_live.wobble = 1.0
	_foe_live.squash = 0.0
	_foe_live.play("idle")
	_float(FOE_AT + Vector2(0, -420), "Awake!", WHITE, 38)


## After a one-off clip, a kit foe goes back to its idle (or its sleep).
func _back_to_idle() -> void:
	await _pause(0.9)
	if foe_hp > 0 and not freed:
		_foe_live.play("sleep" if foe_sleepy > 0.0 else "idle")


## The smell gets through: the swirls stop, the frog comes to, and the fight is over without a knockout.
func _break_spell() -> void:
	foe_spell = false
	freed = true
	_foe_live.set_swirl(false)
	_foe_live.play("idle")
	_float(FOE_AT + Vector2(0, -440), "Snapped out of it!", GOLD, 46)
	await _pause(1.0)
	await _announce("The frog blinks. \"…Where am I? Phew, what's that smell?\"")
	await _pause(1.6)
	_end_announce()


# --- Damage ---

## `wakes`: a real hit wakes a sleeper; Stinky's ticks don't.
func _hurt_foe(dmg: int, colour := WHITE, wakes := true) -> void:
	foe_hp = maxi(foe_hp - dmg, 0)
	if wakes and foe_sleepy > 0.0 and foe_hp > 0:
		foe_sleepy = 0.0
		_foe_wakes()
	if foe_hp > 0 and foe_sleepy <= 0.0:
		_foe_live.play("hit")
		_back_to_idle()
	_float(FOE_AT + Vector2(randf_range(-40, 40), -300), str(dmg), colour)
	_flash(_foe_sprite)
	Feel.rumble(&"heavy" if foe_hp <= 0 else &"hit")
	Feel.hit_stop(0.12 if foe_hp <= 0 else 0.06)
	Feel.shake(0.6 if foe_hp <= 0 else 0.25)
	var t := create_tween()
	t.tween_property(_foe_live, "squash", -0.3, 0.06)
	t.tween_property(_foe_live, "squash", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## `wakes`: a real hit wakes him and snaps him out of a trance; Stinky's ticks don't.
func _hurt_pip(dmg: int, colour := WHITE, wakes := true) -> void:
	pip_hp = maxi(pip_hp - dmg, 0)
	limit = minf(limit + float(dmg) / pip_max * Combat.LIMIT_GAIN, 1.0)
	_float(PIP_AT + Vector2(randf_range(-30, 30), -300), str(dmg), colour)
	if wakes and pip_hp > 0:
		if pip_sleepy > 0.0:
			pip_sleepy = 0.0
			_pip_wakes()
		if pip_hypno > 0.0:
			pip_hypno = 0.0
			_float(PIP_AT + Vector2(0, -380), "Snapped out of it", WHITE, 38)
	_flash(_pip_sprite, Color(2.4, 0.6, 0.5))
	Feel.rumble(&"hurt")
	Feel.hit_stop(0.08)
	Feel.shake(0.45)
	_shake(_pip_sprite)


# --- The end ---

func _finish() -> void:
	over = true
	_busy = true
	menu = Menu.NONE
	_show_menus()
	_end_announce()
	stinky = 0.0
	murky = 0.0
	bubble = 0.0
	swelling = false
	defending = false
	pip_stinky = 0.0
	pip_hypno = 0.0
	foe_sleepy = 0.0
	if pip_sleepy > 0.0:
		pip_sleepy = 0.0
		_pip_live.rest = PipLive3D.Rest.STAND
	if foe_hp <= 0 or freed:
		if freed:
			# It hops off home, none the worse.
			var hop := create_tween()
			hop.tween_property(_foe_sprite, "position", FOE_AT + Vector2(-520, -40), 1.1).set_trans(Tween.TRANS_SINE)
			hop.parallel().tween_property(_foe_sprite, "modulate:a", 0.0, 1.1)
			_foe_live.play("walk")
			_foe_facing = Vector2(-1, -0.2)
			await hop.finished
		else:
			_foe_live.play("faint")
			await _foe_splat()
		_ground.queue_redraw()
		# Pip turns to the camera and lets one go, for joy.
		_pip_heading = Vector2(0.2, 1.0)
		await _pause(0.4)
		_pip_live.restart()
		_pip_gait = "fart"
		if Combat.depth:
			await _victory()
			_end("freed" if freed else "won")
			return
		await _show_end("Won!\n\nEXP  %d\nGot a %s" % [foe["exp"], foe["drop"]])
		_end("won")
	else:
		_foe_live.play("victory")
		var t := create_tween()
		t.tween_property(_pip_sprite, "rotation", deg_to_rad(80.0), 0.5).set_trans(Tween.TRANS_BOUNCE)
		t.parallel().tween_property(_pip_sprite, "modulate", Color(0.6, 0.55, 0.7), 0.5)
		await t.finished
		if Combat.depth:
			Combat.last_rewards = {"result": "lost", "foe": foe["name"]}
		await _show_end("Pip is pooped…\n\nHe scurries off to\ncatch his breath.")
		_end("lost")


## Battle depth's victory screen, FF7-style: EXP and pebbles count up, the EXP bar fills (and levels Pip up),
## then what he found. The rewards go into the run's progress (Combat), so the lab and the next fight see them.
func _victory() -> void:
	var r := _roll_rewards()
	var old_level := Combat.level
	var old_into := Combat.exp_into_level()
	var old_hp := Combat.max_hp()
	var old_gp := Combat.max_gp()
	Combat.exp_total += int(r["exp"])
	Combat.pebbles += int(r["pebbles"])
	while Combat.exp_into_level() >= Combat.exp_for(Combat.level):
		Combat.level += 1
	for got: String in r["items"]:
		if Combat.bag.has(got):
			Combat.bag[got] = int(Combat.bag[got]) + 1
		else:
			Combat.keepsakes[got] = int(Combat.keepsakes.get(got, 0)) + 1
	r["result"] = "freed" if freed else "won"
	r["foe"] = foe["name"]
	r["levels"] = Combat.level - old_level
	Combat.last_rewards = r

	var top := BattleWindow.make(Vector2(260, 130), Vector2(1400, 330))
	_ui.add_child(top)
	var title := BattleWindow.text(top, Vector2(40, 24), "Freed!" if freed else "Victory!", 52)
	title.add_theme_color_override("font_color", GOLD)
	var pale := Color(0.6, 0.8, 1.0)
	BattleWindow.text(top, Vector2(44, 120), "EXP", 34).add_theme_color_override("font_color", pale)
	var exp_label := BattleWindow.text(top, Vector2(200, 112), "0", 44)
	BattleWindow.text(top, Vector2(44, 190), "Pebbles", 34).add_theme_color_override("font_color", pale)
	var peb_label := BattleWindow.text(top, Vector2(200, 182), "0", 44)
	BattleWindow.text(top, Vector2(44, 256), "Purse %d" % Combat.pebbles, 30).add_theme_color_override("font_color",
			GREY)
	BattleWindow.text(top, Vector2(620, 30), "Pip", 44)
	var lv_label := BattleWindow.text(top, Vector2(760, 38), "Lv %d" % old_level, 36)
	BattleWindow.text(top, Vector2(624, 112), "Next level", 28).add_theme_color_override("font_color", pale)
	var next_label := BattleWindow.text(top, Vector2(1000, 106), "", 36)
	var bar := BattleBar.make(top, Vector2(628, 168), 640, Color(1.0, 0.92, 0.5), Color(0.95, 0.7, 0.15), 12)
	bar.snap = true
	bar.fraction = float(old_into) / Combat.exp_for(old_level)
	var up_label := BattleWindow.text(top, Vector2(624, 210), "", 40)
	up_label.add_theme_color_override("font_color", GOLD)
	var gain_label := BattleWindow.text(top, Vector2(624, 262), "", 30)

	var low := BattleWindow.make(Vector2(260, 480), Vector2(1400, 250))
	_ui.add_child(low)
	BattleWindow.text(low, Vector2(40, 22), "Found", 34).add_theme_color_override("font_color", pale)
	var found: PackedStringArray = []
	for got: String in r["items"]:
		found.append(Combat.item_name(got))
	var found_text := "  ·  ".join(found) if not found.is_empty() else "Nothing this time."
	BattleWindow.text(low, Vector2(40, 76), found_text, 38)
	if r.has("note"):
		var note := BattleWindow.text(low, Vector2(40, 150), r["note"], 32)
		note.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	for w: BattleWindow in [top, low]:
		w.modulate.a = 0.0
		create_tween().tween_property(w, "modulate:a", 1.0, 0.3)
	await _pause(0.5)

	# Count up the numbers, then run the EXP bar through each level he gains.
	var count := create_tween()
	count.tween_method(func(v: int) -> void: exp_label.text = str(v), 0, int(r["exp"]), 0.8)
	count.parallel().tween_method(func(v: int) -> void: peb_label.text = str(v), 0, int(r["pebbles"]), 0.8)
	await count.finished
	var lv := old_level
	var into := old_into
	var left := int(r["exp"])
	while true:
		var need := Combat.exp_for(lv)
		var step := mini(left, need - into)
		into += step
		left -= step
		next_label.text = "%d to go" % (need - into)
		bar.fraction = float(into) / need
		await _pause(0.55)
		if into < need:
			break
		lv += 1
		into = 0
		lv_label.text = "Lv %d" % lv
		up_label.text = "LEVEL UP!"
		Combat.rumble(0.3, 0.3, 0.2)
		bar.fraction = 0.0
		await _pause(0.35)
	if lv > old_level:
		gain_label.text = "Max HP %d → %d    Max GP %d → %d    Bonk +%d" % [old_hp, Combat.max_hp(), old_gp,
				Combat.max_gp(), (lv - old_level) * Combat.LEVEL_BONK]
	var prompt := BattleWindow.text(low, Vector2(1250, 180), "A ▶", 36)
	prompt.add_theme_color_override("font_color", GOLD)
	_waiting_for_a = true
	await _confirmed
	_waiting_for_a = false


## What this win is worth: the foe's EXP and pebbles and a roll of its drops. Freeing a hypnotised villager is
## worth more than beating it, and it says thank you; knocking it out gets half and no thanks.
func _roll_rewards() -> Dictionary:
	var r := {"exp": int(foe["exp"]), "pebbles": int(foe["pebbles"]), "items": []}
	if freed:
		r["exp"] = roundi(r["exp"] * 1.5)
		r["items"] = ["berry", "mint"]
		r["note"] = "The frog presses a berry and some pond mint into Pip's hands. \"For the smell. I mean, help.\""
		return r
	for d: Array in foe["drops"]:
		if randf() < float(d[1]):
			r["items"].append(d[0])
	if foe.get("hypnotised", false):
		r["exp"] = roundi(r["exp"] * 0.5)
		r["items"] = []
		r["note"] = "The frog wakes up sore and confused. Pip feels a bit rotten about it."
	return r


func _show_end(line: String) -> void:
	_end_text.text = line
	_end_win.visible = true
	_end_win.modulate.a = 0.0
	create_tween().tween_property(_end_win, "modulate:a", 1.0, 0.3)
	await _pause(0.6)
	_waiting_for_a = true
	await _confirmed
	_waiting_for_a = false


func _end(result: String) -> void:
	Combat.last_result = result
	await _pause(0.3)
	if Combat.return_to != "":
		ScreenChanger.go(Combat.return_to, &"")
	else:
		get_tree().reload_current_scene()


func _intro() -> void:
	_foe_sprite.position = FOE_AT + Vector2(0, 120)
	_foe_sprite.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_foe_sprite, "position", FOE_AT, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_foe_sprite, "modulate:a", 1.0, 0.4)
	await _announce(foe.get("intro", "A murk blob oozes up out of the marsh!"))
	await t.finished
	await _pause(0.8)
	_end_announce()
	_busy = false


# --- Text ---

## The action's name in the window at the top of the screen, as FF7 shows it.
func _announce(line: String) -> void:
	_banner_text.text = line
	_banner.visible = true
	await _pause(0.45)


func _end_announce() -> void:
	_banner.visible = false


## A number (or word) that pops up over someone and floats away.
func _float(at: Vector2, line: String, colour: Color, font_size := 60) -> void:
	var label := Label.new()
	label.text = line
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1))
	label.add_theme_constant_override("outline_size", 12)
	label.size = Vector2(600, 90)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = at - Vector2(300, 0)
	_ui.add_child(label)
	var t := label.create_tween()
	t.tween_property(label, "position:y", label.position.y - 50, 0.18).set_ease(Tween.EASE_OUT)
	t.tween_property(label, "position:y", label.position.y - 30, 0.2).set_trans(Tween.TRANS_BOUNCE)
	t.tween_interval(0.7)
	t.tween_property(label, "modulate:a", 0.0, 0.35)
	t.tween_callback(label.queue_free)


func _flash_help(line: String) -> void:
	_help_text.text = line
	_help_text.add_theme_color_override("font_color", GOLD)


## Shows whichever windows the menu state calls for, with the cursor and the help line.
func _show_menus() -> void:
	_cmd_win.visible = menu != Menu.NONE
	_list_win.visible = menu == Menu.FARTS or menu == Menu.ITEMS
	_help.visible = menu != Menu.NONE
	_cursor.visible = menu != Menu.NONE
	_help_text.add_theme_color_override("font_color", WHITE)
	if menu == Menu.NONE:
		return
	for i in _cmd_labels.size():
		var label := _cmd_labels[i]
		label.text = COMMANDS[i]
		label.add_theme_color_override("font_color", WHITE)
	if limit >= 1.0:
		_cmd_labels[0].text = "Limit"
		_cmd_labels[0].add_theme_color_override("font_color", GOLD)
	var help := ""
	match cursor:
		0:
			help = Combat.LIMIT["help"] if limit >= 1.0 else Combat.ATTACK["help"]
		1:
			help = "Fart abilities. They use gas (GP)."
		2:
			help = "Things from Pip's pockets."
		3:
			help = Combat.DEFEND_HELP
	if menu == Menu.COMMANDS:
		_help.position.y = 650.0
		_cursor.reparent(_cmd_win, false)
		_cursor.position = Vector2(14, 22 + cursor * 64)
		_help_text.text = help
		return
	var rows: Array = farts if menu == Menu.FARTS else item_rows
	for i in _list_labels.size():
		var on := i < rows.size()
		_list_labels[i].visible = on
		_list_costs[i].visible = on
		if not on:
			continue
		var row: Dictionary = rows[i]
		_list_labels[i].text = row["name"]
		var can := false
		if menu == Menu.FARTS:
			_list_costs[i].text = "%d GP" % row["cost"]
			can = pip_gp >= int(row["cost"])
		else:
			_list_costs[i].text = "×%d" % items[i]
			can = items[i] > 0
		var c := WHITE if can else GREY
		_list_labels[i].add_theme_color_override("font_color", c)
		_list_costs[i].add_theme_color_override("font_color", c)
	# Battle depth's fifth row grows the list upward, and the help line moves up out of its way.
	var tall := maxf(290.0, 34.0 + rows.size() * 64.0)
	_list_win.position.y = 1025.0 - tall
	_list_win.size.y = tall
	_list_win.queue_redraw()
	_help.position.y = minf(650.0, _list_win.position.y - 85.0)
	_cursor.reparent(_list_win, false)
	_cursor.position = Vector2(14, 22 + sub_cursor * 64)
	_help_text.text = rows[sub_cursor]["help"]
	if Combat.depth and menu == Menu.FARTS and rows[sub_cursor]["id"] == "stink":
		_help_text.text = Combat.STINK_HELP_DEPTH


## Keeps the windows' numbers, gauges and status words up to date.
func _refresh() -> void:
	_hp_text.text = "%d/%d" % [pip_hp, pip_max]
	_gp_text.text = "%d/%d" % [pip_gp, gp_max]
	_hp_bar.fraction = float(pip_hp) / pip_max
	_gp_bar.fraction = float(pip_gp) / gp_max
	_limit_bar.fraction = limit
	_time_bar.fraction = pip_atb
	_foe_bar.fraction = float(foe_hp) / foe_max
	_hp_text.add_theme_color_override("font_color", GOLD if pip_hp * 4 <= pip_max else WHITE)
	_pip_name.add_theme_color_override("font_color", GOLD if menu != Menu.NONE else WHITE)
	var tags: PackedStringArray = []
	if defending:
		tags.append("Defend")
	if bubble > 0.0:
		tags.append("Bubble")
	if murky > 0.0:
		tags.append("Murky")
	if pip_sleepy > 0.0:
		tags.append("Sleepy")
	if pip_hypno > 0.0:
		tags.append("Hypnotised")
	if pip_stinky > 0.0:
		tags.append("Stinky")
	_pip_status.text = "  ".join(tags)
	tags = []
	if stinky > 0.0:
		tags.append("Stinky")
	if swelling:
		tags.append("Swelling")
	if angry:
		tags.append("Angry")
	if foe_sleepy > 0.0:
		tags.append("Sleepy")
	if foe_spell:
		tags.append("Hypnotised")
	_foe_status.text = "  ".join(tags)
	if menu == Menu.COMMANDS and limit >= 1.0 and _cmd_labels[0].text != "Limit":
		_show_menus()


# --- Little animations ---

func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _move(who: Node2D, to: Vector2, seconds: float) -> void:
	var t := create_tween()
	t.tween_property(who, "position", to, seconds).set_trans(Tween.TRANS_SINE)
	await t.finished


func _flash(who: CanvasItem, colour := Color(2.6, 2.6, 2.6)) -> void:
	who.modulate = GameSettings.flash_colour(colour)
	create_tween().tween_property(who, "modulate", Color.WHITE, 0.3)


func _shake(who: Node2D) -> void:
	var rest := who.position
	var t := create_tween()
	for i in 4:
		t.tween_property(who, "position", rest + Vector2(18 if i % 2 == 0 else -18, 0), 0.04)
	t.tween_property(who, "position", rest, 0.04)
	await t.finished


## Shakes the whole battle (the painting is drawn a little oversize, so no edge shows).
func _shake_world(strength: float, seconds: float) -> void:
	var t := create_tween()
	var steps := int(seconds / 0.04)
	for i in steps:
		var k := 1.0 - float(i) / steps
		t.tween_property(_world, "position", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * k, 0.04)
	t.tween_property(_world, "position", Vector2.ZERO, 0.04)


func _lunge(who: Node2D, by: Vector2) -> void:
	var rest := who.position
	var t := create_tween()
	t.tween_property(who, "position", rest + by, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(who, "position", rest, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished


func _wobble() -> void:
	var t := create_tween()
	t.tween_property(_foe_live, "squash", 0.2, 0.15)
	t.tween_property(_foe_live, "squash", -0.15, 0.15)
	t.tween_property(_foe_live, "squash", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await t.finished


## Pip turns his back on the blob and farts: his own fart action, a cloud and the pad's rumble. `at_foe` sends
## the cloud at the blob; otherwise it wraps round Pip (Bubble guff). `turn_back` turns him to face the blob
## again afterwards (the Limit Break keeps his back to it between blasts).
func _fart_at(at_foe: bool, colour: Color, size := 1.0, turn_back := true) -> void:
	# Facing away from the blob, so his bottom points at it.
	var away := Vector2(0.9, -0.35).normalized()
	if not _pip_heading.is_equal_approx(away):
		_pip_heading = away
		await _pause(0.3)
	_pip_live.restart()
	_pip_gait = "fart"
	# The fart comes out at frame 8 of pip_fart (as Pip.fart_release_at).
	await _pause(8.0 / 24.0)
	var from := PIP_AT + Vector2(-50, -110)
	if at_foe:
		_puff(from, (FOE_AT - PIP_AT).normalized(), colour, int(60 * size), 900.0 * size, 25.0)
	else:
		_puff(PIP_AT + Vector2(0, -130), Vector2.UP, colour, 50, 350.0, 180.0)
	Combat.rumble(0.9, 1.0, 0.5)
	await _pause(0.7)
	_pip_gait = "idle"
	if turn_back:
		_pip_heading = PIP_FACING


func _puff(at: Vector2, dir: Vector2, colour: Color, amount: int, speed: float, spread: float) -> void:
	var puff := CPUParticles2D.new()
	puff.one_shot = true
	puff.amount = amount
	puff.lifetime = 2.0
	puff.explosiveness = 0.9
	puff.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 40.0
	puff.direction = dir
	puff.spread = spread
	puff.gravity = Vector2.ZERO
	puff.initial_velocity_min = speed * 0.45
	puff.initial_velocity_max = speed
	puff.damping_min = speed * 0.35
	puff.damping_max = speed * 0.55
	puff.scale_amount_min = 0.8
	puff.scale_amount_max = 2.2
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(1.0, 1.4))
	puff.scale_amount_curve = grow
	puff.hue_variation_min = -0.03
	puff.hue_variation_max = 0.03
	puff.texture = _soft_dot()
	var fade := Gradient.new()
	fade.set_color(0, Color(colour.r, colour.g, colour.b, colour.a * 0.75))
	fade.set_color(1, Color(colour.r, colour.g, colour.b, 0.0))
	puff.color_ramp = fade
	puff.position = at
	_world.add_child(puff)
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


func _soft_dot() -> GradientTexture2D:
	var blob := Gradient.new()
	blob.set_color(0, Color.WHITE)
	blob.set_color(1, Color(1, 1, 1, 0))
	var soft := GradientTexture2D.new()
	soft.gradient = blob
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	return soft


func _foe_splat() -> void:
	var t := create_tween()
	t.tween_property(_foe_live, "squash", 0.25, 0.08)
	t.tween_property(_foe_live, "squash", -0.85, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_property(_foe_sprite, "modulate:a", 0.0, 0.5)
	await t.finished


# --- Layout ---

func _build() -> void:
	_world = Node2D.new()
	add_child(_world)
	var bg := Sprite2D.new()
	var backdrop := Combat.backdrop_for(Combat.return_to)
	bg.texture = backdrop if backdrop else BG
	bg.centered = true
	if backdrop:
		# A battle backdrop's clearing sits left of centre: nudge it under the fighters, a little oversize for shakes.
		bg.position = BACKDROP_CENTRE
		bg.scale = Vector2.ONE * BACKDROP_SCALE
	else:
		bg.position = Vector2(960, 540)
		bg.scale = Vector2.ONE * 1.04
		bg.modulate = Color(0.8, 0.84, 0.82)
	_world.add_child(bg)
	_ground = Node2D.new()
	_ground.draw.connect(_draw_ground.bind(_ground))
	_world.add_child(_ground)

	_foe_live = CombatFoeLive3D.new()
	if foe.has("kit"):
		_foe_live.kit = foe["kit"]
		_foe_live.swirl = foe.get("swirl", false)
	else:
		_foe_live.model = load(foe["model"])
	_foe_live.height = foe["height"]
	_foe_live.frame = foe.get("frame", 400)
	add_child(_foe_live)
	# Feet at pixel (200, 345) of a 400 frame, and in the same place for a bigger one.
	_foe_sprite = _show_viewport(_foe_live.viewport, FOE_AT, foe_scale, Vector2(0, -145.0 * _foe_live.frame / 400.0))

	_pip_live = PipLive3D.new()
	add_child(_pip_live)
	_pip_sprite = _show_viewport(_pip_live.viewport, PIP_AT, PIP_SCALE, Vector2(0, -117))

	_bubble = Sprite2D.new()
	var rim := Gradient.new()
	rim.offsets = PackedFloat32Array([0.0, 0.75, 0.95, 1.0])
	rim.colors = PackedColorArray([Color(0.7, 0.9, 1, 0.05), Color(0.7, 0.9, 1, 0.15), Color(0.85, 0.95, 1, 0.6),
			Color(0.85, 0.95, 1, 0.0)])
	var rim_tex := GradientTexture2D.new()
	rim_tex.gradient = rim
	rim_tex.fill = GradientTexture2D.FILL_RADIAL
	rim_tex.fill_from = Vector2(0.5, 0.5)
	rim_tex.fill_to = Vector2(1.0, 0.5)
	rim_tex.width = 256
	rim_tex.height = 256
	_bubble.texture = rim_tex
	_bubble.position = PIP_AT + Vector2(0, -170)
	_bubble.scale = Vector2(1.5, 1.7)
	_bubble.visible = false
	_world.add_child(_bubble)

	_stink_fx = CPUParticles2D.new()
	_stink_fx.amount = 24
	_stink_fx.lifetime = 2.2
	_stink_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_stink_fx.emission_sphere_radius = 110.0
	_stink_fx.direction = Vector2.UP
	_stink_fx.spread = 30.0
	_stink_fx.gravity = Vector2.ZERO
	_stink_fx.initial_velocity_min = 30.0
	_stink_fx.initial_velocity_max = 70.0
	_stink_fx.scale_amount_min = 1.5
	_stink_fx.scale_amount_max = 3.0
	_stink_fx.texture = _soft_dot()
	var green := Gradient.new()
	green.set_color(0, Color(0.6, 0.8, 0.25, 0.55))
	green.set_color(1, Color(0.6, 0.8, 0.25, 0.0))
	_stink_fx.color_ramp = green
	_stink_fx.position = FOE_AT + Vector2(0, -150)
	_stink_fx.emitting = false
	_world.add_child(_stink_fx)
	_pip_stink_fx = _stink_fx.duplicate() as CPUParticles2D
	_pip_stink_fx.emission_sphere_radius = 90.0
	_pip_stink_fx.amount = 12
	_pip_stink_fx.scale_amount_min = 0.6
	_pip_stink_fx.scale_amount_max = 1.3
	var faint := Gradient.new()
	faint.set_color(0, Color(0.6, 0.8, 0.25, 0.35))
	faint.set_color(1, Color(0.6, 0.8, 0.25, 0.0))
	_pip_stink_fx.color_ramp = faint
	_pip_stink_fx.position = PIP_AT + Vector2(0, -150)
	_world.add_child(_pip_stink_fx)
	_swirl = BattleSwirl.new()
	_swirl.position = PIP_AT + Vector2(0, -420)
	_swirl.visible = false
	_world.add_child(_swirl)

	_ui = CanvasLayer.new()
	add_child(_ui)

	_banner = BattleWindow.make(Vector2(460, 24), Vector2(1000, 84))
	_ui.add_child(_banner)
	_banner_text = BattleWindow.text(_banner, Vector2.ZERO, "", 40)
	_banner_text.size = _banner.size
	_banner_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.visible = false

	# The bottom row: the enemy on the left, Pip on the right.
	var foe_win := BattleWindow.make(Vector2(20, 800), Vector2(760, 260))
	_ui.add_child(foe_win)
	_foe_name = BattleWindow.text(foe_win, Vector2(36, 30), foe["name"], 40)
	_foe_bar = BattleBar.make(foe_win, Vector2(40, 100), 360, Color(0.95, 0.55, 0.75), Color(0.7, 0.25, 0.55), 10)
	_foe_status = BattleWindow.text(foe_win, Vector2(36, 140), "", 32)
	_foe_status.add_theme_color_override("font_color", Color(0.8, 0.95, 0.6))

	var party := BattleWindow.make(Vector2(800, 800), Vector2(1100, 260))
	_ui.add_child(party)
	var pale := Color(0.6, 0.8, 1.0)
	_pip_name = BattleWindow.text(party, Vector2(36, 30), "Pip", 44)
	_pip_status = BattleWindow.text(party, Vector2(36, 150), "", 30)
	_pip_status.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	BattleWindow.text(party, Vector2(200, 38), "HP", 30).add_theme_color_override("font_color", pale)
	_hp_text = BattleWindow.text(party, Vector2(255, 30), "", 40)
	_hp_bar = BattleBar.make(party, Vector2(204, 100), 220, Color(0.45, 0.8, 1.0), Color(0.25, 0.5, 0.95))
	BattleWindow.text(party, Vector2(460, 38), "GP", 30).add_theme_color_override("font_color", pale)
	_gp_text = BattleWindow.text(party, Vector2(515, 30), "", 40)
	_gp_bar = BattleBar.make(party, Vector2(464, 100), 180, Color(0.75, 0.95, 0.45), Color(0.4, 0.7, 0.2))
	BattleWindow.text(party, Vector2(680, 38), "LIMIT", 28).add_theme_color_override("font_color", pale)
	_limit_bar = BattleBar.make(party, Vector2(684, 100), 170, Color(1.0, 0.55, 0.6), Color(0.85, 0.2, 0.35))
	_limit_bar.pulse_when_full = true
	_limit_bar.shown = 0.0
	BattleWindow.text(party, Vector2(880, 38), "TIME", 28).add_theme_color_override("font_color", pale)
	_time_bar = BattleBar.make(party, Vector2(884, 100), 180, Color(1.0, 0.92, 0.5), Color(0.95, 0.7, 0.15))
	_time_bar.snap = true
	_time_bar.pulse_when_full = true

	# The command window opens over the enemy window, the list beside it, the help line above them.
	_help = BattleWindow.make(Vector2(40, 650), Vector2(1100, 70))
	_ui.add_child(_help)
	_help_text = BattleWindow.text(_help, Vector2(30, 12), "", 32)
	_cmd_win = BattleWindow.make(Vector2(60, 735), Vector2(290, 290))
	_ui.add_child(_cmd_win)
	for i in COMMANDS.size():
		_cmd_labels.append(BattleWindow.text(_cmd_win, Vector2(70, 18 + i * 64), COMMANDS[i], 42))
	_list_win = BattleWindow.make(Vector2(370, 735), Vector2(470, 290))
	_ui.add_child(_list_win)
	for i in 5:
		_list_labels.append(BattleWindow.text(_list_win, Vector2(60, 20 + i * 64), "", 40))
		var cost := BattleWindow.text(_list_win, Vector2(270, 22 + i * 64), "", 36)
		cost.size = Vector2(170, 50)
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_list_costs.append(cost)
	_cursor = BattleWindow.text(_cmd_win, Vector2.ZERO, "▶", 40)
	_cursor.add_theme_color_override("font_color", GOLD)
	_end_win = BattleWindow.make(Vector2(660, 300), Vector2(600, 330))
	_ui.add_child(_end_win)
	_end_text = BattleWindow.text(_end_win, Vector2.ZERO, "", 44)
	_end_text.size = _end_win.size
	_end_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_end_win.visible = false
	_show_menus()


func _show_viewport(vp: SubViewport, at: Vector2, s: float, offset: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = vp.get_texture()
	sprite.offset = offset
	sprite.position = at
	sprite.scale = Vector2.ONE * s
	_world.add_child(sprite)
	return sprite


## A soft shadow on the ground under each of them.
func _draw_ground(on: CanvasItem) -> void:
	if foe_hp > 0 and not freed:
		var k := clampf(float(foe["height"]) * foe_scale / 1.45, 0.55, 1.4)
		_ellipse(on, FOE_AT + Vector2(0, 30), Vector2(210, 50) * k, Color(0.1, 0.12, 0.06, 0.4))
	_ellipse(on, PIP_AT + Vector2(0, 20), Vector2(150, 38), Color(0.1, 0.12, 0.06, 0.4))


func _ellipse(on: CanvasItem, centre: Vector2, radii: Vector2, colour: Color) -> void:
	var points := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		points.append(centre + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	on.draw_colored_polygon(points, colour)
