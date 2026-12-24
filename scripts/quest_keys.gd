class_name QuestKeys
extends Node
## Debug keys for the quest log trial, until a pause menu has a Quests page (LookTrial's way: keyboard-only
## actions added at run time). J (journal) opens and closes the quest log; N turns quest notes (QuestToast), on
## from the start, off and on. "What now?" is a control of its own in every build, not a debug key: Y on the keyboard, Y on the pad
## (GameSettings.ADDED, and in Options > Controls), and Firefly says what to do next. Not F5 to F8: the Godot editor keeps those while the game runs.
## ScreenChanger adds one, so they work on every screen.

const OPEN_LOG := &"debug_quest_log"
const TOASTS := &"debug_quest_toasts"
const WHAT_NOW := &"what_now"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	LookTrial.add_key(OPEN_LOG, KEY_J)
	LookTrial.add_key(TOASTS, KEY_N)
	GameSettings.ensure()  # adds WHAT_NOW
	QuestToast.enabled = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(OPEN_LOG) and QuestLogPanel.current == null:
		get_viewport().set_input_as_handled()
		QuestLogPanel.open(get_tree())
	elif event.is_action_pressed(TOASTS):
		get_viewport().set_input_as_handled()
		QuestToast.enabled = not QuestToast.enabled
		LookTrial.announce(self, "Quest notes: %s" % ("on" if QuestToast.enabled else "off"))
	elif event.is_action_pressed(WHAT_NOW) and may_ask():
		get_viewport().set_input_as_handled()
		QuestNudge.say_firefly(get_tree())


## Whether Pip is walking about with nobody else talking: not in a talk, a scene, a menu or a minigame.
func may_ask() -> bool:
	return free_to_walk(get_tree())


static func free_to_walk(tree: SceneTree) -> bool:
	if tree.paused or ScreenChanger.busy or Cutscene.running or DialogueBox.is_open(tree) or DebugMenu.is_showing():
		return false
	var here := tree.current_scene
	if here is Screen:
		return not ((here as Screen).pip.talking or (here as Screen).pip.scripted)
	if here != null and here.get("_interior_open") == true:
		return false   # the town is off while he is in a room
	return here != null and here.has_method("save_spot") and not (here.call("save_spot") as Dictionary).is_empty()
