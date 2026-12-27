class_name Companion
extends Node
## A page for the phone of whoever is watching someone play: where Pip is, what is going on, and a box for notes,
## each stamped with that moment and a picture of the screen. The game serves it itself over the home Wi-Fi; nothing
## leaves the house. Off until asked for: F3, `-- --companion`, or the PIP_COMPANION=1 environment variable
## ("Play with companion.bat"). Only where the debug menu exists, so never in Christine's copy.
## ScreenChanger starts it. Recipe: docs/recipes/companion.md (how Claude reads the notes).
##
## Notes and the log of what happened go to `game-notes/` beside `game-logs/`: one .jsonl per session, and the
## pictures in a folder of the same name. Each line is on disk as it happens, so a crash loses nothing.

const ACTION := &"debug_companion"
const PORT := 8765
const PORT_TRIES := 6
const PAGE := "res://scripts/debug/companion_page.html"
const MAX_REQUEST := 16 * 1024
const MAX_CLIENTS := 12
const CLIENT_MS := 8000
const SAMPLE_EVERY := 0.5
const SENT_EVENTS := 60
const KEPT_TALK := 6
const PUSHING_SECONDS := 2.5
const SHOT_WIDE := 1280
const MARKS_KEPT := 20

static var _current: Companion

var port := 0  ## 0 while it is off
var address := ""
var _server: TCPServer
var _clients: Array[Dictionary] = []
var _page := PackedByteArray()
var _file: FileAccess
var _dir := ""
var _stamp := ""
var _events: Array[Dictionary] = []
var _talk: Array[Dictionary] = []
var _marks := {}  # the phone's id for it -> the moment it was taken
var _next_shot := 1
var _now := {}
var _wait := 0.0
var _box: DialogueBox
var _place := ""
var _chapter := ""
var _aim := ""
var _aim_since := 0.0
var _last_pos := Vector3.INF
var _still := 0.0
var _pushing := 0.0
var _said_stuck := false
var _items := {}
var _banner: CanvasLayer


static func install(host: Node) -> void:
	if is_instance_valid(_current):
		return
	LookTrial.add_key(ACTION, KEY_F3)
	_current = Companion.new()
	_current.name = "Companion"
	host.add_child(_current)


static func wanted() -> bool:
	return OS.get_cmdline_user_args().has("--companion") or OS.get_environment("PIP_COMPANION") == "1"


## Beside game-logs: the repo's parent on the user's PC. `-- --companion-dir=<folder>` sends it elsewhere (probes).
static func folder() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--companion-dir="):
			return arg.trim_prefix("--companion-dir=")
	return CrashLog.folder().get_base_dir().path_join("game-notes")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if wanted():
		turn_on.call_deferred()


func _exit_tree() -> void:
	turn_off()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(ACTION) and not event.is_echo():
		get_viewport().set_input_as_handled()
		if port == 0:
			turn_on()
		else:
			turn_off()
			_show_banner("Phone companion off", 4.0)


func turn_on() -> void:
	if port != 0:
		return
	_server = TCPServer.new()
	for i in PORT_TRIES:
		if _server.listen(PORT + i) == OK:
			port = PORT + i
			break
	if port == 0:
		_show_banner("Phone companion: couldn't open a port", 10.0)
		return
	_page = FileAccess.get_file_as_bytes(PAGE)
	address = "http://%s:%d" % [lan_ip(), port]
	_open_file()
	if not QuestLog.events.started.is_connected(_on_quest_started):
		QuestLog.events.started.connect(_on_quest_started)
		QuestLog.events.finished.connect(_on_quest_finished)
		QuestLog.events.step_done.connect(_on_quest_step)
	_items = GameState.inventory.duplicate()
	set_process(true)
	_log_event("start", "Companion on")
	print("[Companion] on your phone, on the same Wi-Fi: ", address)
	_show_banner("Phone companion: %s" % address, 20.0)
	var f := FileAccess.open(_dir.path_join("address.txt"), FileAccess.WRITE)
	if f:
		f.store_line(address)


