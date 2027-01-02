@tool
class_name KitCreature
extends Node3D
## One creature from the kit (side track, DECISIONS 2026-12-09), live 3D with Pip's look (toon fill and hull
## lines), varied per instance in the inspector: which creature, its skin, tint, build, props on bones, and the
## shared states (swirl eyes, glow, bloated or drained). Pick a creature from assets/creatures/; a family's skins
## swap the base colour on its one rigged body. It redraws in the editor as you change it.
##
## Drawn straight into the 3D scene, like the market crowd test, not through a viewport of its own like
## VillagerLive3D, so it has the fill and lines but not the paper grain.

const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const GLOW := preload("res://scripts/kit_glow.gdshader")
const DIR := "res://assets/creatures/"
## The shared biped clips, bought once on the foreman (tools/meshy_clips.py packs them).
const CLIPS := "res://assets/creatures/_clips/biped_clips.glb"
## Every file of shared clips, all bought on the same rig.
const CLIP_FILES: Array[String] = [CLIPS, "res://assets/creatures/_clips/dance_clips.glb", "res://assets/creatures/_clips/everyday_clips.glb",
		"res://assets/creatures/_clips/mean_clips.glb", "res://assets/creatures/_clips/fight_clips.glb"]
## Clips that loop; the rest play once and hold their last frame.
const LOOPED := ["walk", "idle", "idle_2", "chat", "talk", "sleep", "dance_arms", "dance_swing", "dance_groove",
		"sit", "sit_floor", "sit_drink", "sit_doze", "sit_clap", "sit_talk", "argue", "talk_big", "talk_hip", "cheer", "wave_help", "carry", "carry_buckets",
		"scheme", "lurch", "sneak", "alert", "charge", "run", "prowl", "guard", "block"]
## Loops bought as a walk across the floor: whatever plays them does the moving, so the clip keeps its hips over one spot.
const WALKS := ["carry", "carry_buckets", "lurch", "sneak", "charge", "run", "prowl"]
## The bones `retarget` points the way the source's point, and those that start from their own rest whatever is above them.
const SWUNG := ["Arm", "ForeArm", "UpLeg", "Leg"]
const UNSWUNG := ["Shoulder", "Foot", "ToeBase", "UpLeg", "Arm"]
## A dance ends where it likes; its last moments (seconds) are eased back to its first pose so it goes round.
const SEAM := 0.35
## Pip's height in world units; every creature's height is given in Pips.
const PIP_HEIGHT := 1.0
## Pip's line thickness at that height.
const PIP_LINE := 0.022
## A creature's own line, as a share of Pip's (the dark foreman's is thin, so he reads as sinister, not cartoon).
const LINE_SCALE := {"foreman_dark": 0.4, "tad": 0.35}
## The bright animals of Tidesend (THE-472, folders named <animal>_bright) have finely drawn faces, and the thin line the user picked.
const BRIGHT_LINE := 0.35

## What each model needs for the states, found from its texture (recipes/pip-blender.md, "find a spot on a
## Meshy model from its texture") and checked on a close render. All in the model's own units (bind pose):
## eye centres and the way each looks, the swirl's width (and how much round it tint by area leaves alone, in
## those widths), and where the glow sits (radius 0: the whole body).
const KIT := {
	"frog": {
		"eyes": [Vector3(-0.146, 0.95, 0.089), Vector3(0.144, 0.95, 0.091)],
		"facing": [Vector3(-0.52, 0.23, 0.82), Vector3(0.49, 0.22, 0.85)],
		"eye_size": 0.095,
	},
	"frog_slim_gent_bright": {
		"eyes": [Vector3(-0.17, 1.78, 0.028), Vector3(0.144, 1.838, 0.015)],
		"facing": [Vector3(-0.28, 0.1, 0.96), Vector3(0.28, 0.27, 0.92)],
		"eye_size": 0.12,
	},
	"frog_lady_bright": {
		"eyes": [Vector3(-0.214, 1.751, 0.103), Vector3(0.186, 1.782, 0.1)],
		"facing": [Vector3(-0.44, 0.25, 0.86), Vector3(0.39, 0.34, 0.86)],
		"eye_size": 0.13,
	},
	"squirrel": {
		"eyes": [Vector3(-0.146, 0.71, 0.233), Vector3(0.019, 0.702, 0.237)],
		"facing": [Vector3(-0.62, 0.03, 0.79), Vector3(0.73, -0.04, 0.69)],
		"eye_size": 0.09,
		# Its eyes sit in dark rings: only the eye itself is kept from tint by area.
		"eye_guard": 0.36,
	},
	"firefly": {"glow_at": Vector3(0.04, -0.47, -0.08), "glow_radius": 0.35, "glow_size": 1.1},
	"mistle": {"glow_at": Vector3(0.0, 0.55, 0.0), "glow_radius": 0.0, "glow_size": 1.6},
}

## How much a prop's texture is blurred (a mip bias) and into how many flat brightness levels it's stepped, so
## props look painted like the bodies they're on instead of pasted on (Mike: "a bit... collage").
const PROP_SOFTEN := 2.0
const PROP_LEVELS := 0.0
## A prop's outline, as a share of the body's.
const PROP_LINE := 0.45
## How far a crown sinks into the head, as a share of its own height.
const CROWN_SINK := 0.0

## The creature: a folder in assets/creatures/ holding <name>_live.glb.

@export var creature := "frog":
	set(v):
		creature = v
		notify_property_list_changed()
		_queue_build()
## Any other model instead (Pip's assets/pip/live3d/pip_live.glb, say). Overrides creature.
@export var model_override: PackedScene:
	set(v):
		model_override = v
		_queue_build()
