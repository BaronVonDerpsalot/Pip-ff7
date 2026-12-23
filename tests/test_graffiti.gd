extends SmokeTest
## Writing on the walls (Graffiti): every entry has a picture with clear edges and a full set of numbers, and goes up on the
## house it names and no other. That it's really on the wall: `scenes/wickwater_3d.tscn -- --graffiti`.


func test_every_entry_goes_up_on_its_house() -> void:
	var seen: Dictionary = {}
	for it: Dictionary in Graffiti.all():
		var id := str(it["id"])
		check(not seen.has(id), "two graffiti entries are called %s" % id)
		seen[id] = true
		check(it.has_all(["image", "house", "side", "along", "up", "out", "width"]), "graffiti %s has a field missing" % id)
		check(ResourceLoader.exists(str(it["image"])), "graffiti %s has no picture" % id)
		var img := (load(str(it["image"])) as Texture2D).get_image()
		check(img.has_mipmaps(), "graffiti %s needs mipmaps on in its import, or it sparkles from afar" % id)
		check(img.get_pixel(0, 0).a < 0.05, "graffiti %s isn't clear round the edge" % id)
		var at := Vector2(it["house"][0], it["house"][1])
		var up := Graffiti.on_house(at, 30.0, 0.0)
		check(up != null and up.find_child("Graffiti_" + id, true, false) != null, "graffiti %s isn't up" % id)
		if up != null:
			up.free()
	check(Graffiti.on_house(Vector2(9999, 9999), 0.0, 0.0) == null, "a house with nothing written on it got a node")
