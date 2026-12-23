extends "res://scripts/wickwater_3d.gd"
## The snail with the parcel (THE-308): is he on open ground in every chapter, does he creep and never skip in front of her, does
## each talk come in order, and does the parcel arrive once?
##   godot --headless --fixed-fps 30 --path . res://tools/parcel_probe/probe.tscn
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://tools/parcel_probe/probe.tscn -- --out=<dir> --place=<n>    (pictures of one place)

const SQUARES := ["OC.a1", "OC.e1", "OC.e1", "A", "A", "A", "RR.f1"]
const SAYS := ["parcel_1", "parcel_2", "parcel_3", "parcel_4", "parcel_4", "parcel_murk", "parcel_delivery"]

var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name_: String) -> void:
	if _out != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])


func _stand(p: Vector3) -> void:
	_pip.position = Vector3(p.x, _ground_y(p.x, p.z), p.z)


func _go() -> void:
	_out = _arg_value("--out=")
	var only := _arg_value("--place=")
	if _out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	var s := parcel_snail
	for i in ParcelSnail.PLACES.size():
		if only != "" and int(only) != i:
			continue
		var ch: String = ParcelSnail.PLACES[i][0]
		if ch != "":
			GameState.set_flag("ch:" + ch, true)
		_check(ParcelSnail.place_now() == i, "place %d is chapter '%s'" % [i, ch])
		if only != "":
			s._move_to(i)
		else:
			# she is miles away, so he can get on
			_pip.position = Vector3(-200.0, 0.0, -200.0)
			await _secs(1.4)
		_check(s.place == i, "place %d: he has got there" % i)
		_stand(s.entry["stand"])
		_check(await _wait_ready([SQUARES[i]] as Array[String], 100.0), "place %d: %s is built" % [i, SQUARES[i]])
		await _secs(0.5)
		_stand(s.entry["stand"])
		var at := Vector2(s.entry["pos"].x, s.entry["pos"].z)
		var way := ((ParcelSnail.PLACES[i][2] as Vector2) - (ParcelSnail.PLACES[i][1] as Vector2)).normalized()
		var hit := ""
		s._blocker["r"] = 0.0
		for k in 5:
			var q := (ParcelSnail.PLACES[i][1] as Vector2) + way * ParcelSnail.REACHES * k / 4.0
			for again in 4:   # somebody out for a stroll gets out of the way
				if _free(q) or again == 3:
					break
				await _secs(2.0)
			if not _free(q):
				hit += " %s" % q
		s._blocker["r"] = 0.75
		_check(hit == "", "place %d: his way is clear%s" % [i, hit])
		_check(_free(Vector2(_pip.position.x, _pip.position.z)), "place %d: and so is where Pip talks to him" % i)
		_check(_story_npc_near() == ParcelSnail.ID, "place %d: Talk is for him (%s)" % [i, _story_npc_near()])
		if _out != "":
			_cam_yaw = atan2(way.x, way.y) + 0.9
			await _secs(1.0)
			_stand(s.entry["pos"] + Vector3(way.x, 0.0, way.y) * 5.0)
			s._shout_t = 99.0
			await _secs(1.5)
			_snap("p%d_far" % i)
			_stand(s.entry["stand"])
			await _secs(1.0)
		while not _story.can_talk():
			await _secs(0.1)
		var from: Vector3 = s.entry["pos"]
		_story.talk(ParcelSnail.ID)
		var n := 0
		var said := ""
		while _story.busy and n < 60:
			await _secs(0.4)
			var found := get_tree().root.find_children("*", "DialogueBox", true, false)
			if found.is_empty():
				continue
			var box := found[0] as DialogueBox
			if n == 0:
				said = box.text_at(0)
				if _out != "":
					await _secs(1.5)
					_snap("p%d_talk" % i)
			elif _out != "" and n == 6:
				await _secs(1.0)
				_snap("p%d_later" % i)
			n += 1
			box._shown = 9999.0
			box._text.visible_characters = -1
			box._next()
		if only == "":
			_check(said == DialogueBox.load_conversation(SAYS[i], ParcelSnail.FILE)[0]["text"], "place %d: he says %s in %d lines" % [i, SAYS[i], n])
			_check(from.distance_to(s.entry["pos"]) > 0.02 and from.distance_to(s.entry["pos"]) < 1.0, "place %d: he never stopped (%.2f m)" % [i, from.distance_to(s.entry["pos"])])
	if only == "":
		_check(GameState.item_count("late_letter") == 1 and ParcelSnail.conversation() == "parcel_after", "delivered, once")
	get_tree().quit()