## A skin from the creature's skins/ folder (same UVs, swapped base colour). Empty: the model's own.
@export var skin := "":
	set(v):
		skin = v
		_queue_build()
## Turns the skin's hue (0 to 1 is once round the colour wheel; 0 keeps it), and a brightness on top, so one body
## makes a green villager, a rust one and a blue one. Cheaper and kinder than a tint, which only darkens.
@export_range(0.0, 1.0, 0.005) var hue_turn := 0.0:
	set(v):
		hue_turn = v
		_queue_build()
@export_range(0.4, 1.6, 0.01) var brightness := 1.0:
	set(v):
		brightness = v
		_queue_build()
## How strong the skin's colour is (1 as painted, above it richer, below it greyer).
@export_range(0.2, 2.0, 0.01) var saturation := 1.0:
	set(v):
		saturation = v
		_queue_build()
## Multiplied over the skin.
@export var tint := Color.WHITE:
	set(v):
		tint = v
		_queue_build()
## Tint by area: the fur, belly and markings each take their own colour (a muddy green toad with a reddish
## belly), carrying the skin's own light and dark. Fur and belly are found from the skin by colour; a painted
## mask (red fur, green belly, blue markings, on the model's UVs) picks them by hand instead and adds markings.
@export var tint_by_area := false:
	set(v):
		tint_by_area = v
		_queue_build()
@export var fur_colour := Color(0.42, 0.45, 0.27):
	set(v):
		fur_colour = v
		_queue_build()
@export var belly_colour := Color(0.72, 0.42, 0.33):
	set(v):
		belly_colour = v
		_queue_build()
@export var marking_colour := Color(0.3, 0.24, 0.16):
	set(v):
		marking_colour = v
		_queue_build()
@export var area_mask: Texture2D:
	set(v):
		area_mask = v
		_queue_build()
## How far from the fur's own colour still counts as fur. 0: found from the skin.
@export_range(0.0, 0.6, 0.01) var fur_reach := 0.0:
	set(v):
		fur_reach = v
		_queue_build()

@export_group("Build")
## Height in Pips.
@export_range(0.1, 4.0, 0.01) var height := 1.0:
	set(v):
		height = v
		_queue_build()
## Width and depth, compared with the model's own.
@export_range(0.5, 1.8, 0.01) var width := 1.0:
	set(v):
		width = v
		_queue_build()
## Bone builds (rigged creatures only): head size, belly round the waist, arm length.
@export_range(0.6, 1.6, 0.01) var head := 1.0
@export_range(0.6, 1.6, 0.01) var belly := 1.0
@export_range(0.6, 1.6, 0.01) var arms := 1.0
## Any other bone's scale, for the really strange bodies: bone name to Vector3 (x across, y along the bone, z
## front to back). A "*" in front stands for both sides ("*UpLeg": both thighs). A bone's scale carries down to
## the bones under it, so a long "*Arm" is a long arm, hand and all. Extreme values are fine: that's the point.
@export var bone_scales: Dictionary = {}
## Raised off the ground, in Pips (hovering fairies and fireflies).
@export_range(0.0, 3.0, 0.01) var lift := 0.0:
	set(v):
		lift = v
		_queue_build()

@export_group("Props")
@export var props: Array[KitProp] = []:
	set(v):
		for p in props:
			if p and p.changed.is_connected(_queue_build):
				p.changed.disconnect(_queue_build)
		props = v
		for p in props:
			if p and not p.changed.is_connected(_queue_build):
				p.changed.connect(_queue_build)
		_queue_build()

@export_group("States")
## Hypnotised: a turning spiral drawn on each eye (creatures listed in KIT with eyes).
@export var swirl_eyes := false:
	set(v):
		swirl_eyes = v
		_queue_build()
@export var swirl_colour := Color(0.42, 0.12, 0.62):
	set(v):
		swirl_colour = v
		_queue_build()
## How brightly it glows: 0 none (a spent tail-light), 1 full.
@export_range(0.0, 1.0, 0.01) var glow := 0.0:
	set(v):
		glow = v
		_queue_build()
@export var glow_colour := Color(0.85, 1.0, 0.45):
	set(v):
		glow_colour = v
		_queue_build()
## How unevenly the glow flickers: 0 steady, 1 guttering.
@export_range(0.0, 1.0, 0.01) var flicker := 0.0
## Drained (-1: shrunk, sagging, greyed) to bloated (1: swollen to bursting).
@export_range(-1.0, 1.0, 0.01) var bloat := 0.0:
	set(v):
		bloat = v
		_queue_build()

@export_group("Pose")
## Plays the clip in place; off, it holds the clip's first frame.
@export var walking := false
## A clip from the shared biped set (CLIPS), retargeted onto this creature's rig at load, so one set bought
## once in Meshy plays on every biped. "own" keeps the model's own walk.
@export_enum("own", "walk", "idle", "idle_2", "chat", "talk", "agree", "wave", "slash", "punch", "cast", "hit",
		"knock_down", "faint", "victory", "stomp", "sleep", "jump", "dance_arms", "dance_swing", "dance_groove",
		"sit", "sit_floor", "sit_drink", "sit_doze", "sit_clap", "sit_talk", "drink", "bow", "cheer", "argue", "talk_big", "talk_hip", "headache", "look_about",
		"pick_up", "pick_high", "pull", "open_door", "wave_help", "carry", "carry_buckets", "tantrum", "kneel", "shrug", "scratch",
		"scheme", "scream", "chest_pound", "lurch", "sneak", "alert", "charge", "run", "slam", "spell", "throw", "prowl",
		"guard", "slash_left", "sword_down", "thrust", "combo", "spin", "hammer", "kick", "shove", "jab", "hook", "uppercut", "punch_combo", "leg_sweep",
		"block", "parry", "dodge", "roll", "bow_shot", "hit_waist", "hit_face", "blown_back", "get_up") var action := "own":
	set(v):
		action = v
		_queue_build()

