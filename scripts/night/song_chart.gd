class_name SongChart
extends RefCounted
## Works out what to play along to a recorded song by listening to it: where each note is struck, how hard and roughly how
## high, and from those a chart for eight lanes (0 to 3 the arrows, 4 to 7 the buttons, low notes to high).
## Pip's night piano needs it because his song is private and never in the repo (docs/recipes/music.md): the chart is made
## on the player's machine from whichever file is there. The same file always gives the same chart.

## The song is read at an eighth of its rate: plenty to find a strike by, and quick.
const SKIP := 8.0
const HOP := 64
## The quietest strike that counts, as a share of the song's strong ones.
const FLOOR := 0.1
## And how much of the sound after it has to be new.
const SUDDEN := 0.22
## Shares of the song: arrows alone, then buttons alone, then both; two at once only after `PAIRS`.
const ARROWS_TILL := 0.09
const BUTTONS_TILL := 0.18
const PAIRS := 0.5
## Seconds between notes at the start, and at the busiest.
const GAP_START := 0.95
const GAP_END := 0.42

## Every strike heard: {"t": seconds, "hard": 0..1, "high": rough pitch in Hz, "part": which stream}.
var strikes: Array[Dictionary] = []
## What to play: {"t": seconds, "lane": 0..7, "hard": 0..1}.
var notes: Array[Dictionary] = []
var seconds := 0.0


## Listens to the streams together (low part first) and writes the chart. Slow enough (about a second for a long song) to
## want a thread. `gap` stretches the time between notes: easy mode.
static func listen(streams: Array[AudioStream], gap := 1.0) -> SongChart:
	var chart := SongChart.new()
	for i in streams.size():
		chart.seconds = maxf(chart.seconds, streams[i].get_length())
		chart._hear(streams[i], i)
	chart.strikes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
	chart._write(gap)
	return chart


func _hear(stream: AudioStream, part: int) -> void:
	var rate := AudioServer.get_mix_rate() / SKIP
	var want := int(stream.get_length() * rate)
	var playback := stream.instantiate_playback()
	playback.start(0.0)
	var wave := PackedFloat32Array()
	while wave.size() < want:
		var chunk := playback.mix_audio(SKIP, mini(8192, want - wave.size()))
		if chunk.is_empty():
			break
		for v in chunk:
			wave.append((v.x + v.y) * 0.5)
	playback.stop()
	var loud := PackedFloat32Array()
	for h in wave.size() / HOP:
		var sum := 0.0
		for i in range(h * HOP, (h + 1) * HOP):
			sum += wave[i] * wave[i]
		loud.append(sqrt(sum / HOP))
	if loud.size() < 8:
		return
	# A strike is a sudden rise; how sudden is measured against the song's strong ones.
	var rise := PackedFloat32Array()
	rise.resize(loud.size())
	for h in range(2, loud.size() - 1):
		rise[h] = maxf(0.0, loud[h + 1] - maxf(loud[h - 1], loud[h - 2]))
	var ranked := rise.duplicate()
	ranked.sort()
	var strong := ranked[int(ranked.size() * 0.985)]
	if strong <= 0.0:
		return
	for h in range(3, rise.size() - 3):
		var r := rise[h]
		if r < strong * FLOOR or r < rise[h - 1] or r <= rise[h + 1] or r < rise[h - 2] or r <= rise[h + 2]:
			continue
		if r < loud[h + 1] * SUDDEN:   # a long note wavering, not one being struck
			continue
		strikes.append({"t": (h + 0.5) * HOP / rate, "hard": minf(r / strong, 1.0), "high": _height(wave, (h + 2) * HOP, rate), "part": part})


## Roughly how high a note is: how often the wave crosses nought over the next twentieth of a second or so.
static func _height(wave: PackedFloat32Array, from: int, rate: float) -> float:
	var n := int(rate * 0.06)
	var crossings := 0
	for i in range(from + 1, mini(from + n, wave.size())):
		if (wave[i] >= 0.0) != (wave[i - 1] >= 0.0):
			crossings += 1
	return crossings * rate / (2.0 * n)


## Picks the strikes worth playing, hardest first, leaving each some room, then gives them lanes.
func _write(gap: float) -> void:
	notes.clear()
	if strikes.is_empty():
		return
	var parts := 1
	for s in strikes:
		parts = maxi(parts, int(s.part) + 1)
	var order := range(strikes.size())
	# The tune is mostly on top, so the higher parts win a tie.
	var worth := func(i: int) -> float: return strikes[i].hard * (1.0 + 0.3 * float(strikes[i].part) / parts)
	order.sort_custom(func(a: int, b: int) -> bool: return worth.call(a) > worth.call(b))
	var taken := PackedByteArray()
	taken.resize(int(seconds * 100.0) + 200)
	var picked: Array[Dictionary] = []
	for i: int in order:
		var s := strikes[i]
		var at := int(s.t * 100.0)
		if s.t < 1.5 or s.t > seconds - 1.0 or taken[at] != 0:
			continue
		var room := int(100.0 * gap * lerpf(GAP_START, GAP_END, smoothstep(0.0, 0.6, s.t / seconds)))
		for k in range(maxi(0, at - room), mini(taken.size(), at + room)):
			taken[k] = 1
		picked.append(s)
	picked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
	_give_lanes(picked, gap)


## Low notes go to the arrows and high ones to the buttons, and within a hand the tune's ups and downs go right and left.
func _give_lanes(picked: Array[Dictionary], gap: float) -> void:
	var recent: Array[float] = []
	var hands: Array = [[], []]   # each hand's last few heights
	var last_lane := [-1, -1]
	var last_high := [0.0, 0.0]
	var same := 0
	for i in picked.size():
		var s := picked[i]
		var along: float = s.t / seconds
		recent.append(s.high)
		if recent.size() > 12:
			recent.pop_front()
		var hand := 1 if _rank(recent, s.high) >= 0.5 else 0
		if along < ARROWS_TILL:
			hand = 0
		elif along < BUTTONS_TILL:
			hand = 1
		elif i > 0:   # not the same hand for ever
			same = same + 1 if hand == int(notes[-1].lane) / 4 else 0
			if same >= 5:
				hand = 1 - hand
				same = 0
		var heights: Array = hands[hand]
		heights.append(s.high)
		if heights.size() > 8:
			heights.pop_front()
		var spot := clampi(int(_rank(heights, s.high) * 4.0), 0, 3)
		if spot == last_lane[hand] and absf(s.high - last_high[hand]) > 12.0:
			spot = clampi(spot + (1 if s.high > last_high[hand] else -1), 0, 3)
		last_lane[hand] = spot
		last_high[hand] = s.high
		notes.append({"t": s.t, "lane": hand * 4 + spot, "hard": s.hard})
		var room: float = minf(s.t - picked[i - 1].t if i > 0 else 9.0, picked[i + 1].t - s.t if i + 1 < picked.size() else 9.0)
		if along > PAIRS and gap <= 1.0 and s.hard > 0.85 and room > 0.55:
			notes.append({"t": s.t, "lane": (1 - hand) * 4 + 3 - spot, "hard": s.hard})


## Where `value` comes among `all`, 0 lowest to 1 highest; the middle when they are all alike.
static func _rank(all: Array, value: float) -> float:
	var under := 0.0
	for v: float in all:
		under += 1.0 if v < value else (0.5 if v == value else 0.0)
	return under / all.size()
