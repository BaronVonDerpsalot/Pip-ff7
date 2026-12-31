class_name Quality
extends RefCounted
## Graphics quality presets for the 3D districts (THE-206): Low, Medium, High, Max. Max is the look the game was
## built with and changes nothing; every other tier only turns things down from there. The reasoning, the numbers
## and what each tier turns off are in docs/recipes/quality-presets.md.
##
## A 3D scene hands over its environment, sun and camera with `Quality.register` once it has built them; that applies
## the saved tier. The debug menu's Picture and frame rate page changes it live (`Quality.set_tier`). The tier is kept in
## user://quality.cfg; on a first run, or when that file came from another computer, it is picked from the graphics card
## (`auto_pick`). Players change it in Options > Picture. `--quality=low` (or medium, high, max) after `--` overrides it for
## one run and saves nothing.
##
## Rule for adding a lever: a tier row holds the value for that tier, and Max holds null ("leave it as the scene
## built it"), so the scene's own value is the baseline and Max is always the current look.

enum Tier { LOW, MEDIUM, HIGH, MAX }

const NAMES: Array[String] = ["Low", "Medium", "High", "Max"]
const PATH := "user://quality.cfg"
const GROUP_LAMPS := &"quality_lamps"
const GROUP_INK := &"ink_hull"

## What each tier sets. null means "as the scene built it".
##  msaa: Viewport.MSAA index (0 off, 1 2x, 2 4x, 3 8x). scale: 3D resolution scale.
##  shadows: sun shadows on. shadow_atlas: sun shadow map size. shadow_dist: multiplier on the sun's shadow distance.
##  glow, ssao: Environment effects (ssao only draws in Forward+; Compatibility ignores it).
##  lamp_fade: [fade starts, fade length] in metres from the camera for the street lamps' lights (0 = never fade).
##  stream: multiplier on the districts' load and unload distances. It stays 1 on every tier: whole buildings must not
##  pop in on any machine (the user, 19 Dec). props: metres beyond which small things (crates, pots, villagers) stop
##  drawing. ink: draw the ink outline twins. tilt: allow the tilt-shift blur.
##  lod: the mesh level-of-detail threshold in pixels (bigger switches to simpler meshes sooner; Godot's default is 1).
##  reach: how much further than the phone's distances a Tidesend town draws its fine models, grass, ropes and people. grass: its tufts a square
##  metre (the user, 28 Dec 2026: far less pop-in, and keep it thick). Wickwater reads neither.
##  mip_bias: added to the texture mip level (sharper at 0, blurrier above: cheaper to sample). far: multiplier on the camera's far plane.
const TIERS: Array[Dictionary] = [
	{"msaa": 0, "scale": 0.67, "shadows": true, "shadow_atlas": 1024, "shadow_dist": 0.5, "glow": false, "ssao": false,
		"lamp_fade": [14.0, 4.0], "stream": 1.0, "props": 45.0, "ink": false, "tilt": false, "mip_bias": 1.0, "far": 0.55, "lod": 6.0, "reach": 1.0, "grass": 3.0},
	{"msaa": 0, "scale": 0.8, "shadows": true, "shadow_atlas": 2048, "shadow_dist": 0.6, "glow": false, "ssao": false,
		"lamp_fade": [22.0, 6.0], "stream": 1.0, "props": 60.0, "ink": true, "tilt": true, "mip_bias": 0.5, "far": 0.75, "lod": 3.0, "reach": 1.0, "grass": 3.0},
	{"msaa": 0, "scale": 1.0, "shadows": true, "shadow_atlas": 4096, "shadow_dist": 0.85, "glow": null, "ssao": false,
		"lamp_fade": [34.0, 8.0], "stream": 1.0, "props": null, "ink": true, "tilt": true, "mip_bias": 0.0, "far": 1.0, "lod": 1.5, "reach": 1.7, "grass": 5.0},
	{"msaa": null, "scale": null, "shadows": null, "shadow_atlas": 2048, "shadow_dist": 0.7, "glow": null, "ssao": null,
		"lamp_fade": null, "stream": 1.0, "props": null, "ink": true, "tilt": true, "mip_bias": null, "far": null, "lod": null, "reach": 2.4, "grass": 7.0},
]

static var tier := Tier.MAX
static var _loaded := false
static var _env: Environment
static var _sun: DirectionalLight3D
static var _cam: Camera3D
static var _viewport: Viewport
static var _town := false   # the scene came by fit()
static var _left := {}   # the viewport as the first town found it, for unfit()
static var _base := {}   # the scene's own values, read the first time a tier is applied to it


