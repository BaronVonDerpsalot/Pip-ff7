class_name StressPanel
extends CanvasLayer
## What a scene costs, on screen while it runs: frame rate, triangles, draw calls and video memory, a column of buttons, and a
## search for the point where it gets slow. Used by the tenement test and the busy town (THE-350).

const SMOOTH := 55.0         ## frames a second
const PLAYABLE := 30.0
const MB := 1.0 / 1048576.0

var tally := Callable()      ## () -> String: the scene's own last line
var unseen := Callable()     ## () -> int: triangles the engine doesn't count (each copy in a MultiMesh)
var buttons := VBoxContainer.new()
var fps := 0.0
var _numbers := Label.new()
var _frames := 0
var _since := 0.0
var _slowest := 0.0


func _init() -> void:
	layer = 21
	UIStyle.menu_font_on(_numbers)
	_numbers.position = Vector2(40, 30)
	_numbers.add_theme_font_size_override("font_size", 34)
	_numbers.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	_numbers.add_theme_color_override("font_outline_color", Color(0.12, 0.10, 0.08))
	_numbers.add_theme_constant_override("outline_size", 12)
	add_child(_numbers)
	buttons.position = Vector2(1440, 30)
	buttons.add_theme_constant_override("separation", 12)
	add_child(buttons)


func button(text: String, does: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE   # or the pad's Talk would press it
	b.custom_minimum_size = Vector2(440, 70)
	b.add_theme_font_override("font", UIStyle.menu_font())
	b.add_theme_font_size_override("font_size", 34)
	b.pressed.connect(does)
	buttons.add_child(b)
	return b


func _process(delta: float) -> void:
	_frames += 1
	_since += delta
	_slowest = maxf(_slowest, delta)
	if _since < 0.5:
		return
	fps = _frames / _since
	_numbers.text = report()
	_frames = 0
	_since = 0.0
	_slowest = 0.0


## Triangles and draw calls in the last frame.
func drawn() -> Vector2i:
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) + (int(unseen.call()) if unseen.is_valid() else 0),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func report() -> String:
	var now := drawn()
	return "%d frames a second, slowest %d ms\n%s triangles drawn, %d draw calls\nVideo memory %d MB (pictures %d, models %d)\n%s" % [
			roundi(fps), roundi(_slowest * 1000.0), short(now.x), now.y,
			roundi(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) * MB),
			roundi(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) * MB),
			roundi(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) * MB),
			tally.call() if tally.is_valid() else ""]


static func short(n: int) -> String:
	return "%.2f million" % (n / 1e6) if n >= 1000000 else "%d thousand" % roundi(n / 1000.0)


## Measures, then calls `more` for a heavier scene, until it is slow or `more` returns false. `what` says how much stands there.
## Gives back where it stopped being smooth and where it got too slow, or "" if the scene was left meanwhile.
func find_limit(more: Callable, what: Callable, settle := 0.7) -> String:
	buttons.visible = false
	var smooth := "never"
	var playable := "never"
	var full := false
	var slow := 0
	while not full and slow < 2:   # one slow step can be the phone busy with something else
		if not await wait(settle):   # let the first slow frames of what is new go by
			return ""
		var from := Engine.get_process_frames()
		var t := Time.get_ticks_usec()
		if not await wait(1.5):
			return ""
		var got := (Engine.get_process_frames() - from) * 1e6 / (Time.get_ticks_usec() - t)
		var now := drawn()
		var line := "%s, %s triangles, %d fps" % [what.call(), short(now.x), roundi(got)]
		print("LIMIT ", line)
		if got >= SMOOTH:
			smooth = line
		if got >= PLAYABLE:
			playable = line
		slow = slow + 1 if got < PLAYABLE * 0.85 else 0
		full = slow < 2 and not more.call()
	buttons.visible = true
	return "Smooth up to: %s\nPlayable up to: %s%s" % [smooth, playable, "\nIt was full before it got slow." if full else ""]


## False if the scene was left meanwhile.
func wait(seconds: float) -> bool:
	await get_tree().create_timer(seconds).timeout
	return is_inside_tree()
