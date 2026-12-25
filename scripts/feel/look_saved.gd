class_name LookSaved
extends RefCounted
## The debug menu's Light, sky and fog page's values (fog, colour, tone mapping, glow, ambient, sun, shadow distance, field of view, FXAA and the
## atmosphere's parts) kept between runs in user://look3d.cfg. The debug menu's "Save as my default look" writes it,
## "Forget saved look" deletes it (back to DEFAULT below), and `Quality.register` applies it after the graphics tier, so what you saved wins.
## The tier's own levers (edge smoothing, 3D resolution, shadow map size) stay with Quality.

const PATH := "user://look3d.cfg"

## The look every copy starts with: the one the user saved on his own PC on 21 Dec 2026 (THE-240). A machine with its own
## saved look uses that instead. The sun's and the ambient light's strength aren't here, because the time of day sets them.
const DEFAULT := {
	"env": {"fog_enabled": false, "fog_density": 0.0022, "fog_sky_affect": 0.0, "adjustment_enabled": true,
		"adjustment_brightness": 1.0, "adjustment_contrast": 1.04, "adjustment_saturation": 1.12, "tonemap_mode": 1,
		"tonemap_exposure": 1.0, "glow_enabled": false, "glow_intensity": 0.3},
	"sun": {"directional_shadow_max_distance": 35.0},
	"cam": {"fov": 46.0},
	"vp": {"grass": true, "grass_amount": 1.0, "fxaa": true},
	"atmosphere": {"anime_sky": true, "toon_water": true, "gradient_fog": true, "paper_overlay": true,
		"cloud_shadows": false, "paper_strength": 0.5, "fog_far": 125.0, "fog_amount": 0.55},
}


static func exists() -> bool:
	return FileAccess.file_exists(PATH)


static func forget() -> void:
	if exists():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


## Writes the current values of the scene's environment, sun and camera. `atmo` may be null.
static func save(env: Environment, sun: DirectionalLight3D, cam: Camera3D, vp: Viewport, atmo: Node) -> void:
	var cfg := ConfigFile.new()
	if env != null:
		cfg.set_value("env", "fog_enabled", env.fog_enabled)
		cfg.set_value("env", "fog_density", env.fog_density)
		cfg.set_value("env", "fog_sky_affect", env.fog_sky_affect)
		cfg.set_value("env", "adjustment_enabled", env.adjustment_enabled)
		cfg.set_value("env", "adjustment_brightness", env.adjustment_brightness)
		cfg.set_value("env", "adjustment_contrast", env.adjustment_contrast)
		cfg.set_value("env", "adjustment_saturation", env.adjustment_saturation)
		cfg.set_value("env", "tonemap_mode", int(env.tonemap_mode))
		cfg.set_value("env", "tonemap_exposure", env.tonemap_exposure)
		cfg.set_value("env", "glow_enabled", env.glow_enabled)
		cfg.set_value("env", "glow_intensity", env.glow_intensity)
		cfg.set_value("env", "ambient_light_energy", env.ambient_light_energy)
	if sun != null:
		cfg.set_value("sun", "light_energy", sun.light_energy)
		cfg.set_value("sun", "shadow_enabled", sun.shadow_enabled)
		cfg.set_value("sun", "directional_shadow_max_distance", sun.directional_shadow_max_distance)
	if cam != null:
		cfg.set_value("cam", "fov", cam.fov)
	if cam != null and cam.get_tree() != null and cam.get_tree().current_scene != null:
		var holder := cam.get_tree().current_scene.get("_tuft_holder") as Node3D
		if holder != null:
			cfg.set_value("vp", "grass", holder.visible)
			cfg.set_value("vp", "grass_amount", float(cam.get_tree().current_scene.get("cover_density")))
	if vp != null:
		cfg.set_value("vp", "fxaa", vp.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA)
	if atmo != null:
		for p: Dictionary in atmo.get_property_list():
			if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and int(p.usage) & PROPERTY_USAGE_EDITOR:
				var v: Variant = atmo.get(p.name)
				if v is bool or v is int or v is float:
					cfg.set_value("atmosphere", p.name, v)
	cfg.save(PATH)


## This machine's saved look, or the shared default.
static func _values() -> ConfigFile:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		return cfg
	cfg = ConfigFile.new()
	for section: String in DEFAULT:
		for k: String in DEFAULT[section]:
			cfg.set_value(section, k, DEFAULT[section][k])
	return cfg


## Applies the saved values, or the default look. Called by Quality.register after the tier.
static func apply(env: Environment, sun: DirectionalLight3D, cam: Camera3D, vp: Viewport) -> void:
	if DisplayServer.get_name() == "headless":
		return   # tests and probes see the game's own values, not this machine's saved look
	var cfg := _values()
	if env != null and cfg.has_section("env"):
		for k: String in cfg.get_section_keys("env"):
			if k == "tonemap_mode":
				env.tonemap_mode = int(cfg.get_value("env", k)) as Environment.ToneMapper
			else:
				env.set(k, cfg.get_value("env", k))
	if sun != null and cfg.has_section("sun"):
		for k: String in cfg.get_section_keys("sun"):
			sun.set(k, cfg.get_value("sun", k))
	if cam != null and cfg.has_section_key("cam", "fov"):
		cam.fov = float(cfg.get_value("cam", "fov"))
	if vp != null and cfg.has_section_key("vp", "fxaa") and RenderingServer.get_current_rendering_method() != "gl_compatibility":   # not drawn there
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if bool(cfg.get_value("vp", "fxaa")) else Viewport.SCREEN_SPACE_AA_DISABLED
	if cam != null and cfg.has_section_key("vp", "grass_amount") and cam.get_tree() != null and cam.get_tree().current_scene != null:
		cam.get_tree().current_scene.set("cover_density", float(cfg.get_value("vp", "grass_amount")))   # before the cover is built
	if cam != null and cfg.has_section_key("vp", "grass") and not bool(cfg.get_value("vp", "grass")):
		var tr := cam.get_tree()
		if tr != null:
			tr.create_timer(0.5).timeout.connect(func() -> void:
				var h: Variant = tr.current_scene.get("_tuft_holder") if tr.current_scene != null else null
				if h is Node3D:
					(h as Node3D).visible = false)
	if cfg.has_section("atmosphere") and cam != null:
		var tree := cam.get_tree()
		if tree != null:
			tree.process_frame.connect(func() -> void: _add_atmosphere(tree, cfg), CONNECT_ONE_SHOT)


## Puts back the look's own shadow distance after a change of graphics tier has written over it, and keeps glow off where
## the look has it off, so that a tier changed while playing looks as it will the next time the place loads.
static func after_tier(env: Environment, sun: DirectionalLight3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cfg := _values()
	if sun != null and cfg.has_section_key("sun", "directional_shadow_max_distance"):
		sun.directional_shadow_max_distance = float(cfg.get_value("sun", "directional_shadow_max_distance"))
	if env != null and not cfg.get_value("env", "glow_enabled", true):
		env.glow_enabled = false


static func _add_atmosphere(tree: SceneTree, cfg: ConfigFile) -> void:
	var scene := tree.current_scene
	if scene == null:
		return
	for n in scene.get_children():
		if n is Look3DAtmosphere:
			return
	var node := Look3DAtmosphere.new()
	node.name = "Atmosphere"
	for k: String in cfg.get_section_keys("atmosphere"):
		node.set(k, cfg.get_value("atmosphere", k))
	scene.add_child(node)
