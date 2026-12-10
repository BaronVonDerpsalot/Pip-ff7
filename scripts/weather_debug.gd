extends CanvasLayer
## Debug panel for the Weather autoload (debug builds only): L shows and hides it (F7 and F8 are the editor's pause and
## stop). Drag the hour, start the clock, pick a weather, or mix rain, fog, overcast, clouds and wind by hand.
## The game keeps running under it.

const TOGGLE := &"debug_weather"
const SPEEDS: Array[float] = [0.5, 2.0, 12.0, 60.0]  # real minutes per game day
const SLIDERS: Array[String] = ["rain", "fog", "overcast", "clouds", "wind"]

var _panel: PanelContainer
var _clock: Label
var _hour: HSlider
var _running: CheckBox
var _auto: CheckBox
var _speed: OptionButton
var _sliders := {}  # value name -> HSlider
var _syncing := false


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	LookTrial.add_key(TOGGLE, KEY_L)
	_build()
	_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE):
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not _panel.visible:
		return
	_syncing = true
	_clock.text = "%s   %s" % [Weather.clock_text(), Weather.KIND_NAMES[Weather.kind]]
	_hour.set_value_no_signal(Weather.hour)
	_running.set_pressed_no_signal(Weather.clock_running)
	_auto.set_pressed_no_signal(Weather.auto_weather)
	for key: String in SLIDERS:
		(_sliders[key] as HSlider).set_value_no_signal(Weather.get(key))
	_syncing = false


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(1400, 24)
	_panel.custom_minimum_size = Vector2(496, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.09, 0.82)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)

	_clock = Label.new()
	_clock.add_theme_font_size_override("font_size", 34)
	box.add_child(_clock)

	_hour = _slider(box, "Hour", 0.0, 24.0, 0.05)
	_hour.value_changed.connect(func(v: float) -> void: Weather.hour = v)

	var row := HBoxContainer.new()
	box.add_child(row)
	_running = CheckBox.new()
	_running.text = "Clock running"
	_running.toggled.connect(func(on: bool) -> void: Weather.clock_running = on)
	row.add_child(_running)
	_speed = OptionButton.new()
	for minutes in SPEEDS:
		_speed.add_item("1 day = %s min" % str(minutes))
	_speed.select(SPEEDS.find(12.0))
	_speed.item_selected.connect(func(i: int) -> void: Weather.day_minutes = SPEEDS[i])
	row.add_child(_speed)

	var grid := GridContainer.new()
	grid.columns = 3
	box.add_child(grid)
	for k in Weather.KIND_NAMES.size():
		var b := Button.new()
		b.text = Weather.KIND_NAMES[k]
		b.custom_minimum_size = Vector2(150, 0)
		b.pressed.connect(Weather.set_weather.bind(k))
		grid.add_child(b)
	_auto = CheckBox.new()
	_auto.text = "Change weather by itself"
	_auto.toggled.connect(func(on: bool) -> void: Weather.auto_weather = on)
	box.add_child(_auto)

	for key: String in SLIDERS:
		var s := _slider(box, key.capitalize(), 0.0, 1.0, 0.01)
		s.value_changed.connect(func(v: float) -> void:
			if not _syncing:
				Weather.set(key, v))
		_sliders[key] = s

	var hint := Label.new()
	hint.text = "L hides this panel"
	hint.modulate = Color(1, 1, 1, 0.5)
	box.add_child(hint)


func _slider(parent: Container, text: String, lo: float, hi: float, step: float) -> HSlider:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(110, 0)
	row.add_child(label)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(320, 28)
	row.add_child(s)
	return s
