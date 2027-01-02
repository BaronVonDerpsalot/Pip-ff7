class_name HelpingFolk
extends TownFolk
## The only people in a district that has its looks and no story yet: the ones in trouble (THE-495, docs/recipes/in-trouble.md). Who they are and what they say
## when is HelpingQuest's. When the district gets its story, its own folk take over from this, and keep the helping script as the Quay does.

var quest: HelpingQuest
var settled := false


func _init(for_town: Node3D, for_quest: HelpingQuest) -> void:
	super(for_town)
	quest = for_quest
	lines = "res://lines/helping/%s.txt" % quest.town_id()


func _ready() -> void:
	super()
	var cast := quest.cast()
	if bool(town.get("gently")):
		var named: Array[Dictionary] = []
		named.assign(cast.values().map(func(c: Array) -> Dictionary: return c[0]))
		await fetch(named)
	for id: String in cast:
		var c: Array = cast[id]
		person(id, c[0], [_stop(c[1], c[2], c[3] if c.size() > 3 else STAND)])
		await town.call("_breath")
	_models.clear()
	settled = true


func _talk(n: Dictionary) -> void:
	await quest.talk(n["id"])
	firefly_at = Vector3.INF


func _takes_it_their_own_way(n: Dictionary) -> bool:
	return quest.wants_a_fart(n["id"])


func _farted_on(n: Dictionary) -> void:
	await quest.fart_did_it(n["id"])


## No doors answer yet: who lives behind them comes with the story.
func door_near(_pip_at: Vector3) -> Dictionary:
	return {}


## On top, where a bridge goes over the mud.
func _on(at: Vector2) -> Vector3:
	return Vector3(at.x, ground.stand(at), at.y)
