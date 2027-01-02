class_name TurnFight
extends Node2D
## The battle (scenes/combat/turn_based.tscn), FF7-style: up to three foes on the left, Pip on the right (and, once
## she has joined, Firefly hovering beside him), all live 3D on a painted backdrop (or, on a road, standing in the world itself: BattleStage), and blue windows along the
## bottom. Everyone has a time gauge (ATB). When Pip's is full his command window opens: Bonk, Fart (a list of
## fart abilities that cost FP, his fart points), Feed (Firefly's food, a fart that becomes her Light), Item, Defend and Run.
## When Firefly's is full her list opens: Glow, Flash, Soothe, which cost Light. She can't be knocked out: foe
## hits drain her Light, and at zero she dims and sits out until Pip feeds her. Foes wait while the player chooses,
## or only in lists, or never: Options > In fights (GameSettings.battle_pace, `_choosing`). A status stops the fight
## for a card the first time it lands and says itself in a line after that (`_explain`); Y opens the notes
## (BattleNotes). Hits Pip takes fill his Limit bar, and a full one turns
## Bonk into his Limit Break. If Pip falls it's game over, back to the last save (Combat.game_over).
##
## What the foes are and do is in the data files (BattleData, `docs/recipes/battle-data.md`); the numbers that
## belong to no one foe are in Combat. Start a fight with Combat.begin(group_id, return_to).
##
## Pad first: up and down pick, left and right choose a target, A (`talk`) chooses, B (`cancel`) backs out, R1
## (`battle_feed`) feeds Firefly from the command window and L1 (`battle_run`) runs. Run it on its own with F6 (it
## fights the murk blob, then starts again).

const BG := preload("res://assets/screens/marsh/marsh_willow_bg.jpg")
const FIREFLY_MODEL := preload("res://assets/creatures/firefly_real/firefly_real_live.glb")
## Where a battle backdrop (Combat.backdrop_for) is centred and how big, so its clearing sits under all fighters.
const BACKDROP_CENTRE := Vector2(1060, 520)
const BACKDROP_SCALE := 1.14

## Where they stand (feet), how big they're drawn and which way they face (screen directions, down is toward
## the camera): the foes on the left looking across, Pip on the right looking back at them, as FF7's side view.
const PIP_AT := Vector2(1450, 690)
const PIP_SCALE := 1.55
const MURK := Color(0.3, 0.14, 0.4)   ## what a blob is full of
const PIP_FACING := Vector2(-0.8, 0.6)
## Firefly hovers up and to the left of Pip.
const FIREFLY_AT := Vector2(1245, 600)
## A foe sick to the back teeth: its paint is multiplied by this.
const SICK_GREEN := Color(0.9, 3.4, 0.35)
## How sick a foe has to be before a fart brings its lunch up (`BattleFoe.sick`). One decent Toot does it to a blobling.
const CHUNDERS_AT := 0.25
const BILE := Color(0.42, 0.72, 0.12)
## Where the foes stand, by how many there are, back to front (so they're drawn in that order), and how much
## smaller they're drawn in a crowd.
const FOE_SLOTS := {
	1: [Vector2(700, 625)],
	2: [Vector2(840, 585), Vector2(560, 665)],
	3: [Vector2(940, 550), Vector2(690, 615), Vector2(440, 680)],
}
const FOE_CROWD := {1: 1.2, 2: 1.1, 3: 1.0}
const FOE_FACING := Vector2(0.95, 0.4)

enum Menu { NONE, COMMANDS, FARTS, ITEMS, FIREFLY, TARGET }

const WHITE := Color(0.97, 0.97, 1.0)
const GREY := Color(0.55, 0.57, 0.68)
const GOLD := Color(1.0, 0.86, 0.35)
const PALE := Color(0.6, 0.8, 1.0)
const LIGHT_YELLOW := Color(1.0, 0.95, 0.55)
## How many rows of a list show at once.
const LIST_ROWS := 6
const ROW := 64.0

var group_id := ""
var group: Dictionary = {}
var foes: Array[BattleFoe] = []

var pip_hp := Combat.max_hp()
var pip_fp := Combat.max_fp()
var pip_max := Combat.max_hp()
var fp_max := Combat.max_fp()
var limit := 0.0
var pip_atb := 0.45
## Firefly: in the party, her Light (her health and her FP in one), its top, and her time gauge.
var firefly := false
var light := 0
var light_max := 0
var ff_atb := 0.3
## Pip's fart abilities, Firefly's moves and the items this battle.
var farts: Array = Combat.farts()
var ff_moves: Array = Combat.firefly_moves()
## What Firefly's list shows now: her moves, and the revive treats while Pip is down.
var ff_rows: Array = []
## The treats Pip carries into this fight.
var item_rows: Array = []
var items: Array[int] = []
## Seconds left on each status, in battle time.
var bubble := 0.0
var _dutched := false          ## Firefly has had her say about being shut in there with him, this fight
var murky := 0.0
var pip_stinky := 0.0
var pip_sleepy := 0.0
var pip_hypno := 0.0
var defending := false
## Pip is down (0 health): he sits out, the rest of the party fights on, and Firefly can bring him back with
## Pong salts. It's game over when he's down and she's dim (or not there).
var pip_down := false
## Treat buffs, seconds left: haste fills his gauge faster, protect halves the damage he takes, regen heals him
## a little now and then; and the next fart hits harder after a power-up.
var haste := 0.0
var protect := 0.0
var regen := 0.0
var power_up := false
var _regen_tick := 0.0
var over := false
## Pip got away: the fight ends without a winner.
var ran := false

var menu := Menu.NONE
var cursor := 0
var sub_cursor := 0
var list_top := 0
## Pip's command rows this turn.
var commands: Array[String] = []
var target_index := 0

var _busy := true
var _queue: Array[Callable] = []
var _waiting_for_a := false
var _run_tries := 0
var _pip_stink_tick := 0.0
var _zzz_tick := 0.0
var _target_done: Callable
var _target_back := Menu.COMMANDS
var _auto_wait := 0.0
## The notes are open, or asked for and waiting for the move that is playing.
var _notes: BattleNotes
var _want_notes := false
var _time := 0.0

var _pip_live: PipLive3D
var _pip_sprite: Sprite2D
var _pip_gait := "idle"
var _pip_heading := PIP_FACING
var _ff_live: CombatFoeLive3D
var _ff_sprite: Sprite2D
var _ff_glow: Sprite2D
var _ff_body: Node3D         ## hers, on a stage
var _ff_lamp: OmniLight3D    ## her light on the ground, on a stage
var _music: Music
var _fight_music: FightMusic
var _show_card := false     ## the next explanation gets its card even if he has had it (`_make_happen`)
var _opening_move := ""     ## a review item's: the first foe to move does this, and it lands
var _world: Node2D
var _lens: Node2D            ## round _world: follows the stage's camera as it leans in
var _bursting := 0           ## foes on their way out: the win waits for the last of them
var _flatten := -0.3         ## how flat the next hit squashes a foe
var _show_full := false      ## picked from the notes: the whole show, seen or not
var _ring: FartRing          ## the timed tap, while there is one
var _stage: BattleStage      ## the real place the fight stands in, or null over a painting
var _ground: Node2D
var _bubble: Sprite2D
var _pip_stink_fx: CPUParticles2D
var _swirl: BattleSwirl
var _shows: FartShows         ## the farts as film scenes, on a stage
var _talk: FightTalk          ## what everybody says; only on a stage
var _wobbled := false         ## he has said he is in a bad way
var _bubble_big := 1.0        ## how far Bubble guff's bubble has blown up, on a stage
## Everything has been drawn once, so the murk can open (RoadFight waits for it).
var fit_to_see := false
var _murk_fx: CPUParticles2D
var _tune: AudioStreamPlayer

var _ui: CanvasLayer
var _banner: BattleWindow
var _banner_text: Label
var _hints: ButtonHints
var _waiting_tag: Label
var _help: BattleWindow
var _help_text: Label
var _combo: Node2D            ## the buttons of the fart the cursor is on
var _pointer: UICursor
var _foe_win: BattleWindow
var _party_win: BattleWindow
var _foe_rows: Array[Dictionary] = []
var _pip_name: Label
var _pip_status: Label
var _hp_text: Label
var _fp_text: Label
var _hp_bar: BattleBar
var _fp_bar: BattleBar
var _limit_bar: BattleBar
var _time_bar: BattleBar
var _ff_name: Label
var _ff_status: Label
var _light_text: Label
var _light_bar: BattleBar
var _ff_time_bar: BattleBar
var _ff_nodes: Array[Control] = []
var _in_hand := true          ## what he bonks with is in his hand (PipWear.armed)
var _cmd_win: BattleWindow
var _cmd_labels: Array[Label] = []
var _list_win: BattleWindow
var _list_labels: Array[Label] = []
var _list_costs: Array[Label] = []
var _cursor: LitArm
var _end_win: BattleWindow
var _end_text: Label

signal _confirmed
## The fight is over: "won", "freed", "ran" or "lost" (the tests wait for it).
signal fight_over(result: String)


func _ready() -> void:
	group_id = Combat.group
	group = BattleData.group(group_id)
	if group.is_empty():
		push_warning("Battle: no group called %s; fighting the murk blob" % group_id)
		group_id = "murk_blob"
		group = BattleData.group(group_id)
	firefly = Combat.firefly_in()
	light_max = Combat.light_max()
	light = light_max if Combat.lab else int(GameState.get_flag("battle_light", light_max))
	light = clampi(light, 0, light_max)
	if Combat.on_top:
		pip_hp = clampi(int(GameState.get_flag("battle_hp", pip_max)), 1, pip_max)
		pip_fp = clampi(int(GameState.get_flag("battle_fp", fp_max)), 0, fp_max)
	for it: Dictionary in Combat.items():
		var n := Combat.item_count(it["id"])
		# Only what he carries; the revive treats are Firefly's to use, from her list.
		if n > 0 and not it.has("revive"):
			item_rows.append(it)
			items.append(n)
	var ids: Array = group["foes"]
	var slots: Array = FOE_SLOTS[ids.size()]
	for i in ids.size():
		var f := BattleFoe.new(ids[i])
		f.slot = i
		f.at = slots[i]
		f.draw_scale = float(f.data["size"]["scale"]) * float(FOE_CROWD[ids.size()])
		f.atb = randf_range(0.05, 0.4)
		if GameState.get_flag(FREE_FARTS):
			f.max_hp *= 6
			f.hp = f.max_hp
		foes.append(f)
	if Combat.first == "pip":
		pip_atb = 1.0
		for f in foes:
			f.atb = 0.0
	elif Combat.first == "foes":
		pip_atb = 0.0
		ff_atb = 0.0
		for f in foes:
			f.atb = 1.0
	_music = Music.ensure(self)
	_fight_music = FightMusic.new(_music)
	_opening_move = String(GameState.get_flag("battle_opens_with", ""))
	_build()
	_intro()


func _enter_tree() -> void:
	PipWear.armed += 1


func _exit_tree() -> void:
	Feel.slow(1.0, 0.0)   # taken away in the middle of a timed tap (the review list's teleport), it stayed in slow motion
	_put_it_down()
	if Music.current() != null:
		Music.current().give_back()


## What he bonks with goes away: at the end of the fight, or before he dances with it (it went through his head).
func _put_it_down() -> void:
	if _in_hand:
		_in_hand = false
		PipWear.armed -= 1


func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_music):
		_follow_music()
	_pip_live.step(_pip_heading, _pip_gait, 1.0, delta)
	_pip_live.fight_pose().braced = defending and _pip_gait == "idle" and not pip_down
	for f in foes:
		f.live.step(f.facing, delta)
		if _stage != null:
			_look_sick(f, delta)
		f.stink_fx.emitting = f.stinky > 0.0 and f.alive()
	_bubble.visible = bubble > 0.0 and _stage == null
	if _stage != null and fit_to_see:
		var blown := bubble > 0.0 or _bubble_big < 1.0
		_stage.bubble.visible = blown
		if blown:
			_stage.bubble.position = _stage.on_ground(_pip_sprite.position) + Vector3.UP * (0.62 + float(_stage._lifts.get(_pip_sprite, 0.0)))
			_stage.bubble.scale = Vector3.ONE * _bubble_big
	_bubble.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.006)
	_pip_stink_fx.emitting = pip_stinky > 0.0 and not pip_down
	_murk_fx.emitting = murky > 0.0 and not pip_down
	_swirl.visible = pip_hypno > 0.0
	if firefly:
		_ff_live.step(Vector2(-0.6, 0.8), delta)
		_hover_firefly()
		_ff_sprite.visible = _stage == null or _stage.film < 0.05 or _shows.hers   # out of a shot that isn't hers
	_zzz_tick -= delta
	if _zzz_tick <= 0.0:
		_zzz_tick = 0.9
		for f in foes:
			if f.sleepy > 0.0 and f.alive():
				_float(_head(f) + Vector2(randf_range(10, 60), 0), "Z", Color(0.75, 0.85, 1.0), 52)
	if _want_notes and not _busy and not over:
		_open_notes()
	if not over and _notes == null:
		# Nothing more runs while the last blob is still bursting: no window, no queued move.
		if not _busy and not _choosing() and not _all_down():
			_tick(delta)
		if not _busy:
			if (_all_down() and _bursting == 0) or _party_out() or ran:
				_finish()
			elif not _all_down() and not _queue.is_empty() and not (_choosing() and _foe_is_next()):
				_run_next()
	if Combat.autopilot and _notes == null:
		_auto_play(delta)
	_refresh()
	if _stage != null:
		_stage.sync(_world.position)
		_lens.transform = _stage.lens()
		_lens.visible = _stage.film < 0.05   # it is laid out for the resting camera


## Health on each side, for the music. Firefly alone still counts as Pip's side being nearly done.
func _follow_music() -> void:
	if over:
		return
	var left := 0.0
	var all := 0.0
	for f in foes:
		left += f.hp if f.alive() else 0
		all += f.max_hp
	_fight_music.follow(float(pip_hp) / pip_max, left / maxf(all, 1.0))


## The player is choosing something and the pace he picked says time stops for it.
func _choosing() -> bool:
	match int(GameSettings.value("battle_pace")):
		0:
			return menu != Menu.NONE
		1:
			return menu != Menu.NONE and menu != Menu.COMMANDS
	return false


## A foe that was ready before the window opened waits too; Pip's and Firefly's own moves never do.
func _foe_is_next() -> bool:
	return _queue[0].get_method() == &"_foe_turn"


## Every foe is beaten or freed.
func _all_down() -> bool:
	for f in foes:
		if f.alive():
			return false
	return true


## Nobody is left standing on Pip's side: he's down and Firefly is dim (or isn't in the party).
func _party_out() -> bool:
	return pip_down and (not firefly or light <= 0)


## The foes still in the fight, back to front.
func _alive() -> Array[BattleFoe]:
	var out: Array[BattleFoe] = []
	for f in foes:
		if f.alive():
			out.append(f)
	return out


## Battle time passes: the gauges fill and statuses wear off.
func _tick(delta: float) -> void:
	if pip_atb < 1.0 and pip_sleepy <= 0.0 and not pip_down:
		pip_atb = minf(pip_atb + delta * (Combat.HASTE if haste > 0.0 else 1.0) / Combat.PIP_ATB, 1.0)
	if firefly and light > 0 and ff_atb < 1.0:
		ff_atb = minf(ff_atb + delta / Combat.FIREFLY_ATB, 1.0)
	# Whose window opens: Pip's first, then hers (a gauge that's full waits its turn).
	if menu == Menu.NONE:
		if pip_atb >= 1.0 and pip_sleepy <= 0.0 and not pip_down:
			if pip_hypno > 0.0:
				# Hypnotised, his turn plays itself.
				pip_atb = 0.0
				_queue.append(_pip_hypnotised)
			else:
				_open_commands()
		# Hers waits out Pip's move too: open over his fart show, it took the presses meant for his tap.
		elif firefly and light > 0 and ff_atb >= 1.0 and _firefly_can_act() \
				and _queue.all(func(q: Callable) -> bool: return q.get_method() == &"_foe_turn"):
			_open_firefly()
	_tick_statuses(delta)
	for f in foes:
		if f.alive() and not f.queued and f.sleepy <= 0.0 and f.stopped <= 0.0:
			f.atb += delta * (Combat.SLOWED if f.slow > 0.0 else 1.0) / f.fill_time()
			if f.atb >= 1.0:
				f.queued = true
				_queue.append(_foe_turn.bind(f))
	bubble = maxf(bubble - delta, 0.0)
	murky = maxf(murky - delta, 0.0)
	haste = maxf(haste - delta, 0.0)
	protect = maxf(protect - delta, 0.0)