## What it plays: held where it fits, with the hands moving to the band's beat (KitBand).
@export_enum("none", "fiddle", "pipe", "drum") var instrument := "none":
	set(v):
		instrument = v
		_queue_build()
## How fast the clip runs (a dance is stretched to the beat).
var clip_speed := 1.0
var _clip_now := ""   # what play_clip put on, in place of `action`

var _body: Node3D
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _fills: Array[ShaderMaterial] = []
## The body's materials and the props on it, for the props' contact shadows (pip_toon.gdshader's occluders).
var _body_mats: Array[ShaderMaterial] = []
var _prop_nodes: Array[Node3D] = []
var _glow_mat: ShaderMaterial
var _model_height := 1.0
var _queued := false
var _swirl_ready := false   # built with its eyes marked for the swirls
var _keep_body := false
var _time := 0.0


func _ready() -> void:
	_build()


## The creature's width on the ground in world units, for lining creatures up.
func footprint() -> float:
	if _body == null:
		return PIP_HEIGHT * height
	var box := _bounds(_body)
	# A bloated body's swell isn't in its box.
	return maxf(box.size.x * absf(_body.scale.x) * (1.0 + maxf(bloat, 0.0) * 0.08), 0.15)


func _queue_build() -> void:
	if _queued or _keep_body or not is_inside_tree():
		return
	_queued = true
	_build.call_deferred()


func _build() -> void:
	_queued = false
	_swirl_ready = swirl_eyes
	for child in get_children(true):
		if child.has_meta("kit_built"):
			remove_child(child)
			child.queue_free()
	_body = null
	_anim = null
	_skeleton = null
	_fills.clear()
	_body_mats.clear()
	_prop_nodes.clear()
	_glow_mat = null

	var scene := model_override
	if scene == null:
		var path := DIR + creature + "/" + creature + "_live.glb"
		if not ResourceLoader.exists(path):
			push_warning("KitCreature: no model at %s" % path)
			return
		scene = load(path) as PackedScene
	_body = scene.instantiate() as Node3D
	_body.set_meta("kit_built", true)
	add_child(_body, false, Node.INTERNAL_MODE_BACK)

	_anim = _find(_body, "AnimationPlayer") as AnimationPlayer
	_skeleton = _find(_body, "Skeleton3D") as Skeleton3D
	if _anim and _anim.get_animation_list().size() > 0:
		# Stepped by hand in _process, so the bone builds can go on after each pose.
		_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var want := _clip_now if _clip_now != "" else action
		var clip := _shared_clip(want) if want != "own" else ""
		_anim.play(clip if clip != "" else _anim.get_animation_list()[0])
		_anim.seek(0.0, true)

	# Size against Pip, then put the feet on the ground at the node's origin.
	var box := _bounds(_body)
	_model_height = maxf(box.size.y, 0.001)
	var s := PIP_HEIGHT * height / _model_height
	var sag := 1.0 + minf(bloat, 0.0) * 0.3  # drained slumps lower
	var swell := 1.0 + bloat * (0.18 if bloat > 0.0 else 0.1)
	var sx := s * width * swell
	var sy := s * sag * (1.0 + maxf(bloat, 0.0) * 0.05)
	_body.scale = Vector3(sx, sy, sx)
	var centre := box.get_center()
	_body.position = Vector3(-centre.x * sx, -box.position.y * sy + lift * PIP_HEIGHT, -centre.z * sx)

	var skin_tex: Texture2D = null
	if skin != "" and model_override == null:
		var skin_path := DIR + creature + "/skins/" + skin + ".png"
		if ResourceLoader.exists(skin_path):
			skin_tex = load(skin_path)
		else:
			push_warning("KitCreature: no skin at %s" % skin_path)
	var colour := tint
	if bloat < 0.0:
		# Drained: greyer and paler.
		var grey := Color(0.62, 0.6, 0.64)
		colour = Color(colour.r * lerpf(1.0, grey.r, -bloat * 0.7), colour.g * lerpf(1.0, grey.g, -bloat * 0.7),
				colour.b * lerpf(1.0, grey.b, -bloat * 0.7))
	var data: Dictionary = KIT.get(creature, {}) if model_override == null else {}
	# Swelling in the model's own units: a few percent of its height.
	var inflate := maxf(bloat, 0.0) * 0.035 * _model_height
	_dress(_body, skin_tex, colour, PIP_LINE * float(LINE_SCALE.get(creature, BRIGHT_LINE if creature.ends_with("_bright") else 1.0)) / s, inflate, true, data)

	for p in props:
		if p:
			_attach(p)
	if KitBand.INSTRUMENTS.has(instrument) and _skeleton != null and _skeleton.find_bone("LeftForeArm") >= 0:
		var held := _attach(KitBand.hold(instrument), false)
		if held != null:
			var band := KitBand.new()
			band.set_meta("kit_built", true)
			add_child(band, false, Node.INTERNAL_MODE_BACK)
			band.setup(self, instrument, held, _skeleton)
	if swirl_eyes and not data.has("eyes"):
		push_warning("KitCreature: %s has no eyes listed in KIT for the swirls" % creature)
	if glow > 0.0 and data.has("glow_at"):
		_make_glow(data)
	_pose()


func _process(delta: float) -> void:
	if _body == null:
		return
	_update_prop_shadows()
	_time += delta
	if _anim and walking:
		_anim.advance(delta * clip_speed)
		_pose_builds()
	elif _anim:
		_pose()
	if flicker > 0.0 and glow > 0.0:
		var t := _time
		var n := 0.5 + 0.25 * sin(t * 11.0) + 0.15 * sin(t * 23.7 + 1.3) + 0.1 * sin(t * 3.1)
		var level := glow * (1.0 - flicker * clampf(n, 0.0, 1.0))
		_set_glow(level)


