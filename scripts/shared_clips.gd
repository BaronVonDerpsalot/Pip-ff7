class_name SharedClips
extends RefCounted
## Standing, chatting and dancing for the 3D districts' villagers. Their models come from Meshy with a walk and nothing
## else, so until now a villager who stood still was a walk clip paused in mid stride, or one walking on the spot. The kit's shared biped
## clips (KitCreature.CLIP_FILES) are fitted onto each model here, once per model, and added to its own player. A model that isn't a
## biped (goose, ox, snail) stands with its own walk, slowed and softened until only the breathing is left.
## `dress` runs when a creature is placed; NpcWander, NpcRoutines and Cinema3D then ask for `stand`, `walk`, `freeze` or `dance`.

const LIB := "kit"
const BLEND := 0.25
## The clips dancers take turns with, and how many beats of the music each is danced over.
const DANCES := {"dance_arms": 8, "dance_swing": 8, "dance_groove": 16}
## What someone standing about does now and then, and what `stand` takes turns with when asked for a chat or a talk.
const FIDGETS: Array[String] = ["shrug", "scratch", "look_about", "headache"]
const FIDGET_S := Vector2(9.0, 26.0)
const TALKS := {"talk": ["talk", "talk_big", "talk_hip"], "chat": ["chat", "argue", "talk_hip"]}
const SOFT := 0.14      ## how much of the walk is left in a softened idle
const SOFT_SLOW := 2.6  ## and how much slower it is

static var _soft_cache := {}


## Finds what a placed creature walks and stands with, and notes it on its player. Returns the clip to stand with ("" without a player).
static func dress(body: Node3D, anim: AnimationPlayer, pick := 0) -> String:
	if anim == null or anim.get_animation_list().is_empty():
		return ""
	var walk := ""
	var idle := ""
	for n in anim.get_animation_list():
		var low := String(n).to_lower()
		if low.contains("walk") and walk == "":
			walk = n
		elif low.contains("idle"):
			idle = n
	if walk != "":
		anim.get_animation(walk).loop_mode = Animation.LOOP_LINEAR
		anim.set_meta("walk_clip", walk)
	if idle == "":   # mostly the quiet one: `idle` looks right round over its shoulder every four seconds
		idle = ensure(body, anim, "idle" if pick % 5 == 0 else "idle_2")
	if idle == "" and walk != "":
		idle = _soften(body, anim, walk)
	if idle == "":
		idle = anim.get_animation_list()[0]
	anim.get_animation(idle).loop_mode = Animation.LOOP_LINEAR
	anim.set_meta("idle_clip", idle)
	return idle


## Adds a shared clip to a creature's own player, fitted to its rig. Its name there, or "" when the rig can't take it.
static func ensure(body: Node3D, anim: AnimationPlayer, clip: String) -> String:
	var full := LIB + "/" + clip
	if anim.has_animation(full):
		return full
	var skel := _skeleton(body)
	if skel == null or skel.find_bone("LeftUpLeg") < 0 or skel.find_bone("LeftForeArm") < 0:
		return ""
	var fitted := KitCreature.shared_clip_for(body.scene_file_path, clip, anim, skel)
	if fitted == null:
		return ""
	_library(anim).add_animation(clip, fitted)
	return full


## Standing still: breathing and shifting about. `clip` is another shared clip to stand with ("chat", "talk").
static func stand(anim: AnimationPlayer, clip := "") -> void:
	if anim.has_meta("dancing") or anim.has_meta("acting"):
		return
	var idle := String(anim.get_meta("idle_clip", ""))
	if clip == "" and _fidgets(anim, idle):
		return
	if clip != "":
		clip = _turn(anim, clip)
		var other := ensure(anim.get_parent() as Node3D, anim, clip)
		if other != "":
			idle = other
	if idle == "":
		anim.pause()
	else:
		_play(anim, idle)


## True while they are at one of FIDGETS. The next one is picked when the last is over.
static func _fidgets(anim: AnimationPlayer, idle: String) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	if not anim.has_meta("fidget_at"):
		anim.set_meta("fidget_at", now + randf_range(2.0, FIDGET_S.y))
	if anim.has_meta("fidget"):
		if anim.current_animation == anim.get_meta("fidget") and anim.is_playing():
			return true
		anim.remove_meta("fidget")
		anim.set_meta("fidget_at", now + randf_range(FIDGET_S.x, FIDGET_S.y))
	if now < float(anim.get_meta("fidget_at")) or anim.current_animation != idle or not anim.is_playing():
		return false
	var full := ensure(anim.get_parent() as Node3D, anim, FIDGETS[randi() % FIDGETS.size()])
	if full == "":
		anim.set_meta("fidget_at", INF)   # not a biped: it never will
		return false
	anim.set_meta("fidget", full)
	anim.play(full, BLEND)
	return true


## Which of TALKS they are at: the same one until it has been round, then another.
static func _turn(anim: AnimationPlayer, clip: String) -> String:
	var names: Array = TALKS.get(clip, [])
	if names.is_empty():
		return clip
	var now := Time.get_ticks_msec() / 1000.0
	var at: Array = anim.get_meta("talk_turn", ["", "", 0.0])
	if at[0] != clip or now > float(at[2]):
		at = [clip, names[randi() % names.size()], now + randf_range(5.0, 9.0)]
		anim.set_meta("talk_turn", at)
	return at[1]


