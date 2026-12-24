class_name PrivateFilm
extends RefCounted
## The private film in Extras. It is never in the repo or in the game's pack: it is a file called christine.ogv beside
## the .exe (tools/build/private_film.py puts it there). Run from the project, it is ../private/christine.ogv, next to
## the repo. The web build has none. How-to: docs/recipes/extras.md.

const FILE := "christine.ogv"
## The video Christmas present: private in the same way, and in the same place.
const PRESENT := "christmas_present.ogv"
## The QR code Pip holds up to the screen: private in the same way, and in the same place.
const CODE := "christine_qr.png"
## A model that takes the place of the figure in the bluebells: private in the same way, and in the same place.
const FIGURE := "bluebell_figure.glb"

## Tests look here instead, when it isn't "".
static var folder := ""
## And say whose copy this is, when it isn't null.
static var hers: Variant = null

## This file is there once the ending has been watched on this computer. It is no part of a save, so a new game keeps it.
static var seen_file := "user://ending_seen"


## Where the film is, or "" when there is none.
static func path() -> String:
	return _find(FILE)


## Where the video present is, or "" when there is none.
static func present_path() -> String:
	return _find(PRESENT)


## The QR code's picture, or null when there is none.
static func code() -> ImageTexture:
	var at := _find(CODE)
	if at == "":
		return null
	var image := Image.load_from_file(at)
	return null if image == null or image.is_empty() else ImageTexture.create_from_image(image)


## The private figure, or null when there is none or it won't load (the game's own stands there then).
static func figure() -> Node3D:
	var at := _find(FIGURE)
	if at == "":
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(at, state) != OK:
		return null
	return doc.generate_scene(state) as Node3D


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


## The same for the video present.
static func present_offered() -> bool:
	return present_path() != "" or not _hers()


## The same for the QR code.
static func code_offered() -> bool:
	return _find(CODE) != "" or not _hers()


## Whether the film and the glossary's untold shelf are open. In her copy they wait for the ending: the film is Pip's
## present there, and must not be given away on the first evening. The rest of Extras is there from the start.
static func ending_watched() -> bool:
	return not _hers() or FileAccess.file_exists(seen_file)


## The ending has been watched as far as its goodbye.
static func ending_seen() -> void:
	var f := FileAccess.open(seen_file, FileAccess.WRITE)
	if f != null:
		f.store_string("yes")


static func _hers() -> bool:
	if hers != null:
		return bool(hers)
	return OS.has_feature("gift") or OS.has_feature("web")
