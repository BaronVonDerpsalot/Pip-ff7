extends Node
## Anybody in trouble, played with pictures of every line: xvfb-run -a godot --path . --rendering-method gl_compatibility --fixed-fps 60 res://scratch/helping/people.tscn -- --who=pellow --out=<dir>
const TOWNS := {"tibbs": "reach", "desmond": "reach", "pellow": "cypress", "joist": "cypress", "grice": "sluice", "treadle": "sluice", "bundle": "market", "sofa": "market", "tidewell": "sunken", "bartle": "sunken",
		"kettles": "wilds", "door": "wilds", "echo": "wilds", "stones": "wilds", "signs": "wilds", "race": "wilds", "ring": "wilds"}
var _out := "/tmp/hp"
var _n := 0
var _skip := 0   ## --skip=12: no pictures of the first twelve, which go by quickly
var _said := 0
var t: Node3D
var q: HelpingQuest
var folk: TownFolk


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().size = Vector2i(960, 540)
	var who := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): _out = a.trim_prefix("--out=")
		if a.begins_with("--skip="): _skip = int(a.trim_prefix("--skip="))
		if a.begins_with("--who="): who = a.trim_prefix("--who=")
	DirAccess.make_dir_recursive_absolute(_out)
	t = (load("res://scenes/grey/%s.tscn" % TOWNS[who]) as PackedScene).instantiate()
	add_child(t)
	while t.get("quest") == null or not bool(t.get("built")): await get_tree().process_frame
	q = t.get("quest"); folk = t.get("folk")
	GameState.reset(); GameState.set_flag("run_started")
	folk.hurry(); folk.quick = false
	for sk: Skeleton3D in (t.pip as Node3D).find_children("*", "Skeleton3D", true, false): print("HEAD ", range(sk.get_bone_count()).map(func(i: int) -> String: return sk.get_bone_name(i)))
	_talker()
	match who:
		"tibbs":
			await _see(ReachHelping.TIBBS_AT, Vector2(-1.15, 1.25)); await _say("tibbs"); await _see(ReachHelping.TIBBS_AT, Vector2(-1.15, 1.25))
		"desmond":
			await _see(ReachHelping.DESMOND_AT, Vector2(-0.4, -1.9)); await _say("desmond")
			t.call("set_tide", "low", true)
			await _see(ReachHelping.HEAD_AT, Vector2(0.6, 1.0)); await _use("head")
			await _see(ReachHelping.DESMOND_AT, Vector2(-0.4, -1.9)); await _say("desmond"); await _see(ReachHelping.DESMOND_AT, Vector2(-0.4, -1.9))
		"pellow":
			await _see(CypressHelping.PELLOW_AT, Vector2(-1.6, 0.9)); await _say("pellow"); await _see(CypressHelping.PELLOW_AT, Vector2(-1.6, 0.9))
			await _fart(); await _say("pellow")
			await _see(CypressHelping.TREE, Vector2(5, 5)); await _f(400); await _say("pellow"); await _see(CypressHelping.PELLOW_AT, Vector2(-1.6, 0.9))
		"joist":
			await _see(CypressHelping.HUT, Vector2(1, -4.5)); await _say("joist"); await _fart(); await _see(CypressHelping.HUT, Vector2(1, -5.5))
		"grice":
			await _see(Vector2(97.5, 140), Vector2.ZERO)
			while folk.near(t.pip.position, true).get("id", "") != "grice": await _f(1)
			await _shot("over"); await _say("grice")
			await _see(SluiceHelping.LEVER, Vector2(1.1, 0.8)); await _use("lever"); await _see(SluiceHelping.LEVER, Vector2(1.1, 0.8)); await _use("lever"); await _see(SluiceHelping.DOWN, Vector2(1.5, 1.5))
		"treadle":
			await _see(SluiceHelping.TREADLE_AT, Vector2(-1.6, 0.2)); await _say("treadle"); await _fart(); await _see(SluiceHelping.TREADLE_AT, Vector2(-1.6, 0.2))
		"bundle":
			await _see(MarketHelping.BUNDLE_AT, Vector2(-0.5, -1.9)); await _say("bundle"); await _see(MarketHelping.SHELL_AT, Vector2(0.6, 0.6)); await _use("shell"); await _say("bundle"); await _see(MarketHelping.BUNDLE_AT, Vector2(-0.5, -1.9))
		"sofa":
			await _see(MarketHelping.SOFA, Vector2(-1.2, 1.9)); await _say("ern"); await _say("stan"); await _see(MarketHelping.SOFA, Vector2(0.9, 2.4))
		"tidewell":
			await _see(SunkenHelping.TIDEWELL_AT, Vector2(-1.2, 1.2)); await _say("tidewell"); t.call("set_tide", "low", true)
			await _see(SunkenHelping.DOOR, Vector2(0, 2.4)); await _use("door"); await _see(SunkenHelping.DOOR, Vector2(0, 2.4)); await _say("tidewell"); await _see(SunkenHelping.TIDEWELL_AT, Vector2(-1.2, 1.2))
		"bartle":
			t.call("set_tide", "low", true)
			await _see(SunkenHelping.STREET, Vector2(1, 1.4)); await _say("bartle")
			for p: Vector2 in [Vector2(213, 186), Vector2(216, 216), Vector2(192, 237.5), Vector2(206, 237), Vector2(230, 236), SunkenHelping.WALL]:
				while Vector2(t.pip.position.x, t.pip.position.z).distance_to(p) > 0.9 and not q.busy and not bool(q.get("up")):
					t.call("step", (p - Vector2(t.pip.position.x, t.pip.position.z)).normalized(), 1.0 / 60.0); t.call("_follow", 1.0 / 60.0); await get_tree().physics_frame
				await _shot("walk")
			while folk.talking or q.busy: await _f(1)
			await _f(30); await _see(SunkenHelping.WALL, Vector2(-1, 1.4))
		"kettles":
			await _see(WildHelping.TED_AT, Vector2(2, 9)); await _see(WildHelping.OLIVE_AT, Vector2(1.5, 2.4)); await _say("olive")
			await _see(WildHelping.TED_AT, Vector2(-1.5, 2.4)); await _say("ted"); await _f(60); await _shot("runs"); await _f(500); await _see(WildHelping.OLIVE_AT, Vector2(-1.5, 2.4)); await _say("ted"); await _see(WildHelping.OLIVE_AT, Vector2(0, 4))
		"door":
			var out := Vector2.from_angle(PI * 0.5 - WildHelping.DOOR_FACES)
			await _see(WildHelping.DOOR, out * 7); await _see(WildHelping.DOOR, out * 1.2); await _use("door"); await _fart(); await _see(WildHelping.DOOR, -out * 1.2); await _use("door_back")
		"echo":
			await _see(WildHelping.ROCK, Vector2(1, 9)); await _see(WildHelping.ROCK, Vector2(0, 2.9)); await _use("echo"); await _fart(); await _say("echo")
		"stones":
			await _see(WildHelping.STONES, Vector2(-4, 6)); await _say("tortoise")
			await _see(WildHelping.STONES, Vector2(-1, -0.1)); await _use("stones"); await _see(WildHelping.STONES + Vector2(12, 0), Vector2(0, 10))
		"signs":
			for i in WildHelping.SIGNS.size():
				await _see(WildHelping.SIGNS[i], (WildHelping.SIGNS[i - 1] - WildHelping.SIGNS[i]).normalized() * 4.0 if i > 0 else Vector2(-1, 4))
			await _see(WildHelping.SIGNS[-1], Vector2(1.5, 2.2)); await _say("mole")
		"race":
			await _see(WildHelping.TRACK, Vector2(1, 3)); await _say("snail"); q.set("race", 3); q.show_all(); await _see(WildHelping.TRACK, Vector2(4, 3)); await _say("snail"); q.set("race", 4); q.show_all(); await _say("snail")
		"ring":
			await _see(WildHelping.RING, Vector2(0, 7))
			for i in 8:
				await _see(q.call("_cap_at", i), Vector2(0.05, 0)); q.watch(0.1); await _f(5)
			await _see(WildHelping.RING, Vector2(0, 3)); await _fart(); await _shot("fart")
	get_tree().quit()


