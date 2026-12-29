class_name FartRing
extends Node2D
## The timed tap of a fart (THE-152, docs/plans/battle-design.md, section 7): a ring closes on Pip at the big moment of its show,
## and the player presses Talk as it meets the one round him. TurnFight adds one, passes the press on, and waits for `done`.

signal done(grade: String)

const TIME := 1.05            ## seconds it closes for, all told
const MEETS := 0.75           ## and when it meets the still ring
const PERFECT := 0.075        ## seconds either side that are perfect
const GOOD := 0.19            ## and good
const WIDER := 1.7            ## with the Options setting on its roomier choice
const SMALL := 96.0           ## pixels, the still ring
const BIG := 330.0            ## where the other starts from
const GOLD := Color(1.0, 0.86, 0.35)
const COLOURS := {"perfect": Color(1.0, 0.9, 0.4), "good": Color(0.75, 1.0, 0.45), "miss": Color(0.6, 0.6, 0.7)}

var wide := false
var auto := ""                ## the fight plays itself: the grade it will get
var grade := ""
var where: Callable            ## gives the spot it closes on
var _t := 0.0
var _after := 0.0


## How a press at `t` seconds went.
static func graded_at(t: float, roomy := false) -> String:
	var off := absf(t - MEETS) / (WIDER if roomy else 1.0)
	return "perfect" if off <= PERFECT else "good" if off <= GOOD else "miss"


func tap() -> void:
	if grade == "":
		_finish(graded_at(_t, wide))


func _finish(how: String) -> void:
	grade = how
	done.emit(how)


func _process(delta: float) -> void:
	delta = Feel.real(delta)   # the world is in slow motion meanwhile, but his thumb isn't
	queue_redraw()
	if where.is_valid():
		position = where.call()
	if grade != "":
		_after += delta
		if _after > 0.3:
			queue_free()
		return
	_t += delta
	if auto != "" and _t >= MEETS:
		_finish(auto)
	elif _t >= TIME:
		_finish("miss")


func _draw() -> void:
	if grade != "":   # it goes off outwards, in the colour of how it went
		var k := _after / 0.3
		var colour: Color = COLOURS[grade]
		draw_arc(Vector2.ZERO, SMALL * (1.0 + k * (1.6 if grade == "perfect" else 0.7)), 0.0, TAU, 64, Color(colour, 1.0 - k), 16.0 * (1.0 - k) + 2.0, true)
		return
	var now := lerpf(BIG, SMALL, _t / MEETS)
	var near := graded_at(_t, wide)
	draw_arc(Vector2.ZERO, SMALL, 0.0, TAU, 64, Color(0.05, 0.03, 0.1, 0.65), 18.0, true)
	draw_arc(Vector2.ZERO, SMALL, 0.0, TAU, 64, Color.WHITE if near == "miss" else COLOURS[near], 9.0, true)
	draw_arc(Vector2.ZERO, maxf(now, 4.0), 0.0, TAU, 64, Color(0.05, 0.03, 0.1, 0.5), 15.0, true)
	draw_arc(Vector2.ZERO, maxf(now, 4.0), 0.0, TAU, 64, GOLD, 8.0, true)