## Takes up the pose of where the clip stands at once, where a clip at a standstill would leave the old one.
func show_now() -> void:
	if _anim != null and _anim.current_animation != "":
		_anim.seek(_anim.current_animation_position, true)
		_pose_builds()


## How far into the clip it is playing, in seconds.
func clip_at() -> float:
	return _anim.current_animation_position if _anim != null and _anim.current_animation != "" else 0.0


## Puts the swirls on a body that was built with them, or takes them off, without building it again.
func show_swirl(on: bool) -> void:
	if on == swirl_eyes:
		return
	if on and not _swirl_ready:
		swirl_eyes = true   # it has to be built with its eyes marked
		return
	_keep_body = true
	swirl_eyes = on
	_keep_body = false
	for mat in _body_mats:
		mat.set_shader_parameter("swirl", 1.0 if on else 0.0)


## Goes over to another shared clip without rebuilding the body, at `speed` and `from` seconds in ("" goes back to `action`).
func play_clip(clip: String, speed := 1.0, from := 0.0, blend := 0.35) -> void:
	_clip_now = clip
	clip_speed = speed
	var want := clip if clip != "" else action
	if _anim == null or _anim.get_animation_list().is_empty():
		return
	var full := _shared_clip(want) if want != "own" else String(_anim.get_animation_list()[0])
	if full == "":
		return
	if speed < 0.0:   # from its end back to its start: getting up again
		_anim.play_backwards(full, 0.1)
		return
	_anim.play(full, blend)
	_anim.seek(from)


## The length in seconds of whatever it is playing.
func clip_length() -> float:
	return _anim.current_animation_length if _anim != null and _anim.current_animation != "" else 0.0


func can_dance() -> bool:
	return _skeleton != null and _skeleton.find_bone("LeftUpLeg") >= 0 and _skeleton.find_bone("LeftForeArm") >= 0


## Dances in time with the music (SharedClips.DANCES).
func dance(which: int, beat: float, bpm: float) -> void:
	var names := SharedClips.DANCES.keys()
	var clip: String = names[which % names.size()]
	var fitted := shared_clip_for(creature, clip, _anim, _skeleton) if _anim != null and _skeleton != null else null
	if fitted == null:
		return
	var beats: float = SharedClips.DANCES[clip]
	play_clip(clip, fitted.length / (beats * 60.0 / bpm), fposmod(beat, beats) / beats * fitted.length)


func _pose() -> void:
	if _anim and _anim.current_animation != "":
		_anim.seek(0.0, true)
	_pose_builds()


## Adds a shared clip, retargeted onto this rig, to the model's player.
## Returns its name in the player, or "" when it can't (no such clip, or a rig without the kit's bones).
func _shared_clip(which: String) -> String:
	if _skeleton == null:
		return ""
	if _anim.has_animation(which):
		return which   # its own, for a body the kit's clips don't fit (the heron's `walk`)
	var key := creature if model_override == null else model_override.resource_path
	var clip := shared_clip_for(key, which, _anim, _skeleton)
	if clip == null:
		push_warning("KitCreature: no shared clip %s" % which)
		return ""
	if not _anim.has_animation_library("kit"):
		_anim.add_animation_library("kit", AnimationLibrary.new())
	var lib := _anim.get_animation_library("kit")
	if not lib.has_animation(which):
		lib.add_animation(which, clip)
	return "kit/" + which


static var _clip_cache := {}
static var _clip_src: Array = []


## A shared clip fitted to one model's rig, made once per model (`key`) and kept. Null when no file has it.
static func shared_clip_for(key: String, which: String, anim: AnimationPlayer, skel: Skeleton3D) -> Animation:
	var id := key + "/" + which
	if _clip_cache.has(id):
		return _clip_cache[id]
	var src := _clip_source(which)
	if src.is_empty():
		return null
	var root := anim.get_node(anim.root_node)
	var clip := retarget((src[1] as AnimationPlayer).get_animation(which), src[0], skel, String(root.get_path_to(skel)))
	clip.loop_mode = Animation.LOOP_LINEAR if which in LOOPED else Animation.LOOP_NONE
	if which in WALKS:
		_stay_put(clip)
	if which.begins_with("dance"):
		_close_loop(clip)
	if which.begins_with("dance") or which in STANDING:
		_feet_down(clip, skel)
	_clip_cache[id] = clip
	return clip


## Clips done standing on both feet, near enough: `_feet_down` can trust the lower foot to be on the floor.
const STANDING: Array[String] = ["idle", "idle_2", "chat", "talk", "talk_big", "talk_hip", "argue", "shrug", "scratch", "look_about", "headache"]


