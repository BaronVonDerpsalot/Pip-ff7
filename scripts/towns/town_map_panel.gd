class_name TownMapPanel
extends WorldMapPanel
## The big map of a town of Tidesend: the page lists places to go, in this district and the ones beyond. Up and down run through them, Talk makes
## the one picked the waypoint (or drops it), and the trail and arrow lead there. Zooming is a steady glide about one point of the picture.

const ROWS := 13              ## lines of the page at once, headings included
const ROUND := 250.0          ## metres past the district that the widest view takes in, so that its neighbours are on it
const EASE := 0.32            ## seconds a zoom takes

var _places: Array[Dictionary] = []
var _pick := 0
var _from_px := 0.0
var _from_centre := Vector2.ZERO
var _way_t := 1.0


func _ready() -> void:
	var town := data as TownMapData
	_places = TownWaypoint.places(String(town.districts[0]["short"]))
	for i in _places.size():
		if TownWaypoint.is_current(_places[i]):
			_pick = i
	if not town.next_door.is_empty():
		_zoom = 1
	super()
	for l in find_children("*", "Label", true, false):
		if (l as Label).text.begins_with("Up / down"):
			(l as Label).text = "Up / down: place  ·  Talk: go there  ·  Left / right: zoom\nRight stick: look about  ·  Back: close  ·  Start: menu"


func _refresh() -> void:
	super()
	var here := String(data.districts[0]["short"])
	var rows: Array[String] = []
	var picked_row := 0
	var last := ""
	for i in _places.size():
		var p := _places[i]
		if p["district"] != last:
			last = p["district"]
			var head := "Here" if last == here else TownWaypoint.district_name(last)
			rows.append("[color=#9a3a22]%s[/color]" % head)
		var mark := "⚑ " if TownWaypoint.is_current(p) else "    " if MapFinds.been("%s_%s" % [p["district"], p["name"]]) else " ? "
		if i == _pick:
			picked_row = rows.size()
			rows.append("[bgcolor=#e8b84a]%s%s [/bgcolor]" % [mark, p["name"]])
		else:
			rows.append("%s%s" % [mark, p["name"]])
	var top := clampi(picked_row - ROWS / 2, 0, maxi(rows.size() - ROWS, 0))
	_detail.add_theme_font_size_override("normal_font_size", 25)
	_detail.text = "\n".join(rows.slice(top, top + ROWS))
	view.queue_redraw()


func _move(step: int) -> void:
	if _places.is_empty():
		return
	_pick = wrapi(_pick + step, 0, _places.size())
	_pan = Vector2.ZERO
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input:
		return
	if event.is_action_pressed("move_up", true):
		_move(-1)
	elif event.is_action_pressed("move_down", true):
		_move(1)
	elif not event.is_echo() and event.is_action_pressed("talk") and not _places.is_empty():
		if TownWaypoint.is_current(_places[_pick]):
			TownWaypoint.clear()
			_refresh()
		else:
			TownWaypoint.pick(_places[_pick])
			close()
	else:
		super(event)
		return
	get_viewport().set_input_as_handled()


## Zoomed in, the picked place is in the middle if it is on this map, and otherwise Pip.
func _frame(at_once := false) -> void:
	var was_px := view.px_per_m
	var was_centre := view.centre
	super(true)
	if _zoom < 2 and not (data as TownMapData).next_door.is_empty():
		var middle := view.centre
		view.fit(data.bounds.grow(ROUND if _zoom == 0 else 0.0))
		if _zoom == 1:
			view.centre = middle
	if _zoom > 1 and not _places.is_empty() and _places[_pick]["district"] == data.districts[0]["short"]:
		var at: Array = _places[_pick]["at"]
		view.centre = (Vector2(at[0], at[1]) + _pan).clamp(data.bounds.position, data.bounds.end)
	_to_px = view.px_per_m
	_to_centre = view.centre
	if not at_once and _ready_for_input:
		view.px_per_m = was_px
		view.centre = was_centre
		_from_px = was_px
		_from_centre = was_centre
		_way_t = 0.0
	else:
		_way_t = 1.0
	view.queue_redraw()


## Eased at both ends, and the middle moves in step with the scale, so the whole picture swells about one point instead of swinging there.
func _glide(delta: float) -> void:
	if _way_t >= 1.0:
		return
	_way_t = minf(1.0, _way_t + delta / EASE)
	var s := smoothstep(0.0, 1.0, _way_t)
	view.px_per_m = _from_px * pow(_to_px / _from_px, s)
	var u := s
	if absf(_to_px / _from_px - 1.0) > 0.01:
		u = (1.0 / view.px_per_m - 1.0 / _from_px) / (1.0 / _to_px - 1.0 / _from_px)
	view.centre = _from_centre.lerp(_to_centre, u)
	view.queue_redraw()
