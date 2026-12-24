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
## Seconds between notes at the start, and at the busiest, for a song with no beat to be found.
const GAP_START := 0.95
const GAP_END := 0.42
## The quickest pulse looked for, in seconds: the fastest notes a tune keeps up are this far apart, or further.
const PULSE_FROM := 0.11
const PULSE_TO := 0.45
## A beat to tap a foot to.
const BEAT_FROM := 0.42
const BEAT_TO := 0.86
## How far from the beat a strike may be and still be the one that is on it.
const ON_BEAT := 0.045
## Shares of the song: every other beat till here, then every beat, then notes between the beats as well.
const EVERY_BEAT := 0.12
const BETWEEN := 0.34

## Every strike heard: {"t": seconds, "hard": 0..1, "high": rough pitch in Hz, "part": which stream}.
var strikes: Array[Dictionary] = []
## What to play: {"t": seconds, "lane": 0..7, "hard": 0..1}.
var notes: Array[Dictionary] = []
var seconds := 0.0
## When each beat falls, in seconds, right through the song. Empty if it keeps none.
var beats := PackedFloat32Array()

var _new := PackedFloat32Array()   # how much new sound there is at each step of HOP, all the parts together
var _span := 0.0
var _step := 0.0                   # seconds a step takes


## Listens to the streams together (low part first) and writes the chart. Slow enough (about a second for a long song) to
## want a thread. `gap` stretches the time between notes: easy mode. `span` is how much of the song will be played, so that it
## gets as busy in that time as it would by the end (0 = all of it).
static func listen(streams: Array[AudioStream], gap := 1.0, span := 0.0) -> SongChart:
	var chart := SongChart.new()
	for i in streams.size():
		chart.seconds = maxf(chart.seconds, streams[i].get_length())
		chart._hear(streams[i], i)
	chart.strikes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
	chart._find_beats()
	chart._span = minf(span, chart.seconds) if span > 0.0 else chart.seconds
	if chart.beats.size() > 16:
		chart._write_on_beats(gap)
	else:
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
	_step = HOP / rate
	if _new.size() < rise.size():
		_new.resize(rise.size())
	for h in rise.size():
		_new[h] += minf(rise[h] / strong, 1.5)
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


# --- The beat -------------------------------------------------------------------------------------------------

## Finds the beat the way a foot does. First the pulse, the quickest even ticking the notes keep to, followed right through
## the song as it breathes; then which of its ticks are the beats: the ones struck hard with little straight after.
func _find_beats() -> void:
	beats.clear()
	if _new.size() * _step < 12.0:
		return
	var heard := _even(_new)
	var alike := _alike(heard, int(PULSE_TO * 16.0 / _step) + 2)
	var pulse := _pulse(alike)
	if pulse <= 0.0:
		return
	var ticks := _follow(heard, pulse / _step, 60.0, maxi(2, int(pulse * 0.25 / _step)))
	if ticks.size() < 40:
		return
	var at := _tidy(ticks)
	var hard := PackedFloat32Array()
	for t in at:
		var h := clampi(int(t / _step), 1, heard.size() - 2)
		hard.append(maxf(heard[h], maxf(heard[h - 1], heard[h + 1])))
	var stressed := PackedFloat32Array()
	for i in hard.size():
		stressed.append(hard[i] - 0.5 * (hard[i + 1] if i + 1 < hard.size() else 0.0))
	var many := 0
	var best := -INF
	for k: int in [1, 2, 3, 4, 6]:   # ticks in a beat
		if pulse * k < BEAT_FROM or pulse * k > BEAT_TO:
			continue
		var score := _between(alike, pulse * k * 2.0 / _step) + _between(alike, pulse * k * 4.0 / _step)
		if score > best:
			best = score
			many = k
	if many == 0:
		return
	# The tune may drop or add a tick, so a beat may be one long or one short, if that puts the rest right.
	for i in _follow(_even(stressed), many, 300.0, 1 if many > 2 else 0):
		beats.append(at[i])


## The same numbers with a middle of nought and a spread of one.
static func _even(of: PackedFloat32Array) -> PackedFloat32Array:
	var mean := 0.0
	for v in of:
		mean += v
	mean /= maxf(of.size(), 1.0)
	var spread := 0.0
	for v in of:
		spread += (v - mean) * (v - mean)
	spread = sqrt(spread / maxf(of.size(), 1.0))
	var out := PackedFloat32Array()
	for v in of:
		out.append((v - mean) / maxf(spread, 0.000001))
	return out