## Raises or lowers a whole clip until the lower foot is, in the middle of its moments, as high as it is at rest. Fitted by the
## length of the legs alone, some soles went 4 to 12 cm into the floor.
static func _feet_down(clip: Animation, skel: Skeleton3D) -> void:
	var root := -1
	for t in clip.get_track_count():
		if clip.track_get_type(t) == Animation.TYPE_POSITION_3D:
			root = t
	var up := _frame(skel).inverse() * Vector3.UP
	var feet: Array[Array] = []   # [bone, a point on its sole in the bone's own space, that point at rest]
	for side: String in ["Left", "Right"]:
		var ankle := skel.find_bone(side + "Foot")
		var toe := skel.find_bone(side + "ToeBase")
		if ankle < 0 or toe < 0:
			continue
		var at_ankle := skel.get_bone_global_rest(ankle)
		var at_toe := skel.get_bone_global_rest(toe)
		var along := at_toe.origin - at_ankle.origin
		var heel := at_ankle.origin + up * along.dot(up)
		var tip := at_toe.origin + (along - up * along.dot(up))   # a frog's toes go on as far again past the last bone
		feet.append([ankle, at_ankle.affine_inverse() * heel, heel])
		feet.append([toe, at_toe.affine_inverse() * tip, tip])
	if root < 0 or feet.is_empty():
		return
	var turns := {}
	for t in clip.get_track_count():
		if clip.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			turns[skel.find_bone(clip.track_get_path(t).get_concatenated_subnames())] = t
	var gaps: Array[float] = []
	const MOMENTS := 15
	for m in MOMENTS:
		var time := clip.length * m / MOMENTS
		var gap := INF
		for foot in feet:
			var at: Vector3 = foot[1]
			var bone: int = foot[0]
			while bone >= 0:   # up the chain by hand: the skeleton itself is busy being somebody
				var rest := skel.get_bone_rest(bone)
				var from := rest.origin
				if skel.get_bone_parent(bone) < 0:
					from = clip.position_track_interpolate(root, time)
				var q := clip.rotation_track_interpolate(turns[bone], time) if turns.has(bone) else rest.basis.get_rotation_quaternion()
				at = from + q * (rest.basis.get_scale() * at)
				bone = skel.get_bone_parent(bone)
			gap = minf(gap, (at - (foot[2] as Vector3)).dot(up))
		gaps.append(gap)
	gaps.sort()
	var by := up * -gaps[MOMENTS / 2]
	for k in clip.track_get_key_count(root):
		clip.track_set_key_value(root, k, clip.track_get_key_value(root, k) + by)


## Takes out how far a clip travels from its first key to its last, a little with each key.
static func _stay_put(clip: Animation) -> void:
	for t in clip.get_track_count():
		var last := clip.track_get_key_count(t) - 1
		if clip.track_get_type(t) != Animation.TYPE_POSITION_3D or last < 1:
			continue
		var gone: Vector3 = clip.track_get_key_value(t, last) - clip.track_get_key_value(t, 0)
		for k in last + 1:
			clip.track_set_key_value(t, k, clip.track_get_key_value(t, k) - gone * (clip.track_get_key_time(t, k) / clip.length))


## Eases the last SEAM seconds of a clip back to its first pose.
static func _close_loop(clip: Animation) -> void:
	for t in clip.get_track_count():
		if clip.track_get_key_count(t) == 0:
			continue
		var first: Variant = clip.track_get_key_value(t, 0)
		for k in clip.track_get_key_count(t):
			var w := smoothstep(clip.length - SEAM, clip.length, clip.track_get_key_time(t, k))
			if w <= 0.0:
				continue
			var v: Variant = clip.track_get_key_value(t, k)
			clip.track_set_key_value(t, k, (v as Quaternion).slerp(first, w) if v is Quaternion else (v as Vector3).lerp(first, w))


## The skeleton and player of the clip file that has `which`, or [] when none has. Files are opened in order, each the first
## time something in it (or after it) is wanted, and kept out of the tree.
## What a creature of this kind is read from, so a scene can load it before it is wanted.
static func files(kind: String, look: String) -> Array[String]:
	var out: Array[String] = [DIR + kind + "/" + kind + "_live.glb"]
	if look != "":
		out.append(DIR + kind + "/skins/" + look + ".png")
	return out


## Opens every file of shared clips now: the first one asked for from each cost 10 ms wherever it fell.
static func open_clips() -> void:
	_clip_source("")


## One of them, for a scene that has frames to spread them over. False when all are open.
static func open_more_clips() -> bool:
	var i := _clip_src.size()
	if i < CLIP_FILES.size():
		_clip_src.append(_open_clips(CLIP_FILES[i], i == 0))
	return _clip_src.size() < CLIP_FILES.size()


static func _clip_source(which: String) -> Array:
	for i in CLIP_FILES.size():
		if i >= _clip_src.size():
			_clip_src.append(_open_clips(CLIP_FILES[i], i == 0))
		var src: Array = _clip_src[i]
		if not src.is_empty() and (src[1] as AnimationPlayer).has_animation(which):
			return src
	return []


static func _open_clips(path: String, first: bool) -> Array:
	if not ResourceLoader.exists(path):
		return []
	var node := (load(path) as PackedScene).instantiate()
	var skel := node.find_children("*", "Skeleton3D", true, false)
	var player := node.find_children("*", "AnimationPlayer", true, false)
	if skel.is_empty() or player.is_empty():
		node.free()
		return []
	var own := player[0] as AnimationPlayer
	if first and not own.has_animation("sick"):   # nobody sells one: SickClip keys it by hand
		own.get_animation_library("").add_animation("sick", SickClip.build(skel[0], own.get_animation("idle")))
	return [skel[0], own, node]


