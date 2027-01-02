class_name AnswerPost
extends Node
## Sends the answers Canon keeps to the user's private sheet, and brings back the ones given on her other devices
## (docs/recipes/answer-sync.md). Nothing is sent from a copy that hasn't been set up, and the address is never in the repo:
## it is pasted in once on each device (`set_up`) and kept in user://post_box.cfg.
##
## Rules this file keeps:
## - Nothing in the game waits for it. With no internet the answers stay in the file and go at the next chance.
## - An answer has an id of its own, so sending it twice does no harm.
## - What comes back never goes into a save. Canon falls back on it where this save hasn't answered.

## Something came back, or a setup line was taken.
signal arrived

const SETUP := "pip-post"       ## the line to paste: pip-post <address> <password>
const TRY_AGAIN := 120.0        ## seconds, while something is waiting
const MAX_BYTES := 1024 * 1024

static var file := "user://post_box.cfg"
static var _box: ConfigFile
static var _node: AnswerPost

var _http := HTTPRequest.new()
var _sending := 0        # how many of the waiting ones are on their way
var _busy := false
var _again := false      # something turned up while one was on its way


## Starts the post if this copy has been set up. Safe to call as often as you like.
static func start() -> void:
	if not is_set_up() or is_instance_valid(_node):
		return
	_node = AnswerPost.new()
	_node.name = "AnswerPost"
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_node)


static func is_set_up() -> bool:
	return str(_kept("url", "")) != "" and str(_kept("password", "")) != ""


## Takes the setup line. False if `line` isn't one. The answers already written down in the_minutes.txt are posted too.
static func set_up(line: String) -> bool:
	var parts := line.strip_edges().split(" ", false)
	if parts.size() != 3 or parts[0] != SETUP:
		return false
	if not parts[1].begins_with("https://") and not parts[1].begins_with("http://127.0.0.1:"):
		return false
	var first := not is_set_up()
	_keep("url", parts[1])
	_keep("password", parts[2])
	if str(_kept("device", "")) == "":
		_keep("device", "%s %04x" % [OS.get_name(), randi() % 0x10000])
	if first and Canon.minutes != "":
		for old in read_minutes(FileAccess.get_file_as_string(Canon.minutes)):
			_queue(old)
	_save()
	start()
	_nudge()
	return true


## Posts one answer, now or when it can.
static func add(tag: String, asker: String, question: String, said: String, when: String) -> void:
	if not is_set_up():
		return
	_queue({"tag": tag, "asker": asker, "question": question, "answer": said, "when": when, "chapter": _chapter()})
	_save()
	start()
	_nudge()


## Tells the sheet how far she has got, whenever that has changed: a rewrite must leave alone what she has seen.
static func progress(place: String) -> void:
	if not is_set_up():
		return
	var at := "%s, %s" % [place, _chapter()] if _chapter() != "" else place
	if at == str(_kept("at", "")):
		return
	_keep("at", at)
	_keep("at_sent", false)
	_save()
	start()
	_nudge()


## The newest answer to a canon question (crate) given on any of her devices, or "".
static func answer(question: String) -> String:
	var best := ""
	var newest := ""
	for a: Dictionary in _kept("shared", []):
		if str(a.get("tag", "")).get_slice("=", 0) == question and str(a.get("tag", "")).contains("=") and str(a.get("when", "")) >= newest:
			newest = str(a.when)
			best = str(a.tag).get_slice("=", 1)
	return best


## Whether `flag` (tale_tidesend_crab) is the newest answer given anywhere to its question in a cutscene.
static func told(flag: String) -> bool:
	var mine := {}
	for a: Dictionary in _kept("shared", []):
		if str(a.get("tag", "")) == flag and str(a.get("when", "")) >= str(mine.get("when", "")):
			mine = a
	if mine.is_empty():
		return false
	for a: Dictionary in _kept("shared", []):
		if str(a.get("question", "")) == str(mine.question) and str(a.get("when", "")) > str(mine.when) and str(a.tag) != flag:
			return false
	return true


## the_minutes.txt (Canon.note) back into answers.
static func read_minutes(text: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for block in text.replace("\r", "").split("\n\n", false):
		var l := block.strip_edges().split("\n")
		if l.size() == 4 and l[2].begins_with("Pip: ") and l[3].begins_with("(") and l[1].contains(": "):
			out.append({"when": l[0], "asker": l[1].get_slice(": ", 0), "question": l[1].substr(l[1].find(": ") + 2),
					"answer": l[2].trim_prefix("Pip: "), "tag": l[3].trim_prefix("(").trim_suffix(")"), "chapter": ""})
	return out


## For tests: forget what was read, so the next call reads `file` again.
static func reread() -> void:
	_box = null
	if is_instance_valid(_node):
		_node.free()
	_node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http.timeout = 30.0
	_http.body_size_limit = MAX_BYTES
	_http.request_completed.connect(_on_answer)
	add_child(_http)
	var clock := Timer.new()
	clock.wait_time = TRY_AGAIN
	clock.timeout.connect(func() -> void:
		if _something_waits():
			_go())
	add_child(clock)
	clock.start()
	_go()  # at the start of every run, to fetch the others


func _go() -> void:
	if _busy:
		_again = true
		return
	var waiting: Array = _kept("waiting", [])
	_sending = waiting.size()
	var body := {"password": _kept("password", ""), "device": _kept("device", ""), "answers": waiting}
	if not _kept("at_sent", true):
		body["at"] = _kept("at", "")
	# Plain text, because the script reads the body itself. The reply comes by way of a redirect, which HTTPRequest follows.
	_busy = _http.request(str(_kept("url", "")), ["Content-Type: text/plain;charset=utf-8"], HTTPClient.METHOD_POST, JSON.stringify(body)) == OK


func _on_answer(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	var got: Variant = null
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var json := JSON.new()  # a wrong address answers with a web page, which isn't worth an error in the log
		if json.parse(body.get_string_from_utf8()) == OK:
			got = json.data
	if not got is Dictionary or not got.get("ok", false) or not got.get("answers") is Array:
		_again = false
		return  # everything still waits, and the clock tries again
	_keep("waiting", (_kept("waiting", []) as Array).slice(_sending))
	if not _again:
		_keep("at_sent", true)
	_keep("shared", (got.answers as Array).filter(func(a: Variant) -> bool: return a is Dictionary and a.has("tag") and a.has("when") and a.has("question")))
	_save()
	arrived.emit()
	if _again:
		_again = false
		_go()


static func _something_waits() -> bool:
	return not (_kept("waiting", []) as Array).is_empty() or not _kept("at_sent", true)


static func _queue(a: Dictionary) -> void:
	a["id"] = ("%s|%s|%s" % [_kept("device", ""), a.when, a.tag]).sha256_text().left(16)
	var waiting: Array = (_kept("waiting", []) as Array).duplicate()
	waiting.append(a)
	_keep("waiting", waiting)


static func _nudge() -> void:
	if is_instance_valid(_node) and _node.is_inside_tree():
		_node._go()


static func _chapter() -> String:
	return str(StorySpine.current().get("id", ""))


static func _kept(key: String, default: Variant) -> Variant:
	if _box == null:
		_box = ConfigFile.new()
		_box.load(file)
	return _box.get_value("post", key, default)


static func _keep(key: String, value: Variant) -> void:
	_kept(key, "")
	_box.set_value("post", key, value)


static func _save() -> void:
	if _box.save(file) != OK:
		push_warning("AnswerPost: can't write %s" % file)
