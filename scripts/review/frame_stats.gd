class_name FrameStats
extends RefCounted
## How smoothly the game ran while a review item was being played (docs/recipes/review-list.md, "Frame rate"). ReviewList
## ticks it once a frame and holds it over menus and loading screens. It keeps counts in half-millisecond bins, so a long
## play costs no more than a short one.

const BIN_MS := 0.5
const BINS := 1000          ## anything over half a second counts as half a second in the slow end
const LEAST_MS := 3000.0    ## less play than this says nothing

var taken := false          ## a verdict has used these numbers, so more play starts afresh
var _bins := PackedInt32Array()
var _frames := 0
var _total_ms := 0.0
var _worst_ms := 0.0
var _worst_at_ms := 0.0
var _last := -1             ## usec of the last frame counted from; under 0 after a hold


func _init() -> void:
	reset()


func reset() -> void:
	_bins.resize(BINS)
	_bins.fill(0)
	_frames = 0
	_total_ms = 0.0
	_worst_ms = 0.0
	_worst_at_ms = 0.0
	taken = false
	hold()


## Not playing: the time until the next tick isn't a frame.
func hold() -> void:
	_last = -1


## A frame of play, at `now` in microseconds.
func tick(now: int) -> void:
	if _last < 0:
		_last = now
		return
	if taken:
		var from := _last
		reset()
		_last = from
	var ms := (now - _last) / 1000.0
	_last = now
	_total_ms += ms
	_frames += 1
	_bins[clampi(int(ms / BIN_MS), 0, BINS - 1)] += 1
	if ms > _worst_ms:
		_worst_ms = ms
		_worst_at_ms = _total_ms


## {"fps": average, "low": the rate of the slowest 1%, "worst_ms": the longest frame, "at_s": how far into the play it
## came, "secs": how long he played}, or {} if too little was played.
func summary() -> Dictionary:
	if _total_ms < LEAST_MS:
		return {}
	var want := ceili(_frames * 0.99)
	var seen := 0
	var slow := BINS - 1
	for i in BINS:
		seen += _bins[i]
		if seen >= want:
			slow = i
			break
	return {"fps": roundi(_frames * 1000.0 / _total_ms), "low": roundi(1000.0 / ((slow + 0.5) * BIN_MS)),
			"worst_ms": roundi(_worst_ms), "at_s": roundi(_worst_at_ms / 1000.0), "secs": roundi(_total_ms / 1000.0)}


## What it ran on, so a phone's numbers aren't read as the PC's.
static func setup(viewport: Viewport) -> Dictionary:
	var device := OS.get_name()
	if OS.get_model_name() != "GenericDevice":
		device += " " + OS.get_model_name()
	var size := DisplayServer.window_get_size()
	return {"device": device, "gpu": RenderingServer.get_video_adapter_name(), "res": "%dx%d" % [size.x, size.y],
			"quality": Quality.NAMES[Quality.current()], "scale": roundi(viewport.scaling_3d_scale * 100.0),
			"renderer": "%s %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()],
			"cap": Engine.max_fps}


## "58 fps, 1% low 31, worst 210 ms at 0:03 of 1:35"
static func say(perf: Dictionary) -> String:
	return "%d fps, 1%% low %d, worst %d ms at %s of %s" % [int(perf.get("fps", 0)), int(perf.get("low", 0)),
			int(perf.get("worst_ms", 0)), _clock(int(perf.get("at_s", 0))), _clock(int(perf.get("secs", 0)))]


static func say_setup(on: Dictionary) -> String:
	var cap := int(on.get("cap", 0))
	return "%s, %s, %s, %s quality (3D at %d%%), %s, %s" % [on.get("device", "?"), on.get("gpu", "?"), on.get("res", "?"),
			on.get("quality", "?"), int(on.get("scale", 100)), on.get("renderer", "?"), "cap %d" % cap if cap > 0 else "no cap"]


static func _clock(secs: int) -> String:
	return "%d:%02d" % [secs / 60, secs % 60]