func _say(id: String) -> void:
	while q.busy: await _f(1)
	await folk.talk(folk.who(id))
	while q.busy or folk.talking: await _f(1)


func _fart() -> void:
	folk._farting = false
	await folk.let_fart(); await q.farted()
	while q.busy or folk.talking: await _f(1)


func _use(id: String) -> void:
	await q.use(id)
	while q.busy or folk.talking: await _f(1)


## Presses talk for as long as it runs, with a picture of each line.
func _talker() -> void:
	var last := ""
	while true:
		await get_tree().process_frame
		_said += 1
		if q.busy and _said % 40 == 0: await _shot("scene")
		var box: DialogueBox = null
		for b in get_tree().root.find_children("*", "DialogueBox", true, false): box = b
		if box == null or box.is_queued_for_deletion(): continue
		var text := String(box._lines[box._at]["text"]) if box._at < box._lines.size() else ""
		if text != last:
			last = text
			await _f(70 if _n >= _skip else 4); await _shot("line")
		if not is_instance_valid(box): continue
		var e := InputEventAction.new(); e.action = "talk"; e.pressed = true; box._unhandled_input(e); await _f(3)


func _see(at: Vector2, off: Vector2) -> void:
	var yaw := atan2(-off.x, -off.y)
	t.call("put_pip", at + off); t.pip.look.rotation.y = yaw; t.set("_yaw", yaw - PI); t.set("_focus", Vector3.INF); t.call("_follow", 1.0, true); await _f(40); await _shot("there")


func _f(n: int) -> void:
	for i in n: await get_tree().process_frame


func _shot(id: String) -> void:
	_n += 1
	if _n > 40 or _n <= _skip: return
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(_out + "/%02d_%s.jpg" % [_n, id], 0.88)
