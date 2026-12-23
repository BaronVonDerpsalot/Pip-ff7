class_name LineSounds
extends RefCounted
## A sound that comes with a line of narration: the words say the pot rings, so it rings (THE-223). DialogueBox asks for every line
## with no speaker. The sounds are Sfx names (assets/audio/places/ or the private folder).

## Words in the line, the sound, how loud (dB), and how long the music sinks for it (seconds, 0 for not at all).
const SOUNDS: Array[Array] = [
	["It goes thup.", "pot_thup", -4.0, 0.0],
	["A clear, round note fills the market.", "pot_rings", -5.0, 3.0],
	["The whole bandstand goes quiet.", "pot_rings", -5.0, 3.6],
	["the pot is still humming, very quietly", "pot_rings", -21.0, 0.0],
]
const HUSH_DB := -30.0


## The entry of SOUNDS for this line, or [] when it has none.
static func of(text: String) -> Array:
	for entry: Array in SOUNDS:
		if text.contains(entry[0]):
			return entry
	return []


static func play(box: Node, text: String) -> void:
	var entry := of(text)
	if entry.is_empty():
		return
	Sfx.play(box, entry[1], entry[2])
	if entry[3] > 0.0:
		var hold := func(_t: float) -> void:
			if Music.current() != null:
				Music.current().hush(HUSH_DB)
		box.create_tween().tween_method(hold, 0.0, 1.0, entry[3])