## The tier in force. Loads the saved one (or picks one) on first use.
static func current() -> int:
	ensure()
	return tier


static func ensure() -> void:
	if _loaded:
		return
	_loaded = true
	var cap_cfg := ConfigFile.new()
	if cap_cfg.load(PATH) == OK and cap_cfg.has_section_key("graphics", "fps_cap"):
		fps_cap = int(cap_cfg.get_value("graphics", "fps_cap"))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cap="):   # probes: a cap for this run only
			fps_cap = int(a.trim_prefix("--cap="))
	if not OS.get_cmdline_user_args().has("--nocap"):   # a probe passes --nocap (after the --) to measure uncapped
		Engine.max_fps = fps_cap
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quality="):
			var i := NAMES.map(func(n: String) -> String: return n.to_lower()).find(a.trim_prefix("--quality=").to_lower())
			if i >= 0:
				tier = i as Tier
				return
	var card := RenderingServer.get_video_adapter_name()
	if not cap_cfg.has_section_key("graphics", "tier"):
		tier = auto_pick()
		save()
		return
	var kept := clampi(int(cap_cfg.get_value("graphics", "tier")), 0, NAMES.size() - 1)
	var kept_card := String(cap_cfg.get_value("graphics", "card", ""))
	tier = tier_for(kept, kept_card, card, auto_pick()) as Tier
	if card != "" and (tier != kept or not same_card(kept_card, card)):
		save()


## The tier to use, given the one kept, the card it was kept on ("" in a file from before 25 Dec 2026), this card and what
## this card would get on a first run. Her saves move from one laptop to another as a folder, and this file goes along: a
## choice made on another card doesn't count. With no card written down, it stands unless it is too much for this one.
static func tier_for(kept: int, kept_card: String, card: String, picked: int) -> int:
	if card == "" or same_card(kept_card, card):
		return kept
	return mini(kept, picked) if kept_card == "" else picked


## Whether two names are one card. OpenGL adds to the name Vulkan gives ("NVIDIA GeForce GTX 1050 Ti/PCIe/SSE2"), and
## Simple graphics must not look like a new computer.
static func same_card(a: String, b: String) -> bool:
	return a != "" and b != "" and (a.contains(b) or b.contains(a))


## Frame cap: 0 is off. 60 by default: with the vsync off, an uncapped game runs the graphics card flat out and heats the laptop.
const CAPS: Array[int] = [0, 30, 60, 90, 120]
static var fps_cap := 60


static func set_cap(v: int) -> void:
	fps_cap = v
	Engine.max_fps = v
	save()


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "tier", int(tier))
	cfg.set_value("graphics", "fps_cap", fps_cap)
	var card := RenderingServer.get_video_adapter_name()
	if card == "":   # no graphics (a test run): leave the name that is there
		var was := ConfigFile.new()
		if was.load(PATH) == OK:
			card = String(was.get_value("graphics", "card", ""))
	cfg.set_value("graphics", "card", card)
	if cfg.save(PATH) != OK:
		push_warning("Quality: couldn't save %s" % PATH)


## First-run choice from the graphics card's name. Integrated graphics (the target laptop's Radeon, Intel UHD or Iris)
## get Low; web and phone builds get Medium; everything else Max, as the dev PC holds 60 fps there.
static func auto_pick() -> int:
	if OS.has_feature("web") or OS.has_feature("mobile"):
		return Tier.MEDIUM
	return pick_for_adapter(RenderingServer.get_video_adapter_name())


## Pure function of the card's name, so a probe can check it. An empty name (headless) gives Max.
static func pick_for_adapter(adapter: String) -> int:
	var n := adapter.to_lower()
	if n == "":
		return Tier.MAX
	# AMD integrated parts are named "AMD Radeon(TM) Graphics", "Radeon Vega 8", "Radeon 780M"; discrete cards carry
	# an RX / R9 / Pro model number.
	var amd_integrated := n.contains("radeon") and not (n.contains(" rx ") or n.contains(" r9 ") or n.contains(" r7 ") or n.contains("pro w") or n.contains("pro vii"))
	var intel_integrated := n.contains("intel") and not n.contains("arc")
	if amd_integrated or intel_integrated or n.contains("mesa intel"):
		return Tier.LOW
	# The oldest small discrete cards and laptop MX parts: Medium.
	for small in ["gt 7", "gt 10", "mx1", "mx2", "mx3", "gtx 950", "gtx 750", "rx 550", "rx 560"]:
		if n.contains(small):
			return Tier.MEDIUM
	return Tier.MAX


