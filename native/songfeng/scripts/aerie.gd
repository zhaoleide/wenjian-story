extends Node3D
## Only the current realm is resident. LOD and the court material are shared
## across all of its islands. Static lanterns are instanced in spatial groups.
const A = preload("res://scripts/atlas.gd")
const I = A.Isles
const Skyline = preload("res://scripts/skyline.gd")
const Kit = preload("res://scripts/sky_mesh.gd")
const NIMBUS = preload("res://art/Courts/Nimbus.png")
const PLATES = [
	preload("res://art/Courts/Sky0.png"),
	preload("res://art/Courts/Sky1.png"),
	preload("res://art/Courts/Sky2.png")
]
const NO_SHADOW = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const ACCENTS = [Color("#ffe4a1"), Color("#b8c7ff"), Color("#50f3ff")]
const FOG = [Vector3(.41, .674, .789), Vector3(.537, .565, .85), Vector3(.201, .324, .531)]
const NIGHT = [Vector3(.071, .139, .287), Vector3(.122, .129, .281), Vector3(.051, .104, .209)]
const ROCK = [Vector3(.493, .548, .561), Vector3(.273, .311, .467), Vector3(.139, .227, .339)]
const METAL = [Vector3(1.18, .644, .183), Vector3(.859, .844, .637), Vector3(.747, .53, .266)]
const ENAMEL = [Vector3(.057, .289, .283), Vector3(.141, .117, .396), Vector3(.024, .107, .191)]
const GLEAM = [Vector3(.099, .764, .751), Vector3(.525, .774, 1.36), Vector3(.156, .911, 1.639)]
var zone = -1
var theme = -1
var stage: Node3D
var surfaces = []
var bridges = []
var land
var sword: Node3D
var sky_mat: ShaderMaterial
var pavement: ShaderMaterial
var road: ShaderMaterial
var falls: ShaderMaterial
var gusts: ShaderMaterial
var post
var counter: ShaderMaterial
var beacon: ShaderMaterial
var pillar: MeshInstance3D
var seal: MeshInstance3D
var symbol: Node3D
var wheel = []
var fragments = []
var lights = {}
var beds = {}
var rails = {}
var atmosphere
var base_mesh: Mesh
var cascade_mesh: Mesh
var time = 0.
var flash = 0.
var step = -1
var trail: ImmediateMesh
var tail: MeshInstance3D
var swirls = []
var lod = []
var visible_lanes = true
var plan


func _init():
	hide()


func place(mesh: Mesh, mat: Material, at: Vector3, cast = false) -> MeshInstance3D:
	var obj = MeshInstance3D.new()
	obj.mesh = mesh
	obj.material_override = mat
	obj.position = at
	if not cast:
		obj.cast_shadow = NO_SHADOW
	stage.add_child(obj)
	return obj


func prop(label: String, at: Vector3, size: float, yaw = 0., distance = 400., cast = false) -> Node3D:
	var node = land.carving(label, false, not cast)
	stage.add_child(node)
	node.position = at
	node.rotation.y = yaw
	node.scale = Vector3.ONE * size
	for sub in node.find_children("*", "MeshInstance3D", true, false):
		sub.lod_bias = .454 if distance < 160. else .247
		sub.visibility_range_end_margin = 6.
		lod.append([sub, distance])
	return node


func base(p: Vector2, h = 0.) -> Vector3:
	return Vector3(p.x, A.level(zone, p) + h, p.y)


func shader(kind) -> ShaderMaterial:
	var mat = ShaderMaterial.new()
	mat.shader = kind
	return mat


func ribbon(k: int) -> ShaderMaterial:
	var m = shader(preload("res://shaders/skyway.gdshader"))
	m.set_shader_parameter("glow", GLEAM[theme] if k < 2 else Vector3(.96, .66, .141))
	m.set_shader_parameter("pattern", k)
	m.set_shader_parameter("mist", NIMBUS)
	m.render_priority = -28 if k < 2 else 1
	return m