## Retargets a clip from one rig to another with the same bone names but different proportions and rest pose
## (the foreman's T-pose onto an A-posed account-1 creature, say). Each bone keeps the source's turn away from a
## shared reference pose: the source rest with each limb swung to point where the target's limb points at rest,
## so an A-posed target isn't pushed 45 degrees further down. Only the limbs are swung: a spine, head or foot keeps
## the target's own rest and is turned from there, or a hunched squirrel is bent straight and her body torn.
## Rotation tracks on every bone; position only on the root, scaled and raised by how far the legs reach once they
## stand as the source's do; scale tracks dropped (the builds own scale).
static func retarget(src: Animation, src_skel: Skeleton3D, dst_skel: Skeleton3D, dst_path: String) -> Animation:
	var ws := _frame(src_skel)
	var wt := _frame(dst_skel)
	# Reference globals: the target's rest, and the source's rest swung onto the target's bone directions.
	var tg := {}
	var sg := {}
	var swing := {}
	for i in dst_skel.get_bone_count():
		var name := dst_skel.get_bone_name(i)
		var j := src_skel.find_bone(name)
		if j < 0:
			continue
		var r := Quaternion.IDENTITY
		var parent := dst_skel.get_bone_parent(i)
		if parent >= 0 and swing.has(parent) and not UNSWUNG.has(name.trim_prefix("Left").trim_prefix("Right")):
			r = swing[parent]
		var dc := _only_child(dst_skel, i)
		var sc := src_skel.find_bone(dst_skel.get_bone_name(dc)) if dc >= 0 else -1
		if dc >= 0 and sc >= 0 and SWUNG.has(name.trim_prefix("Left").trim_prefix("Right")):
			var dd: Vector3 = wt * (dst_skel.get_bone_global_rest(dc).origin - dst_skel.get_bone_global_rest(i).origin)
			var sd: Vector3 = ws * (src_skel.get_bone_global_rest(sc).origin - src_skel.get_bone_global_rest(j).origin)
			if dd.length() > 0.0001 and sd.length() > 0.0001:
				r = Quaternion(sd.normalized(), dd.normalized())
		swing[i] = r
		tg[i] = wt * dst_skel.get_bone_global_rest(i).basis.get_rotation_quaternion()
		sg[i] = r * ws * src_skel.get_bone_global_rest(j).basis.get_rotation_quaternion()

	var src_leg := _leg_reach(src_skel, ws, src_skel, ws)
	var dst_leg := _leg_reach(dst_skel, wt, src_skel, ws)
	var lift := wt.inverse() * Vector3(0, dst_leg - _leg_reach(dst_skel, wt, dst_skel, wt), 0)

	var out := Animation.new()
	out.length = src.length
	for t in src.get_track_count():
		var bone := String(src.track_get_path(t).get_concatenated_subnames())
		var i := dst_skel.find_bone(bone)
		if i < 0 or not tg.has(i):
			continue
		var j := src_skel.find_bone(bone)
		var parent := dst_skel.get_bone_parent(i)
		var type := src.track_get_type(t)
		var nt := -1
		if type == Animation.TYPE_ROTATION_3D:
			var tp: Quaternion = tg[parent] if parent >= 0 else wt
			var sp: Quaternion = sg[parent] if parent >= 0 else ws
			var pre := tp.inverse() * sp
			var post: Quaternion = (sg[i] as Quaternion).inverse() * (tg[i] as Quaternion)
			nt = out.add_track(Animation.TYPE_ROTATION_3D)
			for k in src.track_get_key_count(t):
				var q: Quaternion = src.track_get_key_value(t, k)
				out.rotation_track_insert_key(nt, src.track_get_key_time(t, k), (pre * q * post).normalized())
		elif type == Animation.TYPE_POSITION_3D and parent < 0:
			var s_rest := src_skel.get_bone_rest(j).origin
			var t_rest := dst_skel.get_bone_rest(i).origin
			var ratio := dst_leg / src_leg if src_leg > 0.0001 and dst_leg > 0.0 else t_rest.length() / maxf(s_rest.length(), 0.0001)
			# Source offsets in the source frame, turned into the target's frame.
			var turn := wt.inverse() * ws
			nt = out.add_track(Animation.TYPE_POSITION_3D)
			for k in src.track_get_key_count(t):
				var p: Vector3 = src.track_get_key_value(t, k)
				out.position_track_insert_key(nt, src.track_get_key_time(t, k), t_rest + lift + turn * ((p - s_rest) * ratio))
		if nt >= 0:
			out.track_set_path(nt, NodePath(dst_path + ":" + bone))
			out.track_set_interpolation_type(nt, src.track_get_interpolation_type(t))
	return out


## How far below the hips the ankles are (the mean of the two), with `skel`'s own bones pointing the way `like`'s do at rest.
static func _leg_reach(skel: Skeleton3D, turn: Quaternion, like: Skeleton3D, like_turn: Quaternion) -> float:
	var down := 0.0
	for side: String in ["Left", "Right"]:
		var chain: Array[String] = [side + "UpLeg", side + "Leg", side + "Foot"]
		var at := skel.find_bone(chain[0])
		if at < 0:
			return 0.0
		down -= (turn * (skel.get_bone_global_rest(at).origin - skel.get_bone_global_rest(skel.get_bone_parent(at)).origin)).y
		for i in 2:
			var a := skel.find_bone(chain[i])
			var b := skel.find_bone(chain[i + 1])
			var la := like.find_bone(chain[i])
			var lb := like.find_bone(chain[i + 1])
			if a < 0 or b < 0 or la < 0 or lb < 0:
				return 0.0
			var long := skel.get_bone_global_rest(a).origin.distance_to(skel.get_bone_global_rest(b).origin)
			down -= (like_turn * (like.get_bone_global_rest(lb).origin - like.get_bone_global_rest(la).origin)).normalized().y * long
	return down / 2.0


## A skeleton's rotation relative to the scene it was loaded in (Meshy armatures differ: some carry a turn).
static func _frame(skel: Skeleton3D) -> Quaternion:
	var q := Quaternion.IDENTITY
	var n: Node = skel
	while n and n is Node3D and n.get_parent() != null and not n.get_parent() is KitCreature:
		q = (n as Node3D).quaternion * q
		n = n.get_parent()
	return q.normalized()


static func _only_child(skel: Skeleton3D, bone: int) -> int:
	var kids := skel.get_bone_children(bone)
	return kids[0] if kids.size() == 1 else -1


