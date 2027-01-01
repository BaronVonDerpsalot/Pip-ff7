class_name ShopView
extends CanvasLayer
## Looking along a shop's shelf (THE-382): the list and the prices on the left, and Pip in the world on the right, trying on whatever he is looking
## at. Up and down look along, Talk pays (or puts on and takes off what is his already), Back leaves. Whoever opens it stands Pip and the
## camera where they can be seen, and waits for `closed`. What things cost, and what paying does, is Shop's.

signal closed
signal looked(id: String)            ## at another thing on the shelf
signal bought(id: String)

const ROW := 70.0
const GROUP := &"shop_view"       ## so a town's map and quest strip can stand down
const TOWN_WORDS := &"town_words"  ## a town's key prompts and passing words: put away while a shelf is up
const GUARD := 0.3                   ## seconds before a press counts, so that the one that opened it doesn't

var who := ""
var gift := false                    ## the one thing he is given: closes as soon as he has picked
var at := 0
var spent := false                   ## he has bought something
var stock: Array[String] = []
var _age := 0.0
var _nav := MenuNav.new()
var _names: Array[Label] = []
var _prices: Array[Label] = []
var _purse: Label
var _arm: LitArm
var _what: Label
var _change: Label                   ## what gear would do to his numbers
var _said: Label
var _keys: Label
var _touch_names := {}


func _init(whose: String, for_nothing := false) -> void:
	who = whose
	gift = for_nothing
	stock = Shop.stock(who)
	layer = 40


func _ready() -> void:
	add_to_group(GROUP)
	get_tree().set_group(TOWN_WORDS, "visible", false)
	Inventory.ensure_started()
	_build()
	add_child(_nav)
	_nav.moved.connect(func(dir: Vector2i, _again: bool) -> void:
		if _age >= GUARD and dir.y != 0:
			look_at_next(dir.y))
	_name_touch(true)
	if gift:
		while not Shop.could_be_a_gift(who, stock[at]) and at < stock.size() - 1:
			at += 1
	_look()


func _exit_tree() -> void:
	get_tree().set_group(TOWN_WORDS, "visible", true)
	PipWear.trying = {}
	_name_touch(false)


func _process(delta: float) -> void:
	_age += delta


func look_at_next(by: int) -> void:
	at = posmod(at + by, stock.size())
	Feel.rumble(&"tick")
	_look()


func _look() -> void:
	var id := stock[at]
	PipWear.trying = _on_him(id)
	_say("%s_%s" % [who, id])
	_tell()
	looked.emit(id)


## What he is seen with while he looks at it.
static func _on_him(id: String) -> Dictionary:
	if Gear.slot_of(id) == "bonk":
		return {"hand": id}
	return {PipWear.place_of(id): id} if Shop.to_wear(id) else {}


## Talk: pays for it, or takes it for nothing, or puts on what is his or takes it off again.
func pick() -> void:
	var id := stock[at]
	var slot := Gear.slot_of(id)
	if slot != "" and Shop.has_all(id):   # his already: uses it, or stops
		PipWear.trying = {}
		if Gear.used(slot) == id:
			Gear.stop(slot)
			if Shop.to_wear(id) and PipWear.on(PipWear.place_of(id)) == id:
				PipWear.take_off(PipWear.place_of(id))
		else:
			Gear.use(id)
			if Shop.to_wear(id):
				PipWear.put_on(id)
		Feel.rumble(&"tick")
		_tell()
		return
	if Shop.to_wear(id) and Shop.has_all(id) and not gift:
		var where := PipWear.place_of(id)
		PipWear.trying = {}
		if PipWear.on(where) == id:
			PipWear.take_off(where)
		else:
			PipWear.put_on(id)
		Feel.rumble(&"tick")
		_tell()
		return
	match Shop.buy(who, id, gift):
		"sold":
			spent = true
			PipWear.trying = {}
			_sound("res://assets/audio/pokes/ting.ogg")
			Feel.rumble(&"tick")
			bought.emit(id)
			if gift:
				closed.emit()
				return
			_say("%s_sold_%s" % [who, id] if _has("%s_sold_%s" % [who, id]) else who + "_sold")
		"short", "dear":
			_sound("res://assets/audio/rooms/knock.ogg")
			if not gift:
				_say(who + "_short")
		"have":
			_sound("res://assets/audio/rooms/knock.ogg")
			_said.text = "Pip can't carry any more of those."
	_tell()


