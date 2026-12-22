class_name PrivateFilm
extends RefCounted
## The private film in Extras. It is never in the repo or in the game's pack: it is a file called christine.ogv beside
## the .exe (tools/build/private_film.py puts it there). Run from the project, it is ../private/christine.ogv, next to
## the repo. The web build has none. How-to: docs/recipes/extras.md.

const FILE := "christine.ogv"
## The QR code Pip holds up to the screen: private in the same way, and in the same place.
const CODE := "christine_qr.png"

## Tests look here instead, when it isn't "".
static var folder := ""


## Where the film is, or "" when there is none.
static func path() -> String:
	return _find(FILE)


## The QR code's picture, or null when there is none.
static func code() -> ImageTexture:
	var at := _find(CODE)
	if at == "":
		return null
	var image := Image.load_from_file(at)
	return null if image == null or image.is_empty() else ImageTexture.create_from_image(image)


static func _find(file: String) -> String:
	if OS.has_feature("web"):
		return ""
	var dir := folder
	if dir == "":
		dir = ProjectSettings.globalize_path("res://").path_join("../private") if OS.has_feature("editor") \
				else OS.get_executable_path().get_base_dir()
	var at := dir.path_join(file)
	return at if FileAccess.file_exists(at) else ""


## Whether Extras and the ending offer it. Her copy never shows an empty tin; a test build shows a blank one, so the
## screen can be seen before the film exists.
static func offered() -> bool:
	return path() != "" or not _hers()


## The same for the QR code.
static func code_offered() -> bool:
	return _find(CODE) != "" or not _hers()


static func _hers() -> bool:
	return OS.has_feature("gift") or OS.has_feature("web")
