class_name CaveEcho
extends Node
## The echo in a cave (THE-388): a long stone tail and two late answers on the Effects bus, so footsteps, drips and above
## all farts ring round it. It swells as Pip walks in and dies away as he leaves; nowhere else is touched, and a menu
## opened in there doesn't click back at you. The music gets a little of the same room, with no late answers, which would only
## muddle the beat (the user, 2026-12-31).

const IN_TIME := 0.35        ## seconds to come up
const OUT_TIME := 0.9        ## and to die away, so the last fart's tail isn't cut off at the mouth
const WET := 0.45
const MUSIC_WET := 0.16
const VOICE_WET := 0.11     ## less than the music's: words have to stay words (the user, 2027-01-01)
const TAPS_DB: Array[float] = [-7.0, -13.0]
const SILENT_DB := -60.0

var inside: Callable         ## () -> bool: Pip is in a cave just now
var amount := 0.0            ## 0 none, 1 all of it
var _reverb := AudioEffectReverb.new()
var _delay := AudioEffectDelay.new()
var _music := AudioEffectReverb.new()
var _voice := AudioEffectReverb.new()


func _init(in_cave: Callable) -> void:
	inside = in_cave
	process_mode = Node.PROCESS_MODE_ALWAYS
	_reverb.room_size = 0.85
	_reverb.damping = 0.3
	_reverb.spread = 1.0
	_reverb.dry = 1.0
	_reverb.predelay_msec = 60.0
	_music.room_size = 0.75
	_music.damping = 0.4
	_music.spread = 1.0
	_music.dry = 1.0
	_voice.room_size = 0.75
	_voice.damping = 0.4
	_voice.spread = 1.0
	_voice.dry = 1.0
	_voice.predelay_msec = 60.0
	_delay.dry = 1.0
	_delay.tap1_delay_ms = 270.0
	_delay.tap2_delay_ms = 560.0
	_delay.feedback_active = true
	_delay.feedback_delay_ms = 340.0
	_delay.feedback_lowpass = 3000.0


func _ready() -> void:
	var bus := AudioServer.get_bus_index(GameSettings.bus("Effects"))
	for effect: AudioEffect in [_delay, _reverb]:
		AudioServer.add_bus_effect(bus, effect)
	AudioServer.add_bus_effect(AudioServer.get_bus_index(GameSettings.bus("Music")), _music)
	AudioServer.add_bus_effect(AudioServer.get_bus_index(GameSettings.bus("Voice")), _voice)
	_apply()


func _exit_tree() -> void:
	var bus := AudioServer.get_bus_index(GameSettings.bus("Effects"))
	for i in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
		if AudioServer.get_bus_effect(bus, i) in [_delay, _reverb]:
			AudioServer.remove_bus_effect(bus, i)
	var music := AudioServer.get_bus_index(GameSettings.bus("Music"))
	for i in range(AudioServer.get_bus_effect_count(music) - 1, -1, -1):
		if AudioServer.get_bus_effect(music, i) == _music:
			AudioServer.remove_bus_effect(music, i)
	var voice := AudioServer.get_bus_index(GameSettings.bus("Voice"))
	for i in range(AudioServer.get_bus_effect_count(voice) - 1, -1, -1):
		if AudioServer.get_bus_effect(voice, i) == _voice:
			AudioServer.remove_bus_effect(voice, i)


func _process(delta: float) -> void:
	var paused := get_tree().paused
	var want := 1.0 if not paused and inside.call() else 0.0
	var was := amount
	amount = 0.0 if paused else move_toward(amount, want, delta / (IN_TIME if want > amount else OUT_TIME))
	if amount != was:
		_apply()


func _apply() -> void:
	_reverb.wet = WET * amount
	_delay.tap1_level_db = lerpf(SILENT_DB, TAPS_DB[0], sqrt(amount))
	_delay.tap2_level_db = lerpf(SILENT_DB, TAPS_DB[1], sqrt(amount))
	_delay.feedback_level_db = lerpf(SILENT_DB, -11.0, sqrt(amount))
	var bus := AudioServer.get_bus_index(GameSettings.bus("Effects"))
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) in [_delay, _reverb]:
			AudioServer.set_bus_effect_enabled(bus, i, amount > 0.0)
	_music.wet = MUSIC_WET * amount
	var music := AudioServer.get_bus_index(GameSettings.bus("Music"))
	for i in AudioServer.get_bus_effect_count(music):
		if AudioServer.get_bus_effect(music, i) == _music:
			AudioServer.set_bus_effect_enabled(music, i, amount > 0.0)
	_voice.wet = VOICE_WET * amount
	var voice := AudioServer.get_bus_index(GameSettings.bus("Voice"))
	for i in AudioServer.get_bus_effect_count(voice):
		if AudioServer.get_bus_effect(voice, i) == _voice:
			AudioServer.set_bus_effect_enabled(voice, i, amount > 0.0)
