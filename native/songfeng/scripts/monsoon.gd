extends Node3D
## A single wrapping volume of wind-blown rain and two wet surfaces.
## All motion follows the simulation clock, including in photo mode.
var dragon = preload("res://scripts/longyin.gd").new()
var zone = 0
var density = .0
var clock = .0
var flash = .0
var motion = true
var detail = 1
var mirrors = {}
var sheets = MultiMeshInstance3D.new()
var sky: ShaderMaterial
var terminals = []
var instrument = []
var current = []
var halo: MeshInstance3D
var halos = {}
var echo = Vector4.ZERO
var colour = Vector3.ZERO


func arrange(heavens: ShaderMaterial):
	sky = heavens
	var drops = MultiMesh.new()
	drops.mesh = QuadMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.use_custom_data = true
	drops.instance_count = 9200
	drops.custom_aabb = AABB(Vector3(-21, -14, -21), Vector3(42, 28, 42))
	var rng = RandomNumberGenerator.new()
	rng.seed = 3617
	for i in drops.instance_count:
		drops.set_instance_transform(i, Transform3D.IDENTITY)
		drops.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	sheets.multimesh = drops
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/squall.gdshader")
	mat.render_priority = -12
	sheets.material_override = mat
	sheets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheets)
	var channel = ShaderMaterial.new()
	channel.shader = preload("res://shaders/discharge.gdshader")
	channel.render_priority = -8
	for i in 6:
		var node = MeshInstance3D.new()
		node.mesh = preload("res://scripts/filament.gd").new().bake(9581 + i * 127, i >= 2)
		node.material_override = channel
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)
		current.append(node)
	visible = false


func coat(k: int, source: MeshInstance3D, scale0 := 1.):
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/wet.gdshader")
	mat.render_priority = -111
	mat.set_shader_parameter("underground", k == 12)
	mat.set_shader_parameter("radius", 15.7 * scale0)
	var n = MeshInstance3D.new()
	n.mesh = source.mesh
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visible = false
	add_child(n)
	n.global_transform = source.global_transform
	mirrors[k] = n


# One additive batch for the amber lanterns, another for the luminous eyes of
# the dragons. Seats and dimensions are authored in each model's local space.
func scatter(k: int, points: Array):
	var node = MultiMeshInstance3D.new()
	var lights = MultiMesh.new()
	lights.mesh = QuadMesh.new()
	lights.transform_format = MultiMesh.TRANSFORM_3D
	lights.use_custom_data = true
	lights.instance_count = points.size()
	for i in points.size():
		var p = points[i]
		lights.set_instance_transform(i, Transform3D(Basis.IDENTITY, p[0]))
		lights.set_instance_custom_data(i, Color(p[1], p[2], p[3], float(i)))
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/lantern_glow.gdshader")
	mat.render_priority = -83
	node.multimesh = lights
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 9.
	add_child(node)
	node.visible = false
	halos[k] = node


func shrine(hall: Node3D):
	var points = []
	for s in [-1, 1]:
		points.append([hall.to_global(Vector3(s * 3.08, 5.59, 6.91)), 5.83, 4.71, 0.])
		for tier in [[10.61, 8, 5.73, 5.368], [6.71, 1, 10.69, 4.93], [4.15, 1, 15.493, 4.69]]:
			for i in range(0, tier[1], 2):
				var x = tier[0] * s * (1. - float(i) / tier[1])
				points.append([hall.to_global(Vector3(x, tier[2], tier[3])), 3.99, 3.61, 0.])
	for i in range(1, terminals.size()):
		points.append(
			[terminals[i] - Vector3.UP * (4.78 if i == 1 else 4.057) + Vector3.BACK * .48, 7.62, 8.47, 1.]
		)
	scatter(7, points)


func conductor(part: Node3D, tip: Vector3):
	terminals.append(part.to_global(tip))


func orrery(part: Node3D):
	for name0 in ["Armillary", "Ecliptic", "Thunderheart"]:
		instrument.append(part.find_child(name0, true, false))

	halo = MeshInstance3D.new()
	halo.mesh = QuadMesh.new()
	halo.mesh.size = Vector2(17., 17.)
	var fire = ShaderMaterial.new()
	fire.shader = preload("res://shaders/eclipse.gdshader")
	fire.render_priority = -26
	halo.material_override = fire
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.add_child(halo)
	halo.position.z = -2.163


func quality(q: int):
	detail = q
	sheets.multimesh.visible_instance_count = [2400, 5800, 9200][q]
	for node in mirrors.values():
		node.material_override.set_shader_parameter("steps", [0, 8, 14][q])