func materials():
	sky_mat = shader(preload("res://shaders/stratus.gdshader"))
	sky_mat.set_shader_parameter("nimbus", NIMBUS)
	sky_mat.set_shader_parameter("province", theme)
	pavement = shader(preload("res://shaders/porphyry.gdshader"))
	pavement.set_shader_parameter("province", theme)
	pavement.set_shader_parameter("design", PLATES[theme])
	pavement.set_shader_parameter("grain", preload("res://art/lands.png"))
	pavement.set_shader_parameter("noise_map", NIMBUS)
	pavement.set_shader_parameter("gilt", METAL[theme])
	pavement.set_shader_parameter("base", ROCK[theme])
	pavement.set_shader_parameter("enamel", ENAMEL[theme])
	pavement.set_shader_parameter("glint", GLEAM[theme])
	road = pavement.duplicate()
	road.set_shader_parameter("span", true)
	falls = ribbon(1)
	gusts = ribbon(0)
	counter = ribbon(2)
	beacon = ribbon(3)
	if not base_mesh:
		base_mesh = Kit.new().court()
		cascade_mesh = Kit.new().waterfall()


func enter(host, z: int):
	if z == zone and stage:
		return
	if stage:
		stage.hide()
		stage.queue_free()
		stage = null
	lod.clear()
	lights.clear()
	beds.clear()
	rails.clear()
	atmosphere = null
	post = null
	surfaces.clear()
	bridges.clear()
	fragments.clear()
	wheel.clear()
	swirls.clear()
	time = 0.
	flash = 0.
	step = -1
	land = host
	zone = z if A.celestial(z) else -1
	visible = zone >= 0
	land.regions.visible = not visible
	land.air.visible = not visible
	if visible:
		land.tracks.reset()
	land.lacquer.set_shader_parameter("aether", visible)
	land.horizon = Vector3.INF
	if not visible:
		plan = null
		land.env.sky.sky_material = land.heavens
		land.env.adjustment_enabled = false
		land.key.rotation_degrees = Vector3(-32, -38, 0)
		return
	land.rain.focus(0, .0, Vector3.ZERO)
	land.terrace(A.origin(z))
	theme = I.theme(z)
	position = A.origin(z)
	stage = Node3D.new()
	add_child(stage)
	materials()
	land.env.sky.sky_material = sky_mat
	land.key.rotation_degrees = [Vector3(-33, 28, 0), Vector3(-36, -37, 0), Vector3(-39, 32, 0)][theme]
	var hall = zone in I.HALLS
	plan = null if hall else Skyline.survey(zone)
	for i in [0] if hall else I.COURTS:
		var center = Vector3.ZERO if hall else base(I.site(z, i))
		var r = A.LIMITS[zone] if hall else I.radius(z, i)
		build_island(i, center, r, hall)
	if not hall:
		build_bridges()
	build_skyline(hall)
	instances("HighLamp", "Lamps", lights, 144.)
	instances("JadeRail", "Parapets", rails, 126.)
	instances(["PeachBank", "FrostBank", "FulguriteBank"][theme], "Garden", beds, 168.)
	atmosphere = preload("res://scripts/sky_weather.gd").new()
	stage.add_child(atmosphere)
	atmosphere.setup(self, hall)
	post = preload("res://scripts/sky_post.gd").new()
	stage.add_child(post)
	post.setup(self)
	rig()
	quality(land.detail)
	wind(0.)


func build_bridges():
	for link in I.links(zone):
		var bridge = place(Kit.new().deck(zone, link, false), road, Vector3.ZERO)
		bridges.append(bridge)
		place(Kit.new().deck(zone, link, true), road, Vector3.ZERO)
		var a = I.site(zone, link.x)
		var b = I.site(zone, link.y)
		var axis = a.direction_to(b)
		var p = a + axis * I.radius(zone, link.x)
		var q = b - axis * I.radius(zone, link.y)
		var runs = ceili(p.distance_to(q) / 4.)
		for j in runs:
			var start = base(p.lerp(q, float(j) / runs), .073)
			var finish = base(p.lerp(q, float(j + 1) / runs), .073)
			for d in [-1., 1.]:
				var shift = Vector3(-axis.y, .0, axis.x) * 4.389 * d
				rail(start + shift, finish + shift)
		var n = ceili(p.distance_to(q) / 14.)
		for j in n + 1:
			var center = p.lerp(q, float(j) / n)
			for d in [-1, 1]:
				var side = base(center) + d * Vector3(-axis.y, 0., axis.x) * 4.29
				lantern(side, .867 if j in [0, n] else .621)
	for link in I.winds(zone):
		var lane = place(Kit.new().current(zone, link), gusts, Vector3.ZERO)
		swirls.append(lane)