## Statuses wear off, and Stinky takes its health as time passes.
func _tick_statuses(delta: float) -> void:
	if pip_sleepy > 0.0:
		pip_sleepy = maxf(pip_sleepy - delta, 0.0)
		if pip_sleepy <= 0.0:
			_pip_wakes()
	if pip_hypno > 0.0:
		pip_hypno = maxf(pip_hypno - delta, 0.0)
		if pip_hypno <= 0.0:
			_float(PIP_AT + Vector2(0, -380), "Snapped out of it", WHITE, 38)
	if regen > 0.0 and not pip_down:
		regen = maxf(regen - delta, 0.0)
		_regen_tick -= delta
		if _regen_tick <= 0.0:
			_regen_tick = Combat.REGEN_TICK
			var gain := mini(Combat.REGEN_HP, pip_max - pip_hp)
			if gain > 0:
				pip_hp += gain
				_float(PIP_AT + Vector2(randf_range(-30, 30), -300), str(gain), Color(0.5, 1.0, 0.55), 44)
	if pip_stinky > 0.0 and not pip_down:
		pip_stinky = maxf(pip_stinky - delta, 0.0)
		_pip_stink_tick -= delta
		if _pip_stink_tick <= 0.0:
			_pip_stink_tick = Combat.STINKY_TICK
			var r := Combat.PIP_STINKY_DMG
			_hurt_pip(randi_range(r.x, r.y), Color(0.75, 0.95, 0.45), false)
	for f in foes:
		f.slow = maxf(f.slow - delta, 0.0)
		f.stopped = maxf(f.stopped - delta, 0.0)
		if f.sleepy > 0.0 and f.alive():
			f.sleepy = maxf(f.sleepy - delta, 0.0)
			if f.sleepy <= 0.0:
				_foe_wakes(f)
		if f.stinky > 0.0 and f.alive():
			f.stinky = maxf(f.stinky - delta, 0.0)
			f.stink_tick -= delta
			if f.stink_tick <= 0.0:
				f.stink_tick = Combat.STINKY_TICK
				var r := Combat.STINKY_DMG
				_sicken(f, randi_range(r.x, r.y), Color(0.75, 0.95, 0.45), false)


func _run_next() -> void:
	_busy = true
	var act: Callable = _queue.pop_front()
	await act.call()
	_busy = false


# --- Choosing ---

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if _waiting_for_a:
		if event.is_action_pressed("talk"):
			get_viewport().set_input_as_handled()
			_confirmed.emit()
		return
	if is_instance_valid(_ring):   # every press is the combo's while it is up, and for a moment after
		get_viewport().set_input_as_handled()
		_ring.feed(event)
		return
	if over or Combat.autopilot:
		return
	if _notes != null:
		get_viewport().set_input_as_handled()
		_notes.feed(event)
		return
	# A tap on the prompt. TouchControls swallows the touch itself, so what gets here is the click made from it.
	if BattleNotes.opens(event) or (event is InputEventMouseButton and event.is_pressed()
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
			and Rect2(1480, 112, 440, 70).has_point((event as InputEventMouseButton).position)):
		get_viewport().set_input_as_handled()
		_want_notes = true
		return
	if menu == Menu.NONE:
		return
	if menu == Menu.FIREFLY and event.is_action_pressed("cancel"):
		# She sits this one out, and is ready again sooner.
		get_viewport().set_input_as_handled()
		menu = Menu.NONE
		ff_atb = 0.5
		_show_menus()
		return
	var step := 0
	if event.is_action_pressed("move_up") or (menu == Menu.TARGET and event.is_action_pressed("move_left")):
		step = -1
	elif event.is_action_pressed("move_down") or (menu == Menu.TARGET and event.is_action_pressed("move_right")):
		step = 1
	if step != 0:
		get_viewport().set_input_as_handled()
		_step_cursor(step)
		return
	if event.is_action_pressed("cancel") and menu != Menu.COMMANDS and menu != Menu.FIREFLY:
		get_viewport().set_input_as_handled()
		_back()
		return
	if event.is_action_pressed("battle_feed") and (menu == Menu.COMMANDS or menu == Menu.FARTS):
		get_viewport().set_input_as_handled()
		_choose_command("Feed")
		return
	if event.is_action_pressed("battle_run") and (menu == Menu.COMMANDS or menu == Menu.FARTS):
		get_viewport().set_input_as_handled()
		_choose_command("Run")
		return
	if event.is_action_pressed("talk"):
		get_viewport().set_input_as_handled()
		_choose()


func _step_cursor(step: int) -> void:
	match menu:
		Menu.COMMANDS:
			cursor = wrapi(cursor + step, 0, commands.size())
		Menu.TARGET:
			target_index = wrapi(target_index + step, 0, _alive().size())
		_:
			sub_cursor = wrapi(sub_cursor + step, 0, _list_size())
			list_top = clampi(list_top, maxi(sub_cursor - LIST_ROWS + 1, 0), sub_cursor)
	_show_menus()


## Back out of a list or a target pick to where it came from.
func _back() -> void:
	match menu:
		Menu.TARGET:
			menu = _target_back
		_:
			menu = Menu.COMMANDS
	_show_menus()


func _choose() -> void:
	match menu:
		Menu.COMMANDS:
			_choose_command(commands[cursor])
		Menu.FARTS:
			var f: Dictionary = farts[sub_cursor]
			if pip_fp < int(f["cost"]):
				_flash_help("Not enough FP!")
				return
			match String(f["target"]):
				"one":
					_pick_target(func(t: BattleFoe) -> void: _commit(_pip_fart.bind(sub_cursor, t)), Menu.FARTS)
				_:
					_commit(_pip_fart.bind(sub_cursor, null))
		Menu.ITEMS:
			if items[sub_cursor] <= 0:
				_flash_help("None left!")
				return
			var idx := sub_cursor
			if String(item_rows[idx].get("target", "self")) == "foe":
				_pick_target(func(t: BattleFoe) -> void: _commit(_pip_item.bind(idx, t)), Menu.ITEMS)
			else:
				_commit(_pip_item.bind(idx, null))
		Menu.FIREFLY:
			var m: Dictionary = ff_rows[sub_cursor]
			if light < int(m["cost"]):
				_flash_help("Not enough Light!")
				return
			if m["effect"] == "heal" and pip_down:
				_flash_help("Pip's out cold! Pong salts first.")
				return
			var idx := sub_cursor
			match String(m["target"]):
				"one":
					_pick_target(func(t: BattleFoe) -> void: _commit_firefly(_firefly_move.bind(idx, t)),
							Menu.FIREFLY)
				_:
					_commit_firefly(_firefly_move.bind(idx, null))
		Menu.TARGET:
			var alive := _alive()
			if alive.is_empty():
				return
			_target_done.call(alive[clampi(target_index, 0, alive.size() - 1)])


func _choose_command(command: String) -> void:
	match command:
		"Bonk", "Limit":
			var is_limit := limit >= 1.0
			_pick_target(func(t: BattleFoe) -> void:
				_commit(_pip_limit.bind(t) if is_limit else _pip_bonk.bind(t)), Menu.COMMANDS)
		"Swing":
			_pick_target(func(t: BattleFoe) -> void: _commit(_pip_swing.bind(t)), Menu.COMMANDS)
		"Fart":
			menu = Menu.FARTS
			sub_cursor = 0
			list_top = 0
			_show_menus()
		"Feed":
			if not firefly:
				return
			if light >= light_max:
				_flash_help("She's already glowing brightly!")
			elif pip_fp < Combat.FEED_FP:
				_flash_help("Not enough FP!")
			else:
				_commit(_pip_feed)
		"Item":
			if item_rows.is_empty():
				_flash_help("There's nothing in Pip's pockets!")
				return
			menu = Menu.ITEMS
			sub_cursor = 0
			list_top = 0
			_show_menus()
		"Defend":
			_commit(_pip_defend)
		"Run":
			if not bool(group.get("can_run", true)):
				_flash_help("There's no getting away from this one!")
			else:
				_commit(_pip_run)


## With one foe left the pick is made for him; otherwise a pointer asks which, and `done` takes the foe.
func _pick_target(done: Callable, back: Menu) -> void:
	var alive := _alive()
	if alive.size() <= 1:
		done.call(alive[0] if not alive.is_empty() else null)
		return
	_target_done = done
	_target_back = back
	target_index = 0
	menu = Menu.TARGET
	_show_menus()


## Pip's choice is made: the windows close, his gauge empties and the move waits its turn.
func _commit(act: Callable) -> void:
	menu = Menu.NONE
	pip_atb = 0.0
	defending = false
	_queue.append(_pip_go.bind(act))
	_show_menus()


func _commit_firefly(act: Callable) -> void:
	menu = Menu.NONE
	ff_atb = 0.0
	_queue.append(_firefly_go.bind(act))
	_show_menus()


## Pip's chosen move, unless he's dropped off (or been hypnotised) while it waited its turn.
func _pip_go(act: Callable) -> void:
	if pip_sleepy > 0.0 or pip_hypno > 0.0 or pip_down:
		return
	await act.call()


func _firefly_go(act: Callable) -> void:
	if light <= 0:
		return
	await act.call()


func _open_commands() -> void:
	commands.clear()
	commands.append("Limit" if limit >= 1.0 else "Bonk")
	if Gear.held() != "":
		commands.append("Swing")
	commands.append("Fart")
	if firefly:
		commands.append("Feed")
	commands.append_array(["Item", "Defend", "Run"])
	menu = Menu.COMMANDS
	cursor = 0
	_show_menus()
	if limit >= 1.0:
		_queue.append(_explain.bind("limit", true))


func _open_firefly() -> void:
	ff_rows = _firefly_rows()
	menu = Menu.FIREFLY
	sub_cursor = 0
	list_top = 0
	_show_menus()


## Whether she has the Light for anything. If not, her window stays shut, or it would hold the fight up for good.
func _firefly_can_act() -> bool:
	for row: Dictionary in _firefly_rows():
		if light >= int(row["cost"]) and not (pip_down and row["effect"] == "heal"):
			return true
	return false


## Firefly's list: her moves, and with Pip down the revive treats she can waft under his nose.
func _firefly_rows() -> Array:
	var rows := ff_moves.duplicate()
	if pip_down:
		for it: Dictionary in Combat.items():
			if it.has("revive") and Combat.item_count(it["id"]) > 0:
				rows.append({"id": it["id"], "name": it["name"], "cost": 0, "target": "pip", "effect": "revive",
						"item": it["id"], "fraction": float(it["revive"]), "help": it["help"]})
	return rows


func _list_size() -> int:
	match menu:
		Menu.FARTS:
			return farts.size()
		Menu.FIREFLY:
			return ff_rows.size()
	return item_rows.size()


## A target that's still standing: the one picked, or the first foe left.
func _live_target(t: BattleFoe) -> BattleFoe:
	if t != null and t.alive():
		return t
	var alive := _alive()
	return alive[0] if not alive.is_empty() else null


# --- Pip's moves ---

func _pip_bonk(target: BattleFoe) -> void:
	var t := _live_target(target)
	if t == null:
		return
	# He runs over, headbutts it or swings what he is holding at it (Slash, Bong, Slap), and runs back.
	_talk.say(["bonk"], null, 0.5)
	var bonk_at := t.at + Vector2(250, 40) * t.draw_scale / 1.45
	_pip_heading = (t.at - PIP_AT).normalized()
	_pip_gait = "run"
	if _stage != null:
		_stage.shot(_stage.by(PIP_AT, t.at, -1.3, 0.35, 0.55), _stage.by(PIP_AT, t.at, 1.5, 0.0, 0.5), 55.0, 0.0, true)
		_stage.shot(_stage.by(bonk_at, t.at, -1.5, 0.5, 0.45), _stage.on_ground(t.at) + Vector3.UP * 0.5, 50.0, 0.4, true)
	await _move(_pip_sprite, bonk_at, 0.38)
	_pip_gait = "idle"
	var hit: float = Combat.MURKY_HIT if murky > 0.0 else Combat.ATTACK["hit"]
	if t.sleepy > 0.0:
		hit = 1.0
	var lands := randf() < hit
	var with := Gear.held()
	var move := &"butt" if with == "" else &"swing"
	var wind := 0.08 if with == "" else 0.27   # the swing goes back over his shoulder first
	_pip_live.fight_pose().play(move)
	if with != "":
		_fight_sound("throw", 0.8)
	if _stage != null:   # side on for the knock
		var knock := _stage.by(t.at, PIP_AT, 0.45, 0.0, 0.5)
		_stage.shot(_stage.by(t.at, PIP_AT, 0.7, 3.0, 0.35), knock, 42.0, 0.0, true)
		_stage.shot(_stage.by(t.at, PIP_AT, 0.5, 2.7, 0.35), knock, 40.0, 0.8, true)
	if not lands:
		_foe_dodges(t)
	var tw := create_tween()
	tw.tween_interval(wind - 0.08)
	tw.tween_property(_pip_sprite, "position", bonk_at + Vector2(-60, -10), 0.08)
	tw.tween_property(_pip_sprite, "position", bonk_at, 0.12)
	await get_tree().create_timer(wind).timeout
	if lands:
		var r: Vector2i = Combat.ATTACK["dmg"]
		var dmg := randi_range(r.x, r.y) + Combat.bonk_bonus()
		if t.sleepy > 0.0:
			dmg = roundi(dmg * Combat.RUDE_AWAKENING)
			_float(_head(t, 90.0), "Rude awakening!", GOLD, 40)
		_hurt_foe(t, dmg)
		# A longer Bonk (Levels): more headbutts, each worth a share of the first, while there is anything to butt.
		for again in Levels.bonks() - 1:
			await _pause(0.3 if with == "" else 0.45)
			if not t.alive():
				break
			_pip_live.fight_pose().play(move)
			var more := create_tween()
			more.tween_interval(wind - 0.08)
			more.tween_property(_pip_sprite, "position", bonk_at + Vector2(-60, -10), 0.08)
			more.tween_property(_pip_sprite, "position", bonk_at, 0.12)
			await get_tree().create_timer(wind).timeout
			_hurt_foe(t, maxi(roundi(dmg * Levels.extra_bonk()), 1))
	else:
		_float(_head(t), "Miss", WHITE)
		if _stage != null:
			_stage.lean_back()
	if tw.is_running():
		await tw.finished
	if _stage != null:
		await _pause(0.22)
		_stage.home(0.5)
	if not lands or t.alive():
		_talk.say(["bonked" if lands else "bonk miss"], t, 0.55)
	_pip_heading = (PIP_AT - t.at).normalized()
	_pip_gait = "run"
	await _move(_pip_sprite, PIP_AT, 0.38)
	_pip_gait = "idle"
	_pip_heading = PIP_FACING
	await _pause(0.25)


## What swinging it is called: a sword slashes, a fish slaps.
func _swing_word() -> String:
	return String(Inventory.item(Gear.held(), "swing", "Swing"))


## What a command is called on screen. With something in his hand Bonk is its verb, and the blow at all of them a big one.
func _command_word(command: String) -> String:
	match command:
		"Feed":
			return "Feed Firefly"
		"Swing":
			return "Big " + _swing_word()
		"Bonk":
			return "Bonk" if Gear.held() == "" else _swing_word()
	return command