## The builds go on the pose after the clip has set it (the walk only turns bones, but some clips key scale).
func _pose_builds() -> void:
	if _skeleton == null:
		return
	_scale_bone("Head", Vector3.ONE * head)
	_scale_bone("Spine01", Vector3(belly, 1.0, belly))
	_scale_bone("LeftArm", Vector3(1.0, arms, 1.0))
	_scale_bone("RightArm", Vector3(1.0, arms, 1.0))
	for key: String in bone_scales:
		var v: Vector3 = bone_scales[key]
		if key.begins_with("*"):
			_scale_bone("Left" + key.substr(1), v)
			_scale_bone("Right" + key.substr(1), v)
		else:
			_scale_bone(key, v)


func _scale_bone(bone: String, s: Vector3) -> void:
	var i := _skeleton.find_bone(bone)
	if i >= 0:
		_skeleton.set_bone_pose_scale(i, s)


func _set_glow(level: float) -> void:
	for mat in _fills:
		mat.set_shader_parameter("glow", level)
	if _glow_mat:
		_glow_mat.set_shader_parameter("strength", level)


## Pip's toon fill over the creature's (or the skin's) base colour, with his hull lines.
func _dress(node: Node, skin_tex: Texture2D, colour: Color, line: float, inflate: float, body: bool,
		data: Dictionary) -> void:
	var hull := ShaderMaterial.new()
	hull.shader = HULL
	hull.set_shader_parameter("thickness", line)
	hull.set_shader_parameter("inflate", inflate)
	var guard_eyes := body and (tint_by_area or swirl_eyes) and data.has("eyes")
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if guard_eyes:
			KitEyes.bake(mi)
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			mat.set_shader_parameter("base_colour", colour)
			if guard_eyes:
				KitEyes.mark(mat, data)
				if swirl_eyes:
					# Drawn on the eyes themselves (pip_toon.gdshader), so they turn and squash with the head.
					mat.set_shader_parameter("swirl", 1.0)
					mat.set_shader_parameter("swirl_ink", swirl_colour)
			mat.set_shader_parameter("inflate", inflate)
			if body:
				mat.set_shader_parameter("hue_turn", hue_turn)
				mat.set_shader_parameter("tex_bright", brightness)
				mat.set_shader_parameter("tex_sat", saturation)
			if not body:
				# Props: blur and flatten their fine texture detail toward the bodies' paint (pip_toon.gdshader).
				mat.set_shader_parameter("tex_soften", PROP_SOFTEN)
				mat.set_shader_parameter("tex_levels", PROP_LEVELS)
			var tex: Texture2D = skin_tex
			if tex == null and src is BaseMaterial3D:
				tex = (src as BaseMaterial3D).albedo_texture
			if tex:
				mat.set_shader_parameter("base_tex", tex)
				if body and tint_by_area:
					VillagerLook.tint_areas(mat, tex, fur_colour, belly_colour,
							marking_colour if area_mask else Color(1, 1, 1, 0), area_mask, fur_reach)
			else:
				mat.set_shader_parameter("use_texture", false)
			if body and glow > 0.0:
				mat.set_shader_parameter("glow", glow)
				mat.set_shader_parameter("glow_colour", Vector3(glow_colour.r, glow_colour.g, glow_colour.b))
				mat.set_shader_parameter("glow_centre", data.get("glow_at", Vector3.ZERO))
				mat.set_shader_parameter("glow_radius", data.get("glow_radius", 0.0))
				_fills.append(mat)
			mat.next_pass = hull
			if body:
				_body_mats.append(mat)
			mi.set_surface_override_material(i, mat)


## A prop on a bone, sized and placed in the creature's height: fitted to this creature's body (KitFit) or
## placed by hand, then nudged (KitProp). The bone's space carries the armature's 0.01 scale, so sizes and
## offsets are turned into the bone's units (as the market crowd test does).
func _attach(p: KitProp, reach := true) -> Node3D:
	var path := DIR + "props/" + p.prop + ".glb"
	if not ResourceLoader.exists(path):
		push_warning("KitCreature: no prop at %s" % path)
		return null
	var prop := (load(path) as PackedScene).instantiate() as Node3D
	prop.set_meta("kit_built", true)
	var world_height := PIP_HEIGHT * height
	var place := {}
	if _skeleton:
		var rel := global_transform.affine_inverse() * _skeleton.global_transform
		# Bone units per creature unit: the skeleton's scale relative to this node.
		var k := world_height / rel.basis.get_scale().y
		place = p.place_on(_skeleton, _find(_body, "MeshInstance3D") as MeshInstance3D, k, rel.basis, creature)
	if not place.is_empty():
		var ba := BoneAttachment3D.new()
		ba.bone_name = place["bone"]
		_skeleton.add_child(ba)
		ba.add_child(prop)
		prop.transform = place["transform"]
		if reach and KitFit.HOLDS.get(p.prop, {}).get("both_hands", false):
			_hold_with_both_hands.call_deferred(prop)
	else:
		add_child(prop, false, Node.INTERNAL_MODE_BACK)
		var turn := p.turn + p.nudge_turn
		prop.transform = Transform3D(Basis.from_euler(turn * PI / 180.0).scaled(Vector3.ONE * p.size * p.nudge_size
				* world_height), (p.offset + p.nudge_offset) * world_height)
	_dress(prop, null, Color.WHITE, PIP_LINE * PROP_LINE, 0.0, false, {})
	_settle_prop.call_deferred(prop, p.prop)
	_prop_nodes.append(prop)
	return prop


## Gives something added to one of its props the same painted look and line.
func dress_prop(node: Node3D) -> void:
	_dress(node, null, Color.WHITE, PIP_LINE * PROP_LINE, 0.0, false, {})
	_settle_prop.call_deferred(node, "")