func leave() -> void:
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _nav.feed(event):
		get_viewport().set_input_as_handled()
	elif _age > GUARD and MenuNav.is_pick(event):
		get_viewport().set_input_as_handled()
		pick()
	elif _age > GUARD and (MenuNav.is_back(event) or (event.is_action_pressed("fart") and not event.is_echo())):   # a phone has no other button
		get_viewport().set_input_as_handled()
		leave()


# --- What it says ------------------------------------------------------------------------------------------------------------------------

func _has(id: String) -> bool:
	return FileAccess.get_file_as_string(String(Shop.about(who, "lines", ""))).contains("\n== %s\n" % id)


## A short talk, all of it at once, with nothing to press.
func _say(id: String) -> void:
	var out := PackedStringArray()
	if _has(id):
		for l in DialogueBox.load_conversation(id, String(Shop.about(who, "lines", ""))):
			var by := String(l.get("speaker", ""))
			out.append(String(l["text"]) if by == "" else "%s: %s" % [by, l["text"]])
	_said.text = "\n".join(out)
	(_said.get_parent().get_parent() as Control).visible = _said.text != ""


func _tell() -> void:
	_arm.lay(Rect2(_names[at].position - Vector2(44, 1), Vector2(676, 58)))
	for i in stock.size():
		var id := stock[i]
		var here := i == at
		_names[i].text = String(Inventory.item(id, "name", id))
		var out_of_reach := gift and not Shop.could_be_a_gift(who, id)
		_names[i].add_theme_color_override("font_color", UIStyle.colour("text" if here else "dim" if out_of_reach else "text"))
		var words := str(Shop.price(id))
		if gift:
			words = "" if out_of_reach else "free"
		elif Gear.slot_of(id) != "" and Shop.has_all(id):
			words = "using" if Gear.used(Gear.slot_of(id)) == id else "yours"
		elif Shop.to_wear(id) and Shop.has_all(id):
			words = "on" if String(GameState.get_flag(PipWear.FLAG + PipWear.place_of(id), "")) == id else "yours"
		elif GameState.item_count(id) > 0:
			words = "(you've got %d)   %s" % [GameState.item_count(id), words]
		_prices[i].text = words
		_prices[i].add_theme_color_override("font_color", UIStyle.colour("text" if here else "dim"))
	var id := stock[at]
	_what.text = String(Inventory.item(id, "description", ""))
	_tell_change(id)
	_purse.text = "Pick one, for nothing" if gift else "Pebbles: %d" % GameState.pebbles
	var pad := not Input.get_connected_joypads().is_empty()
	var yes := _yes_word() if _on_a_phone() else GameSettings.pad_button_name(JOY_BUTTON_A) if pad else GameSettings.binding_name(&"talk", false)
	_keys.text = "Up and down: look along the shelf    %s: %s    %s: leave" % [yes, _yes_word().to_lower(), "Leave" if _on_a_phone() else GameSettings.pad_button_name(JOY_BUTTON_B) if pad else "Esc"]


## Before he pays: what goes up or down against what he is using now.
func _tell_change(id: String) -> void:
	var slot := Gear.slot_of(id)
	var now := 0
	var then := 0
	var what := ""
	if slot == "bonk":
		what = "Bonk"
		now = Gear.bonk_shown()
		then = Gear.bonk_shown(id)
	elif slot == "clothes":
		what = "Toughness"
		now = Gear.toughness()
		then = int(Gear.numbers(id).get("tough", 0))
	var colour := "dim"
	if what == "":
		_change.text = ""
	elif now == then:
		_change.text = "%s %d" % [what, now]
	else:
		_change.text = "%s %d → %d   (%s %d)" % [what, now, then, "up" if then > now else "down", absi(then - now)]
		colour = "go" if then > now else "stop"
	_change.add_theme_color_override("font_color", UIStyle.colour(colour) if colour == "dim" else Color(0.62, 0.95, 0.5) if colour == "go" else Color(1.0, 0.55, 0.45))