## He runs in among them and swings what he is holding all the way round.
func _pip_swing(target: BattleFoe) -> void:
	var t := _live_target(target)
	if t == null:
		return
	var swing_at := t.at + Vector2(270, 40) * t.draw_scale / 1.45
	_pip_heading = (t.at - PIP_AT).normalized()
	_pip_gait = "run"
	if _stage != null:
		_stage.shot(_stage.by(PIP_AT, t.at, -1.3, 0.35, 0.55), _stage.by(PIP_AT, t.at, 1.5, 0.0, 0.5), 55.0, 0.0, true)
		_stage.shot(_stage.by(swing_at, t.at, -2.2, 0.9, 0.9), _stage.on_ground(t.at) + Vector3.UP * 0.5, 54.0, 0.4, true)
	await _move(_pip_sprite, swing_at, 0.38)
	_pip_gait = "idle"
	_pip_live.fight_pose().play(&"swing")
	_fight_sound("throw", 0.8)
	await get_tree().create_timer(0.27).timeout
	var struck := false
	for f in _alive():
		var hit: float = Combat.SWING["hit"] * (Combat.MURKY_HIT if murky > 0.0 else 1.0)
		if f.sleepy > 0.0:
			hit = 1.0
		if randf() >= hit:
			_foe_dodges(f)
			_float(_head(f), "Miss", WHITE)
			continue
		struck = true
		var r: Vector2i = Combat.ATTACK["dmg"]
		var dmg := float(randi_range(r.x, r.y) + Combat.bonk_bonus()) * (1.0 if f == t else float(Combat.SWING["rest"]))
		if f.sleepy > 0.0:
			dmg *= Combat.RUDE_AWAKENING
		_hurt_foe(f, maxi(roundi(dmg), 1))
	if not struck and _stage != null:
		_stage.lean_back()
	await _pause(0.45)
	if _stage != null:
		_stage.home(0.5)
	_pip_heading = (PIP_AT - t.at).normalized()
	_pip_gait = "run"
	await _move(_pip_sprite, PIP_AT, 0.38)
	_pip_gait = "idle"
	_pip_heading = PIP_FACING
	await _pause(0.25)


