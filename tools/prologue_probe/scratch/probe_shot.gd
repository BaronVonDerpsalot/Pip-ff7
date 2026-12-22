extends Node
## Throwaway: saves small frames at given game seconds and presses actions. Args after --: at=1,2 out=dir flags=a,b hold=move_up@3-6 tap=talk@1,2 autotalk=0.6 auto
var at: Array[float] = []
var out := "/tmp/shots/x"
var holds: Array = []
var taps: Array = []
var autotalk := 0.0
var t := 0.0
var says: Array[PackedStringArray] = []  # say=id@4 starts a Wickwater talk
var put := ""  # pip=x,y stands him there at half a second
var last_talk := 0.0
var scene := ""
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a == "marsh3d":
			ViewPrefs.set_marsh_3d(true, false)
		var kv := a.split("=")
		if kv.size() < 2: continue
		match kv[0]:
			"at":
				for s in kv[1].split(","): at.append(float(s))
			"every":
				var p := kv[1].split(":")
				var x := float(p[0])
				while x <= float(p[1]):
					at.append(x); x += float(p[0])
			"out": out = kv[1]
			"flags":
				for f in kv[1].split(","): GameState.set_flag(f)
			"hold":
				for h in kv[1].split(","):
					var q := h.split("@"); var r := q[1].split("-")
					holds.append([q[0], float(r[0]), float(r[1])])
			"tap":
				var q2 := kv[1].split("@")
				for s in q2[1].split(","): taps.append([q2[0], float(s), 0])
			"pip": put = kv[1]
			"say": says.append(kv[1].split("@"))
			"autotalk": autotalk = float(kv[1])
	DirAccess.make_dir_recursive_absolute(out)
func _act(a: String, on: bool) -> void:
	var e := InputEventAction.new(); e.action = a; e.pressed = on; Input.parse_input_event(e)
func _process(d: float) -> void:
	t += d
	# Drawing is the slow part without a graphics card: only draw the frames just before a picture.
	RenderingServer.render_loop_enabled = at.is_empty() or t >= at[0] - 3.0 * d
	var cs := get_tree().current_scene
	if cs is Fakeout and OS.get_cmdline_user_args().has("auto"): cs.autoplay = true
	if cs and cs.scene_file_path != scene:
		scene = cs.scene_file_path; print("SCENE %.1f %s" % [t, scene])
	if cs is Fakeout and cs._bar.visible and cs._hint.text.begins_with("HOLD"):
		Input.action_press("talk")
		last_talk = t
	if cs is Fakeout and cs._sounds.size() > 0 and not has_meta("r"):
		set_meta("r", 1); print("SCENE ready ms ", Time.get_ticks_msec(), " t ", t)
	if put != "" and cs is Screen and t > 0.5:
		cs.pip.position = Vector2(put.get_slice(",", 0).to_float(), put.get_slice(",", 1).to_float()); put = ""
	if put != "" and cs is PrologueOverworld and t > 0.5:  # metres there
		cs._pip.position = cs._on_ground(put.get_slice(",", 0).to_float(), put.get_slice(",", 1).to_float()); put = ""
	for q: PackedStringArray in says.duplicate():
		if t >= float(q[1]) and cs != null and cs.get("_story") is Story3D and (cs.get("_story") as Story3D).can_talk():
			says.erase(q)
			if q[0].begins_with("npc:"):
				(cs.get("_story") as Story3D).talk(q[0].trim_prefix("npc:"))
			else:
				(cs.get("_story") as Story3D).say(q[0] + " res://lines/wickwater.txt")
	for h in holds:
		if t >= h[1] and t < h[2]:
			if not Input.is_action_pressed(h[0]): Input.action_press(h[0])
		elif t >= h[2] and h[2] > 0:
			Input.action_release(h[0]); h[2] = -1.0; h[1] = 1e9
	for k in taps:
		if k[2] == 0 and t >= k[1]: _act(k[0], true); k[2] = 1
		elif k[2] == 1: _act(k[0], false); k[2] = 2
	if cs is Screen and int(t * 4.0) != int((t - d) * 4.0) and OS.get_cmdline_user_args().has("trace"):
		print("TRACE %.2f pip %s talking=%s gait=%s cut=%s" % [t, cs.pip.position, cs.pip.talking, cs.pip.gait, Cutscene.running])
	if autotalk > 0.0 and t - last_talk > autotalk:
		last_talk = t; _act("talk", true)
	elif autotalk > 0.0 and t - last_talk > 0.1 and Input.is_action_pressed("talk"):
		_act("talk", false)
	if not at.is_empty() and t >= at[0]:
		var s: float = at.pop_front()
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if not OS.get_cmdline_user_args().has("full"):
			img.resize(640, 360, Image.INTERPOLATE_BILINEAR)
		print("SCENE draws %d triangles %d video MB %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
		img.save_jpg("%s/%06.2f.jpg" % [out, s], 0.88)
		if at.is_empty(): get_tree().quit()
