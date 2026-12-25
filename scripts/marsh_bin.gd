class_name MarshBin
extends Node2D
## The dustbin at the marsh pool's dead end (THE-279): a joke for whoever takes the wrong fork. Searched once, it holds
## a map to itself; and once Firefly is along, she has something to say about anybody who comes down here. Lines:
## lines/bins.txt. It is not one of Wickwater's counted bins (BinSearch), so the first of those is still the first.
## Only in the 3D marsh: MarshView3D stands it there and draws it.

const FLAG := "bin:marsh_fork"
const SAID := "marsh_dead_end_said"
const ITEM := "map_to_this_bin"
## In Pip-heights along the ground, as a villager's ranges.
const REACH := 1.5
const NEAR := 3.2

var screen: Screen
var file := BinSearch.FILE   ## where its words are
var _busy := false


func _ready() -> void:
	name = "MarshBin"


func _distance() -> float:
	var to := screen.pip.position - position
	to.y /= screen.pip.vertical_factor
	return to.length() / screen.height_at(position.y)


func _free() -> bool:
	return not (_busy or ScreenChanger.busy or Cutscene.running or screen.pip.talking or screen.pip.scripted
			or screen.pip.farting or DialogueBox.is_open(get_tree()))


func in_reach() -> bool:
	return _distance() <= REACH and _free()


func _process(_delta: float) -> void:
	if GameState.get_flag(FireflyFollower.FLAG) and not GameState.get_flag(SAID) and _distance() < NEAR and _free() \
			and not Prologue.story_waits(screen):
		GameState.set_flag(SAID)
		_say(["marsh_dead_end"])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("talk") and not event.is_echo() and in_reach():
		get_viewport().set_input_as_handled()
		search()


func search() -> void:
	if GameState.get_flag(FLAG):
		await _say(["marsh_bin_again"])
		return
	GameState.set_flag(FLAG)
	Inventory.ensure_started()
	GameState.add_item(ITEM)
	await _say(["marsh_bin"])


func _say(conversations: Array[String]) -> void:
	_busy = true
	screen.pip.talking = true
	screen.pip.face_point(position)
	for id in conversations:
		var box := DialogueBox.open(get_tree(), id, false, file)
		if box != null:
			await box.finished
	screen.pip.talking = false
	_busy = false
