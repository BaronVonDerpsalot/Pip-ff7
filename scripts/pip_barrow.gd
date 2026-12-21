class_name PipBarrow
extends Node3D
## The festival wheelbarrow in Pip's hands (THE-204). A child of his model, so everything here is in his model's units
## (he stands about 4.4 high and faces +Z). It adds the three barrow loops to his AnimationPlayer, holds the barrow where
## those loops put his hands, and picks the loop and its pace from how fast he is going.
## The loops come from tools/pip_barrow_gen.py; the barrow's numbers are repeated there, so change them in both.

const CLIPS := preload("res://assets/pip/live3d/pip_barrow_clips.glb")
const MODEL := "res://assets/creatures/wheelbarrow/wheelbarrow_live.glb"
const LIBRARY := &"barrow"
const SIZE := 4.6
const GRIP_MODEL := Vector3(0.46, -0.016, 0.0)
const AXLE_MODEL := Vector3(-0.37, -0.132, 0.0)
const WHEEL_R := 0.13
const GRIP_Z := 1.35
const PITCH := 12.0
const BOB := {"idle": 0.5, "walk": 1.0, "run": 1.6}
## Metres a second (at the districts' Pip scale) at which each loop, played at its own pace, keeps a planted foot still.
const FOOT_SPEED := {"walk": 1.6, "run": 1.15}
## The fastest a loop is played: past this his legs only blur.
const MAX_PACE := {"walk": 2.4, "run": 2.6}
## His idle is meant for 8 frames a second (PipLive3D.FPS); the clip is sampled at 24.
const IDLE_PACE := 1.0 / 3.0
## The steepest the barrow tips to follow the ground, in degrees.
const MAX_SLOPE := 25.0

var body: Node3D
var kind := ""
var _anim: AnimationPlayer
var _pip: Node3D
var _slope := 0.0


## Puts the barrow in `pip`'s hands. The caller dresses `body` in its scene's materials.
static func give(pip: Node3D, anim: AnimationPlayer) -> PipBarrow:
	var b := PipBarrow.new()
	b._pip = pip
	b._anim = anim
	b.name = "Barrow"
	pip.add_child(b)
	b.body = (load(MODEL) as PackedScene).instantiate() as Node3D
	b.add_child(b.body)
	b.position = _grip(PITCH)
	if not anim.has_animation_library(LIBRARY):
		var from := CLIPS.instantiate()
		var lib := AnimationLibrary.new()
		var source := from.get_node("AnimationPlayer") as AnimationPlayer
		for clip in source.get_animation_list():
			var a := source.get_animation(clip).duplicate() as Animation
			a.loop_mode = Animation.LOOP_LINEAR
			lib.add_animation(clip, a)
		anim.add_animation_library(LIBRARY, lib)
		from.free()
	b._fresh_pose()
	b.tick(0.0, 0.0, false, 0.0)
	return b


## His loops don't all key every bone, so one left mid-pose by the last loop stays that way: picking the barrow up during a
## blink kept his eyes shut for the whole race. Start each set of loops from the rest pose.
func _fresh_pose() -> void:
	for sk: Skeleton3D in _pip.find_children("*", "Skeleton3D", true, false):
		sk.reset_bone_poses()


## Every physics step: how fast he is going (m/s, 0 when still), whether he runs, and how much higher (m) the ground is
## under the wheel than under his feet.
func tick(delta: float, speed: float, running: bool, rise: float) -> void:
	kind = "idle" if speed <= 0.05 else ("run" if running else "walk")
	var clip := "%s/pip_barrow_%s" % [LIBRARY, kind]
	if _anim.current_animation != clip:
		# no blend from his own loops: his hands must be on the handles from the first frame
		_anim.play(clip, 0.12 if _anim.current_animation.begins_with(LIBRARY) else 0.0)
	_anim.speed_scale = IDLE_PACE if kind == "idle" else clampf(speed / float(FOOT_SPEED[kind]), 0.5, float(MAX_PACE[kind]))
	var ahead := axle_ahead() - GRIP_Z
	var want := -atan2(rise / _pip.scale.y, ahead)
	want = clampf(want, -deg_to_rad(MAX_SLOPE), deg_to_rad(MAX_SLOPE))
	_slope = lerpf(_slope, want, minf(1.0, delta * 10.0))
	rotation.x = _slope
	var length := _anim.current_animation_length
	var phase := _anim.current_animation_position / length if length > 0.0 else 0.0
	body.transform = Transform3D(Basis.IDENTITY, -position) * _barrow_at(PITCH + float(BOB[kind]) * sin(phase * 4.0 * PI))


## How far ahead of his feet the wheel's axle is, in his model's units.
static func axle_ahead() -> float:
	return _barrow_at(PITCH).origin.z + (_barrow_at(PITCH).basis * AXLE_MODEL).z


## The middle of the two grips.
static func _grip(pitch: float) -> Vector3:
	return _barrow_at(pitch) * GRIP_MODEL


## Takes the barrow away and gives him his own idle back.
func put_down() -> void:
	_anim.speed_scale = 1.0
	_anim.play("pip_idle")
	_anim.advance(0.0)
	_fresh_pose()
	_anim.seek(0.0, true)
	get_parent().remove_child(self)
	queue_free()


static func _barrow_at(pitch: float) -> Transform3D:
	var turn := Basis(Vector3.UP, PI * 0.5)  # the model's handles (+X) point back at him (-Z)
	var lifted := Basis(Vector3.RIGHT, deg_to_rad(PITCH)) * turn * ((GRIP_MODEL - AXLE_MODEL) * SIZE)
	var axle := Vector3(0.0, WHEEL_R * SIZE, GRIP_Z - lifted.z)
	var b := Basis(Vector3.RIGHT, deg_to_rad(pitch)) * turn * Basis.from_scale(Vector3.ONE * SIZE)
	return Transform3D(b, axle - b * AXLE_MODEL)