## A 3D scene calls this once it has built its environment, sun and camera. Applies the saved tier to them.
static func register(viewport: Viewport, env: Environment, sun: DirectionalLight3D, cam: Camera3D) -> void:
	ensure()
	_viewport = viewport
	_env = env
	_sun = sun
	_cam = cam
	_town = false
	_base = {}
	apply()
	LookSaved.apply(env, sun, cam, viewport)   # the look saved from the debug menu wins over the tier
	if is_instance_valid(cam) and cam.is_inside_tree():
		var scene: Node = cam   # the scene root: current_scene isn't set yet while a new scene is readying
		while scene.get_parent() != null and scene.get_parent() != cam.get_tree().root:
			scene = scene.get_parent()
		TiltShift3D.attach(scene, cam)


## The same for a town of Tidesend (GreyTown), each time Pip is in it: 3D resolution, edge smoothing, shadows and glow follow the tier. The rest is
## the town's own. The saved look (LookSaved) is Wickwater's, and simpler models further off or a nearer far plane would make trees and houses pop.
## On Max it is all as the town was built.
static func fit(viewport: Viewport, env: Environment, sun: DirectionalLight3D) -> void:
	ensure()
	if not _town:
		_left = {"msaa_3d": viewport.msaa_3d, "scaling_3d_scale": viewport.scaling_3d_scale,
				"texture_mipmap_bias": viewport.texture_mipmap_bias, "mesh_lod_threshold": viewport.mesh_lod_threshold}
	_viewport = viewport
	_env = env
	_sun = sun
	_cam = null
	_town = true
	if not sun.has_meta("reach"):   # before a tier first cut it short
		sun.set_meta("reach", sun.directional_shadow_max_distance)
	# what the place before this one left in the viewport is not what a town looks like on Max
	_base = {"msaa": Viewport.MSAA_DISABLED, "scale": 1.0, "mip_bias": 0.0, "lod": 1.0, "shadows": true, "shadow_dist": sun.get_meta("reach")}
	apply()


## The town with this sun is going: the viewport is handed on as the first town found it, so nothing outside Tidesend looks any different.
static func unfit(sun: DirectionalLight3D) -> void:
	if not _town or _sun != sun:
		return
	_town = false
	if is_instance_valid(_viewport):
		for key: String in _left:
			_viewport.set(key, _left[key])
	_viewport = null
	_env = null
	_sun = null


## Changes the tier now (Options, the debug menu), keeps it for next time and applies it to the registered scene.
static func set_tier(t: int) -> void:
	ensure()
	if is_instance_valid(_env) and TIERS[tier]["glow"] == null:   # the look, the time of day or a cutscene may have changed it since
		_base["glow"] = _env.glow_enabled
	tier = clampi(t, 0, NAMES.size() - 1) as Tier
	save()
	apply()
	if _town:
		return
	# on the title and in Options there may be no scene, or one that has gone: a freed object can't be passed on
	LookSaved.after_tier(_env if is_instance_valid(_env) else null, _sun if is_instance_valid(_sun) else null)


static func stream_mul() -> float:
	ensure()
	return float(TIERS[tier]["stream"])


static func reach() -> float:
	ensure()
	return float(TIERS[tier]["reach"])


static func grass() -> float:
	ensure()
	return float(TIERS[tier]["grass"])


## How many villagers' routines run (NpcRoutines tiers): 0 off, 1 the nearest four at 15 Hz, 2 all in range.
static func routine_tier() -> int:
	ensure()
	return 1 if tier <= Tier.MEDIUM else 2


## Metres beyond which small things stop drawing; 0 means never.
static func prop_distance() -> float:
	ensure()
	var d: Variant = TIERS[tier]["props"]
	return float(d) if d != null else 0.0


static func ink_outlines() -> bool:
	ensure()
	return bool(TIERS[tier]["ink"])


static func tilt_shift() -> bool:
	ensure()
	return bool(TIERS[tier]["tilt"])


## A street lamp's light: fades out beyond the tier's distance so only the lamps near the camera cost anything.
static func tune_lamp(light: OmniLight3D) -> void:
	ensure()
	light.add_to_group(GROUP_LAMPS)
	_fade_lamp(light)


static func _fade_lamp(light: OmniLight3D) -> void:
	var fade: Variant = TIERS[tier]["lamp_fade"]
	light.distance_fade_enabled = fade != null
	if fade != null:
		light.distance_fade_begin = float((fade as Array)[0])
		light.distance_fade_length = float((fade as Array)[1])