func focus(site: int, weight: float, camera_pos: Vector3):
	var changed = site != zone or density != weight
	if zone != site:
		clear_wake()
	zone = site
	density = weight
	visible = zone != 0 and density > .001
	if visible:
		sheets.position = camera_pos
	if changed:
		sheets.visible = zone == 7
		sheets.material_override.set_shader_parameter("strength", density)
		for k in mirrors:
			mirrors[k].visible = k == zone
			halos[k].visible = k == zone
		wind(clock)


func clear_wake():
	echo = Vector4.ZERO
	for node in mirrors.values():
		node.material_override.set_shader_parameter("echo", echo)


func strike(at: Vector3, dye: Color, power: float):
	if not visible or power < echo.w or not motion:
		return
	echo = Vector4(at.x, at.y, at.z, power)
	colour = Vector3(dye.r, dye.g, dye.b)
	var mat = mirrors[zone].material_override
	mat.set_shader_parameter("echo", echo)
	mat.set_shader_parameter("color", colour)


func wind(t: float):
	echo.w = maxf(.0, echo.w - maxf(.0, t - clock) * 3.88) if motion else .0
	clock = t
	flash = 0.
	if not visible:
		return
	# Single soft pulse with a weaker rolling tail, never a periodic strobe.
	var beat = fposmod(t + 4.7, 13.6)
	var arc = minf(absf(beat - 5.9), absf(beat - 11.81) * 1.39)
	if motion:
		flash = (.72 * exp(-arc * arc * 132.) + .28 * exp(-arc * arc * 6.)) * density
	if zone == 12:
		instrument[0].rotation = Vector3(.22 + .167 * sin(t * .68), .223 * cos(t * .381), t * .163)
		instrument[1].rotation = Vector3(.27 * sin(.314 * t), .814 + .283 * sin(.751 * t), -t * .273)
		instrument[2].rotation.y = t * .716
		instrument[2].position.y = .227 * sin(t * 1.18)
		halo.material_override.set_shader_parameter("wrath", dragon.wrath)
		halo.material_override.set_shader_parameter("clock", clock)
		halo.material_override.set_shader_parameter("lightning", flash)
	channel(beat)
	var mat = mirrors[zone].material_override
	for material in [sky, mat, sheets.material_override]:
		material.set_shader_parameter("clock", clock)
		material.set_shader_parameter("lightning", flash)
	mat.set_shader_parameter("strength", density)
	mat.set_shader_parameter("echo", echo)
	halos[zone].material_override.set_shader_parameter("clock", clock)
	halos[zone].material_override.set_shader_parameter("power", density)


func link(n: int, p: Vector3, end: Vector3, width: float, intensity: float):
	var bolt = current[n]
	var line = end - p
	var aim = Basis.looking_at(line, Vector3.RIGHT if absf(line.normalized().y) > .97 else Vector3.UP, true)
	var span = minf(24., line.length())
	bolt.global_transform = Transform3D(aim.scaled_local(Vector3(span, span, line.length())), p)
	bolt.set_instance_shader_parameter("gauge", width)
	bolt.set_instance_shader_parameter("progress", fposmod(clock * .93 + .171 * n, 1.))
	bolt.set_instance_shader_parameter("dye", Vector4(.221, .63, 1.47, intensity * density))
	bolt.visible = true


func channel(beat: float):
	for node in current:
		node.visible = false
	if not motion:
		return
	if zone == 7:
		if flash < .013:
			return
		var target = posmod(floori((clock + 4.7) / 13.6) + (0 if beat < 8. else 1), 3)
		# Only the old court has a dense three-conductor circuit. Remote
		# strikes fork in the clouds above the closest local landmark.
		var nearby = sheets.global_position
		var closest = INF
		var selected = 0
		for i in terminals.size():
			var d = nearby.distance_squared_to(terminals[i])
			if d < closest:
				closest = d
				selected = i
		if selected >= 3 or nearby.distance_to(terminals[target]) > 80.:
			target = selected
		var end = terminals[target]
		var intensity = sqrt(flash)
		var trunk = Vector3(-13., 48., -12.)
		link(0, end + trunk, end, .368, intensity * .91)
		if target < 3:
			link(1, terminals[(target + 1) % 3], end, .213, intensity * .73)
			if detail > 0:
				link(2, terminals[(target + 2) % 3], end, .149, intensity * .661)
		else:
			link(1, end + Vector3(14., 32., 4.), end + trunk * .32, .197, intensity * .69)
			if detail > 0:
				link(2, end + Vector3(-25., 29., 6.), end + trunk * .41, .144, intensity * .61)
	else:
		var end = instrument[2].global_position
		for i in [2, 4, 6][detail]:
			var angle = clock * .359 + TAU * i / 6.
			var p = halo.to_global(Vector3(6.28 * cos(angle), 6.28 * sin(angle), 2.12))
			var strength = .286 + .169 * cos(clock * 1.37 + 1.513 * i) + flash * .29
			link(i, p, end, .098, strength)