func _fight_sound(id: String, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load("res://assets/audio/skim/%s.ogg" % id)
	p.bus = GameSettings.bus("Effects")
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## A fart from the list, aimed at `target` (a "one" fart), every foe ("all") or no one ("self").
func _pip_fart(i: int, target: BattleFoe) -> void:
	var f: Dictionary = farts[i]
	var t := _live_target(target)
	var mode := String(f["target"])
	if mode == "one" and t == null:
		return
	if GameState.get_flag(FREE_FARTS):
		pip_hp = pip_max
	else:
		pip_fp -= int(f["cost"])
	var id: String = f["id"]
	var brief := _stage != null and _shows.seen.has(id) and not _show_full and id != "compost"
	if _stage != null:
		_shows.brief = brief
		_shows.combo = String(f.get("combo", "talk"))
	_talk.hush()
	if not brief and id != "compost":
		_talk.say([id], null, 1.0, true)
	await _announce(f["name"], 0.0 if brief else 0.45)
	var effect := String(f["effect"])
	var power := power_up and effect != "bubble"
	power_up = false
	var colour := Color(0.72, 0.8, 0.4, 0.7)
	if id == "toot" and Levels.toot_colour().a > 0.0:
		colour = Color(Levels.toot_colour(), 0.7)
	match effect:
		"stink":
			colour = Color(0.55, 0.75, 0.2, 0.8)
		"squeak":
			colour = Color(0.95, 0.9, 0.6, 0.6)
		"bubble":
			colour = Color(0.6, 0.85, 1.0, 0.6)
	if power:
		colour = Color(1.0, 0.3, 0.2, 0.85)
	var aim := PIP_AT + Vector2(-600, -40)
	if mode == "one":
		aim = t.at
	elif mode == "all":
		aim = _middle_of_foes()
	var grade := "good"
	if _stage != null:
		grade = await _shows.play(id, t, _alive(), power)
	else:
		await _fart_at(mode != "self", colour, float(Combat.GRADE_CLOUD[grade]), true, aim)
	limit = minf(limit + float(Combat.GRADE_LIMIT[grade]), 1.0)
	var targets: Array[BattleFoe] = []
	if mode == "one":
		targets.append(t)
	elif mode == "all":
		targets.assign(_alive())
	for hit_foe in targets:
		await _fart_lands(hit_foe, f, grade, Combat.POWER_UP if power else 1.0, hit_foe == targets[0], brief)
	var ill := targets.filter(func(g: BattleFoe) -> bool: return g.alive() and g.sick >= CHUNDERS_AT)
	_fart_talk(id, grade, targets, ill, 0.6 if brief else 1.0)
	if _stage != null and not ill.is_empty():   # the gauges stand still for this, so it costs nobody a turn
		await _pause(0.5)
		for g: BattleFoe in ill:
			_chunder(g)
		await _pause(0.6)
	if effect == "bubble":
		bubble = Combat.BUBBLE_TIME * float(Combat.GRADE_DAMAGE[grade])
		if _stage != null:
			await _shows.curtain()
		_float(PIP_AT + Vector2(0, -330), _called("bubble") + "!", Color(0.6, 0.85, 1.0), 40)
		await _pause(0.1 if brief else 0.5)
		await _explain("bubble", brief)
	await _pause(0.65 if brief else 0.7)
	if _stage != null:
		await _shows.curtain()
	_end_announce()
	if _all_down():
		return
	var scene := _scene_of(id)
	var after := "after miss" if grade == "miss" else "after perfect" if grade == "perfect" and randf() < 0.35 else "after " + scene
	if scene == "bubble" and grade != "miss" and not _dutched and _talk.say(["dutch oven"], null, 1.0, true):
		_dutched = true   # the first bubble that works (the user, 2026-12-31); after that, whatever anybody likes
	else:
		_talk.say([after, "after perfect"], null, 0.5 if brief else 1.0, true)


## Compost cloud's words are about whichever scene it was.
func _scene_of(id: String) -> String:
	return "compost " + CompostShows._last if id == "compost" else id


## One of those a fart reached has something to say about it. Those it finished off are busy.
func _fart_talk(id: String, grade: String, targets: Array[BattleFoe], ill: Array, chance: float) -> void:
	# Only Snoozer's lines are for a foe who has nodded off: anything else is said by somebody awake.
	var left := targets.filter(func(g: BattleFoe) -> bool: return g.alive() and not g.freed and (g.sleepy > 0.0) == (id == "snooze"))
	if left.is_empty():
		return
	var who: BattleFoe = left.pick_random()
	if grade == "miss":
		_talk.say(["hit miss"], who, chance, true)
	elif who in ill and randf() < 0.5:
		_talk.say(["sick"], who, chance, true)
	elif id == "snooze":
		_talk.say(["hit snooze"], who, chance, true)
	else:
		_talk.say(["hit " + _scene_of(id), "hit"], who, chance, true)


## The ring closes on the spot `where` gives (a Callable, as the camera moves) and the player taps. `combo` is what to press before it closes
## (FartRing). The setting gives more time, leaves the combo out or does without all of it; a fight that plays itself is always "good".
func _timed_tap(where: Callable, combo := "talk") -> String:
	var setting := int(GameSettings.value("fart_tap"))
	if setting == 2:
		await get_tree().create_timer(0.5, true, false, true).timeout
		return "good"
	_ring = FartRing.new()
	_ring.where = where
	_ring.wide = setting == 1
	if setting != 3 and not Combat.autopilot:
		_ring.steps = FartRing.steps_of(combo)
	_ring.auto = "good" if Combat.autopilot else ""
	_ring.position = where.call()
	_ui.add_child(_ring)
	var grade: String = await _ring.done
	if grade != "good":
		_float(_ring.position - Vector2(0, 190), grade.capitalize() + "!", GOLD if grade == "perfect" else GREY, 56, true)
	return grade


func _fart_sound(grade: String, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = PipSounds.fart_stream()
	p.bus = GameSettings.bus("Effects")
	p.pitch_scale = pitch * float({"perfect": 0.72, "good": 1.0, "miss": 1.7}[grade])
	p.volume_db = {"perfect": 3.0, "good": 0.0, "miss": -8.0}[grade]
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## What a fart does to one foe it reaches, at `grade`. `explains`: it says what its status is, once for everybody it reaches.
func _fart_lands(f: BattleFoe, fart: Dictionary, grade := "good", mult := 1.0, explains := true, brief := false) -> void:
	var r := BattleData.range_of(fart.get("dmg", [0, 0]))
	var effect := String(fart["effect"])
	match effect:
		"damage":
			_sicken(f, roundi(Combat.graded(randi_range(r.x, r.y), grade) * mult))
		"stink":
			_sicken(f, roundi(Combat.graded(randi_range(r.x, r.y), grade) * mult))
			f.stinky = Combat.STINKY_TIME
			f.stink_tick = Combat.STINKY_TICK
			_float(_head(f, 80.0), _called("stinky") + "!", Color(0.75, 0.95, 0.45), 40)
			if f.alive() and not f.spell and explains:
				await _pause(0.0 if brief else 0.5)
				await _explain("foe_stinky", brief)
		"squeak":
			_sicken(f, roundi(Combat.graded(randi_range(r.x, r.y), grade) * mult))
			if f.ready_move != "":
				f.ready_move = ""
				f.atb = 0.0
				_float(_head(f, 80.0), "Popped!", GOLD, 44)
				await _deflate(f)
			else:
				f.atb = maxf(f.atb - 0.6, 0.0)
				_float(_head(f, 80.0), "Startled!", GOLD, 40)
		"snooze":
			if f.sleepy > 0.0:
				_float(_head(f, 80.0), "Already asleep", WHITE, 40)
			elif randf() < float(f.data.get("sleep_resist", 0.0)):
				_float(_head(f, 80.0), "Shrugged it off", WHITE, 40)
			else:
				_foe_falls_asleep(f, Combat.SLEEPY_TIME * float(Combat.GRADE_DAMAGE[grade]))
				await _pause(0.0 if brief else 0.5)
				await _explain("foe_sleepy", brief)
	# A big enough smell breaks the murk's spell: Stink cloud always, the others now and then.
	if f.spell and effect != "snooze" and f.alive():
		if effect == "stink" or randf() < Combat.UNSPELL_CHANCE:
			await _pause(0.4)
			await _break_spell(f)
		else:
			_float(_head(f, 140.0), "Its eyes flicker…", Color(0.8, 0.6, 1.0), 36)


## A fart's damage: it hurts, and it makes the foe that much greener (on a road, `_look_sick`).
func _sicken(f: BattleFoe, dmg: int, colour := WHITE, wakes := true) -> void:
	f.sick = minf(f.sick + float(dmg) / f.max_hp, 1.0)
	_hurt_foe(f, dmg, colour, wakes)


## The greener it is, the more it swells and sways, and now and then it nearly brings something up.
func _look_sick(f: BattleFoe, delta: float) -> void:
	f._green = move_toward(f._green, f.sick, delta * 0.9)
	if f._green <= 0.0 or f.fainting:
		return
	var k := smoothstep(0.0, 0.85, f._green)
	f.sprite.self_modulate = Color.WHITE.lerp(SICK_GREEN, k)
	f.live.wobble = 1.0 + 1.6 * k
	f.gag -= delta
	if f.gag <= 0.0 and f.alive() and f.sick >= CHUNDERS_AT and not _busy:
		f.gag = randf_range(2.2, 4.0)
		var heave := create_tween()
		for i in 2:
			heave.tween_property(f.live, "squash", -0.2, 0.14)
			heave.tween_property(f.live, "squash", 0.24, 0.12)
		heave.tween_property(f.live, "squash", 0.0, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_stage.chunder(f.at, _tall(f), BILE, 0.3)
		_talk.say(["sick"], f, 0.2)


## Up it comes: a swell, a heave, and most of it over the road towards Pip.
func _chunder(f: BattleFoe) -> void:
	f.gag = randf_range(2.2, 4.0)
	var heave := create_tween()
	heave.tween_property(f.live, "squash", 0.3, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	heave.tween_callback(func() -> void: _stage.chunder(f.at, _tall(f), BILE))
	heave.tween_property(f.live, "squash", -0.34, 0.1)
	heave.tween_property(f.live, "squash", 0.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _tall(f: BattleFoe) -> float:
	return float(f.data["size"]["height"]) * RoadFoes.PIP_TALL


## Feed: Pip lets one go toward Firefly, and she gobbles the FP up as Light.
func _pip_feed() -> void:
	pip_fp -= Combat.FEED_FP
	await _announce("Feed Firefly")
	if _stage != null:
		await _shows.feed()
	else:
		await _fart_at(true, Color(0.9, 0.95, 0.5, 0.7), 0.7, true, FIREFLY_AT + Vector2(0, -60))
	var gain := Combat.feed_gain(light, light_max)
	var was_dim := light <= 0
	light += gain
	_glow_flare(2.2)
	_float(FIREFLY_AT + Vector2(0, -190), "+%d Light" % gain, LIGHT_YELLOW, 48)
	if was_dim:
		_float(FIREFLY_AT + Vector2(0, -250), "Firefly flares back up!", WHITE, 36)
		ff_atb = maxf(ff_atb, 0.4)
	await _pause(0.8)
	if _stage != null:
		await _shows.curtain()
	_end_announce()
	_talk.say(["feed"], null, 0.8, true)


## A treat from the bag, on Pip, on Firefly, on both, or thrown at `target` (what each does is in items.json; the
## effects are listed in docs/recipes/battle-data.md).
func _pip_item(i: int, target: BattleFoe) -> void:
	var it: Dictionary = item_rows[i]
	items[i] -= 1
	Combat.use_item(it["id"])
	await _announce(it["name"])
	if it.has("throw"):
		await _throw_at(it, _live_target(target))
		_end_announce()
		return
	_flash(_pip_sprite, Color(1.4, 2.0, 1.4))
	if it.has("everything"):
		pip_hp = pip_max
		pip_fp = fp_max
		_float(PIP_AT + Vector2(0, -300), "Everything back!", Color(0.5, 1.0, 0.55), 48)
		if firefly:
			light = light_max
			ff_atb = maxf(ff_atb, 0.4)
			_glow_flare(2.4)
	if it.has("heal"):
		var gain := mini(int(it["heal"]), pip_max - pip_hp)
		pip_hp += gain
		_float(PIP_AT + Vector2(0, -300), str(gain), Color(0.5, 1.0, 0.55))
	if it.has("fp"):
		var fp := mini(int(it["fp"]), fp_max - pip_fp)
		pip_fp += fp
		_float(PIP_AT + Vector2(0, -300), "%d FP" % fp, Color(0.55, 0.8, 1.0))
	if it.has("light") and firefly:
		var lg := mini(int(it["light"]), light_max - light)
		_give_light(lg)
	if it.has("relight") and firefly:
		var floor_light := ceili(light_max * float(it["relight"]))
		if light < floor_light:
			_give_light(floor_light - light)
	if it.has("cure"):
		_cure_pip(it["cure"])
	if it.has("buff"):
		_give_buffs(it["buff"])
	await _pause(0.9)
	_end_announce()


## Light for Firefly from a treat; if she was dim, it brings her round.
func _give_light(amount: int) -> void:
	var was_dim := light <= 0
	light += amount
	_glow_flare(1.8)
	_float(FIREFLY_AT + Vector2(0, -190), "+%d Light" % amount, LIGHT_YELLOW, 44)
	if was_dim:
		_float(FIREFLY_AT + Vector2(0, -250), "Firefly flares back up!", WHITE, 36)
		ff_atb = maxf(ff_atb, 0.4)


## A buff treat: haste, protect and regen run for the seconds it gives; power makes the next fart hit harder.
func _give_buffs(buff: Dictionary) -> void:
	if buff.has("haste"):
		haste = float(buff["haste"])
		_float(PIP_AT + Vector2(0, -380), "Haste!", Color(1.0, 0.92, 0.5), 40)
	if buff.has("protect"):
		protect = float(buff["protect"])
		_float(PIP_AT + Vector2(0, -380), "Shielded!", Color(0.6, 0.85, 1.0), 40)
	if buff.has("regen"):
		regen = float(buff["regen"])
		_regen_tick = Combat.REGEN_TICK
		_float(PIP_AT + Vector2(0, -380), "Regen!", Color(0.5, 1.0, 0.55), 40)
	if buff.get("power", false):
		power_up = true
		_float(PIP_AT + Vector2(0, -380), "Next fart hits harder!", Color(1.0, 0.5, 0.4), 38)


## A thrown treat: it slows the foe's gauge or holds it still.
func _throw_at(it: Dictionary, f: BattleFoe) -> void:
	if f == null:
		return
	var dir := (f.at - PIP_AT).normalized()
	_puff(PIP_AT + Vector2(-60, -200), dir, Color(0.85, 0.95, 1.0, 0.8), 24, 800.0, 8.0)
	await _pause(0.5)
	var th: Dictionary = it["throw"]
	if th.has("slow"):
		f.slow = float(th["slow"])
		_float(_head(f, 80.0), _called("slow") + "!", Color(0.6, 0.85, 1.0), 44)
	if th.has("stop"):
		f.stopped = float(th["stop"])
		_float(_head(f, 80.0), "Stuck fast!", GOLD, 44)
	_flash(f.sprite, Color(1.4, 1.8, 2.2))
	await _pause(0.6)
	await _explain("slow" if th.has("slow") else "stopped")


func _pip_defend() -> void:
	defending = true
	var t := create_tween()
	t.tween_property(_pip_sprite, "scale", Vector2(PIP_SCALE * 1.08, PIP_SCALE * 0.9), 0.12)
	t.tween_property(_pip_sprite, "scale", Vector2.ONE * PIP_SCALE, 0.2)
	_float(PIP_AT + Vector2(0, -300), "Defend", WHITE, 38)
	await t.finished
	await _pause(0.3)


## Run: a chance that's better against slow foes, and better each time he tries again.
func _pip_run() -> void:
	var total := 0.0
	var count := 0
	for f in _alive():
		total += f.fill_time()
		count += 1
	var chance := Combat.run_chance(total / maxi(count, 1), _run_tries)
	await _announce("Pip makes a break for it!")
	_pip_heading = Vector2(1, 0.15)
	_pip_gait = "run"
	if randf() < chance:
		ran = true
		var t := create_tween()
		t.tween_property(_pip_sprite, "position", PIP_AT + Vector2(900, 60), 0.7).set_trans(Tween.TRANS_QUAD)
		if firefly:
			t.parallel().tween_property(_ff_sprite, "position:x", FIREFLY_AT.x + 900.0, 0.8)
			t.parallel().tween_property(_ff_glow, "position:x", FIREFLY_AT.x + 900.0, 0.8)
		await t.finished
		_float(Vector2(1500, 500), "Got away safely!", WHITE, 56)
		await _pause(0.5)
	else:
		_run_tries += 1
		await _pause(0.3)
		_pip_gait = "idle"
		_pip_heading = PIP_FACING
		_float(PIP_AT + Vector2(0, -300), "Couldn't get away!", WHITE, 44)
		_talk.say(["stuck"], null, 0.7)
		await _pause(0.6)
	_end_announce()


## The Limit Break: Pip turns his back on the foe and lets go of everything, in three blasts.
func _pip_limit(target: BattleFoe) -> void:
	var t := _live_target(target)
	if t == null:
		return
	limit = 0.0
	_talk.hush()
	_talk.say(["limit"], null, 1.0, true)
	await _announce(Combat.LIMIT["name"])
	if _stage != null:
		var each := floori(randi_range((Combat.LIMIT["dmg"] as Vector2i).x, (Combat.LIMIT["dmg"] as Vector2i).y) / 3.0)
		await _shows.limit(t, func(_blast: int) -> BattleFoe:
			var on := _live_target(t)
			if on != null:
				_hurt_foe(on, each)
			return _live_target(t))
		await _shows.curtain()
		_end_announce()
		_talk.say(["after limit"], null, 1.0, true)
		return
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
		await _fart_at(true, Color(0.8, 0.85, 0.35, 0.85), 1.8, blast == 2, t.at)
		var share := floori(total / 3.0)
		t = _live_target(t)
		if t != null:
			_hurt_foe(t, total - share * 2 if blast == 2 else share)
		await _pause(0.15)
		if t == null:
			break  # the last foe fell before the last blast
	flash.queue_free()
	await _pause(0.6)
	_end_announce()


## The screen goes white for a blink.
func _white() -> void:
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 0.9, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(flash)
	var t := create_tween()
	t.tween_property(flash, "color:a", 0.5 * GameSettings.flash_colour(Color(2, 2, 2)).r / 2.0, 0.05)
	t.tween_property(flash, "color:a", 0.0, 0.3)
	t.tween_callback(flash.queue_free)


## The wash of Tide-turner takes a foe's feet from under it.
func _swept(f: BattleFoe, after: float) -> void:
	var t := create_tween()
	t.tween_interval(after + 0.01)
	t.tween_property(f.sprite, "position", f.at + Vector2(-110, -10), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_method(func(k: float) -> void: _stage.lift(sin(k * PI) * 0.35, f.sprite), 0.0, 1.0, 0.3)
	t.tween_property(f.sprite, "position", f.at, 0.5).set_trans(Tween.TRANS_SINE)


# --- Firefly's moves ---

func _firefly_move(i: int, target: BattleFoe) -> void:
	var m: Dictionary = ff_rows[i]
	var mode := String(m["target"])
	var t := _live_target(target)
	if mode == "one" and t == null:
		return
	light -= int(m["cost"])
	await _announce("Firefly: %s" % m["name"])
	var effect := String(m["effect"])
	_glow_flare(2.4 if effect != "heal" and effect != "revive" else 1.6)
	if effect in ["light", "flash"]:
		_talk.say(["glow"], null, 0.4)
	await _pause(0.35)
	match effect:
		"light":
			var hit_foes: Array[BattleFoe] = []
			if mode == "all":
				hit_foes.assign(_alive())
			else:
				hit_foes.append(t)
			for f in hit_foes:
				var r := Combat.firefly_damage(m, f.tags)
				_light_burst(f)
				_hurt_foe(f, randi_range(r.x, r.y), LIGHT_YELLOW)
				if f.spell and f.alive() and "murk" in f.tags:
					pass
		"flash":
			var r := Combat.firefly_damage(m, t.tags)
			_light_burst(t, 1.6)
			_hurt_foe(t, randi_range(r.x, r.y), LIGHT_YELLOW)
			if t.alive():
				t.atb = maxf(t.atb - Combat.FLASH_KNOCKBACK, 0.0)
				_float(_head(t, 80.0), "Dazzled!", GOLD, 40)
				if t.spell and randf() < Combat.FLASH_FREES:
					await _pause(0.4)
					await _break_spell(t)
			if pip_sleepy > 0.0 or pip_hypno > 0.0:
				pip_sleepy = 0.0
				pip_hypno = 0.0
				_pip_live.rest = PipLive3D.Rest.STAND
				_float(PIP_AT + Vector2(0, -380), "Firefly's flash opens his eyes!", GOLD, 38)
		"revive":
			Combat.use_item(String(m["item"]))
			if pip_down:
				_pip_revives(float(m["fraction"]))
		"heal":
			if pip_down:
				return
			var r := BattleData.range_of(m.get("heal", [0, 0]))
			var gain := mini(randi_range(r.x, r.y), pip_max - pip_hp)
			pip_hp += gain
			_flash(_pip_sprite, Color(1.5, 1.7, 1.2))
			_float(PIP_AT + Vector2(0, -300), str(gain), Color(0.5, 1.0, 0.55))
	if light <= 0:
		_float(FIREFLY_AT + Vector2(0, -190), "Firefly dims…", GREY, 40)
	await _pause(0.7)
	_end_announce()


# --- The foes ---

func _foe_turn(f: BattleFoe) -> void:
	f.queued = false
	f.atb = 0.0
	if not f.alive() or f.sleepy > 0.0:
		return
	if not f.angry and float(f.data["angry_at"]) > 0.0 and f.hp <= ceili(f.max_hp * float(f.data["angry_at"])):
		f.angry = true
		await _announce("The %s seethes!" % f.name.to_lower())
		f.sprite.self_modulate = Color(1.2, 0.78, 0.85)
		await _wobble(f)
		await _pause(0.4)
		await _explain("angry")
		_end_announce()
	var swollen := f.ready_move != ""
	var move := f.pick_move()
	if _opening_move != "" and not swollen and not f.move_named(_opening_move).is_empty():
		move = f.move_named(_opening_move).duplicate()
		move["sure"] = true
		_opening_move = ""
	await _foe_move(f, move)
	if swollen and f.alive():
		await _deflate(f)


## A foe's move: it lunges at Pip (or, now and then, at Firefly) or casts from where it stands, then the damage
## and the effect.
func _foe_move(f: BattleFoe, move: Dictionary) -> void:
	var kind := String(move.get("kind", "lunge"))
	var dmg_range := BattleData.range_of(move["dmg"])
	# Firefly takes a foe's hit now and then; with Pip down she takes them all.
	var sure := bool(move.get("sure", false))
	var at_firefly := (not sure and firefly and light > 0 and kind != "swell" and dmg_range.y > 0
			and (pip_down or randf() < Combat.FIREFLY_TARGETED))
	var aim := FIREFLY_AT + Vector2(0, -60) if at_firefly else PIP_AT
	var dir := (aim - f.at).normalized()
	await _announce(move["name"])
	var clip := String(move.get("clip", ""))
	if clip != "":
		f.live.play(clip)
	if kind == "swell":
		f.ready_move = String(move["next"])
		var st := create_tween()
		st.tween_property(f.sprite, "scale", Vector2.ONE * f.draw_scale * 1.22, 0.6).set_trans(Tween.TRANS_ELASTIC)
		await st.finished
		_float(_head(f, 120.0), _called("swelling") + "!", GOLD, 40)
		await _pause(0.6)
		await _explain("swelling")
		_end_announce()
		return
	var lands := sure or randf() < float(move["hit"])
	await _wind_up(f, dir, not kind in ["cast", "spit"])
	var effect := String(move.get("effect", ""))
	var reach := float(move.get("reach", 170.0))
	var dodges := not lands and not at_firefly and not pip_down and pip_sleepy <= 0.0
	match kind:
		"cast":
			var colour := Color(0.45, 0.2, 0.6, 0.8)
			if effect == "stinky":
				colour = Color(0.45, 0.6, 0.15, 0.85)
			_puff(f.at + Vector2(80, -200 * f.draw_scale / 1.45), dir, colour, 40, 800.0, 16.0)
			_go_home(f)
			await _pause(0.35)
		"spit":
			_puff(f.at + Vector2(80, -150), dir, Color(0.3, 0.15, 0.4, 0.85), 30, 900.0, 12.0)
			f.sprite.position = f.at
			await _lunge(f.sprite, dir * reach)
		_:
			if _stage != null:
				await _leap_at(f, aim, at_firefly, dodges)
			else:
				await _lunge(f.sprite, dir * reach)
	if dodges and (_stage == null or kind in ["cast", "spit"]):
		_pip_dodges()
	f.live.squash = 0.0
	if bool(move.get("big", false)):
		_shake_world(26.0, 0.6)
		_puff(aim + Vector2(0, -120), Vector2.UP, Color(0.3, 0.12, 0.4, 0.8), 70, 700.0, 180.0)
	if not lands:
		if _stage != null:
			_stage.lean_back()
		_float(aim + Vector2(0, -300 if not at_firefly else -140), "Miss", WHITE)
		if not at_firefly:
			_talk.say(["dodged"], f, 0.5)
	elif at_firefly:
		if dmg_range.y > 0:
			_hurt_firefly(randi_range(dmg_range.x, dmg_range.y))
			if light <= 0:
				await _pause(0.6)
				await _explain("light", true)
	else:
		if dmg_range.y > 0:
			var dmg := float(randi_range(dmg_range.x, dmg_range.y))
			if bubble > 0.0 or protect > 0.0:
				dmg *= 0.5
			if defending:
				dmg *= 0.5
			dmg = Gear.cut(dmg)
			_hurt_pip(maxi(roundi(dmg), 1))
		if effect != "" and not pip_down and randf() < float(move.get("chance", 1.0)):
			await _apply_to_pip(effect)
		elif dmg_range.y == 0 and effect == "":
			_float(PIP_AT + Vector2(0, -300), "…", WHITE)
	_back_to_idle(f)
	await _pause(0.6)
	if _stage != null:
		_stage.home()
		if _stage.push > 0.02:
			_stage.lean_back()
	_end_announce()


## Before a blow the foe draws back and gathers itself, shaking, so it can be seen coming.
func _wind_up(f: BattleFoe, dir: Vector2, close := false) -> void:
	if _stage != null and close:   # from the floor in front of it
		var tall := _tall(f)
		var look := _stage.on_ground(f.at) + Vector3.UP * tall * 0.55
		_stage.shot(_stage.by(f.at, PIP_AT, 1.3 + tall, 0.7, 0.2), look, 44.0, 0.0, true)
		_stage.shot(_stage.by(f.at, PIP_AT, 0.95 + tall, 0.5, 0.2), look, 42.0, 0.55, true)
	elif _stage != null:
		_stage.lean(f.at, 0.09, 0.4)
	var t := create_tween()
	t.tween_property(f.live, "squash", -0.3, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(f.sprite, "position", f.at - dir * 60.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for i in 4:
		t.tween_property(f.sprite, "position", f.at - dir * 60.0 + Vector2(7 if i % 2 == 0 else -7, 0), 0.035)
	t.tween_property(f.live, "squash", 0.3, 0.07)
	await t.finished


## In the world a foe comes all the way: through the air on to Pip (or up at Firefly), and back the same way. Gives back when
## it gets there; the way home goes on by itself.
func _leap_at(f: BattleFoe, aim: Vector2, at_firefly: bool, dodged: bool) -> void:
	var to := Vector2(aim.x - 60.0, PIP_AT.y - 40.0) if at_firefly else PIP_AT + Vector2(-190, -8)
	var high := 0.7 if at_firefly else 0.42
	if at_firefly:
		_stage.home(0.2)
		_stage.lean(PIP_AT, 0.12, 0.34)
	else:   # over Pip's shoulder, and here it comes
		var look := _stage.by(PIP_AT, f.at, 1.1, 0.0, 0.6)
		_stage.shot(_stage.by(PIP_AT, f.at, -1.7, 1.15, 1.0), look, 52.0, 0.0, true)
		_stage.shot(_stage.by(PIP_AT, f.at, -1.2, 1.5, 0.75), _stage.by(PIP_AT, f.at, 0.3, 0.0, 0.6), 50.0, 0.5, true)
	var there := create_tween()
	there.tween_property(f.sprite, "position", to, 0.36)
	there.parallel().tween_method(func(k: float) -> void:
		_stage.lift(sin(k * PI * 0.8) * high, f.sprite), 0.0, 1.0, 0.36)
	if dodged:
		_pip_dodges(0.16)
	await there.finished
	f.live.squash = 0.0
	var squash := create_tween()
	squash.tween_property(f.live, "squash", -0.35, 0.05)
	squash.tween_property(f.live, "squash", 0.0, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var low := sin(PI * 0.8) * high
	var back := create_tween()
	back.tween_interval(0.08)
	back.tween_property(f.sprite, "position", f.at, 0.42)
	back.parallel().tween_method(func(k: float) -> void:
		_stage.lift(low * (1.0 - k) + sin(k * PI) * 0.3, f.sprite), 0.0, 1.0, 0.42)


func _go_home(f: BattleFoe) -> void:
	create_tween().tween_property(f.sprite, "position", f.at, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Pip hops out of the way of a blow.
func _pip_dodges(after := 0.0) -> void:
	var t := create_tween()
	t.tween_interval(maxf(after, 0.01))
	t.tween_callback(func() -> void:
		_pip_live.fight_pose().play(&"duck")
		if _pip_live.face != null:
			_pip_live.face.flash(&"surprised", 0.7))
	t.tween_property(_pip_sprite, "position", PIP_AT + Vector2(95, 42), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.35)
	t.tween_property(_pip_sprite, "position", PIP_AT, 0.25).set_trans(Tween.TRANS_SINE)


## And a foe out of the way of his.
func _foe_dodges(f: BattleFoe) -> void:
	var t := create_tween()
	t.tween_property(f.sprite, "position", f.at + Vector2(-90, -34), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(f.live, "squash", 0.25, 0.12)
	t.tween_property(f.live, "squash", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(f.sprite, "position", f.at, 0.35).set_trans(Tween.TRANS_SINE)


func _deflate(f: BattleFoe) -> void:
	var t := create_tween()
	t.tween_property(f.sprite, "scale", Vector2.ONE * f.draw_scale, 0.35).set_trans(Tween.TRANS_BACK)
	await t.finished


## A foe's effect lands on Pip. Bubble guff keeps the sleep and the swirls out.
func _apply_to_pip(effect: String) -> void:
	if Gear.wards(effect):
		var odd := Gear.warder(effect)
		_float(PIP_AT + Vector2(0, -380), "%s!" % String(Inventory.item(odd, "name", odd)), Color(0.6, 0.85, 1.0), 36)
		return
	match effect:
		"sleepy", "hypno":
			if bubble > 0.0:
				_float(PIP_AT + Vector2(0, -380), "The shield keeps it out!", Color(0.6, 0.85, 1.0), 36)
				return
			if effect == "sleepy":
				pip_sleepy = Combat.SLEEPY_TIME
				pip_hypno = 0.0
				_pip_live.rest = PipLive3D.Rest.SLEEP
				_float(PIP_AT + Vector2(0, -380), _called("sleepy") + "!", Color(0.75, 0.85, 1.0), 40)
			else:
				pip_hypno = Combat.HYPNO_TIME
				_float(PIP_AT + Vector2(0, -380), _called("hypno") + "!", Color(0.8, 0.6, 1.0), 40)
			# Whatever he was about to pick, he isn't now.
			if menu != Menu.NONE and menu != Menu.FIREFLY:
				menu = Menu.NONE
				pip_atb = 0.0
				_show_menus()
			await _pause(0.6)
			await _explain(effect)
		"stinky":
			pip_stinky = Combat.STINKY_TIME
			_pip_stink_tick = Combat.STINKY_TICK
			_float(PIP_AT + Vector2(0, -380), _called("stinky") + "!", Color(0.75, 0.95, 0.45), 40)
			await _pause(0.6)
			await _explain("stinky")
		"fp":
			var took := mini(Combat.LICK_FP, pip_fp)
			pip_fp -= took
			_float(PIP_AT + Vector2(0, -380), "-%d FP" % took, Color(0.55, 0.8, 1.0), 40)
		"murky":
			if murky <= 0.0:
				murky = Combat.MURKY_TIME
				_float(PIP_AT + Vector2(0, -380), _called("murky") + "!", Color(0.8, 0.6, 1.0), 40)
				await _pause(0.6)
				await _explain("murky")


## A hypnotised Pip's turn: he bonks a foe, bonks himself, or just stares at the swirls.
func _pip_hypnotised() -> void:
	if pip_down or pip_hypno <= 0.0:
		return
	var roll := randf()
	var alive := _alive()
	if roll < Combat.HYPNO_BONK and not alive.is_empty():
		await _announce("Pip lurches forward…")
		await _pip_bonk(alive.pick_random())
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
	_float(PIP_AT + Vector2(0, -380), "Eyes open!", WHITE, 38)


## A cure treat: the statuses it names go (`true` means Stinky and Murky, as the first Pond mint did).
func _cure_pip(cure: Variant) -> void:
	var list: Array = ["stinky", "murky"] if cure is bool else cure
	for st: String in list:
		match st:
			"stinky":
				pip_stinky = 0.0
			"murky":
				murky = 0.0
			"sleepy":
				if pip_sleepy > 0.0:
					pip_sleepy = 0.0
					_pip_wakes()
			"hypno":
				pip_hypno = 0.0
	_float(PIP_AT + Vector2(0, -380), "Fresh!", Color(0.6, 1.0, 0.8), 40)


func _foe_falls_asleep(f: BattleFoe, seconds := Combat.SLEEPY_TIME) -> void:
	f.sleepy = seconds
	f.atb = minf(f.atb, 0.5)
	_float(_head(f, 80.0), _called("foe_sleepy") + "!", Color(0.75, 0.85, 1.0), 40)
	f.live.play("sleep")
	f.live.wobble = 0.25
	var t := create_tween()
	t.tween_property(f.live, "squash", -0.12, 0.6).set_trans(Tween.TRANS_SINE)


func _foe_wakes(f: BattleFoe) -> void:
	f.live.wobble = 1.0
	f.live.squash = 0.0
	f.live.play("idle")
	_float(_head(f, 120.0), "Awake!", WHITE, 38)


## After a one-off clip, a kit foe goes back to its idle (or its sleep).
func _back_to_idle(f: BattleFoe) -> void:
	await _pause(0.9)
	if f.alive():
		f.live.play("sleep" if f.sleepy > 0.0 else "idle")


## The smell (or the light) gets through: the swirls stop, the villager comes to, and it leaves the fight
## without a knockout.
func _break_spell(f: BattleFoe) -> void:
	f.spell = false
	f.freed = true
	f.live.set_swirl(false)
	f.live.play("idle")
	_float(_head(f, 140.0), "Snapped out of it!", GOLD, 46)
	await _pause(1.0)
	await _announce(String(f.data.get("freed_line", "%s blinks. \"…Where am I?\"" % f.name)))
	await _pause(1.6)
	_end_announce()
	# It hops off home, none the worse.
	var hop := create_tween()
	hop.tween_property(f.sprite, "position", f.at + Vector2(-520, -40), 1.1).set_trans(Tween.TRANS_SINE)
	hop.parallel().tween_property(f.sprite, "modulate:a", 0.0, 1.1)
	f.live.play("walk")
	f.facing = Vector2(-1, -0.2)
	_ground.queue_redraw()


# --- Damage ---

## `wakes`: a real hit wakes a sleeper; Stinky's ticks don't.
func _hurt_foe(f: BattleFoe, dmg: int, colour := WHITE, wakes := true) -> void:
	f.hp = maxi(f.hp - dmg, 0)
	if wakes and f.sleepy > 0.0 and f.hp > 0:
		f.sleepy = 0.0
		_foe_wakes(f)
	if f.hp > 0 and f.sleepy <= 0.0:
		f.live.play("hit")
		_back_to_idle(f)
	_float(_head(f) + Vector2(randf_range(-40, 40), 0), str(dmg), colour)
	_flash(f.sprite)
	Feel.rumble(&"heavy" if f.hp <= 0 else &"hit")
	Feel.hit_stop(0.12 if f.hp <= 0 else 0.06)
	Feel.shake(0.6 if f.hp <= 0 else 0.25)
	if _stage != null and wakes:
		_stage.punch(f.at, 0.2 if f.hp <= 0 else 0.15)
	if f.hp <= 0:
		_foe_faint(f)
		return
	var t := create_tween()
	t.tween_property(f.live, "squash", _flatten, 0.06)
	t.tween_property(f.live, "squash", 0.0, 0.3 if _flatten > -0.4 else 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_flatten = -0.3


## `wakes`: a real hit wakes him and snaps him out of a trance; Stinky's ticks don't.
func _hurt_pip(dmg: int, colour := WHITE, wakes := true) -> void:
	if pip_down:
		return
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
	if pip_hp <= 0:
		_pip_falls()
		return
	if not wakes:
		return   # a tick, not a blow
	if pip_hp * 4 <= pip_max and not _wobbled:
		_wobbled = _talk.say(["wobbly"], null, 1.0, true)
	else:
		_talk.say(["ow"], null, 0.45)
	if _stage != null:
		_stage.punch(PIP_AT, 0.16)
	if pip_sleepy <= 0.0:
		_pip_live.fight_pose().play(&"reel")
		if _pip_live.face != null:
			_pip_live.face.flash(&"worried", 0.9)
	var t := create_tween()
	t.tween_property(_pip_sprite, "position", PIP_AT + Vector2(70, 10), 0.09).set_ease(Tween.EASE_OUT)
	t.tween_property(_pip_sprite, "position", PIP_AT, 0.4).set_trans(Tween.TRANS_SINE)


## Pip is knocked out: he drops, his gauge and statuses go, and his window closes. If Firefly is still lit the
## fight goes on without him; if not, it's game over (`_party_out`).
func _pip_falls() -> void:
	pip_down = true
	pip_atb = 0.0
	pip_sleepy = 0.0
	pip_hypno = 0.0
	pip_stinky = 0.0
	murky = 0.0
	defending = false
	regen = 0.0
	haste = 0.0
	_pip_live.rest = PipLive3D.Rest.STAND
	if menu == Menu.COMMANDS or menu == Menu.FARTS or menu == Menu.ITEMS or (menu == Menu.TARGET and _target_back != Menu.FIREFLY):
		menu = Menu.NONE
		_show_menus()
	_float(PIP_AT + Vector2(0, -380), "Pip is down!", Color(1.0, 0.55, 0.5), 48)
	_talk.hush()
	_talk.say(["down"], null, 1.0, true)
	var t := create_tween()
	t.tween_property(_pip_sprite, "rotation", deg_to_rad(80.0), 0.5).set_trans(Tween.TRANS_BOUNCE)
	t.parallel().tween_property(_pip_sprite, "modulate", Color(0.6, 0.55, 0.7), 0.5)


## Pong salts: Pip comes round with a fraction of his health.
func _pip_revives(fraction: float) -> void:
	pip_down = false
	pip_hp = maxi(ceili(pip_max * fraction), 1)
	pip_atb = 0.0
	_float(PIP_AT + Vector2(0, -380), "Pip's back on his feet!", WHITE, 44)
	_talk.say(["up"], null, 1.0, true)
	var t := create_tween()
	t.tween_property(_pip_sprite, "rotation", 0.0, 0.4).set_trans(Tween.TRANS_BACK)
	t.parallel().tween_property(_pip_sprite, "modulate", Color.WHITE, 0.4)


## A foe's hit on Firefly: her Light drops (she's never hurt, never knocked out, only dimmed).
func _hurt_firefly(dmg: int) -> void:
	var drain := Combat.light_drain(dmg, light)
	light -= drain
	_float(FIREFLY_AT + Vector2(randf_range(-30, 30), -190), "-%d Light" % drain, Color(1.0, 0.8, 0.4), 44)
	_flash(_ff_sprite, Color(2.4, 0.8, 0.6))
	Feel.rumble(&"hurt")
	Feel.shake(0.3)
	_talk.say(["ow firefly"], null, 0.6)
	if light <= 0:
		ff_atb = 0.0
		_float(FIREFLY_AT + Vector2(0, -250), "Firefly dims…", GREY, 40)
		if menu == Menu.FIREFLY or (menu == Menu.TARGET and _target_back == Menu.FIREFLY):
			menu = Menu.NONE
			_show_menus()


## A foe is beaten: it flops and fades (the fight goes on, or ends once all are down).
func _foe_faint(f: BattleFoe) -> void:
	if f.fainting:
		return
	f.fainting = true
	f.stink_fx.emitting = false
	f.live.play("faint")
	if _stage != null and f.live.kit == "":
		await _foe_bursts(f)
		_find_another()
		return
	var t := create_tween()
	t.tween_property(f.live, "squash", 0.25, 0.08)
	t.tween_property(f.live, "squash", -0.85, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_property(f.sprite, "modulate:a", 0.0, 0.5)
	await t.finished
	_ground.queue_redraw()
	_find_another()


## A blob has no way to fall over: it swells, shivers and goes off.
func _foe_bursts(f: BattleFoe) -> void:
	_bursting += 1
	if f.sick >= CHUNDERS_AT:   # lunch first
		_talk.say(["burst"], f, 0.7, not _talk.busy())
		_chunder(f)
		await _pause(0.7)
	var final := _all_down()
	if final:   # the last one of the fight goes in close-up
		_shows.reaction(f, 0.9)
	var t := create_tween()
	t.tween_property(f.sprite, "scale", f.sprite.scale * (1.28 + 0.4 * f.sick), 0.3 + 0.35 * f.sick).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 6:
		t.parallel().tween_property(f.live, "squash", 0.14 if i % 2 == 0 else -0.14, 0.05).set_delay(i * 0.05)
	await t.finished
	f.sprite.visible = false
	if final:
		Feel.slow(0.3, 0.6)
	_stage.burst(f.at, _tall(f), MURK.lerp(BILE, smoothstep(0.2, 0.8, f.sick)), 1.0 + f.sick)
	_shake_world(14.0, 0.3)
	Feel.rumble(&"heavy")
	if final:
		await _pause(0.55)
		_stage.home(0.6)
	_bursting -= 1


## If the one that went was the one the pointer was on, the pointer finds another.
func _find_another() -> void:
	if menu == Menu.TARGET:
		target_index = clampi(target_index, 0, maxi(_alive().size() - 1, 0))


# --- The end ---

func _finish() -> void:
	over = true
	_busy = true
	menu = Menu.NONE
	_show_menus()
	_end_announce()
	bubble = 0.0
	defending = false
	pip_stinky = 0.0
	pip_hypno = 0.0
	if pip_sleepy > 0.0:
		pip_sleepy = 0.0
		_pip_live.rest = PipLive3D.Rest.STAND
	for f in foes:
		f.stinky = 0.0
		f.sleepy = 0.0
	if ran:
		_talk.hush()
		await _pause(0.2)
		_end("ran")
		return
	if _all_down():
		_play_victory()
		await _pause(0.9)
		_talk.hush()
		_talk.say(["won"], null, 1.0, true)
		_ground.queue_redraw()
		if pip_down:
			# The foes are beaten with Pip still down: he comes round for the cheering.
			_pip_revives(0.1)
		# Pip turns to the camera and lets one go, for joy.
		_pip_heading = Vector2(0.2, 1.0)
		await _pause(0.4)
		_pip_live.restart()
		_pip_gait = "fart"
		# ...and the cloud comes with it, at frame 8 of pip_fart, as everywhere else (the user, 2027-01-01).
		await _pause(8.0 / 24.0)
		_fart_sound("good")
		_puff(PIP_AT + Vector2(0, -130), Vector2.UP, Color(0.62, 0.78, 0.25, 0.9), 70, 420.0, 180.0)
		Combat.rumble(0.6, 0.8, 0.4)
		await _pause(0.7)   # the cloud is seen before anything covers it or swings away
		if _stage != null:
			# Then round to the front of him, and he dances till the player has read what he won.
			_stage.swing_round(1.3)
			create_tween().tween_property(_lens, "modulate:a", 0.0, 0.3)
			_pip_heading = Vector2(0.0, 1.0)
			_put_it_down()
			_pip_gait = "dance"
			if _pip_live.face != null:
				_pip_live.face.flash(&"happy", 600.0)
			await _pause(0.9)
		var all_freed := true
		for f in foes:
			if not f.freed:
				all_freed = false
		await _victory(all_freed)
		_end("freed" if all_freed else "won")
	else:
		for f in foes:
			if f.alive():
				f.live.play("victory")
		if not pip_down:
			_pip_falls()
		await _pause(0.8)
		await _game_over()
		_end("lost")


## The fight's music stops and the victory tune comes in, going round until the player has read what he won.
func _play_victory() -> void:
	_music.silence(0.2)
	var stream := load(Combat.VICTORY) as AudioStreamOggVorbis
	stream.loop = true
	stream.loop_offset = Combat.VICTORY_LOOP
	_tune = AudioStreamPlayer.new()
	_tune.stream = stream
	_tune.bus = GameSettings.bus("Music")
	_tune.volume_db = -5.0
	add_child(_tune)
	_tune.play()


## The fight is lost: the screen goes dark. In the game that sends Pip to the last save; the lab only says so.
func _game_over() -> void:
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(dark)
	var fade := create_tween()
	fade.tween_property(dark, "color:a", 0.92, 1.0)
	_music.silence(1.0)
	await fade.finished
	var title := Label.new()
	title.text = "GAME OVER"
	title.add_theme_font_size_override("font_size", 120)
	title.add_theme_color_override("font_color", WHITE)
	title.size = Vector2(1920, 160)
	title.position = Vector2(0, 350)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(title)
	var sub := Label.new()
	if Combat.lab:
		sub.text = "Pip's fine, just pooped. (In the game: back to the last save.)\nA ▶"
	elif SaveGame.latest() >= 0:
		sub.text = "Back to the last save.\nA ▶"
	else:
		sub.text = "No save yet: back to the title.\nA ▶"
	sub.add_theme_font_size_override("font_size", 40)
	sub.add_theme_color_override("font_color", PALE)
	sub.size = Vector2(1920, 140)
	sub.position = Vector2(0, 560)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(sub)
	for n: Control in [title, sub]:
		n.modulate.a = 0.0
		create_tween().tween_property(n, "modulate:a", 1.0, 0.6)
	await _pause(1.0)
	_waiting_for_a = true
	await _confirmed
	_waiting_for_a = false


## The victory screen, FF7-style: EXP and pebbles count up, the EXP bar fills (and levels Pip up), then what he
## found. The rewards go into the run's progress (Combat), so the next fight and the save see them.
func _victory(all_freed: bool) -> void:
	var r := _roll_rewards()
	var old_level := Combat.level()
	var old_into := Combat.exp_into_level()
	var old_hp := Combat.max_hp()
	var old_fp := Combat.max_fp()
	var old_light := Combat.light_max()
	var gained := Combat.add_rewards(int(r["exp"]), int(r["pebbles"]))
	for got: String in r["items"]:
		if not BattleData.item(got).is_empty():
			Combat.add_item(got)
		else:
			Combat.add_keepsake(got)
	r["result"] = "freed" if all_freed else "won"
	r["foe"] = _foe_names()
	r["levels"] = gained
	Combat.last_rewards = r
	# Firefly keeps the Light she has, so the next fight (and a save) start as she is now.
	if not Combat.lab:
		GameState.set_flag("battle_light", light)

	# In the world Pip is dancing in the top half, so the windows have the bottom one to themselves.
	var high := 130.0
	if _stage != null:
		high = 480.0
		for w in [_party_win, _foe_win]:
			w.visible = false
	var top := BattleWindow.make(Vector2(260, high), Vector2(1400, 330))
	_ui.add_child(top)
	var title := BattleWindow.text(top, Vector2(40, 24), "Freed!" if all_freed else "Victory!", 52)
	title.add_theme_color_override("font_color", GOLD)
	BattleWindow.text(top, Vector2(44, 120), "EXP", 34).add_theme_color_override("font_color", PALE)
	var exp_label := BattleWindow.text(top, Vector2(200, 112), "0", 44)
	BattleWindow.text(top, Vector2(44, 190), "Pebbles", 34).add_theme_color_override("font_color", PALE)
	var peb_label := BattleWindow.text(top, Vector2(200, 182), "0", 44)
	BattleWindow.text(top, Vector2(44, 256), "Purse %d" % Combat.pebbles(), 30).add_theme_color_override(
			"font_color", GREY)
	BattleWindow.text(top, Vector2(620, 30), "Pip", 44)
	var lv_label := BattleWindow.text(top, Vector2(760, 38), "Lv %d" % old_level, 36)
	BattleWindow.text(top, Vector2(624, 112), "Next level", 28).add_theme_color_override("font_color", PALE)
	var next_label := BattleWindow.text(top, Vector2(1000, 106), "", 36)
	var bar := BattleBar.make(top, Vector2(628, 168), 640, Color(1.0, 0.92, 0.5), Color(0.95, 0.7, 0.15), 12)
	bar.snap = true
	bar.fraction = float(old_into) / Combat.exp_for(old_level)
	var up_label := BattleWindow.text(top, Vector2(624, 210), "", 40)
	up_label.add_theme_color_override("font_color", GOLD)
	var gain_label := BattleWindow.text(top, Vector2(624, 262), "", 30)

	var low := BattleWindow.make(Vector2(260, high + 340), Vector2(1400, 245))
	_ui.add_child(low)
	BattleWindow.text(low, Vector2(40, 22), "Found", 34).add_theme_color_override("font_color", PALE)
	var found: PackedStringArray = []
	for got: String in r["items"]:
		found.append(Combat.item_name(got))
	var found_text := "  ·  ".join(found) if not found.is_empty() else "Nothing this time."
	BattleWindow.text(low, Vector2(40, 76), found_text, 38)
	var notes: Array = r.get("notes", [])
	if not notes.is_empty():
		var note := BattleWindow.text(low, Vector2(40, 140), "\n".join(notes), 30)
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
		if into < need or lv >= Combat.LEVEL_CAP:
			break
		lv += 1
		into = 0
		lv_label.text = "Lv %d" % lv
		up_label.text = "LEVEL UP!"
		Combat.rumble(0.3, 0.3, 0.2)
		bar.fraction = 0.0
		await _pause(0.35)
	if lv > old_level:
		gain_label.text = "HP %d → %d   FP %d → %d   Light %d → %d   Bonk +%d" % [old_hp, Combat.max_hp(), old_fp,
				Combat.max_fp(), old_light, Combat.light_max(), (lv - old_level) * Levels.per("bonk_per_level")]
		var new_treats := PackedStringArray()
		for l in range(old_level + 1, lv + 1):
			if Levels.treat_words(l) != "":
				new_treats.append(Levels.treat_words(l))
		if not new_treats.is_empty():
			up_label.text = " ".join(new_treats)
			up_label.add_theme_font_size_override("font_size", 32)
	var prompt := BattleWindow.text(low, Vector2(1250, 180), "A ▶", 36)
	prompt.add_theme_color_override("font_color", GOLD)
	_waiting_for_a = true
	await _confirmed
	_waiting_for_a = false


func _foe_names() -> String:
	var names: PackedStringArray = []
	for f in foes:
		if not f.name in names:
			names.append(f.name)
	return " and ".join(names)


## What this win is worth: each foe's EXP and pebbles and a roll of its drops. Freeing a hypnotised villager is
## worth more than beating it, and it says thank you; knocking it out gets half and no thanks.
func _roll_rewards() -> Dictionary:
	var r := {"exp": 0, "pebbles": 0, "items": [], "notes": []}
	for f in foes:
		var rw: Dictionary = f.data["rewards"]
		var xp := int(rw["exp"])
		if f.freed:
			var block: Dictionary = rw.get("freed", {})
			r["exp"] += roundi(xp * float(block.get("exp_scale", 1.5)))
			r["items"].append_array(block.get("items", []))
			if block.has("note"):
				r["notes"].append(block["note"])
			continue
		r["pebbles"] += int(rw["pebbles"])
		if rw.has("beaten"):
			var block: Dictionary = rw["beaten"]
			r["exp"] += roundi(xp * float(block.get("exp_scale", 0.5)))
			if block.has("note"):
				r["notes"].append(block["note"])
			continue
		r["exp"] += xp
		for d: Array in rw["drops"]:
			if randf() < float(d[1]):
				r["items"].append(d[0])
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


## The fight is over: "won", "freed", "ran" or "lost". A lost fight in the game goes to the last save; anything
## else (and the lab, whatever happens) goes back to the screen it came from.
func _end(result: String) -> void:
	Combat.last_result = result
	if _tune != null:
		create_tween().tween_property(_tune, "volume_db", -60.0, 0.6)
	if Combat.on_top:
		# Damage carries along the road; after a win with him down he gets up with a little.
		if result != "lost":
			GameState.set_flag("battle_hp", maxi(pip_hp, ceili(Combat.max_hp() * Combat.REVIVE_FRACTION)))
			GameState.set_flag("battle_fp", pip_fp)
			GameState.set_flag("battle_light", light)
		fight_over.emit(result)
		return
	fight_over.emit(result)
	if Combat.autopilot and Combat.return_to == "":
		# A test or a probe running the fight on its own: it stays where it is.
		return
	if result == "lost" and not Combat.lab:
		# A fight lost with no screen to go back to (F6) just starts again.
		if Combat.return_to != "":
			Combat.return_to = ""
			await _pause(0.3)
			Combat.game_over()
			return
	await _pause(0.3)
	if Combat.return_to != "":
		ScreenChanger.go(Combat.return_to, &"")
	else:
		get_tree().reload_current_scene()


func _intro() -> void:
	if _stage != null:
		await _stage.warm()
		_establish()
	fit_to_see = true
	for f in foes:
		if _stage != null:
			break   # they are already there
		f.sprite.position = f.at + Vector2(0, 120)
		f.sprite.modulate.a = 0.0
		var t := create_tween()
		t.tween_interval(0.18 * f.slot)
		t.tween_property(f.sprite, "position", f.at, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(f.sprite, "modulate:a", 1.0, 0.4)
	await _announce(group.get("intro", foes[0].data.get("intro", "A fight!")))
	await _pause(0.5 + 0.18 * foes.size())
	await _pause(0.8)
	if Combat.first != "":
		await _announce("Pip gets in first!" if Combat.first == "pip" else "Caught from behind!")
		await _pause(0.8)
	await _explain("time", true)
	for f in foes:
		if f.spell:
			await _explain("foe_hypno", true)
	_end_announce()
	_talk.say(["start"], null, 1.0, true)
	_busy = false


## The first thing seen: close and low past the foes, and back to where the fight is watched from.
func _establish() -> void:
	var f := foes[foes.size() - 1]
	var tall := _tall(f)
	_stage.shot(_stage.by(f.at, PIP_AT, 1.5 + tall, 1.0, 0.25), _stage.on_ground(f.at) + Vector3.UP * tall * 0.6, 42.0, 0.0, true)
	_stage.shot(_stage.by(f.at, PIP_AT, 2.4 + tall, 0.3, 0.3), _stage.on_ground(f.at) + Vector3.UP * tall * 0.6, 48.0, 1.5, true)
	await _pause(1.5)
	_stage.home(0.7)


# --- Text ---

## The action's name in the window at the top of the screen, as FF7 shows it.
func _announce(line: String, seconds := 0.45) -> void:
	_banner_text.text = line
	_banner_text.add_theme_font_size_override("font_size", 40)
	_banner.visible = true
	if seconds > 0.0:
		await _pause(seconds)


func _end_announce() -> void:
	_banner.visible = false


## What a status means, as it lands: a card that waits for A the first time ever, one line at the top after that
## (`card_only` leaves the line out). The words are statuses.json.
func _explain(id: String, card_only := false) -> void:
	var s := BattleData.status(id)
	if Combat.first_time(id) or _show_card:
		_end_announce()
		await _card(s)
	elif not card_only:
		_banner_text.text = s["short"]
		_banner_text.add_theme_font_size_override("font_size", 34)
		_banner.visible = true
		await _pause(1.2)


## The word a status goes by everywhere, from statuses.json.
func _called(id: String) -> String:
	return BattleData.status(id).get("name", id)


func _card(s: Dictionary) -> void:
	var card := BattleWindow.make(Vector2(400, 180), Vector2(1120, 450))
	_ui.add_child(card)
	BattleWindow.text(card, Vector2(48, 24), s["name"], 54).add_theme_color_override("font_color", GOLD)
	# Empty until they wrap: a label never gets narrower than the line it was made with.
	var what := BattleWindow.text(card, Vector2(48, 108), "", 36)
	var out := BattleWindow.text(card, Vector2(48, 284), "", 34)
	out.add_theme_color_override("font_color", Color(0.75, 0.95, 0.7))
	for label: Label in [what, out]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size = Vector2(1024, 0)
	what.text = BattleData.status_words(s, "what")
	out.text = BattleData.status_words(s, "out")
	card.modulate.a = 0.0
	create_tween().tween_property(card, "modulate:a", 1.0, 0.2)
	# A moment before A counts, so a press meant for the menu doesn't throw the card away unread.
	await _pause(0.6)
	BattleWindow.text(card, Vector2(1010, 386), "A ▶", 36).add_theme_color_override("font_color", GOLD)
	_waiting_for_a = true
	await _confirmed
	_waiting_for_a = false
	card.queue_free()


# --- The notes (Y) ---

func _open_notes() -> void:
	_want_notes = false
	_notes = BattleNotes.new(_on_now(), _can_happen() if ReviewList.reviewing() or DebugMenu.unlocked else [])
	_notes.wanted.connect(func(id: String) -> void:
		_notes.closed.emit()
		_queue.push_front(_make_happen.bind(id)))
	_notes.closed.connect(func() -> void:
		_notes.queue_free()
		_notes = null)
	_ui.add_child(_notes)
	MenuSound.play(MenuSound.Kind.PICK)


## What the notes can bring about while reviewing, so nobody waits on luck to see it.
const CAN_HAPPEN: Array[String] = ["murky", "stinky", "sleepy", "hypno", "swelling", "angry", "foe_stinky", "foe_sleepy",
		"slow", "stopped", "bubble", "protect", "haste", "regen", "power", "limit"]


## A review item's flag: farts cost nothing, Pip stays well and the foes last, to see every show in one fight.
const FREE_FARTS := "battle_free_farts"
const SHOW := "show_"   ## before a fart's id: play it now, known or not, for nothing


## Every fart's show, and those of CAN_HAPPEN that this fight's foes are up to.
func _can_happen() -> Array:
	var shows: Array = BattleData.farts().map(func(f: Dictionary) -> String: return SHOW + String(f["id"])) if _stage != null else []
	return shows + CAN_HAPPEN.filter(func(id: String) -> bool:
		return (id != "swelling" or _charger() != null) and (id != "angry" or float(_alive()[0].data["angry_at"]) > 0.0))


## A foe with a move that charges up, and isn't charging yet, or null.
func _charger() -> BattleFoe:
	for f in _alive():
		if f.ready_move == "" and not _charge_of(f).is_empty():
			return f
	return null


func _charge_of(f: BattleFoe) -> Dictionary:
	for move: Dictionary in f.data["moves"]:
		if String(move.get("kind", "")) == "swell":
			return move
	return {}


## Brings a status about now, card and all.
func _make_happen(id: String) -> void:
	var alive := _alive()
	if alive.is_empty() or pip_down:
		return
	var f := alive[0]
	if id.begins_with(SHOW):
		var known := farts
		farts = BattleData.farts().filter(func(g: Dictionary) -> bool: return SHOW + String(g["id"]) == id)
		pip_fp += int(farts[0]["cost"])
		for g in alive:   # so it lives to be looked at
			g.hp = g.max_hp
		_show_full = true
		await _pip_fart(0, f)
		_show_full = false
		farts = known
		return
	_show_card = true
	match id:
		"murky", "stinky", "sleepy", "hypno":
			bubble = 0.0
			murky = 0.0
			await _apply_to_pip(id)
		"swelling":
			var charger := _charger()
			if charger != null:
				await _foe_move(charger, _charge_of(charger))
		"angry":
			f.angry = false
			f.hp = mini(f.hp, maxi(floori(f.max_hp * float(f.data["angry_at"])), 1))
			f.sleepy = 0.0
			await _foe_turn(f)
		"foe_stinky":
			f.stinky = Combat.STINKY_TIME
			f.stink_tick = Combat.STINKY_TICK
			await _explain(id)
		"foe_sleepy":
			_foe_falls_asleep(f)
			await _pause(0.5)
			await _explain(id)
		"slow", "stopped":
			f.set(id, 12.0)
			await _explain(id)
		"bubble":
			bubble = Combat.BUBBLE_TIME
			await _explain(id)
		"protect", "haste", "regen":
			_give_buffs({id: 20.0})
			await _pause(0.6)
		"power":
			_give_buffs({"power": true})
			await _pause(0.6)
		"limit":
			limit = 1.0
			await _explain(id, true)
	_end_announce()
	_show_card = false


## Which statuses are on somebody, for the top of the notes: id -> the words for it.
func _on_now() -> Dictionary:
	var now := {}
	for pair: Array in [["murky", murky], ["stinky", pip_stinky], ["sleepy", pip_sleepy], ["hypno", pip_hypno],
			["bubble", bubble], ["protect", protect], ["haste", haste], ["regen", regen]]:
		if pair[1] > 0.0:
			var n := _turns_left(pair[1])
			now[pair[0]] = "On Pip now, for about %d more turn%s" % [n, "" if n == 1 else "s"]
	if defending:
		now["defend"] = "On Pip now"
	if power_up:
		now["power"] = "On Pip now"
	if limit >= 1.0:
		now["limit"] = "Full now"
	for f in _alive():
		for pair: Array in [["swelling", f.ready_move != ""], ["angry", f.angry], ["foe_stinky", f.stinky > 0.0],
				["foe_sleepy", f.sleepy > 0.0], ["foe_hypno", f.spell], ["slow", f.slow > 0.0], ["stopped", f.stopped > 0.0]]:
			if pair[1]:
				now[pair[0]] = "On the %s now" % f.name.to_lower()
	return now


## A status's seconds as Pip's turns, which is what the player counts in.
static func _turns_left(seconds: float) -> int:
	return maxi(ceili(seconds / Combat.PIP_ATB), 1)


## A number (or word) that pops up over someone and floats away.
## `as_seen`: `at` is where it is on the screen now, whatever the camera is doing.
func _float(at: Vector2, line: String, colour: Color, font_size := 60, as_seen := false) -> void:
	var label := Label.new()
	label.text = line
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1))
	label.add_theme_constant_override("outline_size", 12)
	label.size = Vector2(600, 90)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _stage != null and not as_seen:
		at = _stage.now_at(at, _nearest(at))
	label.position = at - Vector2(300, 0)
	label.add_to_group(FightTalk.FLOATS)
	_ui.add_child(label)
	var t := label.create_tween()
	t.tween_property(label, "position:y", label.position.y - 50, 0.18).set_ease(Tween.EASE_OUT)
	t.tween_property(label, "position:y", label.position.y - 30, 0.2).set_trans(Tween.TRANS_BOUNCE)
	t.tween_interval(0.7)
	t.tween_property(label, "modulate:a", 0.0, 0.35)
	t.tween_callback(label.queue_free)


## The feet of whoever stands nearest a spot on the resting screen.
func _nearest(px: Vector2) -> Vector2:
	var best := PIP_AT
	for f in foes:
		if absf(f.at.x - px.x) < absf(best.x - px.x):
			best = f.at
	return best


## Above a foe's head, `extra` pixels higher.
func _head(f: BattleFoe, extra := 0.0) -> Vector2:
	if _stage != null:
		return _stage.over(f.at, float(f.data["size"]["height"]) * RoadFoes.PIP_TALL * 0.95) - Vector2(0, extra)
	return f.at + Vector2(0, -f.head_height() - extra)


func _middle_of_foes() -> Vector2:
	var sum := Vector2.ZERO
	var alive := _alive()
	for f in alive:
		sum += f.at
	return sum / maxi(alive.size(), 1)


func _flash_help(line: String) -> void:
	_help_text.text = line
	_help_text.add_theme_color_override("font_color", GOLD)


## Shows whichever windows the menu state calls for, with the cursor and the help line.
func _show_menus() -> void:
	_show_combo("")
	var picking_from_list := menu == Menu.FARTS or menu == Menu.ITEMS or menu == Menu.FIREFLY
	var pip_window := menu == Menu.COMMANDS or menu == Menu.FARTS   # the items' names are long: their list takes its room
	_cmd_win.visible = pip_window or (menu == Menu.TARGET and false)
	_list_win.visible = picking_from_list
	_foe_win.visible = menu == Menu.NONE or menu == Menu.TARGET
	_help.visible = menu != Menu.NONE and not _banner.visible
	_cursor.visible = menu != Menu.NONE and menu != Menu.TARGET
	_pointer.visible = menu == Menu.TARGET
	_help_text.add_theme_color_override("font_color", WHITE)
	_hints.show_hints([[ButtonHints.BACK, "Let her rest"], [ButtonHints.EXTRA, "Notes"]] if menu == Menu.FIREFLY
			else [[ButtonHints.EXTRA, "Notes"]])
	if menu == Menu.NONE:
		return
	if menu == Menu.TARGET:
		var alive := _alive()
		target_index = clampi(target_index, 0, maxi(alive.size() - 1, 0))
		var f := alive[target_index]
		_pointer.position = _head(f, 30.0) + Vector2(24, -96)   # turned, it lies to the left of its position
		_help_text.text = "%s   HP %d/%d" % [f.name, f.hp, f.max_hp]
		return
	if menu == Menu.COMMANDS or pip_window:
		_cmd_win.size.y = 36.0 + commands.size() * ROW
		_cmd_win.position.y = 1025.0 - _cmd_win.size.y
		_cmd_win.queue_redraw()
		for i in _cmd_labels.size():
			var on := i < commands.size()
			_cmd_labels[i].visible = on
			if on:
				_cmd_labels[i].text = _command_word(commands[i])
				var c := WHITE
				if commands[i] == "Limit":
					c = GOLD
				elif commands[i] == "Run" and not bool(group.get("can_run", true)):
					c = GREY
				elif commands[i] == "Feed" and (light >= light_max or pip_fp < Combat.FEED_FP):
					c = GREY
				_cmd_labels[i].add_theme_color_override("font_color", c)
	if menu == Menu.COMMANDS:
		var help := ""
		match commands[cursor]:
			"Bonk":
				var held := Gear.held()
				help = Combat.ATTACK["help"] if held == "" else "With the %s. Reliable." % String(Inventory.item(held, "name", held)).to_lower()
			"Swing":
				var held := Gear.held()
				help = String(Combat.SWING["help"]) % String(Inventory.item(held, "name", held)).to_lower()
			"Limit":
				help = Combat.LIMIT["help"]
			"Fart":
				help = "Fart abilities. They use FP (fart points)."
			"Feed":
				help = Combat.FEED_HELP
			"Item":
				help = "Things from Pip's pockets."
			"Defend":
				help = Combat.DEFEND_HELP
			"Run":
				help = Combat.RUN_HELP if bool(group.get("can_run", true)) else "No running from this one."
		_cursor.reparent(_cmd_win, false)
		_cursor.lay(Rect2(26, 14 + cursor * ROW, _cmd_win.size.x - 40.0, ROW - 6.0))
		_help_text.text = help
		return
	var rows: Array = farts if menu == Menu.FARTS else (ff_rows if menu == Menu.FIREFLY else item_rows)
	var shown := mini(rows.size(), LIST_ROWS)
	for i in _list_labels.size():
		var idx := list_top + i
		var on := i < shown and idx < rows.size()
		_list_labels[i].visible = on
		_list_costs[i].visible = on
		if not on:
			continue
		var row: Dictionary = rows[idx]
		_list_labels[i].text = row["name"]
		var can := false
		match menu:
			Menu.FARTS:
				_list_costs[i].text = "%d FP" % row["cost"]
				can = pip_fp >= int(row["cost"])
			Menu.FIREFLY:
				if row.has("item"):
					_list_costs[i].text = "×%d" % Combat.item_count(row["item"])
				else:
					_list_costs[i].text = "%d" % row["cost"]
				can = light >= int(row["cost"]) and not (pip_down and row["effect"] == "heal")
			_:
				_list_costs[i].text = "×%d" % items[idx]
				can = items[idx] > 0
		var c := WHITE if can else GREY
		_list_labels[i].add_theme_color_override("font_color", c)
		_list_costs[i].add_theme_color_override("font_color", c)
	# The list grows upward from the bottom of the screen, .
	var tall := 34.0 + shown * ROW
	_list_win.position.x = 366.0 if menu == Menu.FARTS else 36.0
	_list_win.size.x = 408.0 if menu == Menu.FARTS else 600.0
	for cost in _list_costs:
		cost.position.x = _list_win.size.x - 196.0
	_list_win.position.y = 1025.0 - tall
	_list_win.size.y = tall
	_list_win.queue_redraw()
	_cursor.reparent(_list_win, false)
	_cursor.lay(Rect2(26, 14 + (sub_cursor - list_top) * ROW, _list_win.size.x - 40.0, ROW - 6.0))
	_help_text.text = rows[sub_cursor]["help"]
	if menu == Menu.FARTS:
		_show_combo(String(rows[sub_cursor].get("combo", "")))
	if rows.size() > LIST_ROWS:
		_help_text.text += "   (%d/%d)" % [sub_cursor + 1, rows.size()]


## The buttons of the fart the cursor is on, under its help, so they can be learnt before they are wanted. "" takes them away.
func _show_combo(combo: String) -> void:
	if _combo != null:
		_combo.queue_free()
		_combo = null
	if combo == "" or _stage == null or int(GameSettings.value("fart_tap")) >= 2:
		return
	_combo = FartRing.picture_of(combo)
	_combo.position = Vector2(960, 152)
	_combo.scale = Vector2.ONE * 0.8
	_ui.add_child(_combo)


## Keeps the windows' numbers, gauges and status words up to date.
func _refresh() -> void:
	_help.visible = menu != Menu.NONE and not _banner.visible   # they share a place
	if _combo != null:
		_combo.visible = _help.visible
	_hp_text.text = "%d/%d" % [pip_hp, pip_max]
	_fp_text.text = "%d/%d" % [pip_fp, fp_max]
	_hp_bar.fraction = float(pip_hp) / pip_max
	_fp_bar.fraction = float(pip_fp) / fp_max
	_limit_bar.fraction = limit
	_time_bar.fraction = pip_atb
	_hp_text.add_theme_color_override("font_color", GOLD if pip_hp * 4 <= pip_max else WHITE)
	_pip_name.add_theme_color_override("font_color", GOLD if menu in [Menu.COMMANDS, Menu.FARTS, Menu.ITEMS] else WHITE)
	var tags: PackedStringArray = []
	if pip_down:
		tags.append("Down")
	if defending:
		tags.append("Defend")
	if bubble > 0.0:
		tags.append("%s %d" % [_called("bubble"), _turns_left(bubble)])
	if protect > 0.0:
		tags.append("%s %d" % [_called("protect"), _turns_left(protect)])
	if haste > 0.0:
		tags.append("%s %d" % [_called("haste"), _turns_left(haste)])
	if regen > 0.0:
		tags.append("%s %d" % [_called("regen"), _turns_left(regen)])
	if power_up:
		tags.append(_called("power"))
	if murky > 0.0:
		tags.append("%s %d" % [_called("murky"), _turns_left(murky)])
	if pip_sleepy > 0.0:
		tags.append("%s %d" % [_called("sleepy"), _turns_left(pip_sleepy)])
	if pip_hypno > 0.0:
		tags.append("%s %d" % [_called("hypno"), _turns_left(pip_hypno)])
	if pip_stinky > 0.0:
		tags.append("%s %d" % [_called("stinky"), _turns_left(pip_stinky)])
	_pip_status.text = "  ".join(tags)
	_waiting_tag.visible = _choosing() and not over
	for n in _ff_nodes:
		n.visible = firefly
	if firefly:
		_light_text.text = "%d/%d" % [light, light_max]
		_light_bar.fraction = float(light) / light_max
		_ff_time_bar.fraction = ff_atb if light > 0 else 0.0
		_ff_name.add_theme_color_override("font_color", GOLD if menu == Menu.FIREFLY else WHITE)
		_ff_status.text = "Dim: feed her!" if light <= 0 else "Too dim to act: feed her!" if not _firefly_can_act() else ("Low" if light * 4 <= light_max else "")
		_light_text.add_theme_color_override("font_color", GOLD if light * 4 <= light_max else WHITE)
	for row in _foe_rows:
		var f: BattleFoe = row["foe"]
		var name_label: Label = row["name"]
		var bar: BattleBar = row["bar"]
		bar.fraction = float(f.hp) / f.max_hp
		(row["time"] as BattleBar).fraction = f.atb if f.alive() else 0.0
		name_label.modulate.a = 1.0 if f.alive() else 0.35
		var picked := menu == Menu.TARGET and _alive().size() > target_index and _alive()[target_index] == f
		name_label.add_theme_color_override("font_color", GOLD if picked else WHITE)
		var st: PackedStringArray = []
		if f.stinky > 0.0:
			st.append(_called("stinky"))
		if f.slow > 0.0:
			st.append(_called("slow"))
		if f.stopped > 0.0:
			st.append(_called("stopped"))
		if f.ready_move != "":
			st.append(_called("swelling"))
		if f.angry:
			st.append(_called("angry"))
		if f.sleepy > 0.0:
			st.append(_called("foe_sleepy"))
		if f.spell:
			st.append(_called("foe_hypno"))
		if f.freed:
			st.append("Freed")
		(row["status"] as Label).text = "  ".join(st)
	if menu == Menu.COMMANDS and limit >= 1.0 and commands[0] != "Limit":
		commands[0] = "Limit"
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


func _wobble(f: BattleFoe) -> void:
	var t := create_tween()
	t.tween_property(f.live, "squash", 0.2, 0.15)
	t.tween_property(f.live, "squash", -0.15, 0.15)
	t.tween_property(f.live, "squash", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await t.finished


## Pip turns his back on `aim` and farts: his own fart action, a cloud and the pad's rumble. `at_foe` sends the
## cloud toward `aim`; otherwise it wraps round Pip (Bubble guff). `turn_back` turns him to face the foes again
## afterwards (the Limit Break keeps his back to them between blasts).
func _fart_at(at_foe: bool, colour: Color, size := 1.0, turn_back := true, aim := Vector2(520, 640)) -> void:
	var dir := (aim - PIP_AT).normalized()
	# Facing away from the target, so his bottom points at it.
	var away := Vector2(-dir.x, -0.35).normalized()
	if not _pip_heading.is_equal_approx(away):
		_pip_heading = away
		await _pause(0.3)
	_pip_live.restart()
	_pip_gait = "fart"
	# The fart comes out at frame 8 of pip_fart (as Pip.fart_release_at).
	await _pause(8.0 / 24.0)
	var from := PIP_AT + Vector2(-50, -110)
	if _stage != null:
		_fart_sound("good")
	if at_foe:
		_puff(from, dir, colour, int(60 * size), 900.0 * size, 25.0)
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


# --- Firefly's look ---

## She bobs in the air, and her glow is as big and bright as her Light is full (a dim ember at zero).
func _hover_firefly() -> void:
	var bob := sin(_time * 2.2) * 14.0
	_ff_sprite.position = Vector2(_ff_sprite.position.x, FIREFLY_AT.y + bob)
	var k := float(light) / maxf(light_max, 1.0)
	var pulse := 1.0 + 0.08 * sin(_time * 5.0)
	_ff_glow.position = Vector2(_ff_sprite.position.x, FIREFLY_AT.y - 60.0 + bob)
	_ff_glow.scale = Vector2.ONE * (0.5 + 1.6 * k) * pulse * _ff_flare
	_ff_glow.modulate.a = 0.12 + 0.6 * k
	if _ff_lamp != null:
		_ff_lamp.position = _ff_body.position + Vector3.UP * 1.2 * RoadFoes.PIP_TALL / CombatFoeLive3D.PIP_UNITS
		_ff_lamp.light_energy = 1.6 * k * pulse * _ff_flare
	_ff_sprite.self_modulate = Color(1, 1, 1).lerp(Color(0.45, 0.45, 0.6), 1.0 if light <= 0 else 0.0)


var _ff_flare := 1.0


## Her glow flares up for a moment (feeding, casting).
func _glow_flare(size: float) -> void:
	if not firefly:
		return
	var t := create_tween()
	t.tween_property(self, "_ff_flare", size, 0.12)
	t.tween_property(self, "_ff_flare", 1.0, 0.6).set_trans(Tween.TRANS_QUAD)


## A burst of her light over a foe.
func _light_burst(f: BattleFoe, size := 1.0) -> void:
	var s := Sprite2D.new()
	s.texture = _glow_texture()
	s.material = _additive()
	s.modulate = Color(1.0, 0.95, 0.6, 0.0)
	s.position = f.at + Vector2(0, -f.head_height() * 0.5)
	s.scale = Vector2.ONE * 0.6 * size
	_world.add_child(s)
	var t := create_tween()
	t.tween_property(s, "modulate:a", 0.9, 0.1)
	t.parallel().tween_property(s, "scale", Vector2.ONE * 3.2 * size, 0.5).set_trans(Tween.TRANS_QUAD)
	t.tween_property(s, "modulate:a", 0.0, 0.3)
	t.tween_callback(s.queue_free)


func _glow_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.25, Color(1, 1, 1, 0.5))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	return tex


func _additive() -> CanvasItemMaterial:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return mat


# --- Testing: the fight plays itself ---

## With Combat.autopilot on (the tests and the screenshot probes), the fight picks its own commands and presses A
## at the prompts, so a scene can be run without a pad. It feeds Firefly when she's low, heals when Pip is,
## and otherwise Bonks or farts.
func _auto_play(delta: float) -> void:
	_auto_wait -= delta
	if _auto_wait > 0.0:
		return
	if _waiting_for_a:
		_auto_wait = 0.5
		_confirmed.emit()
		return
	if menu == Menu.NONE or _busy:
		return
	_auto_wait = 0.35
	match menu:
		Menu.COMMANDS:
			var heal := _auto_item("heal")
			if firefly and light * 3 <= light_max and pip_fp >= Combat.FEED_FP and light < light_max:
				_choose_command("Feed")
			elif pip_hp * 3 <= pip_max and heal >= 0:
				menu = Menu.ITEMS
				sub_cursor = heal
				_choose()
			elif randf() < 0.1 and _auto_item("buff") >= 0:
				menu = Menu.ITEMS
				sub_cursor = _auto_item("buff")
				_choose()
			elif randf() < 0.5 and not farts.is_empty():
				_choose_command("Fart")
			else:
				_choose_command(commands[0])
		Menu.FARTS:
			var affordable: Array[int] = []
			for i in farts.size():
				if pip_fp >= int(farts[i]["cost"]) and farts[i]["effect"] != "bubble":
					affordable.append(i)
			if affordable.is_empty():
				_back()
				_choose_command(commands[0])
			else:
				sub_cursor = affordable.pick_random()
				_choose()
		Menu.ITEMS:
			_choose()
		Menu.FIREFLY:
			var usable: Array[int] = []
			for i in ff_rows.size():
				var row: Dictionary = ff_rows[i]
				if row["effect"] == "revive":
					usable = [i]
					break
				if light >= int(row["cost"]) and (row["effect"] != "heal" or (pip_hp * 2 < pip_max and not pip_down)):
					usable.append(i)
			if usable.is_empty():
				# Nothing she can or needs to do: she sits this turn out.
				ff_atb = 0.3
				menu = Menu.NONE
				_show_menus()
			else:
				sub_cursor = usable.pick_random()
				_choose()
		Menu.TARGET:
			target_index = randi() % maxi(_alive().size(), 1)
			_choose()


## The row of the first treat in Pip's list that has this effect key and is left, or -1.
func _auto_item(key: String) -> int:
	for i in item_rows.size():
		if items[i] > 0 and item_rows[i].has(key):
			return i
	return -1


# --- Layout ---

func _build() -> void:
	_lens = Node2D.new()
	add_child(_lens)
	_world = Node2D.new()
	_lens.add_child(_world)
	if not Combat.place.is_empty():
		_stage = BattleStage.new(Combat.place)
		add_child(_stage)
	var bg := Sprite2D.new()
	bg.visible = _stage == null
	var backdrop := Combat.backdrop_for(Combat.return_to, String(group.get("backdrop", "")))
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
	_ground.visible = _stage == null   # real shadows there
	_world.add_child(_ground)

	for f in foes:
		_build_foe(f)

	_pip_live = PipLive3D.new()
	add_child(_pip_live)
	_pip_sprite = _show_viewport(_pip_live.viewport, PIP_AT, PIP_SCALE, Vector2(0, -117))

	# Firefly: her little model, and a glow whose size is her Light.
	_ff_live = CombatFoeLive3D.new()
	_ff_live.model = FIREFLY_MODEL
	_ff_live.height = 0.5
	_ff_live.wobble = 0.0
	add_child(_ff_live)
	_ff_sprite = _show_viewport(_ff_live.viewport, FIREFLY_AT, 1.2, Vector2(0, -145))
	_ff_glow = Sprite2D.new()
	_ff_glow.texture = _glow_texture()
	_ff_glow.material = _additive()
	_ff_glow.modulate = Color(1.0, 0.70, 0.32, 0.6)
	_ff_glow.position = FIREFLY_AT + Vector2(0, -60)
	_world.add_child(_ff_glow)
	_ff_sprite.visible = firefly
	_ff_glow.visible = firefly
	if _stage != null:
		_stage_everybody()

	_bubble = Sprite2D.new()   # over a painting; on a stage it is BattleStage.bubble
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

	_pip_stink_fx = _stink_particles(90.0, 12, 0.6, 1.3, 0.35)
	_pip_stink_fx.position = PIP_AT + Vector2(0, -150)
	_world.add_child(_pip_stink_fx)
	_murk_fx = _stink_particles(46.0, 14, 0.5, 1.1, 0.0)
	_murk_fx.position = PIP_AT + Vector2(-15, -265)
	var murk := Gradient.new()
	murk.set_color(0, Color(0.3, 0.12, 0.42, 0.8))
	murk.set_color(1, Color(0.3, 0.12, 0.42, 0.0))
	_murk_fx.color_ramp = murk
	_world.add_child(_murk_fx)
	_swirl = BattleSwirl.new()
	_swirl.position = PIP_AT + Vector2(0, -420)
	_swirl.visible = false
	_world.add_child(_swirl)

	_ui = CanvasLayer.new()
	add_child(_ui)
	_talk = FightTalk.new(self)
	_ui.add_child(_talk)

	_banner = BattleWindow.make(Vector2(360, 28), Vector2(1200, 80)).as_board()
	_ui.add_child(_banner)
	_banner_text = BattleWindow.text(_banner, Vector2.ZERO, "", 40)
	_banner_text.size = _banner.size
	_banner_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.visible = false

	_hints = ButtonHints.new()
	_hints.position = Vector2(1000, 118)
	_hints.size = Vector2(890, 50)
	_ui.add_child(_hints)
	_waiting_tag = BattleWindow.text(_ui, Vector2(40, 124), "Foes are waiting for you", 32)
	_waiting_tag.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1))
	_waiting_tag.add_theme_constant_override("outline_size", 10)
	_waiting_tag.visible = false

	# The bottom row: the foes on the left, the party on the right.
	_foe_win = BattleWindow.make(Vector2(36, 762), Vector2(724, 286))
	_ui.add_child(_foe_win)
	for f in foes:
		var y := 16.0 + f.slot * 88.0
		var label := BattleWindow.text(_foe_win, Vector2(36, y), f.name, 36)
		var bar := BattleBar.make(_foe_win, Vector2(396, y + 14), 290, Color(0.95, 0.55, 0.75),
				Color(0.7, 0.25, 0.55), 10)
		# Its time gauge: who is about to act.
		var time := BattleBar.make(_foe_win, Vector2(396, y + 34), 290, Color(1.0, 0.92, 0.5), Color(0.95, 0.7, 0.15), 5)
		time.snap = true
		var status := BattleWindow.text(_foe_win, Vector2(36, y + 44), "", 26)
		status.add_theme_color_override("font_color", Color(0.8, 0.95, 0.6))
		_foe_rows.append({"foe": f, "name": label, "bar": bar, "status": status, "time": time})

	var party := BattleWindow.make(Vector2(796, 762), Vector2(1088, 286))
	_party_win = party
	_ui.add_child(party)
	_pip_name = BattleWindow.text(party, Vector2(36, 12), "Pip", 44)
	_pip_name.add_theme_font_override("font", UIStyle.sign_font("place"))
	_pip_status = BattleWindow.text(party, Vector2(36, 100), "", 28)
	_pip_status.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	BattleWindow.text(party, Vector2(200, 22), "HP", 30).add_theme_color_override("font_color", PALE)
	_hp_text = BattleWindow.text(party, Vector2(255, 14), "", 40)
	_hp_bar = BattleBar.make(party, Vector2(204, 78), 220, Color(0.45, 0.8, 1.0), Color(0.25, 0.5, 0.95))
	BattleWindow.text(party, Vector2(460, 22), "FP", 30).add_theme_color_override("font_color", PALE)
	_fp_text = BattleWindow.text(party, Vector2(515, 14), "", 40)
	_fp_bar = BattleBar.make(party, Vector2(464, 78), 180, Color(0.75, 0.95, 0.45), Color(0.4, 0.7, 0.2))
	BattleWindow.text(party, Vector2(680, 22), "LIMIT", 28).add_theme_color_override("font_color", PALE)
	_limit_bar = BattleBar.make(party, Vector2(684, 78), 170, Color(1.0, 0.55, 0.6), Color(0.85, 0.2, 0.35))
	_limit_bar.pulse_when_full = true
	_limit_bar.shown = 0.0
	BattleWindow.text(party, Vector2(880, 22), "TIME", 28).add_theme_color_override("font_color", PALE)
	_time_bar = BattleBar.make(party, Vector2(884, 78), 168, Color(1.0, 0.92, 0.5), Color(0.95, 0.7, 0.15))
	_time_bar.snap = true
	_time_bar.pulse_when_full = true
	# Firefly's row: Light instead of health and FP.
	var rule := ColorRect.new()
	rule.color = Color(0.7, 0.75, 0.95, 0.35)
	rule.position = Vector2(30, 140)
	rule.size = Vector2(1028, 2)
	party.add_child(rule)
	_ff_name = BattleWindow.text(party, Vector2(36, 152), "Firefly", 44)
	_ff_name.add_theme_font_override("font", UIStyle.sign_font("place"))
	_ff_status = BattleWindow.text(party, Vector2(36, 236), "", 28)
	_ff_status.add_theme_color_override("font_color", Color(1.0, 0.8, 0.5))
	var light_label := BattleWindow.text(party, Vector2(250, 162), "LIGHT", 28)
	light_label.add_theme_color_override("font_color", PALE)
	_light_text = BattleWindow.text(party, Vector2(380, 154), "", 40)
	_light_bar = BattleBar.make(party, Vector2(254, 218), 360, Color(1.0, 0.95, 0.5), Color(1.0, 0.7, 0.2))
	var time_label := BattleWindow.text(party, Vector2(880, 162), "TIME", 28)
	time_label.add_theme_color_override("font_color", PALE)
	_ff_time_bar = BattleBar.make(party, Vector2(884, 218), 168, Color(1.0, 0.92, 0.5), Color(0.95, 0.7, 0.15))
	_ff_time_bar.snap = true
	_ff_time_bar.pulse_when_full = true
	_ff_nodes = [rule, _ff_name, _ff_status, light_label, _light_text, _light_bar, time_label, _ff_time_bar]

	# The command window opens over the enemy window, the list beside it. The help line is at the top, where the
	# actions are named, so it never covers a foe.
	_help = BattleWindow.make(Vector2(360, 28), Vector2(1200, 80)).as_board()
	_ui.add_child(_help)
	_help_text = BattleWindow.text(_help, Vector2(36, 18), "", 36)
	_help_text.size = Vector2(1128, 44)
	_help_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cmd_win = BattleWindow.make(Vector2(36, 735), Vector2(300, 290))
	_ui.add_child(_cmd_win)
	for i in 7:
		_cmd_labels.append(BattleWindow.text(_cmd_win, Vector2(70, 18 + i * ROW), "", 42))
	_list_win = BattleWindow.make(Vector2(366, 735), Vector2(408, 290))
	_ui.add_child(_list_win)
	for i in LIST_ROWS:
		_list_labels.append(BattleWindow.text(_list_win, Vector2(70, 18 + i * ROW), "", 40))
		var cost := BattleWindow.text(_list_win, Vector2(212, 22 + i * ROW), "", 34)
		cost.size = Vector2(170, 50)
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_list_costs.append(cost)
	_cursor = LitArm.new()
	_cmd_win.add_child(_cursor)
	_pointer = UICursor.new()   # the menus' glove, turned to point down at the foe
	_pointer.clicks = false
	_pointer.rotation = PI * 0.5
	_pointer.scale = Vector2.ONE * 1.7
	_ui.add_child(_pointer)
	_pointer.visible = false
	_end_win = BattleWindow.make(Vector2(660, 300), Vector2(600, 330))
	_ui.add_child(_end_win)
	_end_text = BattleWindow.text(_end_win, Vector2.ZERO, "", 44)
	_end_text.size = _end_win.size
	_end_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_end_win.visible = false
	if _stage != null:
		_shows = FartShows.new(self, _stage)
		_ui.move_child(_talk, 2)   # over the bars, under the numbers and the windows
	_show_menus()


## On a road: everybody's model leaves its own little viewport and stands on the real ground.
func _stage_everybody() -> void:
	var foe_metres := RoadFoes.PIP_TALL / CombatFoeLive3D.PIP_UNITS
	for f in foes:
		_stage.add(f.live.take_out(), f.sprite, foe_metres)
	_stage.add(_pip_live.take_out(), _pip_sprite, KartPip.SIZE)
	var body := _stage.add(_ff_live.take_out(), _ff_sprite, foe_metres, true)
	_ff_lamp = OmniLight3D.new()
	_ff_lamp.light_color = Color(1.0, 0.75, 0.4)
	_ff_lamp.omni_range = 9.0 * foe_metres
	_ff_lamp.visible = firefly
	_ff_body = body
	# Not hers to take along when she is out of a shot: the ground would go dark, and be built again without a lamp on it.
	_stage.add_child(_ff_lamp)
	_stage.sync(Vector2.ZERO)


## One foe's 3D body, sprite and Stinky cloud.
func _build_foe(f: BattleFoe) -> void:
	var look: Dictionary = f.data["look"]
	var size: Dictionary = f.data["size"]
	f.live = CombatFoeLive3D.new()
	if look.has("kit"):
		f.live.kit = look["kit"]
		f.live.swirl = bool(look.get("swirl", false))
		f.live.clips = look.get("clips", {})
	else:
		f.live.model = load(look["model"])
	f.live.height = float(size["height"])
	f.live.frame = int(size.get("frame", 400))
	add_child(f.live)
	# Feet at pixel (200, 345) of a 400 frame, and in the same place for a bigger one.
	f.sprite = _show_viewport(f.live.viewport, f.at, f.draw_scale, Vector2(0, -145.0 * f.live.frame / 400.0))
	f.facing = FOE_FACING
	f.stink_fx = _stink_particles(110.0, 24, 1.5, 3.0, 0.55)
	f.stink_fx.position = f.at + Vector2(0, -150)
	_world.add_child(f.stink_fx)


func _stink_particles(radius: float, amount: int, scale_min: float, scale_max: float, alpha: float) -> CPUParticles2D:
	var fx := CPUParticles2D.new()
	fx.amount = amount
	fx.lifetime = 2.2
	fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	fx.emission_sphere_radius = radius
	fx.direction = Vector2.UP
	fx.spread = 30.0
	fx.gravity = Vector2.ZERO
	fx.initial_velocity_min = 30.0
	fx.initial_velocity_max = 70.0
	fx.scale_amount_min = scale_min
	fx.scale_amount_max = scale_max
	fx.texture = _soft_dot()
	var green := Gradient.new()
	green.set_color(0, Color(0.6, 0.8, 0.25, alpha))
	green.set_color(1, Color(0.6, 0.8, 0.25, 0.0))
	fx.color_ramp = green
	fx.emitting = false
	return fx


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
	for f in foes:
		if f.alive() and not f.fainting:
			var k := clampf(float(f.data["size"]["height"]) * f.draw_scale / 1.45, 0.55, 1.4)
			_ellipse(on, f.at + Vector2(0, 30), Vector2(210, 50) * k, Color(0.1, 0.12, 0.06, 0.4))
	_ellipse(on, PIP_AT + Vector2(0, 20), Vector2(150, 38), Color(0.1, 0.12, 0.06, 0.4))


func _ellipse(on: CanvasItem, centre: Vector2, radii: Vector2, colour: Color) -> void:
	var points := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		points.append(centre + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	on.draw_colored_polygon(points, colour)
