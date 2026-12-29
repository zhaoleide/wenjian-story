extends Node3D
## Built only for the scenes over the water. As on the town quay, the
## lantern coordinates follow the catenary in artisan.strings().
const ORIGIN = Vector3(0., .53, 199.)
var supper
var petals = ShaderMaterial.new()
var steam = ShaderMaterial.new()


func drift(t: float):
	petals.set_shader_parameter("age", t)
	steam.set_shader_parameter("age", t)


func place(land, model, at, angle = .0, size = 1.):
	var prop = land.carving(model, false, model == "Lantern")
	add_child(prop)
	prop.position = at
	prop.rotation.y = angle
	prop.scale = Vector3.ONE * size
	return prop


func setup(app):
	var land = app.land
	place(land, "Bridge", Vector3(0., -.936, 0.), PI * .5).scale.x = 1.382
	for side in [-1., 1.]:
		place(land, "Lamp", Vector3(side * 3.261, -.095, -1.843), .085 * side, 1.056)
		place(land, "Bridge", Vector3(side * 11.491, -1., -12.83))
		place(land, "Lamp", Vector3(side * 9.117, -.658, -1.92), .11 * side, 1.16)
		place(land, "Gate", Vector3(side * 11.53, -.941, -4.774), .0, .526)
	place(land, "Strings", Vector3(.0, -.228, -2.261))
	for side in [-1., 1.]:
		for i in 6:
			var pivot = Vector3(side * (.493 + .924 * i), 3.698 + .027 * i * i, -2.261)
			place(land, "Lantern", pivot, .0, .734)
	supper = place(land, "Supper", Vector3(.0, 0., .798))
	steam.shader = preload("res://shaders/steam.gdshader")
	var square = QuadMesh.new()
	square.size = Vector2(.509, .68)
	for sign0 in [-1., 1.]:
		var plume = MeshInstance3D.new()
		plume.mesh = square
		plume.material_override = steam
		plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plume.position = Vector3(.409 * sign0, 1.49, .0)
		supper.add_child(plume)
	var flower = land.carving("RiverLight", false, true)
	var m = MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = flower.find_children("*", "MeshInstance3D", true, false)[0].mesh
	m.instance_count = [78, 131, 196][app.profile.options.quality]
	flower.free()
	var rng = RandomNumberGenerator.new()
	rng.seed = 81771
	for i in m.instance_count:
		var a = rng.randf()
		var b = rng.randf()
		var c = rng.randf()
		var z = 3.6 + b * 13.24
		var x = sin(.643 * z) * 2.8 + (a - .5) * 14.361
		if i % 4 == 0:
			z = -3.25 - b * 12.36
			x = (a - .5) * 28.85
		var at = Vector3(x, -1.55 - ORIGIN.y, -z)
		m.set_instance_transform(i, Transform3D(Basis(Vector3.UP, TAU * a), at))
		m.set_instance_custom_data(i, Color(a, b, c))
	var flotilla = MultiMeshInstance3D.new()
	flotilla.multimesh = m
	petals.shader = preload("res://shaders/lotus.gdshader")
	flotilla.material_override = petals
	flotilla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flotilla.extra_cull_margin = 2.
	add_child(flotilla)
