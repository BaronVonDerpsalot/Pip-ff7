class_name QuestKeys
extends Node
## Debug keys for the quest log trial, until a pause menu has a Quests page (LookTrial's way: keyboard-only
## actions added at run time). J (journal) opens and closes the quest log; N turns quest notes (QuestToast) on
## and off. Not F5 to F8: the Godot editor keeps those while the game runs.
## ScreenChanger adds one, so they work on every screen.

const OPEN_LOG := &"debug_quest_log"
const TOASTS := &"debug_quest_toasts"
const WHAT_NOW := &"debug_what_now"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	LookTrial.add_key(OPEN_LOG, KEY_J)
	LookTrial.add_key(TOASTS, KEY_N)
	LookTrial.add_key(WHAT_NOW, KEY_Y)  # "what now?": Firefly says what to do next (QuestNudge)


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
	elif event.is_action_pressed(WHAT_NOW):
		get_viewport().set_input_as_handled()
		QuestNudge.say_firefly(get_tree())