## How like itself the song is, moved along by 0, 1, 2... steps.
static func _alike(heard: PackedFloat32Array, far: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for lag in mini(far, heard.size() / 2):
		var sum := 0.0
		for i in range(lag, heard.size()):
			sum += heard[i] * heard[i - lag]
		out.append(sum / heard.size())
	return out


static func _between(of: PackedFloat32Array, at: float) -> float:
	var i := int(at)
	return lerpf(of[i], of[i + 1], at - i) if i + 1 < of.size() else 0.0


## The quickest ticking that is nearly as sure as the surest, in seconds; 0 when there is none.
func _pulse(alike: PackedFloat32Array) -> float:
	var found: Array[Vector2] = []
	var best := 0.0
	var p := PULSE_FROM
	while p <= PULSE_TO:
		var score := 0.0
		for k in range(1, 9):
			score += _between(alike, p * k / _step) / 8.0
		found.append(Vector2(p, score))
		best = maxf(best, score)
		p += 0.0005
	if best < 0.04:
		return 0.0
	for i in range(1, found.size() - 1):
		if found[i].y >= best * 0.7 and found[i].y >= found[i - 1].y and found[i].y > found[i + 1].y:
			return found[i].x
	return 0.0


## The best way through `worth` in strides of about `stride`, give or take `slack`: where each foot lands.
static func _follow(worth: PackedFloat32Array, stride: float, firm: float, slack: int) -> PackedInt32Array:
	var total := PackedFloat32Array()
	var before := PackedInt32Array()
	var least := maxi(1, int(round(stride)) - slack)
	var most := int(round(stride)) + slack
	var dear := PackedFloat32Array()
	for d in range(least, most + 1):
		dear.append(firm * pow(log(d / stride), 2.0))
	for i in worth.size():
		var top := 0.0
		var from := -1
		for d in range(least, mini(most, i) + 1):
			var t := total[i - d] - dear[d - least]
			if t > top:
				top = t
				from = i - d
		total.append(worth[i] + top)
		before.append(from)
	var at := worth.size() - 1
	for i in range(maxi(0, worth.size() - most * 4), worth.size()):
		if total[i] > total[at]:
			at = i
	var out := PackedInt32Array()
	while at >= 0:
		out.append(at)
		at = before[at]
	out.reverse()
	return out


## Ticks in steps to ticks in seconds: each is put on the strikes round it, then evened out with its neighbours.
func _tidy(ticks: PackedInt32Array) -> PackedFloat32Array:
	var on := PackedFloat32Array()
	var s := 0
	for h in ticks:
		var t := (h + 0.5) * _step
		while s < strikes.size() and strikes[s].t < t - 0.03:
			s += 1
		var sum := t * 0.2
		var weight := 0.2
		var k := s
		while k < strikes.size() and strikes[k].t <= t + 0.03:
			sum += strikes[k].t * strikes[k].hard
			weight += strikes[k].hard
			k += 1
		on.append(sum / weight)
	var out := PackedFloat32Array()
	for i in on.size():
		var r := mini(3, mini(i, on.size() - 1 - i))
		var sum := 0.0
		for k in range(i - r, i + r + 1):
			sum += on[k]
		out.append(sum / (2 * r + 1))
	return out


## The strike that is on `t`: the highest of the hard ones, since that is the tune. Empty if nothing is struck there.
func _on(t: float) -> Dictionary:
	var best := {}
	var from := 0
	var to := strikes.size()
	while from < to:
		var mid := (from + to) / 2
		if strikes[mid].t < t - ON_BEAT:
			from = mid + 1
		else:
			to = mid
	var loudest := 0.0
	var k := from
	while k < strikes.size() and strikes[k].t <= t + ON_BEAT:
		var worth: float = strikes[k].hard * (1.0 + 0.4 * strikes[k].part)
		if worth > loudest:
			loudest = worth
			best = strikes[k]
		k += 1
	return best


## The chart, on the beats: every other one while it is new, then each of them, then the notes between that stand out.
func _write_on_beats(gap: float) -> void:
	notes.clear()
	var easy := gap > 1.0
	# Which of each two beats is the heavier, looking a few bars either way.
	var weight := PackedFloat32Array()
	for t in beats:
		var s := _on(t)
		weight.append(s.hard if not s.is_empty() else 0.0)
	var between := PackedFloat32Array()
	for i in beats.size() - 1:
		var s := _on((beats[i] + beats[i + 1]) * 0.5)
		between.append(s.hard if not s.is_empty() else 0.0)
	var ranked := between.duplicate()
	ranked.sort()
	var stands_out := maxf(ranked[int(ranked.size() * 0.45)], 0.15)
	var picked: Array[Dictionary] = []
	var skipped := true   # whether the last gap between beats was left empty
	for i in beats.size():
		var t := beats[i]
		if t < 1.5 or t > seconds - 1.0:
			continue
		var along := t / _span
		var each := EVERY_BEAT * (4.0 if easy else 1.0)
		var s := _on(t)
		if not s.is_empty() and (along >= each or _heavier(weight, i)):
			picked.append(_struck(s, t))
		if easy or along < BETWEEN or i >= between.size():
			continue
		# Two gaps running are only filled near the end.
		if between[i] >= stands_out and (skipped or along > 0.8 and i % 4 != 0):
			var half := (t + beats[i + 1]) * 0.5
			picked.append(_struck(_on(half), half))
			skipped = false
		else:
			skipped = true
	_give_lanes(picked, gap)


## A note where the strike is heard, leaning to where the beat says it should be.
func _struck(s: Dictionary, t: float) -> Dictionary:
	return {"t": lerpf(s.t, t, 0.35), "hard": s.hard, "high": s.high + 400.0 * s.part, "part": s.part}


static func _heavier(weight: PackedFloat32Array, i: int) -> bool:
	var mine := 0.0
	var other := 0.0
	for k in range(maxi(0, i - 8), mini(weight.size(), i + 9)):
		if (k - i) % 2 == 0:
			mine += weight[k]
		else:
			other += weight[k]
	return mine > other or mine == other and i % 2 == 0


# --- Without one ----------------------------------------------------------------------------------------------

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
		var room := int(100.0 * gap * lerpf(GAP_START, GAP_END, smoothstep(0.0, 0.6, s.t / _span)))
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
		var along: float = s.t / _span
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
