extends Node3D
## Sky lanterns share one batch. Their motion follows the scene clock, so
## pausing and opening the book never advances the fight underneath.
var stream: MultiMeshInstance3D
var mat = ShaderMaterial.new()
var cords = ShaderMaterial.new()
var ribbons = []
var tick = .0


func setup(app):
	var model = app.land.carving("Wish", false, true)
	var shape = model.find_children("*", "MeshInstance3D", true, false)[0].mesh
	var m = MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = shape
	m.instance_count = 288
	for i in m.instance_count:
		var yaw = i * 2.39996
		var distance = 23.5 + fposmod(i * 8.71931, 26.1)
		var anchor = Vector3(sin(yaw), 0., cos(yaw)) * distance
		m.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw), anchor))
		m.set_instance_custom_data(
			i, Color(fposmod(i * .7127, 1.), fposmod(i * .23553, 1.), fposmod(i * .6371, 1.))
		)
	stream = MultiMeshInstance3D.new()
	stream.custom_aabb = AABB(Vector3(-56, -6, -56), Vector3(112, 51, 112))
	stream.multimesh = m
	mat.shader = preload("res://shaders/wish.gdshader")
	stream.material_override = mat
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stream)
	model.free()
	cords.shader = preload("res://shaders/tether.gdshader")
	for i in 3:
		var ray = app.blades.object(self, app.blades.spark, cords)
		ray.extra_cull_margin = 1.
		ray.hide()
		ribbons.append(ray)


func sky(app, t: float, ascent: float = .0):
	if stream == null:
		setup(app)
	visible = true
	stream.multimesh.visible_instance_count = [88, 178, 288][app.profile.options.quality]
	mat.set_shader_parameter("age", fmod(t, 4096.))
	mat.set_shader_parameter("lift", ascent)


func fight(app, dt):
	var g = app.game
	if not g.rite.active():
		hide()
		return
	sky(app, g.clock, smoothstep(.0, 2.91, 5. - g.again) if g.result == 1 and g.auto_hunt else .0)
	cords.set_shader_parameter("age", g.clock)
	var n = 0
	tick -= dt
	if g.boss and g.boss.veiled:
		var b = app.blades
		var p = b.point(g.boss.pos, 2.737)
		for foe in g.foes:
			if not foe.vessel or foe.hp <= 0:
				continue
			var q = b.point(foe.pos, 1.578 + .14 * sin(foe.age * 2.4))
			var dir = p.direction_to(q)
			if dir.is_zero_approx():
				continue
			var ray = ribbons[n]
			var basis = Basis.looking_at(dir, Vector3.RIGHT if absf(dir.y) > .96 else Vector3.UP, true)
			ray.transform = Transform3D(
				basis.scaled_local(Vector3(.471, .471, p.distance_to(q))), p.lerp(q, .5)
			)
			ray.show()
			if tick <= 0.:
				b.circle(b.point(foe.pos), 1.16, b.TURQUOISE, .831)
				b.tempest.arc(b.arts, p, q, b.TURQUOISE, .031, .347)
			n += 1
		if tick <= 0.:
			tick = .586
	else:
		tick = .0
	for i in range(n, ribbons.size()):
		ribbons[i].hide()