func turn_off() -> void:
	if port == 0:
		return
	_log_event("stop", "Companion off")
	for c in _clients:
		(c["peer"] as StreamPeerTCP).disconnect_from_host()
	_clients.clear()
	_server.stop()
	_server = null
	_file = null
	port = 0
	set_process(false)
	if QuestLog.events.started.is_connected(_on_quest_started):
		QuestLog.events.started.disconnect(_on_quest_started)
		QuestLog.events.finished.disconnect(_on_quest_finished)
		QuestLog.events.step_done.disconnect(_on_quest_step)


## The address the phone can reach: a home network one, on a real adapter rather than a virtual machine's.
static func lan_ip() -> String:
	var best := "127.0.0.1"
	var best_score := 0
	for face: Dictionary in IP.get_local_interfaces():
		var name_ := String(face.get("friendly", face.get("name", ""))).to_lower()
		var virtual := ["vethernet", "virtual", "vmware", "wsl", "docker", "hyper-v", "tailscale", "vpn", "bluetooth"] \
				.any(func(w: String) -> bool: return name_.contains(w))
		for ip: String in face.get("addresses", []):
			if ip.contains(":") or ip.begins_with("127.") or ip.begins_with("169.254."):
				continue
			var score := 3 if ip.begins_with("192.168.") else (2 if ip.begins_with("10.") else 1)
			if name_.contains("wi-fi") or name_.contains("wlan") or name_.contains("wireless"):
				score += 2
			if virtual:
				score = 1
			if score > best_score:
				best = ip
				best_score = score
	return best


func _process(delta: float) -> void:
	_serve()
	_watch_talk()
	_wait += delta
	if _wait >= SAMPLE_EVERY:
		_sample(_wait)
		_wait = 0.0


# --- What is going on ----------------------------------------------------------------------------------------

func _watch_talk() -> void:
	var box := get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox
	if box == _box:
		return
	_box = box
	if box == null:
		return
	box.line_shown.connect(_on_line.bind(box))
	var who := ""
	for i in box._lines.size():
		var s := box.speaker_at(i)
		if s != "" and s != "Pip":
			who = s
			break
	_log_event("talk", "Talking to %s" % who if who != "" else "Reading: %s" % _short(box.text_at(box.at_line())),
			{"conversation": box._id})
	_heard(box)


func _on_line(_index: int, box: DialogueBox) -> void:
	_heard(box)


func _heard(box: DialogueBox) -> void:
	var line := {"who": box.speaker_at(box.at_line()), "text": box.text_at(box.at_line()), "conversation": box._id}
	if not _talk.is_empty() and _talk.back() == line:
		return
	_talk.append(line)
	while _talk.size() > KEPT_TALK:
		_talk.pop_front()


