class_name RapEars
extends Node
## The game's end of the small program that listens to the cartridge and gets raps written (tools/cartridge/ears,
## docs/recipes/rap.md). Runs it while this node is in the tree. With no program there, nothing ever comes and `usable`
## and `live` stay false, which is how it is in the web build.

signal told(what: StringName, text: String)

const PROGRAM := "pip_ears.exe"
const KEY := "claude_key.txt"

## A test's stand-in: a command and its arguments, the port added at the end.
static var pretend: PackedStringArray = []

## The cartridge is there and can listen.
var usable := false
## There is a key, so a rap can be written.
var live := false
## 0 to 1: how loud it is hearing somebody.
var level := 0.0

var _server := TCPServer.new()
var _line: StreamPeerTCP
var _heard := PackedByteArray()
var _pid := -1


func _ready() -> void:
	var command := pretend.duplicate()
	if command.is_empty():
		var at := program()
		if at == "":
			return
		command = [at, "--key", key_file()]
	if _server.listen(0, "127.0.0.1") != OK:
		return
	command.append_array(["--port", str(_server.get_local_port())])
	_pid = OS.create_process(command[0], command.slice(1))
	print("Ears: started %s (%d)" % [command[0], _pid])


## Beside the .exe in a folder called ears; run from the project, in ../builds/ears.
static func program() -> String:
	if OS.get_name() != "Windows":
		return ""
	var dir := ProjectSettings.globalize_path("res://").path_join("../builds/ears") if OS.has_feature("editor") \
			else OS.get_executable_path().get_base_dir().path_join("ears")
	var at := dir.path_join(PROGRAM)
	return at if FileAccess.file_exists(at) else ""


## Private, so never in the repo or the game's pack: kept where the private film is (PrivateFilm).
static func key_file() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../private").path_join(KEY) if OS.has_feature("editor") \
			else OS.get_executable_path().get_base_dir().path_join(KEY)


func listen() -> void:
	level = 0.0
	_ask({"do": "listen"})


func stop() -> void:
	_ask({"do": "stop"})


func rap(words: Array[String]) -> void:
	_ask({"do": "rap", "words": words})


func _ask(what: Dictionary) -> void:
	if _line != null:
		_line.put_data((JSON.stringify(what) + "\n").to_utf8_buffer())


func _process(_delta: float) -> void:
	if _line == null:
		if _server.is_connection_available():
			_line = _server.take_connection()
			_line.set_no_delay(true)
		return
	_line.poll()
	if _line.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		print("Ears: gone")
		_line = null
		usable = false
		live = false
		told.emit(&"gone", "")
		return
	var waiting := _line.get_available_bytes()
	if waiting > 0:
		_heard.append_array(_line.get_data(waiting)[1])
	var end := _heard.find(10)
	while end >= 0:
		var said: Variant = JSON.parse_string(_heard.slice(0, end).get_string_from_utf8())
		_heard = _heard.slice(end + 1)
		if said is Dictionary:
			_take(said)
		end = _heard.find(10)


func _take(said: Dictionary) -> void:
	match String(said.get("say", "")):
		"ready":
			live = said["live"]
		"board":
			usable = said["here"]
			told.emit(&"board" if usable else &"gone", "")
		"level":
			level = said["v"]
		"log":
			print("Ears: ", said["text"])
		"failed":
			print("Ears: no rap: ", said["why"])
			told.emit(&"failed", "")
		var other:
			told.emit(StringName(other), String(said.get("text", "")))


func _exit_tree() -> void:
	if _line != null:
		_line.disconnect_from_host()   # it stops by itself when the game goes
	elif _pid > 0:
		OS.kill(_pid)                  # it never got as far as calling back
	_server.stop()
