extends SmokeTest
## The Divide's puddles (TownPuddles): each lies on a lane, clear of walls and boards, and only one is late.


func test_they_lie_on_flat_dry_lanes() -> void:
	var town := Town.new()
	town.ground = TownGround.read("divide")
	town.ground.earth = ["Drain Head"]
	town.ground.refit()
	var p := TownPuddles.new(town, Vector2(174, 200))
	p.prepare()
	check(p.spots.size() >= 12, "only %d puddles found a place" % p.spots.size())
	for s in p.spots + [p.late_spot]:
		var at: Vector2 = s["at"]
		check(town.ground.lane_at(at) > 0.8 and town.ground.house_at(at, 1.0) < 0 and town.ground.water_at(at) < 0.0, "a puddle at %s isn't on a lane" % at)
		check(p.under(at) == s, "his feet aren't in the puddle at %s" % at)
		check(p._floor(at) >= town.ground.stand(at), "the puddle at %s is buried" % at)
	check(p.under(Vector2(174, 210)).is_empty(), "a puddle where there is none")
	p.free()
	town.free()


class Town extends Node3D:
	var ground: TownGround