## Reaches both arms to the sides of a prop (KitHoldArms, hands on its left and right faces at mid height), so a
## drum held in front of the belly is in the creature's hands. Needs Meshy's biped arm bones; without them the
## prop just sits where it was fitted.
func _hold_with_both_hands(prop: Node3D) -> void:
	if not is_instance_valid(prop) or _skeleton == null:
		return
	for bone in ["LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]:
		if _skeleton.find_bone(bone) < 0:
			return
	# The prop's mesh box in its own space: the faces the hands go to are the box's left and right middles.
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		var b := prop.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	var arms := KitHoldArms.new()
	arms.name = "HoldArms"
	arms.set_meta("kit_built", true)
	_skeleton.add_child(arms)
	for arm in ["Left", "Right"]:
		var target := Node3D.new()
		target.name = arm + "HandTarget"
		prop.add_child(target)
		var x := box.end.x if arm == "Left" else box.position.x
		target.position = Vector3(x, box.get_center().y, box.get_center().z)
		if arm == "Left":
			arms.left_target = target
		else:
			arms.right_target = target


## Hands each prop to the body's shader as a sphere that shades it (its world-space middle, and a radius from its
## size), so a prop darkens the body where it blocks the sun: contact shadows without a lit shader.
func _update_prop_shadows() -> void:
	var spheres: Array[Vector4] = []
	var halves: Array[Vector3] = []
	for prop in _prop_nodes:
		if not is_instance_valid(prop) or not prop.is_inside_tree() or spheres.size() >= 4:
			continue
		var box := _world_box(prop)
		if box.size == Vector3.ZERO:
			continue
		# The middle size of the three, so a flat crown or a thin strap doesn't shade like a ball its full width.
		var sizes := [box.size.x, box.size.y, box.size.z]
		sizes.sort()
		var c := box.get_center()
		spheres.append(Vector4(c.x, c.y, c.z, sizes[1] * 0.5))
		halves.append(box.size * 0.5)
	var packed: Array[Vector4] = spheres.duplicate()
	var packed_half := PackedVector3Array(halves)
	while packed.size() < 4:
		packed.append(Vector4.ZERO)
		packed_half.append(Vector3.ONE)
	for mat in _body_mats:
		mat.set_shader_parameter("occluders", packed)
		mat.set_shader_parameter("occluder_half", packed_half)
		mat.set_shader_parameter("occluder_count", spheres.size())


## Once a prop is in the tree: its line is set in the body's units (props are scaled, so PIP_LINE in their own units
## came out thick and spiky, and the heavy edge made them look cut out and stuck on), and headwear settles into
## the head a little rather than perching on it with a straight edge.
func _settle_prop(prop: Node3D, prop_name: String) -> void:
	if not is_instance_valid(prop) or not prop.is_inside_tree():
		return
	var scale_to_body := maxf((global_transform.affine_inverse() * prop.global_transform).basis.get_scale().x, 0.0001)
	for mi: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var mat := mi.get_surface_override_material(i) as ShaderMaterial
			if mat and mat.next_pass is ShaderMaterial:
				(mat.next_pass as ShaderMaterial).set_shader_parameter("thickness", PIP_LINE * PROP_LINE / scale_to_body)
	if prop_name.contains("crown"):
		var box := _world_box(prop)
		prop.global_position -= global_transform.basis.y.normalized() * box.size.y * CROWN_SINK


## A prop's box in world space (empty if it has no meshes).
func _world_box(prop: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## A soft light round the glow spot, always facing the camera.
func _make_glow(data: Dictionary) -> void:
	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = GLOW
	_glow_mat.set_shader_parameter("colour", Vector3(glow_colour.r, glow_colour.g, glow_colour.b))
	_glow_mat.set_shader_parameter("strength", glow)
	# In the mesh's own space: an unrigged mesh can sit under a node with its own transform, and a skinned
	# Meshy mesh draws at its own size in the body's space.
	var mesh := _find(_body, "MeshInstance3D") as MeshInstance3D
	var holder: Node3D = _body if mesh == null or mesh.skin else mesh
	var quad := QuadMesh.new()
	var size: float = data.get("glow_size", 1.0) * (mesh.get_aabb().size.y if mesh else _model_height)
	quad.size = Vector2(size, size)
	var halo := MeshInstance3D.new()
	halo.mesh = quad
	halo.material_override = _glow_mat
	halo.position = data["glow_at"]
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(halo)


func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var b := mi.get_aabb()
		# A skinned Meshy mesh draws at its own size: the bind poses undo the armature's 0.01 scale.
		if not mi.skin:
			b = _relative(node, mi) * b
		box = b if first else box.merge(b)
		first = false
	return box


## mi's transform in node's space, without needing the tree.
func _relative(node: Node3D, mi: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = mi
	while n != node and n != null:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _find(node: Node, type: String) -> Node:
	if node.is_class(type):
		return node
	for child in node.get_children():
		var found := _find(child, type)
		if found:
			return found
	return null


func _validate_property(property: Dictionary) -> void:
	if property.name == "creature":
		var names: PackedStringArray = []
		for dir in DirAccess.get_directories_at(DIR):
			if dir != "props":
				names.append(dir)
		property.hint = PROPERTY_HINT_ENUM_SUGGESTION
		property.hint_string = ",".join(names)
	elif property.name == "skin":
		var names: PackedStringArray = [""]
		var skins := DIR + creature + "/skins"
		for file in DirAccess.get_files_at(skins) if DirAccess.dir_exists_absolute(skins) else PackedStringArray():
			if file.ends_with(".png"):
				names.append(file.get_basename())
		property.hint = PROPERTY_HINT_ENUM_SUGGESTION
		property.hint_string = ",".join(names)
