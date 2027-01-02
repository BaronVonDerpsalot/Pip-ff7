class_name WildGrass
extends TownGrass
## The grass between the districts: TownGrass, in the colours of the country he is in (WildCountry). It is only grown near him, so one colour at a time will do.

var _country: WildCountry


func _init(ground_: WildGround, country: WildCountry) -> void:
	super(ground_)
	_country = country


func tick(at: Vector2, budget := 1500) -> void:
	super(at, budget)
	if Engine.get_process_frames() % 12 == 0 or budget >= 100000:
		var deep := _country.colour("grass_deep", at)
		var pale := _country.colour("grass_pale", at)
		for meshes: Array[Mesh] in [_meshes, _far_meshes]:
			var m := meshes[0].surface_get_material(0) as ShaderMaterial
			m.set_shader_parameter("color_base", deep.darkened(0.04))
			m.set_shader_parameter("color_tip", pale.lerp(_country.colour("grass_dry", at), 0.35))
