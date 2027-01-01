extends "res://scratch/swamp_wood/teach_shot.gd"
## A rough of the finale's biggest moment, for the user to judge before the rest is built.
##   xvfb-run -a godot --write-movie <dir>/f.png --fixed-fps 12 --path . res://scratch/swamp_wood/finale_sketch.tscn     (add -- --still for one in ten)

var cam := Camera3D.new()
var old: LampCarrier
var ring: Array[LampCarrier] = []
var lit: Array[float] = []
var dark := 1.0
const OLD := Vector2(420, 595)


func _run() -> void:
	var delta := 1.0 / 12.0
	await _stand(Vector2(420.0, 602.5), Vector2(0, -1))
	wild.firefly.follow_story = false
	wood._busy = true
	wild.held = true
	wood.scene_dark = 1.0
	wood.strength = 0.42
	wood.her_lamp.flare = 0.0
	old = wood.old_one
	old.at = OLD
	old.position = wood.ground_at(OLD)
	old.rotation.y = 0.0
	old.scale = Vector3.ONE * 6.5 / 4.6
	for r in wood._roamers:
		(r["c"] as Node3D).visible = false
	for i in 14:
		var a := lerpf(-2.2, 2.2, i / 13.0)
		var at := OLD + Vector2(sin(a), -cos(a)) * (9.5 + 2.5 * fposmod(i * 0.62, 1.0)) + Vector2(0, 2)
		var c := LampCarrier.new(2.1 + 0.25 * (i % 3))
		c.at = at
		c.position = wood.ground_at(at)
		c.rotation.y = atan2(420.0 - at.x, 601.0 - at.y)
		wood.add_child(c)
		c._lamp.visible = false
		ring.append(c)
		lit.append(4.6 + 0.24 * ((i * 5) % 14))
	wild.firefly.stay = true
	wood.add_child(cam)
	cam.fov = 50.0
	cam.make_current()
	var air := wood._air().duplicate() as Environment
	air.background_mode = Environment.BG_COLOR
	cam.environment = air
	var his := OmniLight3D.new()
	his.light_color = Color(1.0, 0.86, 0.6)
	his.omni_range = 14.0
	his.light_energy = 5.0
	wood.add_child(his)
	wild.add_child(CanvasLayer.new())
	for c in wild.get_children():
		if c is CanvasLayer:
			c.visible = false
	get_viewport().disable_3d = false
	var start := Engine.get_frames_drawn()
	print("START ", start)
	var swarm := LightSwarm.new()
	wood.add_child(swarm)
	swarm.visible = false
	var base := wood.ground_at(OLD)
	var spot := wood.ground_at(OLD + Vector2(1.2, 3.0)) + Vector3.UP * 0.5
	var ways: Array = [[spot, spot + Vector3(-1.0, 5.0, 2.0), 0.0, 2.6, 0.5]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 14:
		for k in 9:
			ways.append([spot, ring[i].position + Vector3.UP * 1.5, lit[i] - 2.0 - 2.0 + rng.randf() * 0.7, 1.6 + rng.randf() * 0.5, 5.0 + rng.randf() * 5.0])
	for i in 420:
		var a := rng.randf() * TAU
		ways.append([spot, spot + Vector3(cos(a) * 24.0, 10.0 + rng.randf() * 16.0, sin(a) * 24.0), 1.5 + 4.0 * pow(rng.randf(), 0.8), 2.2 + rng.randf() * 1.6, rng.randf() * 7.0])
	var t := 0.0
	var her := Vector3(418.2, 0, 602.4)
	while t < 11.5:
		# he sways, the lamp goes up and comes down on the ground
		var fall := clampf((t - 0.9) / 0.5, 0.0, 1.0)
		old.pose(delta, false)
		old._body.rotation.x = 0.12 * sin(t * 2.6) + 0.1
		var held := Vector3(1.0, 3.6 + 0.5 * smoothstep(0.0, 0.9, t), 1.4)
		var here := (spot - base) / old.scale.x
		old._lamp.position = held.lerp(here, fall * fall)
		old._halo.modulate.a = 0.8 * (1.0 - smoothstep(6.0, 8.0, t))
		if t >= 1.8 and not swarm.visible:
			swarm.visible = true
			swarm.fly(ways, 0.34)
		var small := smoothstep(8.0, 9.6, t)
		old.scale = Vector3.ONE * lerpf(6.5, 2.3, small) / 4.6
		if t > 8.0:
			old._lamp.visible = false
		for i in ring.size():
			var c := ring[i]
			var on := t > lit[i] - 0.2 + 1.8 - 1.8 + 1.5
			c._lamp.visible = on
			c.freed = on
			c.pose(delta, false)
		wood.scene_dark = 1.0 - 0.9 * smoothstep(7.2, 11.0, t)
		wild.firefly.jump_to(wood.to_global(wood.ground_at(Vector2(her.x, her.z)) + Vector3.UP * (1.3 + 0.1 * sin(t * 2.0))))
		wild.firefly.watches = base + Vector3.UP * 3.0
		var live := wood._air()
		for what in ["ambient_light_color", "ambient_light_energy", "fog_light_color", "fog_density"]:
			air.set(what, live.get(what))
		air.background_color = Color(0.03, 0.05, 0.08).lerp(Color(0.72, 0.84, 0.86), smoothstep(0.0, 0.8, 1.0 - wood.scene_dark))
		his.global_position = old._lamp.global_position + Vector3(0.0, 0.6, 1.6)
		his.light_energy = 5.0 + 9.0 * smoothstep(2.5, 4.5, t) * (1.0 - smoothstep(6.5, 8.5, t))
		his.omni_range = 14.0 + 12.0 * smoothstep(2.5, 4.5, t)
		# one long move, back and up
		var k := smoothstep(2.6, 8.0, t)
		var eye := wood.ground_at(Vector2(lerpf(421.3, 423.0, k), lerpf(605.6, 614.5, k))) + Vector3.UP * lerpf(0.7, 4.0, k)
		var at := base + Vector3.UP * lerpf(2.9, 4.8, k)
		cam.position = eye
		cam.basis = Basis.looking_at(at - eye)
		await get_tree().process_frame
		t += delta
	print("END ", Engine.get_frames_drawn())
	get_tree().quit()