func batch(group: Dictionary, transform0: Transform3D):
	var p = transform0.origin
	var key = Vector2i(floori(p.x / 88.), floori(p.z / 88.))
	if not group.has(key):
		group[key] = []
	group[key].append(transform0)


func lantern(p: Vector3, size: float):
	batch(lights, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), p))


func rail(start: Vector3, finish: Vector3):
	var dir = start.direction_to(finish)
	var n = dir.cross(Vector3.UP).normalized()
	var frame = Basis(dir * start.distance_to(finish) / 4., Vector3.UP, n)
	batch(rails, Transform3D(frame, (start + finish) * .5))


func instances(name0: String, label: String, table: Dictionary, distance: float):
	var group = land.carving(name0, false, true)
	var mesh = group.find_children("*", "MeshInstance3D", true, false)[0].mesh
	group.free()
	var serial = 0
	for key in table:
		var m = MultiMesh.new()
		m.mesh = mesh
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.instance_count = table[key].size()
		for i in table[key].size():
			m.set_instance_transform(i, table[key][i])
		var patch = MultiMeshInstance3D.new()
		patch.name = label + str(serial)
		serial += 1
		patch.multimesh = m
		patch.material_override = land.lacquer
		patch.cast_shadow = NO_SHADOW
		patch.lod_bias = .397
		stage.add_child(patch)
		lod.append([patch, distance])


func pour(p: Vector3, angle: float, width: float, height: float):
	var flow = place(cascade_mesh, falls, p)
	flow.rotation.y = angle
	flow.scale = Vector3(width, height, 11.)
	lod.append([flow, 217.])


func rim_slot(id: int, angle: float, r: float, margin = 10.7) -> bool:
	var origin = I.site(zone, id)
	var at = Vector2(sin(angle), cos(angle)) * r
	for edge in I.links(zone):
		if edge.x != id and edge.y != id:
			continue
		var q = I.site(zone, edge.y if edge.x == id else edge.x) - origin
		if at.distance_to(q.normalized() * r) < margin:
			return false
	return true


