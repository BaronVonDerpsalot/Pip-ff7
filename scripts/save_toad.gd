class_name SaveToad
extends Villager
## The save toad (Later: Creatures and world card "Saves, done as an object in the world (a confused toad, a
## shrine that's too small) rather than a menu"). A villager who is a save point: talk to him and, once his
## lines are done, he asks which slot to remember Pip in (SaveMenu) and saves the run there (SaveGame). He's a
## little confused: now and then he loses track of Pip and stares off somewhere else, and a question mark bobs
## over his head until he's been spoken to. The first time he plays `conversation`; once any slot holds a save,
## `conversation_again`.

@export var conversation_again := "save_toad_again"
## Seconds between his lapses, at random in this range, and how long each lasts.
@export var lapse_every := Vector2(3.0, 7.0)
@export var lapse_seconds := 1.6
## Where the question mark floats, in his own (unscaled) pixels above his feet.
@export var mark_height := 230.0

var _lapse_in := 0.0
var _lapse_left := 0.0
var _lapse_heading := Vector2.DOWN
var _mark: Label
var _saved_label: Label
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	super._ready()
	add_to_group(&"save_point")  # the pause menu can save beside him (GameMenu)
	_rng.randomize()
	_lapse_in = _rng.randf_range(lapse_every.x, lapse_every.y)
	_mark = Label.new()
	_mark.text = "?"
	_mark.add_theme_font_size_override("font_size", 72)
	_mark.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75))
	_mark.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.05))
	_mark.add_theme_constant_override("outline_size", 10)
	_mark.position = Vector2(-20, -mark_height - 90)
	add_child(_mark)
	var bob := create_tween().set_loops()
	bob.tween_property(_mark, "position:y", _mark.position.y - 14, 0.7).set_trans(Tween.TRANS_SINE)
	bob.tween_property(_mark, "position:y", _mark.position.y, 0.7).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if _lapse_left > 0.0:
		_lapse_left -= delta
	elif not is_talking():
		_lapse_in -= delta
		if _lapse_in <= 0.0:
			_lapse_in = _rng.randf_range(lapse_every.x, lapse_every.y)
			_lapse_left = lapse_seconds
			_lapse_heading = Vector2.from_angle(_rng.randf() * TAU)
	super._process(delta)


## While he's lost track of Pip, he faces wherever his mind has wandered instead.
func _face_pip(force: bool) -> void:
	if _lapse_left > 0.0 and not is_talking():
		_turn_to(_lapse_heading, false)
		var anim := "idle_" + facing
		if sprite.animation != anim:
			sprite.play(anim)
		return
	super._face_pip(force)


func _talk(id: String) -> void:
	_lapse_left = 0.0
	var known := false
	for slot in range(1, SaveGame.SLOTS + 1):
		known = known or SaveGame.has_save(slot)
	await super._talk(conversation_again if known else id)
	if screen == null:
		return
	Inventory.refill_wind()  # a rest beside him fills Pip's wind back up (Inventory), saved or not
	var menu := SaveMenu.open(get_tree(), SaveMenu.Mode.SAVE)
	var slot: int = await menu.closed
	if menu.failed:
		_show_saved("He forgot (couldn't write the save)")
	elif slot < 0:
		_show_saved("...never mind, then")
	else:
		_mark.visible = false
		_hop()
		_show_saved("Remembered (slot %d)" % slot)


## A small word over the toad that rises and fades: the only sign of the save besides his lines.
func _show_saved(text: String) -> void:
	if _saved_label != null:
		_saved_label.queue_free()
	_saved_label = Label.new()
	_saved_label.text = text
	_saved_label.add_theme_font_size_override("font_size", 44)
	_saved_label.add_theme_color_override("font_color", Color(0.85, 1.0, 0.8))
	_saved_label.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.05))
	_saved_label.add_theme_constant_override("outline_size", 8)
	_saved_label.position = Vector2(-110, -mark_height - 60)
	add_child(_saved_label)
	var t := create_tween()
	t.tween_property(_saved_label, "position:y", _saved_label.position.y - 60, 2.2)
	t.parallel().tween_property(_saved_label, "modulate:a", 0.0, 2.2).set_delay(1.0)
	t.tween_callback(_saved_label.queue_free)