func _sample(passed: float) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var id := scene.scene_file_path.get_file().get_basename()
	var pip := scene.get("_pip") as Node3D
	var pos := pip.position if pip else Vector3.INF
	var flat := scene.get("_pip") as Node2D
	if flat:
		pos = Vector3(flat.position.x / 100.0, 0.0, flat.position.y / 100.0)

	var room: Variant = scene.call("room_in") if scene.has_method("room_in") else null
	var hud: Variant = scene.get("_map_hud")
	var place := place_of(scene)
	var inside: bool = scene.get("_interior_open") == true

	var moved := 0.0
	if pos != Vector3.INF and _last_pos != Vector3.INF:
		moved = Vector2(pos.x - _last_pos.x, pos.z - _last_pos.z).length() / maxf(passed, 0.001)
	_last_pos = pos
	var pressing := Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.5
	var talking := DialogueBox.is_open(get_tree())
	var minigame := MinigameLink.active()
	var menu := PauseMenu.is_open or (get_tree().paused and not minigame)
	var free := not talking and not minigame and not menu and not Cutscene.running and room == null and not inside
	_still = _still + passed if moved < 0.15 and free else 0.0
	_pushing = _pushing + passed if pressing and moved < 0.15 and free and pos != Vector3.INF else 0.0
	if _pushing >= PUSHING_SECONDS and not _said_stuck:
		_said_stuck = true
		_log_event("stuck", "Walking into something in %s" % place, {"pos": _round(pos)})
	elif moved >= 0.5:
		_said_stuck = false

	var doing := "Walking" if moved >= 0.15 else "Standing still"
	if _pushing >= PUSHING_SECONDS:
		doing = "Walking into something (stuck?)"
	elif _still >= 20.0:
		doing = "Standing still for %s" % _span(_still)
	if moved > 2.6:
		doing = "Running"
	if inside:
		doing = "In a room"
	if minigame:
		doing = "Playing a minigame"
	if Cutscene.running:
		doing = "Watching a scene"
	if talking:
		var who := String(DialogueBox.on_show.get("speaker", ""))
		doing = "Talking (%s is speaking)" % who if who != "" else "Reading"
	if menu:
		doing = "In the menu"

	if place != _place:
		_place = place
		_log_event("place", place, {"pos": _round(pos)})
	var chapter := String(StorySpine.current().get("title", ""))
	if chapter != _chapter:
		_chapter = chapter
		if chapter != "":
			_log_event("chapter", "Chapter: %s" % chapter)
	var aim := QuestNudge.log_line()
	if aim != _aim:
		_aim = aim
		_aim_since = Time.get_ticks_msec() / 1000.0
	if GameState.inventory != _items:
		for item: String in GameState.inventory:
			if int(GameState.inventory[item]) > int(_items.get(item, 0)):
				_log_event("item", "Got %s" % _words(item))
		_items = GameState.inventory.duplicate()

	var quests: Array[String] = []
	for q in QuestLog.active_quests():
		var step := QuestLog.current_step(q)
		quests.append("%s: %s" % [QuestLog.quest(q).get("title", q), step.get("text", "")] if not step.is_empty()
				else String(QuestLog.quest(q).get("title", q)))
	var missed: Array[String] = []
	for q: Dictionary in QuestLog.quests():
		if QuestLog.status(q["id"]) == QuestLog.Status.NOT_STARTED and String(q.get("from", "")) != "" \
				and String(q.get("starts", "")) != "" and StorySpine.allows(q) and hud != null:
			var data: WorldMapData = hud.data
			if data.story_pos.has(q["from"]) and data.is_seen(data.district_at(data.story_pos[q["from"]])):
				missed.append(String(q["title"]))
	_now = {
		"place": place, "doing": doing, "chapter": chapter, "aim": aim,
		"aim_for": _span(Time.get_ticks_msec() / 1000.0 - _aim_since),
		"quests": quests, "offered": missed, "talk": _talk, "pos": _round(pos), "scene": id,
		"played": _span(GameState.play_seconds()), "fps": Engine.get_frames_per_second(),
	}


## Where Pip is, in words: the district and square, the room, or the scene's own name.
static func place_of(scene: Node) -> String:
	if scene == null:
		return ""
	var place := _words(scene.scene_file_path.get_file().get_basename().trim_suffix("_3d"))
	var hud: Variant = scene.get("_map_hud")
	var pip := scene.get("_pip") as Node3D
	if hud != null and pip != null:
		var data: WorldMapData = hud.data
		var at := Vector2(pip.position.x, pip.position.z)
		var district := String(data.district(data.district_at(at)).get("name", ""))
		var square := data.place_name_at(at)
		place = district if district != "" else "Open country"
		if square != "" and square != district:
			place += ", " + square
	if scene.get("_interior_open") == true and scene.get("_room") != null and scene.get("_room").room != null:
		place = "Inside " + _words(((scene.get("_room").room as Node).get_script() as Script).resource_path.get_file().get_basename())
	return place


func _on_quest_started(quest: String) -> void:
	_log_event("quest", "Started: %s" % QuestLog.quest(quest).get("title", quest))


func _on_quest_finished(quest: String) -> void:
	_log_event("quest", "Finished: %s" % QuestLog.quest(quest).get("title", quest))


func _on_quest_step(quest: String, step: String) -> void:
	_log_event("quest", "%s: did %s" % [QuestLog.quest(quest).get("title", quest), _words(step)])


static func _words(id: String) -> String:
	return id.replace("_", " ").capitalize()