func build_island(id: int, p: Vector3, r: float, hall: bool):
	var surface = place(base_mesh, pavement, p)
	surface.scale = Vector3(r, 1., r)
	surfaces.append(surface)
	var foot = prop("AetherBase", p, r / 40., .87 * id, 443.)
	foot.scale.y = 1.
	var gardens = []
	var segments = floori(TAU * r / 4.)
	for j in segments:
		var a = (j + .5) * TAU / segments
		if not hall and not rim_slot(id, a, r, 7.25):
			continue
		var b = a - PI / segments
		var c = a + PI / segments
		var at = p + Vector3.UP * -.061
		rail(at + Vector3(sin(b), .0, cos(b)) * (r + .36), at + Vector3(sin(c), .0, cos(c)) * (r + .36))
	for j in 20:
		var a = j * TAU / 20. + .046 * sin(2.88 * id)
		var v = Vector3(sin(a), 0., cos(a))
		if not hall and not rim_slot(id, a, r):
			continue
		if j % 2 or hall:
			lantern(p + v * (r + .228), .92 if hall else 1.17)
		if (j + id) % 4 == 0:
			pour(p + v * (r + .09) + Vector3.DOWN * .038, a, 3.7 if not hall else 1.863, 50.)
		if hall and not j % 2 and j not in [8, 10, 12]:
			gardens.append([a, 1., (j + zone) % 3 != 0])
	if not hall:
		gardens = plan.edges[id]
	for row in gardens:
		var a = row[0]
		var v = Vector3(sin(a), 0., cos(a))
		var at = p + v * (r + 6.14)
		batch(
			beds,
			Transform3D(
				Basis(Vector3.UP, a + PI).scaled_local(Vector3(row[1], .97, 1.046)), at - Vector3.UP * .08
			)
		)
		if row[2]:
			var plant = ["Blossom", "MistCedar", "FrostFir"][theme]
			prop(plant, at - Vector3.UP * .61, 1.21 * row[1], a + PI, 160., true)
		else:
			var tower = ["PhoenixWay", "WinterJian", "StormEye"][theme]
			var piece = prop(
				tower, at - Vector3.UP * .24, [.611, .465, .867][theme] * row[1], a + PI, 259., true
			)
			if theme == 1:
				piece.rotation.z = .284 * signf(cos(a))
		var pillar = prop("AetherNeedle", at - Vector3.UP * 15.7, 1.22, a, 227.)
		pillar.scale.y = 1.04
	if hall:
		prop("PhoenixWay", p + Vector3(0., -.03, -r - 3.7), 1.114, .0, 310., true)
	elif plan.anchors.has(id):
		var entry = plan.anchors[id]
		var c = Vector3(entry[0].x, p.y, entry[0].y)
		var angle = entry[1]
		if id == I.LORD:
			pinnacle(c + Vector3.UP * 3.71, 1.03, theme, angle + PI, true)
			return
		var landmark = ["StarPavilion", "WinterJian", "StormEye"][theme]
		prop(landmark, c, [.756, .762, 1.177][theme], angle + PI, 311.)
		var foundation = prop("AetherNeedle", c - Vector3.UP * 21.72, 1.827, angle, 337.)
		foundation.scale.y = 1.437
		if id in [1, 9, 12, 15]:
			clock_face(c + Vector3.UP * 14., 9.87, angle + PI, .077)


func clock_face(p: Vector3, r: float, yaw: float, speed: float):
	var m = prop("SunWheel", p, r, yaw, 411.)
	wheel.append([m, speed, r])


func pinnacle(p: Vector3, s: float, kind: int, yaw: float, marked = false):
	var anchor = prop("AetherNeedle", p - Vector3.UP * 36.48 * s, 3.241 * s, yaw, 421.)
	anchor.scale.y = 2.4 * s
	var palace = ["SunPalace", "WinterJian", "StormEye"][kind]
	var scale0 = [1.035, 1.68, 2.32][kind] * s
	prop(palace, p, scale0, yaw, 466.)
	var f = Vector3(sin(yaw), 0., cos(yaw))
	var side = Vector3(cos(yaw), 0., -sin(yaw))
	if marked:
		clock_face(p - f * 8. * s + Vector3.UP * 22. * s, 22.64 * s, yaw, .061)
	for d in [-1., 1.]:
		var c = p + side * d * 10. * s
		var q = prop("AetherNeedle", c - Vector3.UP * 23.71 * s, 1.73 * s, yaw + .43, 374.)
		q.scale.y = 1.562 * s
		if kind == 1:
			var blade = prop("WinterJian", c, .82 * s, yaw, 375.)
			blade.rotation.z = -d * .471
		elif kind == 2:
			prop("StormEye", c, 1.172 * s, yaw, 358.)
		pour(c + f * 7.51 * s, yaw, 4.96 * s, 66. * s)