static func walk(anim: AnimationPlayer) -> void:
	if anim.has_meta("dancing") or anim.has_meta("acting"):
		return
	var clip := String(anim.get_meta("walk_clip", ""))
	if clip != "":
		_play(anim, clip)
	elif not anim.is_playing():
		anim.play()


## Too far off to be seen moving: costs nothing. A walker is put on both feet first, not left in mid stride.
static func freeze(anim: AnimationPlayer) -> void:
	if not anim.is_playing() or anim.has_meta("dancing") or anim.has_meta("acting"):
		return
	var idle := String(anim.get_meta("idle_clip", ""))
	if idle != "" and anim.current_animation == String(anim.get_meta("walk_clip", "")):
		anim.play(idle, 0.0)
		anim.advance(0.0)
	anim.pause()


## Dances in time, and goes on until `stop_dance` whatever else asks for a clip: the clip is stretched to a whole number of beats and joined where the music is. False when this body can't.
static func dance(anim: AnimationPlayer, which: int, beat: float, bpm: float) -> bool:
	var names := DANCES.keys()
	var clip: String = names[which % names.size()]
	var full := ensure(anim.get_parent() as Node3D, anim, clip)
	if full == "":
		return false
	var length := anim.get_animation(full).length
	var beats: float = DANCES[clip]
	anim.play(full, 0.4, length / (beats * 60.0 / bpm))
	anim.seek(fposmod(beat, beats) / beats * length)
	anim.set_meta("dancing", true)
	return true


static func stop_dance(anim: AnimationPlayer, blend := BLEND) -> void:
	if anim.has_meta("dancing"):
		anim.remove_meta("dancing")
		var idle := String(anim.get_meta("idle_clip", ""))
		anim.set_meta("fidget_at", Time.get_ticks_msec() / 1000.0 + randf_range(3.0, FIDGET_S.y))   # one thing at a time
		if blend > BLEND and idle != "":
			anim.play(idle, blend)
		else:
			stand(anim)


## Plays a shared clip once through (`backwards` to get up from a fall) and keeps it whatever else asks for a clip, until
## `stop_act` (NpcReact). How long it takes in seconds, or 0.0 when this body can't.
static func act(anim: AnimationPlayer, clip: String, backwards := false) -> float:
	var full := ensure(anim.get_parent() as Node3D, anim, clip)
	if full == "":
		return 0.0
	if not anim.has_meta("acting"):
		anim.set_meta("acting", [anim.current_animation, anim.get_playing_speed() / maxf(anim.speed_scale, 0.01)])
	if backwards:
		anim.play_backwards(full, 0.1)
	else:
		anim.play(full, 0.15)
	return anim.get_animation(full).length / maxf(anim.speed_scale, 0.01)


## Done acting: back to the dance they were in, or to standing.
static func stop_act(anim: AnimationPlayer) -> void:
	if not anim.has_meta("acting"):
		return
	var was: Array = anim.get_meta("acting")
	anim.remove_meta("acting")
	if anim.has_meta("dancing") and String(was[0]) != "":
		anim.play(was[0], 0.4, was[1])
	else:
		stand(anim)


static func _play(anim: AnimationPlayer, clip: String) -> void:
	if anim.current_animation != clip or not anim.is_playing():
		anim.play(clip, BLEND)


static func _library(anim: AnimationPlayer) -> AnimationLibrary:
	if not anim.has_animation_library(LIB):
		anim.add_animation_library(LIB, AnimationLibrary.new())
	return anim.get_animation_library(LIB)


static func _skeleton(body: Node) -> Skeleton3D:
	var found := body.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null


## An idle made from a model's own walk: every turn pulled most of the way back to how it starts, and slowed right down.
static func _soften(body: Node3D, anim: AnimationPlayer, walk_clip: String) -> String:
	var key := body.scene_file_path
	var out: Animation = _soft_cache.get(key)
	if out == null:
		out = anim.get_animation(walk_clip).duplicate(true) as Animation
		for t in out.get_track_count():
			if out.track_get_key_count(t) == 0:
				continue
			var type := out.track_get_type(t)
			for k in range(1, out.track_get_key_count(t)):
				if type == Animation.TYPE_ROTATION_3D:
					var q0: Quaternion = out.track_get_key_value(t, 0)
					out.track_set_key_value(t, k, q0.slerp(out.track_get_key_value(t, k), SOFT))
				elif type == Animation.TYPE_POSITION_3D or type == Animation.TYPE_SCALE_3D:
					var v0: Vector3 = out.track_get_key_value(t, 0)
					out.track_set_key_value(t, k, v0.lerp(out.track_get_key_value(t, k), SOFT))
		out.length *= SOFT_SLOW
		for t in out.get_track_count():
			for k in range(out.track_get_key_count(t) - 1, -1, -1):
				out.track_set_key_time(t, k, out.track_get_key_time(t, k) * SOFT_SLOW)
		out.loop_mode = Animation.LOOP_LINEAR
		_soft_cache[key] = out
	_library(anim).add_animation("soft_idle", out)
	return LIB + "/soft_idle"
