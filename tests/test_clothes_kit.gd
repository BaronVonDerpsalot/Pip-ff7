extends SmokeTest
## The clothes kit (ClothesKit, docs/recipes/clothes-kit.md): every outfit is cut ahead of time, goes on, moves with the bones, and takes another colour.


func test_every_outfit_goes_on() -> void:
	for who: Dictionary in [DivideFolk.DUKE, DivideFolk.DUKES_MAN, DivideFolk.DUCHESS, DivideFolk.DUCHESSS_MAID, DivideFolk.TANSLEY, DivideFolk.POBBLE]:
		var outfit: String = who["outfit"]
		check(ResourceLoader.exists(ClothesKit.CUT % [who["creature"], outfit]), "%s isn't cut for %s: run fit.tscn -- --bake" % [outfit, who["creature"]])
		check(not who.has("eyes") or not KitEyes.of(who["creature"]).is_empty(), "%s has nowhere to put the murk's swirls" % who["creature"])
		var body := KitCreature.new()
		body.creature = who["creature"]
		add_child(body)
		await get_tree().process_frame
		var on := KitOutfit.wear(body, outfit)
		check(on.size() == 1, "%s went on as %d pieces, not one" % [outfit, on.size()])
		if on.size() == 1:
			var piece := on[0] as MeshInstance3D
			check(piece.skin != null and piece.mesh.surface_get_array_index_len(0) > 3000, "%s has no cloth or nothing to hold it" % outfit)
			var m := piece.get_surface_override_material(0) as ShaderMaterial
			check(m.get_shader_parameter("fur_colour") == ClothesKit.PALETTES[ClothesKit.WARDROBE[outfit]]["main"], "%s is the wrong colour" % outfit)
			ClothesKit.recolour(piece, {"main": Color.RED})
			check(m.get_shader_parameter("fur_colour") == Color.RED, "%s didn't take another colour" % outfit)
		body.queue_free()