## An ink outline twin: marked so a tier change can hide or show it.
static func tag_ink(twin: Node3D) -> void:
	twin.add_to_group(GROUP_INK)
	ViewPrefs.apply_outline(twin)


static func apply() -> void:
	ensure()
	var t: Dictionary = TIERS[tier]
	var whole := _town and tier == Tier.MAX
	if is_instance_valid(_viewport):
		if not _base.has("msaa"):
			_base["msaa"] = _viewport.msaa_3d
			_base["scale"] = _viewport.scaling_3d_scale
			_base["mip_bias"] = _viewport.texture_mipmap_bias
			_base["lod"] = _viewport.mesh_lod_threshold
		_viewport.msaa_3d = (_pick(t["msaa"], _base["msaa"]) as int) as Viewport.MSAA
		var sc: float = _pick(t["scale"], _base["scale"])
		# the 3D picture is never drawn above 1080 lines: on a 1440p screen that is 75%, and cost the GTX 1050 Ti about 3 ms (21 Dec)
		var win_h := float(_viewport.get_window().size.y) if _viewport.is_inside_tree() and _viewport.get_window() != null else 0.0
		if win_h > 1080.0:
			sc = minf(sc, 1080.0 / win_h)
		_viewport.scaling_3d_scale = sc
		_viewport.texture_mipmap_bias = _base["mip_bias"] if _town else _pick(t["mip_bias"], _base["mip_bias"])
		_viewport.mesh_lod_threshold = _base["lod"] if _town else _pick(t["lod"], _base["lod"])
	if not _base.has("atlas"):
		_base["atlas"] = int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size", 4096))
	RenderingServer.directional_shadow_atlas_set_size(int(_base["atlas"] if whole else _pick(t["shadow_atlas"], _base["atlas"])), true)
	if is_instance_valid(_sun):
		if not _base.has("shadows"):
			_base["shadows"] = _sun.shadow_enabled
			_base["shadow_dist"] = _sun.directional_shadow_max_distance
		_sun.shadow_enabled = bool(_pick(t["shadows"], _base["shadows"]))
		var dist: Variant = null if whole else t["shadow_dist"]
		_sun.directional_shadow_max_distance = float(_base["shadow_dist"]) * (float(dist) if dist != null else 1.0)
	if is_instance_valid(_env):
		if not _base.has("glow"):
			_base["glow"] = _env.glow_enabled
			_base["ssao"] = _env.ssao_enabled
		_env.glow_enabled = bool(_pick(t["glow"], _base["glow"]))
		_env.ssao_enabled = bool(_pick(t["ssao"], _base["ssao"]))
	if is_instance_valid(_cam):
		if not _base.has("far"):
			_base["far"] = _cam.far
		var far: Variant = t["far"]
		_cam.far = float(_base["far"]) * (float(far) if far != null else 1.0)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null:
		for l in tree.get_nodes_in_group(GROUP_LAMPS):
			_fade_lamp(l as OmniLight3D)
		for h in tree.get_nodes_in_group(GROUP_INK):
			ViewPrefs.apply_outline(h)
		tree.call_group(TiltShift3D.GROUP, "refresh")


static func _pick(tier_value: Variant, base: Variant) -> Variant:
	return base if tier_value == null else tier_value


## One line for the player on what a tier is, for Options > Picture.
static func say(t: int) -> String:
	return ["The plainest and quickest: softer picture, no ink outlines, dark windows at night.",
			"Nearly the full look, for a computer that finds High hard work.",
			"The full look, a little lighter on the graphics card.",
			"Everything on."][t]


## One line saying what the tier is, for the debug menu.
static func describe(t: int) -> String:
	var r: Dictionary = TIERS[t]
	if t == Tier.MAX:
		return "The look the game was built with. Nothing is turned down."
	return "%s: edges %s, 3D drawn at %d%%, sun shadows %s, ink outlines %s, street-lamp lights within %d m, districts load out to %d%% of Max." % [
			NAMES[t], ["FXAA only", "2x MSAA", "4x MSAA", "8x MSAA"][int(r["msaa"])], int(round(float(r["scale"]) * 100.0)),
			"off" if not bool(r["shadows"]) else "at %d px" % int(r["shadow_atlas"]), "on" if bool(r["ink"]) else "off",
			int(round(float((r["lamp_fade"] as Array)[0]) + float((r["lamp_fade"] as Array)[1]))), int(round(float(r["stream"]) * 100.0))]