func build_skyline(hall: bool):
	if hall:
		pinnacle(Vector3(.0, -3.6, -81.), 1.417, theme, .0, true)
		for d in [-1., 1.]:
			pinnacle(Vector3(79. * d, 1., 25.), .786, theme, -d * PI / 2., true)
	else:
		pinnacle(plan.main, 1.11, theme, .0, true)
	var towers = (
		[[Vector3(-39., -3.1, -51.), .847, -.194], [Vector3(39., .7, -51.), 1.081, .194]]
		if hall
		else plan.towers
	)
	for t in towers:
		var p = t[0]
		var size = t[1]
		var foot = prop("AetherNeedle", p - Vector3.UP * 28., size * 2.13, t[2], 362.)
		foot.scale.y = 1.835
		prop("StarPavilion", p, size, t[2], 369.)
		pour(p + Vector3(0, 0, 7.41), .0, 4.66, 57.)
	var rng = RandomNumberGenerator.new()
	rng.seed = 241897 + theme * 123
	for j in 60:
		var a = j * TAU / 60.
		var dist = rng.randf_range(157., 279.) if hall else rng.randf_range(365., 461.)
		var p = Vector3(sin(a) * dist, 0., cos(a) * dist * (1. if hall else .876))
		var h = rng.randf_range(6., 63.) + (16. if j % 4 == 0 else 0.)
		var r = rng.randf_range(1.8, 5.1)
		var spire = prop("AetherNeedle", p - Vector3.UP * 52., r, a, 475.)
		spire.scale.y = (h + 52.) / 15.2
		if j % 5 == 0:
			prop("StarPavilion", p + Vector3.UP * h, r * .211, -a, 432.)
		elif j % 3 == 0 and theme:
			prop("WinterJian" if theme == 1 else "StormEye", p + Vector3.UP * h, r * .292, a, 432.)
	# Slowly bobbing broken spires above the ocean, clustered outside sword lanes.
	for j in 26:
		var a = rng.randf_range(0., TAU)
		var dist = rng.randf_range(52., 139.) if hall else rng.randf_range(121., 306.)
		var p = Vector3(
			sin(a) * dist,
			rng.randf_range(94., 136.) if not hall else rng.randf_range(39., 61.),
			cos(a) * dist
		)
		var size = rng.randf_range(.109, .429)
		var piece = prop("AetherNeedle", p, size, a, 277.)
		piece.rotation.x = .18 * cos(a * 3.)
		fragments.append([piece, p.y, a])


func rig():
	sword = prop("Cloudblade", Vector3.ZERO, 1.012, 0., 98.)
	sword.hide()
	trail = ImmediateMesh.new()
	var mat = shader(preload("res://shaders/trace.gdshader"))
	tail = place(trail, mat, Vector3.ZERO)
	tail.set_instance_shader_parameter("style", 1.)
	tail.set_instance_shader_parameter("tint", Color(.321, .944, 1.36, .8))
	tail.hide()
	var disk = PlaneMesh.new()
	disk.size = Vector2(4.58, 4.58)
	seal = place(disk, counter, Vector3.ZERO)
	seal.hide()
	var tower = CylinderMesh.new()
	tower.top_radius = .391
	tower.bottom_radius = .645
	tower.height = 3.28
	tower.radial_segments = 24
	tower.rings = 1
	tower.cap_top = false
	tower.cap_bottom = false
	pillar = place(tower, beacon, Vector3.ZERO)
	pillar.hide()
	symbol = prop("SunWheel", Vector3.ZERO, 1.868, .0, 98.)
	symbol.hide()
	symbol.rotation.x = PI * .5


func quality(level: int):
	if not visible:
		return
	atmosphere.quality(level)
	sky_mat.set_shader_parameter("samples_count", [5, 9, 15][level])
	for item in lod:
		item[0].visibility_range_end = item[1] * [.698, 1., 1.169][level]


