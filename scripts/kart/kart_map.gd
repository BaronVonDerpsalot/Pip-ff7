class_name KartMap
extends Control
## The small map of the lap in the corner of a race: the road, the short cut thinner, and a dot each in its own colour. North is up.

var race: KartRace


func _draw() -> void:
	var course := race.course
	if course == null or race.racers.is_empty():
		return
	var box := Rect2(course.points[0], Vector2.ZERO)
	for p in course.points:
		box = box.expand(p)
	var k := minf(size.x / box.size.x, size.y / box.size.y)
	var shift := (size - box.size * k) * 0.5 - box.position * k
	var put := func(p: Vector2) -> Vector2: return p * k + shift
	var road := PackedVector2Array()
	for p in course.points:
		road.append(put.call(p))
	road.append(road[0])
	draw_polyline(road, Color(0.08, 0.06, 0.05, 0.7), 11.0, true)
	draw_polyline(road, Color(1.0, 0.97, 0.9, 0.85), 5.0, true)
	if course.cut != null:
		var short := PackedVector2Array()
		for p in course.cut.points:
			short.append(put.call(p))
		draw_polyline(short, Color(1.0, 0.97, 0.9, 0.5 if course.cut.open else 0.15), 3.0, true)
	var line: Vector2 = put.call(course.point(course.start))
	var across := course.tangent(course.start).orthogonal() * 10.0
	draw_line(line - across, line + across, Color.WHITE, 3.0)
	# Pip last, so that he is on top and bigger than the rest.
	for i in range(race.racers.size() - 1, -1, -1):
		var at: Vector2 = put.call(race.racers[i].body.pos)
		var big := 10.0 if i == 0 else 7.0
		draw_circle(at, big + 2.5, Color(0.08, 0.06, 0.05))
		draw_circle(at, big, race.racers[i].colour)