static func _short(text: String) -> String:
	return text if text.length() <= 60 else text.left(57) + "..."


static func _span(seconds: float) -> String:
	var s := int(seconds)
	return "%d s" % s if s < 60 else "%d min" % int(s / 60.0)


static func _round(p: Vector3) -> Array:
	return [] if p == Vector3.INF else [snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(p.z, 0.1)]


static func _clock() -> String:
	return Time.get_time_string_from_system()


# --- Keeping it ----------------------------------------------------------------------------------------------

func _open_file() -> void:
	_stamp = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	_dir = folder()
	DirAccess.make_dir_recursive_absolute(_dir.path_join(_stamp))
	_file = FileAccess.open(_dir.path_join(_stamp + ".jsonl"), FileAccess.WRITE)
	_store({"type": "session", "time": _stamp, "build": PlaytestHelper.git_info()})


func _store(entry: Dictionary) -> void:
	if _file:
		_file.store_line(JSON.stringify(entry))
		_file.flush()


func _log_event(kind: String, text: String, more := {}) -> void:
	var e := {"type": "event", "time": _clock(), "kind": kind, "text": text}
	e.merge(more)
	_events.append(e)
	while _events.size() > SENT_EVENTS:
		_events.pop_front()
	_store(e)


## The moment as it is now, with a picture of the screen, to hang a note on.
func mark(id: String) -> void:
	var moment := _now.duplicate(true)
	moment["time"] = _clock()
	moment["shot"] = _shoot()
	_marks[id] = moment
	while _marks.size() > MARKS_KEPT:
		_marks.erase(_marks.keys()[0])


## Saves the screen as a jpg off the main thread; returns its path under the notes folder, "" with no screen.
func _shoot() -> String:
	if DisplayServer.get_name() == "headless":
		return ""
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return ""
	var path := "%s/%03d.jpg" % [_stamp, _next_shot]
	_next_shot += 1
	WorkerThreadPool.add_task(_save_shot.bind(image, _dir.path_join(path)))
	return path


static func _save_shot(image: Image, path: String) -> void:
	if image.get_width() > SHOT_WIDE:
		image.resize(SHOT_WIDE, int(image.get_height() * SHOT_WIDE / float(image.get_width())), Image.INTERPOLATE_BILINEAR)
	image.save_jpg(path, 0.85)


func note(tag: String, text: String, mark_id: String) -> void:
	if not _marks.has(mark_id):
		mark(mark_id)
	var moment: Dictionary = _marks[mark_id]
	var entry := {"type": "note", "time": moment["time"], "tag": tag.left(20), "text": text.left(2000), "moment": moment}
	_store(entry)
	_events.append({"time": moment["time"], "kind": "note", "text": ("%s: %s" % [tag, text]).trim_suffix(": ")
			if tag != "" else text})
	while _events.size() > SENT_EVENTS:
		_events.pop_front()


# --- The little web server -----------------------------------------------------------------------------------

func _serve() -> void:
	while _server.is_connection_available():
		var peer := _server.take_connection()
		if _clients.size() >= MAX_CLIENTS or not _at_home(peer.get_connected_host()):
			peer.disconnect_from_host()
			continue
		_clients.append({"peer": peer, "in": PackedByteArray(), "out": PackedByteArray(), "sent": 0,
				"until": Time.get_ticks_msec() + CLIENT_MS})
	for c: Dictionary in _clients.duplicate():
		var peer: StreamPeerTCP = c["peer"]
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED or Time.get_ticks_msec() > c["until"]:
			peer.disconnect_from_host()
			_clients.erase(c)
			continue
		if (c["out"] as PackedByteArray).is_empty():
			var n := peer.get_available_bytes()
			if n > 0:
				var heard: PackedByteArray = c["in"]   # a copy: packed arrays are values, so it goes back in
				heard.append_array(peer.get_partial_data(mini(n, MAX_REQUEST))[1])
				c["in"] = heard
				c["out"] = _answer(heard)
				if (c["out"] as PackedByteArray).is_empty() and heard.size() > MAX_REQUEST:
					c["out"] = _reply(413, "text/plain", "Too long".to_utf8_buffer())
		if not (c["out"] as PackedByteArray).is_empty():
			var sent: Array = peer.put_partial_data((c["out"] as PackedByteArray).slice(c["sent"]))
			c["sent"] += int(sent[1])
			if sent[0] != OK or c["sent"] >= (c["out"] as PackedByteArray).size():
				peer.disconnect_from_host()
				_clients.erase(c)


