extends SceneTree
## Renders Pip's LoRA training shots: his plain model and textures (no game shaders), transparent, 1024px.
##   godot --path . -s res://tools/pip_lora/render.gd -- <outdir>
## Writes <id>.png and shots.json (what each shot shows), which build.py turns into pictures and captions.
## Never a sleeping Pip: no doze, no yawn, no lying down (his eyes read as shut).

const SIZE := 1024
## He turns this far from facing the camera, in degrees; 90 faces screen right.
const TURNS := [0, 35, -35, 90, -90, 145, -145, 180]
const TURN_WORDS := {0: "seen from the front", 35: "three-quarter view facing right", -35: "three-quarter view facing left",
	90: "side view facing right", -90: "side view facing left", 145: "three-quarter back view facing right",
	-145: "three-quarter back view facing left", 180: "seen from behind"}
const ELEVATIONS := {0.0: "eye level", 10.0: "eye level", 22.0: "slightly from above", 38.0: "from high above"}
const MOOD_WORDS := {&"neutral": "calm face", &"happy": "happy smile", &"worried": "worried face", &"surprised": "surprised face",
	&"angry": "cross frown", &"puffed": "puffing with effort", &"cheeky": "cheeky smirk"}
## Plain studio lighting: [caption words, key light pitch and yaw in degrees (from the camera), key colour, ambient]
const LIGHTS := [["soft studio light", -40.0, -30.0, Color(1, 1, 1), 0.55], ["lit from the right", -25.0, 60.0, Color(1, 1, 1), 0.45],
	["lit from the left", -25.0, -65.0, Color(1, 1, 1), 0.45], ["even front light", -15.0, 0.0, Color(1, 1, 1), 0.65],
	["warm light", -30.0, 35.0, Color(1.0, 0.9, 0.78), 0.5], ["cool light", -55.0, -20.0, Color(0.82, 0.88, 1.0), 0.5]]
## [name, caption words, clip, time in seconds, talk-pose bit, rest]
const POSES := [
	["stand", "standing", "pip_idle", 0.0, "", ""], ["walk1", "walking", "pip_walk", 0.0, "", ""],
	["walk2", "walking", "pip_walk", 0.0833, "", ""], ["run1", "running", "pip_run", 0.0, "", ""],
	["run2", "running", "pip_run", 0.125, "", ""], ["creep", "creeping along", "pip_creep", 0.0833, "", ""],
	["wave", "waving one arm", "pip_idle", 0.0, "wave", ""], ["cheer", "cheering", "pip_idle", 0.0, "cheer", ""],
	["scratch", "scratching", "pip_idle", 0.0, "scratch", ""], ["stretch", "stretching", "pip_idle", 0.0, "stretch", ""],
	["look", "looking around", "pip_idle", 0.0, "look", ""], ["dance", "dancing", "pip_dance", 0.9, "", ""],
	["sit", "sitting on the ground", "pip_idle", 0.0, "", "sit"], ["nod", "nodding", "pip_idle", 0.0, "nod", ""],
	["fart", "squatting and straining", "pip_fart", 0.4, "", ""],
]

var _out := ""


func _initialize() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run()


func _run() -> void:
	await process_frame
	var pip := PipLive3D.new()
	root.add_child(pip)
	await process_frame
	pip.viewport.size = Vector2i(SIZE, SIZE)
	# The plain model: the .glb's own materials and textures, none of the game's toon fill, outline, blotch or grain.
	for mesh: MeshInstance3D in pip._model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(surface, null)
	for quad: Node in pip._camera.get_children():
		(quad as Node3D).visible = false
	pip.viewport.msaa_3d = Viewport.MSAA_8X
	var key := DirectionalLight3D.new()
	pip.viewport.add_child(key)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	var world := WorldEnvironment.new()
	world.environment = env
	pip.viewport.add_child(world)
	PipLoops.learn(pip._anim, false)
	var talk := pip.talk_pose()
	var face := pip.face
	face.wander = false
	face.follows_talk = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var moods: Array = MOOD_WORDS.keys()
	var shots: Array[Dictionary] = []
	# 40 full-body shots (every pose at least twice), then 16 close-ups of head and shoulders.
	for i in 56:
		var close := i >= 40
		var pose: Array = POSES[0] if close else POSES[i % POSES.size()]
		var turn: int = TURNS[(i * 3 + i / 8) % TURNS.size()]
		if close:
			turn = [0, 35, -35, 90, -90, 35, -35, 0][i % 8]
		var elevation: float = [22.0, 10.0, 22.0, 0.0, 38.0][i % 5]
		if close and elevation > 30.0:
			elevation = 10.0
		var mood: StringName = moods[(i - 40) % moods.size()] if close else (moods[rng.randi() % moods.size()] if i % 3 == 0 else &"neutral")
		var span := 4.3 if close else 7.0
		var clip: String = pose[2]
		if not pip.has_clip(clip):
			printerr("no clip ", clip)
			continue
		var at: float = pose[3]
		face.mood = mood
		face.strength = 0.0 if clip == "pip_fart" else 1.0
		talk.bit = &""
		if pose[4] != "":
			talk.play(StringName(pose[4]))
			talk.step(float(PipTalkPose.BITS[StringName(pose[4])]) * 0.5, false)
		var rest: PipRestPose = pip._rest_pose
		rest.sit = 1.0 if pose[5] != "" else 0.0
		pip._model.rotation.y = deg_to_rad(turn)
		var light: Array = LIGHTS[(i + i / 6) % LIGHTS.size()]
		key.rotation_degrees = Vector3(light[1], light[2], 0.0)
		key.light_color = light[3]
		key.light_energy = 0.6
		env.ambient_light_energy = float(light[4]) * 0.82
		var cam: Camera3D = pip._camera
		cam.size = span
		var e := deg_to_rad(elevation)
		var target := Vector3(0.0, 3.15 if close else 2.35, 0.0)
		cam.look_at_from_position(target + Vector3(0.0, sin(e), cos(e)) * 20.0, target, Vector3.UP)
		for f in 30:
			pip._play(clip, at)
			await process_frame
		await RenderingServer.frame_post_draw
		var id := "pip_%03d" % (i + 1)
		pip.viewport.get_texture().get_image().save_png(_out.path_join(id + ".png"))
		shots.append({"id": id, "close": close, "pose": "" if close else pose[1], "turn": TURN_WORDS[turn],
				"height": ELEVATIONS[elevation], "light": light[0], "mood": "" if clip == "pip_fart" or turn == 180 or absi(turn) == 145 else MOOD_WORDS[mood]})
	var file := FileAccess.open(_out.path_join("shots.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(shots, "\t"))
	file.close()
	print("rendered ", shots.size())
	quit()
