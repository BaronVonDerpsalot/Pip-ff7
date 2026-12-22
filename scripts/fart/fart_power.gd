class_name FartPower
extends Node2D
## The fart system (Later: Look and polish, and the gas that combat's fart moves spend): Pip's farts cost gas
## from a GasMeter that refills over time (faster while he sits), and how long fart is held picks the fart:
## a tap toots, a short hold blasts, a long hold lets out a mega (FartMoves). Farts let out close together chain
## into combos, and a blast or mega let out while running shoots him forward (Jet Dash). The world reacts to
## each fart's strength (FartReactions, which this adds to the screen). A gas gauge shows in the corner.
## Lives under Pip (he makes it). On when the screen loads while Pip's `fart_system` is on (the default since
## 11 Dec); G turns it on and off (G, for gas; F7 is the editor's pause key). Off, one press is one fart.

## A fart was let out: its level (FartMoves.Level), final power, combo name ("" if none) and how many in the chain.
signal fart_released(level: int, power: float, combo_name: String, chain: int)

@export var enabled := false:
	set(value):
		enabled = value
		if is_node_ready():
			_apply()
@export var meter: GasMeter
## Seconds after one fart comes out in which pressing fart again carries the combo on.
@export var combo_window := 1.4
## How much faster gas refills while he's sitting or lying down (escalating idles).
@export var sitting_refill := 3.0
## Jet Dash: how far he shoots forward, in Pip-heights, and in how long.
@export var dash_heights := 1.8
@export var dash_time := 0.34
## Power never goes above this, however big the combo.
@export var max_power := 1.6

const TOGGLE := &"debug_fart_system"

## True while fart is held down.
var charging := false
## Seconds fart has been held.
var held := 0.0
var _queued := -1
var _chain: Array[int] = []
var _last_release := -100.0
var _pressed_at := -100.0
var _pip: Pip
var _hud: CanvasLayer
var _gauge: GasGauge
var _dash_left := 0.0
var _dash_dir := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	LookTrial.add_key(TOGGLE, KEY_G)
	_pip = get_parent() as Pip
	top_level = true
	z_as_relative = false
	z_index = Screen.LAYERS_TOP + 20  # over the hide-Pip shapes
	if meter == null:
		meter = GasMeter.new()
	_hud = CanvasLayer.new()
	_hud.layer = 45  # under the dialogue box (50)
	_gauge = GasGauge.new()
	_gauge.meter = meter
	_hud.add_child(_gauge)
	add_child(_hud)
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE) and not event.is_echo():
		enabled = not enabled
		LookTrial.announce(self, "Fart system: " + ("on (hold Q to charge)" if enabled else "off"))


func _apply() -> void:
	_hud.visible = enabled
	set_process(true)
	if not enabled:
		_cancel()
		return
	var view := get_viewport().get_visible_rect().size
	_gauge.position = Vector2(40, view.y - 40 - _gauge.size.y)
	var screen := _pip.screen if _pip != null else null
	if screen != null and screen.get_node_or_null("FartReactions") == null:
		var reactions := FartReactions.new()
		reactions.name = "FartReactions"
		screen.add_child.call_deferred(reactions)


## Fart pressed: start charging.
func press() -> void:
	if not enabled:
		return
	charging = true
	held = 0.0
	_pressed_at = Time.get_ticks_msec() / 1000.0


## Fart let go: let out the fart it's charged to (once he's done with the last one).
func release() -> void:
	if not charging:
		return
	charging = false
	_settle()
	var level := charged_level()
	if _pip.farting:
		_queued = level
	else:
		_fire(level)


## The level the current charge would let out, given the gas there is and Pip's wind (Inventory: with no wind
## left he can only toot).
func charged_level() -> int:
	return FartMoves.affordable(Inventory.wind_allows(FartMoves.level_for_hold(held)), meter)


func _cancel() -> void:
	charging = false
	_queued = -1
	_settle()


func _settle() -> void:
	if _pip != null:
		_pip.sprite.position = Vector2.ZERO
	if _gauge != null:
		_gauge.preview_cost = 0.0


func _process(delta: float) -> void:
	if _pip == null or not enabled:
		return
	_t += delta
	global_position = _pip.global_position
	var sitting := _pip.sit_after > 0.0 and _pip.idle_time() >= _pip.sit_after
	if not charging:
		meter.tick(delta, sitting_refill if sitting else 1.0)
	if charging:
		# A scene has him (a scripted Pip never hears the button let go, so the charge would hang on after it).
		if _pip.talking or _pip.scripted or ScreenChanger.busy:
			_cancel()
		else:
			held += delta
			var k := clampf(held / FartMoves.INFO[FartMoves.Level.MEGA].hold, 0.0, 1.0)
			var shake := 1.5 + 5.0 * k
			_pip.sprite.position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake) * 0.4)
			_gauge.preview_cost = FartMoves.cost(charged_level())
	if _queued >= 0 and not _pip.farting:
		var level := _queued
		_queued = -1
		_fire(level)
	if _dash_left > 0.0:
		var step := minf(delta, _dash_left)
		_dash_left -= step
		var h := _pip.screen.height_at(_pip.position.y) if _pip.screen != null else Pip.FRAME_HEIGHT
		# Fast at first, easing off.
		var kick := 2.0 * _dash_left / dash_time
		_pip.shove(_dash_dir * h * dash_heights / dash_time * kick * step)
	queue_redraw()