## Only the house's own network.
static func _at_home(ip: String) -> bool:
	ip = ip.trim_prefix("::ffff:").to_lower()
	if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("127.") or ip == "::1" \
			or ip.begins_with("fe80:") or ip.begins_with("fd") or ip == "0:0:0:0:0:0:0:1":
		return true
	var parts := ip.split(".")
	return parts.size() == 4 and parts[0] == "172" and int(parts[1]) >= 16 and int(parts[1]) <= 31


## The response to a request, or empty while the request is still arriving.
func _answer(data: PackedByteArray) -> PackedByteArray:
	var text := data.get_string_from_ascii()
	var head_end := text.find("\r\n\r\n")
	if head_end < 0:
		return PackedByteArray()
	var lines := text.left(head_end).split("\r\n")
	var first := lines[0].split(" ")
	if first.size() < 2:
		return _reply(400, "text/plain", "Bad request".to_utf8_buffer())
	var headers := {}
	for i in range(1, lines.size()):
		var colon := lines[i].find(":")
		if colon > 0:
			headers[lines[i].left(colon).to_lower()] = lines[i].substr(colon + 1).strip_edges()
	var length := int(headers.get("content-length", "0"))
	if length < 0 or length > MAX_REQUEST:
		return _reply(413, "text/plain", "Too long".to_utf8_buffer())
	if data.size() < head_end + 4 + length:
		return PackedByteArray()
	# Asked for by number, never by name: a web page elsewhere can't point a name of its own at this PC.
	var host := String(headers.get("host", "")).get_slice(":", 0)
	if not (host == "localhost" or host.is_valid_ip_address() or host.begins_with("[")):
		return _reply(403, "text/plain", "Use the address the game shows".to_utf8_buffer())
	var method := first[0]
	var path := first[1].get_slice("?", 0)
	if method == "GET" and path == "/":
		return _reply(200, "text/html; charset=utf-8", _page)
	if method == "GET" and path == "/state":
		return _json({"now": _now, "events": _events})
	if method == "POST" and headers.get("x-pip", "") == "1":   # only the page's own script can send this
		var parsed: Variant = JSON.parse_string(data.slice(head_end + 4, head_end + 4 + length).get_string_from_utf8()) \
				if length > 0 else {}
		var body: Dictionary = parsed if parsed is Dictionary else {}
		if path == "/mark":
			mark(str(body.get("mark", "")).left(32))
			return _json({"ok": true})
		if path == "/note":
			note(str(body.get("tag", "")), str(body.get("text", "")), str(body.get("mark", "")).left(32))
			return _json({"ok": true})
	return _reply(404, "text/plain", "Nothing here".to_utf8_buffer())


static func _json(value: Variant) -> PackedByteArray:
	return _reply(200, "application/json", JSON.stringify(value).to_utf8_buffer())


static func _reply(code: int, type: String, body: PackedByteArray) -> PackedByteArray:
	var head := "HTTP/1.1 %d %s\r\nContent-Type: %s\r\nContent-Length: %d\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n" \
			% [code, "OK" if code == 200 else "No", type, body.size()]
	var out := head.to_utf8_buffer()
	out.append_array(body)
	return out


func _show_banner(text: String, seconds: float) -> void:
	if is_instance_valid(_banner):
		_banner.queue_free()
	_banner = CanvasLayer.new()
	_banner.layer = 90
	var label := Label.new()
	label.text = text
	label.position = Vector2(24, 24)
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	_banner.add_child(label)
	add_child(_banner)
	get_tree().create_timer(seconds, true).timeout.connect(_drop_banner.bind(_banner))


func _drop_banner(banner: Variant) -> void:
	if is_instance_valid(banner):
		(banner as Node).queue_free()
