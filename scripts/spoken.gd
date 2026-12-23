class_name Spoken
extends RefCounted
## The characters' recorded lines, in real words (THE-326). A clip is res://assets/voice/spoken/<speaker>/<key>.ogg, its key a
## sum of who says it and the exact words in the lines file, so nothing has to be wired: Babble plays the clip for a
## line that has one and babbles the rest. Reword a line and it babbles until it's recorded again. Off in Options
## (GameSettings.spoken_voices). Making them: docs/recipes/spoken-voices.md.

const ROOT := "res://assets/voice/spoken/"


## The clip of `speaker` saying `text` (as written in the lines file), or null.
static func clip(speaker: String, text: String) -> AudioStream:
	if speaker == "" or not GameSettings.value("spoken_voices"):
		return null
	var path := "%s%s/%s.ogg" % [ROOT, speaker.to_lower().replace(" ", "_"), key(speaker, text)]
	return load(path) as AudioStream if ResourceLoader.exists(path) else null


## How long that clip lasts, 0 for none.
static func seconds(speaker: String, text: String) -> float:
	var found := clip(speaker, text)
	return found.get_length() if found != null else 0.0


## The same sum as key() in tools/voice/spoken/lines.py.
static func key(speaker: String, text: String) -> String:
	return ("%s|%s" % [speaker.to_lower(), text]).md5_text().left(12)