func _yes_word() -> String:
	var id := stock[at]
	if gift:
		return "Take it"
	var slot := Gear.slot_of(id)
	if slot != "" and Shop.has_all(id):
		return "Stop using it" if Gear.used(slot) == id else "Use it"
	if Shop.to_wear(id) and Shop.has_all(id):
		return "Take it off" if PipWear.on(PipWear.place_of(id)) == id and PipWear.trying.is_empty() else "Put it on"
	return "Buy it"


func _build() -> void:
	var gear := stock.any(func(id: String) -> bool: return Gear.slot_of(id) != "")
	var list := _plate(Rect2(70, 50, 760, (300.0 if gear else 250.0) + stock.size() * ROW))   # seven things reach down to what is said about them
	_label(list, String(Shop.about(who, "name", "")), 52, Rect2(40, 24, 680, 70), "gold").add_theme_font_override("font", UIStyle.sign_font("place"))
	for i in stock.size():
		var y := 112.0 + i * ROW
		_names.append(_label(list, "", 38, Rect2(84, y, 440, 60)))
		_prices.append(_label(list, "", 34, Rect2(350, y + 3, 350, 60), "dim", HORIZONTAL_ALIGNMENT_RIGHT))
	_arm = LitArm.new()
	list.get_child(0).add_child(_arm)
	_what = _label(list, "", 28, Rect2(40, 118 + stock.size() * ROW, 680, 120), "dim")
	_change = _label(list, "", 34, Rect2(40, 118 + stock.size() * ROW + (100 if gear else 0), 680, 50), "dim")
	_purse = _label(list, "", 32, Rect2(360, 36, 360, 60), "gold", HORIZONTAL_ALIGNMENT_RIGHT)
	var under := _plate(Rect2(70, 810, 1780, 170))
	_said = _label(under, "", 34, Rect2(40, 14, 1700, 142))
	_said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_keys = _label(self, "", 30, Rect2(70, 1000, 1780, 50))
	_keys.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 0.9))
	_keys.add_theme_constant_override("outline_size", 10)


func _plate(rect: Rect2) -> UIWindow:
	var w := UIWindow.new()
	w.position = rect.position
	w.custom_minimum_size = rect.size
	w.size = rect.size
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(w)
	var inside := Control.new()   # a PanelContainer lays out its children; this one doesn't
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(inside)
	return w


func _label(parent: Node, text: String, font_size: int, rect: Rect2, colour := "text", align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := UIStyle.label(text, font_size, colour)
	UIStyle.menu_font_on(l)
	var pad := UIStyle.window_padding()
	l.position = rect.position - (Vector2(pad, pad * UIStyle.PAD_TALL) if parent is UIWindow else Vector2.ZERO)
	l.size = rect.size
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	(parent.get_child(0) if parent is UIWindow else parent).add_child(l)
	return l


static func _on_a_phone() -> bool:
	return OS.has_feature("mobile") and Input.get_connected_joypads().is_empty()


func _name_touch(on: bool) -> void:
	for t in get_tree().root.find_children("*", "TouchControls", true, false):
		for b: Dictionary in (t as TouchControls).buttons:
			if on and b["action"] == &"talk":
				_touch_names[b] = b["label"]
				b["label"] = "Take" if gift else "Buy"
			elif on and b["action"] == &"fart":
				_touch_names[b] = b["label"]
				b["label"] = "Leave"
			elif not on and _touch_names.has(b):
				b["label"] = _touch_names[b]
		(t as TouchControls)._canvas.queue_redraw()


func _sound(file: String) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = load(file)
	player.bus = GameSettings.bus("Effects")
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