func _fire(level: int) -> void:
	if level == FartMoves.Level.DUD:
		_gauge.flash_dry()
		_popup("pfft...", FartMoves.colour(level), 0.8)
		_pip.dud()
		return
	var was_running := _pip.running and _pip.gait == "run"
	meter.spend(FartMoves.cost(level))
	Inventory.spend_wind_on(level)
	# The chain carries on if this fart was started (pressed) soon enough after the last one came out, so
	# charging a big finisher doesn't break it.
	if _pressed_at - _last_release > combo_window:
		_chain.clear()
	_last_release = Time.get_ticks_msec() / 1000.0
	_chain.append(level)

	var combo := ""
	var boost := 1.0
	if was_running and level >= FartMoves.Level.BLAST:
		combo = "Jet Dash!"
		_dash_left = dash_time
		_dash_dir = Vector2(_pip.heading.x, _pip.heading.y * _pip.vertical_factor).normalized()
	elif _ends_with([FartMoves.Level.TOOT, FartMoves.Level.TOOT, FartMoves.Level.MEGA]):
		combo = "Brass Finale!"
		boost = 1.35
		meter.add(12.0)
	elif _chain.size() >= 5 and _ends_with([FartMoves.Level.TOOT, FartMoves.Level.TOOT, FartMoves.Level.TOOT, FartMoves.Level.TOOT, FartMoves.Level.TOOT]):
		combo = "Machine Gun!"
		boost = 1.15
	elif _ends_with([FartMoves.Level.TOOT, FartMoves.Level.TOOT, FartMoves.Level.TOOT]):
		combo = "Triple Toot!"
		boost = 1.1
	elif _ends_with([FartMoves.Level.BLAST, FartMoves.Level.BLAST]):
		combo = "Double Barrel!"
		boost = 1.2
	elif _chain.size() >= 2:
		combo = "Combo x%d" % _chain.size()
	var power := minf(FartMoves.power(level) * (1.0 + 0.1 * (_chain.size() - 1)) * boost, max_power)
	_popup(FartMoves.fart_name(level) + "!", FartMoves.colour(level), 0.7 + 0.4 * FartMoves.power(level))
	if combo != "":
		_popup(combo, Color(1.0, 0.95, 0.75), 1.0, 0.18, -0.35)
	fart_released.emit(level, power, combo, _chain.size())
	_pip.fart(power)


func _ends_with(pattern: Array) -> bool:
	if _chain.size() < pattern.size():
		return false
	var off := _chain.size() - pattern.size()
	for i in pattern.size():
		if _chain[off + i] != int(pattern[i]):
			return false
	return true


## A word that pops up over Pip and floats away.
func _popup(text: String, colour: Color, size: float, delay := 0.0, up := 0.0) -> void:
	var from := _pip.global_position  # where he let it out, even if a dash carries him off
	var h := _pip.screen.height_at(_pip.position.y) if _pip.screen != null else Pip.FRAME_HEIGHT
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", int(54 * size))
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.05))
	label.add_theme_constant_override("outline_size", 12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(600, 80)
	var at := from + Vector2(-300 + randf_range(-20, 20), -h * (1.45 + up) - 40)
	label.position = at
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE * 0.4
	# Under the screen, not under Pip: it stays where it popped up as he moves.
	var holder := Node2D.new()
	holder.z_as_relative = false
	holder.z_index = Screen.LAYERS_TOP + 21
	holder.add_child(label)
	(_pip.screen if _pip.screen != null else get_tree().current_scene).add_child(holder)
	var t := holder.create_tween()
	t.tween_property(label, "scale", Vector2.ONE * 1.1, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(label, "scale", Vector2.ONE, 0.1)
	t.parallel().tween_property(label, "position:y", at.y - h * 0.35, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(label, "modulate:a", 0.0, 0.35)
	t.tween_callback(holder.queue_free)


## While charging: a ring over his head fills towards the next fart, in that fart's colour.
func _draw() -> void:
	if not charging or _pip == null:
		return
	var h := _pip.screen.height_at(_pip.position.y) if _pip.screen != null else Pip.FRAME_HEIGHT
	var centre := Vector2(0, -h * 1.22)
	var r := clampf(h * 0.12, 14.0, 34.0)
	var level := charged_level()
	var want := FartMoves.level_for_hold(held)
	var into := 1.0
	if want == FartMoves.Level.TOOT:
		into = held / FartMoves.INFO[FartMoves.Level.BLAST].hold
	elif want == FartMoves.Level.BLAST:
		into = (held - FartMoves.INFO[FartMoves.Level.BLAST].hold) / (FartMoves.INFO[FartMoves.Level.MEGA].hold - FartMoves.INFO[FartMoves.Level.BLAST].hold)
	var colour := FartMoves.colour(level)
	var pulse := 1.0 + (0.08 * sin(_t * 30.0) if want == FartMoves.Level.MEGA else 0.0)
	draw_circle(centre, r * 1.25 * pulse, Color(0, 0, 0, 0.45))
	draw_arc(centre, r * pulse, 0, TAU, 40, Color(1, 1, 1, 0.18), r * 0.35)
	draw_arc(centre, r * pulse, -PI * 0.5, -PI * 0.5 + TAU * clampf(into, 0.0, 1.0), 40, colour, r * 0.35)
	# A dot per level reached.
	for i in 3:
		var on := i + 1 <= int(level)
		draw_circle(centre + Vector2((i - 1) * r * 0.55, 0), r * 0.16, colour if on else Color(1, 1, 1, 0.25))
	if want > level:
		# Charged past what the gas can pay for.
		draw_arc(centre, r * 1.25, 0, TAU, 40, Color(1, 0.3, 0.2, 0.6 + 0.4 * sin(_t * 20.0)), 3.0)
