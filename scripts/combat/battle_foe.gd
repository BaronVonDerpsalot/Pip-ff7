class_name BattleFoe
extends RefCounted
## One foe in a fight (TurnFight): its data file's numbers (BattleData), its health and gauge, its statuses and the
## nodes that draw it. A fight holds up to BattleData.MAX_FOES of these.

var id := ""
var data: Dictionary = {}
var name := ""
var tags: Array = []
var hp := 1
var max_hp := 1
## Its time gauge, 0 to 1.
var atb := 0.15
## Its turn is already waiting in the fight's queue.
var queued := false
var angry := false
## The move a Swell has readied for its next turn, or "".
var ready_move := ""
## Seconds left on each status, in battle time.
var sleepy := 0.0
var stinky := 0.0
var stink_tick := 0.0
## Brain freeze slows its gauge, toffee holds it still (a hit doesn't free it), both for a while.
var slow := 0.0
var stopped := 0.0
## Under the murk's spell (a hypnotised villager): a big enough smell breaks it.
var spell := false
## Freed from the spell: out of the fight without a knockout.
var freed := false
## Its knockout is playing (or has played), so it isn't started twice.
var fainting := false
## How ill Pip's farts have made it: the health they have taken, as a share of all it had. The green and the bloat follow it.
var sick := 0.0
var _green := 0.0
var gag := 1.5
## Where it stands (feet), how big it is drawn, and which way it faces.
var at := Vector2.ZERO
var draw_scale := 1.45
var facing := Vector2(0.95, 0.4)
## Its row in the foe window.
var slot := 0

var live: CombatFoeLive3D
var sprite: Sprite2D
var stink_fx: CPUParticles2D


func _init(foe_id: String) -> void:
	id = foe_id
	data = BattleData.foe(foe_id)
	name = data.get("name", foe_id)
	tags = data.get("tags", [])
	max_hp = int(data.get("hp", 1))
	hp = max_hp
	spell = bool(data.get("hypnotised", false))


## Still in the fight: not beaten and not freed.
func alive() -> bool:
	return hp > 0 and not freed


## Seconds its gauge takes to fill now.
func fill_time() -> float:
	return float(data["atb_angry"] if angry else data["atb"])


## How high its head is above its feet on the screen, in pixels (Pip is 245 px at scale 1).
func head_height() -> float:
	var size: Dictionary = data["size"]
	return 245.0 * draw_scale * float(size["height"]) * 0.85


func move_named(move_name: String) -> Dictionary:
	for m: Dictionary in data["moves"]:
		if m["name"] == move_name:
			return m
	return {}


## The move it plays this turn: the one a Swell readied, or one picked by weight (angry_weight once it's angry).
func pick_move() -> Dictionary:
	if ready_move != "":
		var m := move_named(ready_move)
		ready_move = ""
		return m
	var moves: Array = data["moves"]
	var total := 0.0
	for m: Dictionary in moves:
		total += weight_of(m)
	var roll := randf() * total
	for m: Dictionary in moves:
		roll -= weight_of(m)
		if roll <= 0.0 and weight_of(m) > 0.0:
			return m
	return moves[0]


func weight_of(m: Dictionary) -> float:
	return float(m.get("angry_weight", m["weight"]) if angry else m["weight"])
