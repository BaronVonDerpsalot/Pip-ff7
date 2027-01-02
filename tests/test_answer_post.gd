extends SmokeTest
## Her answers go to the post box, wait when it can't be reached, and come back on another device (AnswerPost). The post box here
## is a small pretend one that answers as Google's does: with a redirect to where the reply is.

const PORT := 18473
const LINE := "pip-post http://127.0.0.1:18473/exec secret"
const BOX := "user://test_post_box.cfg"
const PAPER := "user://test_post_minutes.txt"

var _server := TCPServer.new()
var _got: Array[Dictionary] = []   # what was posted
var _rows: Array[Dictionary] = []  # what the sheet holds
var _talks: Array[Dictionary] = []
var _page := false                 # answers with a web page, as a wrong address does


func _enter_tree() -> void:
	AnswerPost.file = BOX
	Canon.minutes = PAPER
	_clean()


func _exit_tree() -> void:
	_clean()
	AnswerPost.file = "user://post_box.cfg"
	AnswerPost.reread()
	Canon.minutes = ""
	_server.stop()
	GameState.reset()


func _clean() -> void:
	DirAccess.remove_absolute(BOX)
	DirAccess.remove_absolute(PAPER)
	AnswerPost.reread()
	GameState.reset()
	_got.clear()
	_rows.clear()
	_page = false


func test_nothing_happens_until_it_is_set_up() -> void:
	_clean()
	Canon.pick("crate=all", "Twitch", "Did you take any?", "ALL of it.")
	AnswerPost.start()
	AnswerPost.progress("The marsh")
	check(not FileAccess.file_exists(BOX) and AnswerPost._node == null, "nothing is kept or sent")
	for bad: String in ["", "hello there you", "pip-post https://x", "pip-post http://example.com/exec secret", "other https://x secret"]:
		check(not AnswerPost.set_up(bad), "'%s' isn't a setup line" % bad)
	check(not AnswerPost.is_set_up(), "still not set up")


func test_answers_wait_and_then_go_once() -> void:
	_clean()
	Canon.pick("crate=spoon", "Twitch", "Did you take any?", "One spoon.")  # before it was set up
	check(AnswerPost.set_up(LINE + "\n"), "the line is taken")
	Canon.pick("sword=tired", "Twitch", "You put the sword down: why?", "He looked tired.")
	await _until(func() -> bool: return AnswerPost._node.is_inside_tree() and not AnswerPost._node._busy)
	check((AnswerPost._kept("waiting", []) as Array).size() == 2, "with nobody there, both wait")
	AnswerPost.reread()  # the game is closed and opened again
	_server.listen(PORT, "127.0.0.1")
	_page = true
	AnswerPost.start()
	await _until(func() -> bool: return _got.size() == 1 and not AnswerPost._node._busy)
	check((AnswerPost._kept("waiting", []) as Array).size() == 2, "a web page isn't a yes")
	_page = false
	AnswerPost.progress("The Divide")
	await _until(func() -> bool: return not AnswerPost._something_waits())
	check(_rows.size() == 2, "both arrived, once each: %s" % [_rows])
	check(_rows[0].answer == "One spoon." and _rows[0].question == "Did you take any?" and _rows[1].tag == "sword=tired", "word for word: %s" % [_rows])
	var last: Dictionary = _got.back()
	check(last.password == "secret" and str(last.at).begins_with("The Divide") and str(last.device) != "", "with where she is: %s" % last)
	check(not JSON.stringify(GameState.to_dict()).contains("secret"), "the password isn't in the save")


func test_another_device_knows() -> void:
	_clean()
	if not _server.is_listening():
		_server.listen(PORT, "127.0.0.1")
	_rows.assign([
		{"id": "a", "when": "2026-12-25 10:00", "question": "Crate?", "tag": "crate=all"},
		{"id": "b", "when": "2026-12-26 10:00", "question": "Crate?", "tag": "crate=spoon"},
		{"id": "c", "when": "2026-12-25 11:00", "question": "What is it LIKE?", "tag": "tale_tidesend_town"},
		{"id": "d", "when": "2026-12-26 11:00", "question": "What is it LIKE?", "tag": "tale_tidesend_crab"}])
	AnswerPost.set_up(LINE)
	await _until(func() -> bool: return AnswerPost.answer("crate") != "")
	check(QuestLog.passes("canon:crate=spoon") and not QuestLog.passes("canon:crate=all"), "the newest answer counts")
	check(QuestLog.passes("!canon:crate"), "but this save hasn't been asked, so she still is")
	check(QuestLog.passes("canon:tale_tidesend_crab") and not QuestLog.passes("canon:tale_tidesend_town"), "a cutscene's answers too")
	check(Canon.fill("\"{canon:crate}\"") == "\"One spoon. Don't write that down.\"", "and are quoted")
	GameState.set_flag("canon:crate", "all")
	GameState.set_flag("tale_tidesend_town", true)
	GameState.set_flag("tale_tidesend_crab", false)
	check(QuestLog.passes("canon:crate=all") and not QuestLog.passes("canon:crate=spoon"), "this save's own answer wins")
	check(QuestLog.passes("canon:tale_tidesend_town") and not QuestLog.passes("canon:tale_tidesend_crab"), "in a cutscene too")


func _until(done: Callable) -> void:
	for i in 600:
		if done.call():
			return
		await get_tree().process_frame
	fail("waited too long")


func _process(_delta: float) -> void:
	while _server.is_listening() and _server.is_connection_available():
		_talks.append({"peer": _server.take_connection(), "text": ""})
	for t in _talks.duplicate():
		var peer: StreamPeerTCP = t.peer
		peer.poll()
		if peer.get_available_bytes() > 0:
			t.text += peer.get_utf8_string(peer.get_available_bytes())
		var at: int = t.text.find("\r\n\r\n")
		if at < 0:
			continue
		var head: String = t.text.left(at).to_lower()
		var body: String = t.text.substr(at + 4)
		if body.to_utf8_buffer().size() < int(head.get_slice("content-length:", 1).get_slice("\r\n", 0)) and head.contains("content-length:"):
			continue
		_talks.erase(t)
		if head.begins_with("post"):
			var said: Dictionary = JSON.parse_string(body)
			_got.append(said)
			if _page:
				_say(peer, "200 OK", "", "<html>Sign in</html>")
				continue
			for a: Dictionary in said.answers:
				if not _rows.any(func(r: Dictionary) -> bool: return r.id == a.id):
					_rows.append(a)
			_say(peer, "302 Found", "Location: http://127.0.0.1:%d/reply\r\n" % PORT, "")
		else:
			_say(peer, "200 OK", "Content-Type: application/json\r\n", JSON.stringify({"ok": true, "answers": _rows}))


func _say(peer: StreamPeerTCP, status: String, more: String, body: String) -> void:
	peer.put_data(("HTTP/1.1 %s\r\n%sContent-Length: %d\r\nConnection: close\r\n\r\n%s" % [status, more, body.to_utf8_buffer().size(), body]).to_utf8_buffer())