func wave(g, hero):
	post.show()
	post.advance(g, time)
	var p = hero.position - position
	var ride = g.cloud.lift > .1
	sword.visible = ride
	tail.visible = ride
	if ride:
		sword.position = (
			p - Vector3.UP * (.017 + .066 * sin(g.elapsed / g.span * PI) if g.mode >= 0 else .018)
		)
		sword.rotation = Vector3(.0, hero.rotation.y, .0)
		tail.transform = sword.transform
		trail.clear_surfaces()
		for j in [-1, 0, 1]:
			trail.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in 19:
				var t = i / 18.
				var length = 7.12 if g.cloud.wind else 4.39 if g.running else 1.656
				var width = (.17 if j == 0 else .077) * (1. - t)
				var u = .355 + .27 * t + .076 * cos(t * 4. - time * 4.)
				var at = Vector3(j * u, .071 * sin(4.96 * time - j - t * 7.) - .087 * t, -.741 - length * t)
				for d in [-1., 1.]:
					trail.surface_set_uv(Vector2(1. - t, d * .5 + .5))
					trail.surface_add_vertex(at + Vector3(1., .312 * j, .0) * width * d)
			trail.surface_end()
	var active = g.mandate.active()
	seal.visible = active
	pillar.visible = active
	symbol.visible = active
	if active:
		seal.position = base(g.mandate.point, .062 + g.cloud.lift)
		pillar.position = seal.position + Vector3.UP * 1.64
		symbol.position = seal.position + Vector3.UP * .19
		symbol.rotation.z = time * .943
		symbol.scale = Vector3.ONE * (1.954 + .084 * sin(time * 4.4))
	if visible_lanes != ride:
		visible_lanes = ride
		for lane in swirls:
			lane.visible = ride
	if zone in I.HALLS and g.mandate.room(g) != step:
		step = g.mandate.room(g)
		for dial in wheel:
			dial[1] = .057 + .044 * step


func wind(t: float):
	if not visible:
		return
	time = t
	atmosphere.wind(t, land.rain.motion)
	flash = .0
	if theme == 2 and land.rain.motion:
		var beat = fposmod(t, 7.841)
		flash = exp(-7. * beat) + .571 * exp(-13. * absf(beat - .283))
	for dial in wheel:
		dial[0].rotation.z = t * dial[1]
	for piece in fragments:
		piece[0].position.y = piece[1] + .965 * sin(t * .41 + piece[2])
	for mat in [sky_mat, pavement, road, falls, gusts, counter, beacon]:
		mat.set_shader_parameter("clock", t)
	land.lacquer.set_shader_parameter("breeze", t)


func focus(camera_pos: Vector3, actor: Vector3):
	var eye = actor + Vector3.UP * 1.36
	var span = camera_pos.distance_to(eye)
	RenderingServer.global_shader_parameter_set(
		"combat_view", Vector4(eye.x, eye.y, eye.z, smoothstep(10.4, 35., span))
	)
	var dusk = land.dusk
	var skyline = FOG[theme].lerp(NIGHT[theme], dusk)
	sky_mat.set_shader_parameter("observer", camera_pos - position)
	for m in [sky_mat, pavement, road]:
		m.set_shader_parameter("skyline", skyline)
		m.set_shader_parameter("night", dusk)
		m.set_shader_parameter("flash", flash)
	for m in [pavement, road]:
		m.set_shader_parameter("spark", land.lacquer.get_shader_parameter("aura"))
		m.set_shader_parameter("source", land.lacquer.get_shader_parameter("origin"))
	land.lacquer.set_shader_parameter("lightning", flash)
	land.lacquer.set_shader_parameter("storm", .692 if theme == 2 else .0)
	land.lacquer.set_shader_parameter("camera_space", maxf(0., span - 1.16))
	land.lacquer.set_shader_parameter("horizon", skyline)
	land.lacquer.set_shader_parameter("mist", FOG[theme])
	land.lacquer.set_shader_parameter(
		"local_tint",
		[Vector3(1.074, 1.035, 1.), Vector3(.91, .941, 1.178), Vector3(.747, .866, 1.199)][theme]
	)
	land.env.adjustment_enabled = true
	land.env.adjustment_contrast = 1.047
	land.env.adjustment_saturation = 1.064
	land.env.glow_intensity = lerpf(.496, .654, dusk)
	land.env.glow_hdr_threshold = 1.061
	land.key.light_color = [Color("#ffe4bc"), Color("#d7d5ff"), Color("#bad9ff")][theme].lerp(
		Color("#9ccfff"), dusk
	)
	land.key.light_energy = lerpf([1., .917, .693][theme], .48, dusk) + flash * .812
