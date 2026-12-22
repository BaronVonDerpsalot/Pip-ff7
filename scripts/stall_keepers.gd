class_name StallKeepers
extends RefCounted
## What the keepers of stalls and shops do behind their counters (THE-249, the user, 22 Dec: "They should be idle... maybe some kind of
## explaining animation"). They stand, and explain with their hands to whoever is being served or chatting, to Pip when he
## comes up, and now and then to nobody in particular. Never a step. Ticked by the district; costs one look a quarter second.

const RANGE := 34.0         ## metres from Pip or the camera; farther ones hold still
const PIP_NEAR := 4.5
const ROUND_S := 14.0       ## with nobody there, they talk for EXPLAIN_S of every ROUND_S seconds, each in their own time
const EXPLAIN_S := 4.5

var _t := 0.0
var _due := 0.0


func tick(npcs: Array, routines: NpcRoutines, pip: Vector2, cam: Vector2, delta: float) -> void:
	_t += delta
	_due -= delta
	if _due > 0.0:
		return
	_due = 0.25
	for n: Dictionary in npcs:
		if not n.has("stall") or n.has("reacting"):
			continue
		var v: Variant = n.get("node")
		if v == null or not is_instance_valid(v):
			continue
		var anim := NpcReact._anim(v as Node3D)
		if anim == null:
			continue
		var at := Vector2(n["pos"].x, n["pos"].z)
		if at.distance_to(pip) > RANGE and at.distance_to(cam) > RANGE:
			SharedClips.freeze(anim)
		elif explains(n, routines, at.distance_to(pip)):
			SharedClips.stand(anim, "talk")
		else:
			SharedClips.stand(anim)


func explains(n: Dictionary, routines: NpcRoutines, pip_far: float) -> bool:
	if pip_far < PIP_NEAR or routines.at_counter(n):
		return true
	return fposmod(_t + float(absi(hash(n["pos"])) % 1400) / 100.0, ROUND_S) < EXPLAIN_S
