extends Node3D
## World-space combat effects. All lifetimes share the combat clock, including pause.
const TRACE = preload("res://shaders/trace.gdshader")
const EMBLEM = preload("res://shaders/emblem.gdshader")
const CONTACT = preload("res://shaders/contact.gdshader")
const TURQUOISE = Color(.066, .823, .911)
const WARM = Color(1.09, .511, .067)
const ROSE = Color(1., .109, .023)
const VIOLET = Color(.747, .274, 1.)
const SKY = Color(.25, .517, 1.)
const FILIGREE = Color(1.02, .832, .381)
const WHITE = Color(1., 1., .941)
const GRADES = [Color(.167, .996, .437), TURQUOISE, VIOLET, WARM]

var rng = RandomNumberGenerator.new()
var trace = shader(TRACE)
var emblem = shader(EMBLEM)
var shade = shader(CONTACT)
var plane: PlaneMesh
var quad: QuadMesh
var crescent: ArrayMesh
var wheel: ArrayMesh
var dart: ArrayMesh
var spark: ArrayMesh
var crystal: PrismMesh
var trail: MeshInstance3D
var ribbon: ImmediateMesh
var history = []
var warnings = {}
var drops = {}
var flakes: Array[Flash] = []
var reticle: MeshInstance3D
var ambient: Node3D
var time = 0.
var simple = false


class Flash:
	var node: MeshInstance3D
	var kind: String
	var age = 0.
	var span = 1.
	var a = Vector3.ZERO
	var b = Vector3.ZERO
	var c = Vector3.ZERO
	var scale = Vector3.ONE
	var curve = 0.
	var spin = 0.
	var axis = Vector3.UP
	var size = 1.
	var ink = Color.WHITE
	var speed = 1.


func shader(asset):
	var m = ShaderMaterial.new()
	m.shader = asset
	return m


func _ready():
	rng.seed = 7522
	plane = PlaneMesh.new()
	plane.size = Vector2.ONE
	quad = QuadMesh.new()
	quad.size = Vector2.ONE
	crescent = sweep_mesh(3.514, 32, 1.4)
	wheel = sweep_mesh(6.199, 64, .694)
	dart = sword_mesh()
	spark = ray_mesh()
	crystal = PrismMesh.new()
	crystal.size = Vector3(.193, .361, .195)
	reticle = sigil(Vector3.ZERO, 1., 2., TURQUOISE)
	reticle.visible = false
	ribbon = ImmediateMesh.new()
	trail = object(self, ribbon, trace)
	trail.set_instance_shader_parameter("style", 1.)
	trail.set_instance_shader_parameter("tint", Color(TURQUOISE, .714))


static func point(p: Vector2, h: float = 0.) -> Vector3:
	return Vector3(p.x, h, p.y)


func object(parent, shape: Mesh, finish: Material) -> MeshInstance3D:
	var n = MeshInstance3D.new()
	n.mesh = shape
	n.material_override = finish
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n


func contact(parent: Node3D, w: float, h: float) -> MeshInstance3D:
	var n = object(parent, plane, shade)
	n.position.y = .024
	n.scale = Vector3(w, 1., h)
	return n


func create_mesh(vertices, coords, tints, indices):
	var mesh = ArrayMesh.new()
	var a = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array(vertices)
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array(coords)
	a[Mesh.ARRAY_INDEX] = PackedInt32Array(indices)
	if not tints.is_empty():
		a[Mesh.ARRAY_COLOR] = PackedColorArray(tints)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh


func sweep_mesh(length: float, n: int, bank: float) -> ArrayMesh:
	var vertices = []
	var coords = []
	var indices = []
	for i in range(n + 1):
		var t = float(i) / n
		var a = (t - .5) * length
		var dir = Vector3(sin(a), 0., cos(a))
		var arc = pow(maxf(0., sin(PI * t)), .898)
		for edge in [0., 1.]:
			var r = 1. - arc * (1. - edge) * .571
			var p = dir * r + Vector3.UP * (bank * (t - .5) * .302 + (.085 * edge - .052) * arc)
			vertices.append(p)
			coords.append(Vector2(t, edge))
		if i:
			var k = i * 2
			indices.append_array([k - 2, k - 1, k, k, k - 1, k + 1])
	return create_mesh(vertices, coords, [], indices)


func sword_mesh() -> ArrayMesh:
	var points = []
	var uv = []
	var colors = []
	var indices = []
	for section in [
		[-.656, .014, WARM],
		[-.591, .048, FILIGREE],
		[-.485, .027, WHITE],
		[-.473, .157, FILIGREE],
		[-.439, .157, WARM],
		[-.396, .056, WHITE],
		[.449, .029, WHITE],
		[.65, .001, TURQUOISE]
	]:
		var start = points.size()
		for i in 4:
			var a = i * PI * .5
			var p = Vector3(sin(a) * section[1], cos(a) * section[1] * .46, section[0])
			points.append(p)
			uv.append(Vector2(.5 + sin(a) * .5, .5 + p.z * .76))
			colors.append(section[2] if i % 2 == 0 else Color(section[2], 1.) * .661)
			if start > 0:
				var j = start + i
				var next = start + (i + 1) % 4
				indices.append_array([j - 4, next - 4, j, j, next - 4, next])
	return create_mesh(points, uv, colors, indices)


func ray_mesh() -> ArrayMesh:
	var points = []
	var coords = []
	for side in [Vector3.UP, Vector3.RIGHT]:
		for uv in [Vector2.ZERO, Vector2(1., 0.), Vector2.ONE, Vector2(0., 1.)]:
			points.append(side * (uv.y - .5) + Vector3.BACK * (uv.x - .5))
			coords.append(uv)
	return create_mesh(points, coords, [], [0, 1, 2, 0, 2, 3, 4, 5, 6, 4, 6, 7])


func sigil(p: Vector3, r: float, type: float, color: Color) -> MeshInstance3D:
	var n = object(self, plane, emblem)
	n.position = p
	n.scale = Vector3(r * 2.08, 1., r * 2.08)
	n.set_instance_shader_parameter("rune", type)
	n.set_instance_shader_parameter("ink", color)
	return n


func orient(n: Node3D, direction: Vector3):
	if direction.length_squared() < .0001:
		return
	var up = Vector3.FORWARD if absf(direction.normalized().y) > .982 else Vector3.UP
	n.basis = Basis.looking_at(direction, up, true)


func flash(type: String, shape: Mesh, style: int, p: Vector3, tone: Color, span: float, delay = 0.) -> Flash:
	var f = Flash.new()
	if type == "ring":
		f.node = sigil(p, 1., float(style), tone)
	else:
		f.node = object(self, shape, trace)
		f.node.set_instance_shader_parameter("style", float(style))
		f.node.set_instance_shader_parameter("tint", tone)
	f.a = p
	f.b = p
	f.ink = tone
	f.span = span
	f.age = -delay
	f.kind = type
	f.node.position = p
	f.node.visible = delay <= 0.
	flakes.append(f)
	return f


func circle(p: Vector3, radius: float, tone: Color, duration: float = .61, delay = 0., style = 1.):
	var f = flash("ring", plane, style, p + Vector3.UP * .052, tone, duration, delay)
	f.size = radius
	f.spin = .463


func arc(
	p: Vector3, dir: Vector3, angle: float, radius: float, color: Color, span: float, full = false, delay = 0.
):
	var f = flash("cut", wheel if full else crescent, 0, p, color, span, delay)
	f.node.rotation.y = atan2(dir.x, dir.z)
	f.node.rotate_object_local(Vector3.BACK, angle)
	f.spin = -.689 if angle < 0. else .689
	f.size = radius
	f.scale = Vector3.ONE * radius
	f.node.scale = f.scale * .652


func comets(p: Vector3, direction: Vector3, tone: Color, count: int, force: float, delay = 0.):
	if flakes.size() > 260:
		return
	for i in maxi(2, count / 2) if simple else count:
		var d = (
			(
				direction
				+ Vector3(
					rng.randf_range(-.871, .871), rng.randf_range(-.478, .926), rng.randf_range(-.876, .876)
				)
			)
			. normalized()
		)
		var f = flash(
			"spark",
			spark,
			2,
			p,
			tone if i % 4 else WHITE,
			rng.randf_range(.181, .377),
			delay + .007 * (i % 3)
		)
		f.b = p + d * rng.randf_range(.23, 1.25) * force
		f.curve = rng.randf_range(.0, .184)
		orient(f.node, d)
		var width = rng.randf_range(.024, .069)
		f.scale = Vector3(width, width, rng.randf_range(.123, .638))
		f.node.scale = f.scale


func blade(a: Vector3, b: Vector3, tone: Color, scale: float, span: float, wait: float):
	var f = flash("sword", dart, 5, a, tone, span, wait)
	f.b = b
	f.scale = Vector3.ONE * scale
	orient(f.node, b - a)
	f.node.scale = f.scale
	var line = flash("wake", spark, 2, a, Color(tone, .711), span + .131, wait + .026)
	line.b = b
	line.scale = Vector3(.117, .113, scale * 2.248)
	orient(line.node, b - a)
	line.node.scale = line.scale


func pillar(p: Vector3, tone: Color, h: float, w: float, duration: float, delay = 0.):
	for i in 2:
		var f = flash("pillar", quad, 4, p + Vector3.UP * h * .5, tone, duration, delay)
		f.node.rotation = Vector3(0., .317 + i * PI * .5, PI)
		f.scale = Vector3(w, h, 1.)
		f.node.scale = f.scale


func show_drop(e: Dictionary):
	var node = Node3D.new()
	add_child(node)
	var color = GRADES[e.rank]
	for i in 2:
		var gem = object(node, crystal, trace)
		gem.rotation = Vector3(0., 0., i * PI)
		gem.position = Vector3.UP * (.114 if i == 0 else -.114)
		gem.scale = Vector3(.75, 1., .75)
		gem.set_instance_shader_parameter("style", 5.)
		gem.set_instance_shader_parameter("tint", color)
		var light = object(node, quad, trace)
		light.rotation.y = PI * i * .5
		light.scale = Vector3(1.123, 1.123, 1.123)
		light.set_instance_shader_parameter("style", 3.)
		light.set_instance_shader_parameter("tint", Color(color, .718))
	node.position = point(e.at, .094)
	drops[e.id] = {"node": node, "origin": node.position, "elapsed": 0., "tint": color}
	pillar(point(e.at), Color(color, .789), 2.32, .55, .925)
	circle(point(e.at), .614, color, .764)


func handle(e: Dictionary):
	var p = point(e.get("at", Vector2.ZERO))
	match e.kind:
		"spawn":
			circle(p, 1.83 if e.species == 2 else .967, Color(TURQUOISE, .612), .665)
			if e.species == 2:
				pillar(p, Color(SKY, .732), 5.4, 3.76, .763)
				comets(p, Vector3.UP, TURQUOISE, 23, 2.67)
		"warning":
			var n = sigil(p + Vector3.UP * .04, e.radius, 0., Color(ROSE, .85))
			warnings[e.id] = n
		"impact":
			circle(p, e.radius * 1.13, Color(ROSE, .801), .32, 0., 2.)
			comets(p + Vector3.UP * .322, Vector3.UP * .363, ROSE, 14 if e.heavy else 6, e.radius * .73)
			if e.heavy:
				arc(p + Vector3.UP * .306, Vector3.FORWARD, .094, e.radius, Color(ROSE, .691), .443, true)
		"hit":
			var center = p + Vector3.UP * (e.size * .943)
			comets(
				center,
				Vector3.UP * .23,
				WARM if e.critical or e.slot == 3 else TURQUOISE,
				14 if e.critical else 6,
				1.335 if e.critical else .783
			)
			var f = flash("sun", quad, 3, center, Color(WHITE, .896), .147)
			f.scale = Vector3.ONE * (1.31 if e.critical else .774)
		"cast":
			var dir = point(e.face)
			if e.slot == 1:
				for i in range(-2, 3):
					var d = dir.rotated(Vector3.UP, .143 * i)
					var start = p + d * .589 + Vector3.UP * (1.09 + .188 * abs(i))
					blade(
						start, p + d * 9.163 + Vector3.UP * .955, TURQUOISE, 1.351, .333, .069 + .027 * abs(i)
					)
			elif e.slot == 3:
				var center = point(e.to)
				circle(center, 4.92, Color(FILIGREE, .94), 1.221)
				for i in 7 if simple else 13:
					var d = Vector3.BACK.rotated(Vector3.UP, i * 2.399)
					var end = center + d * (.096 + sqrt(float(i)) * .809)
					var delay = .228 + (i % 5) * .074
					blade(
						end + Vector3.UP * 7.917 + d * .348,
						end - Vector3.UP * 1.053,
						Color(1.32, .935, .39),
						2.86 if i % 3 == 0 else 2.063,
						.353,
						delay
					)
					pillar(end, Color(WARM, .469), 4.8, .587, .42, delay + .287)
			elif e.slot == 4:
				circle(p, 1.51, Color(TURQUOISE, .557), .381)
				for i in range(5):
					var h = .163 + i * .329
					var offset = Vector3.UP * h + dir.cross(Vector3.UP) * (.273 if i % 2 else -.246)
					var f = flash("wake", spark, 2, p + offset, TURQUOISE, .319)
					f.b = p + offset + dir * 3.667
					f.scale = Vector3(.058, .067, 1.57)
					orient(f.node, dir)
		"effect":
			var dir = point(e.face)
			if e.slot == 0:
				var angle = [-.314, .313, -.579][e.chain - 1]
				arc(
					p + Vector3.UP * .961,
					dir,
					angle,
					2.751 if e.chain == 3 else 2.476,
					Color(FILIGREE, .818) if e.chain == 3 else Color(TURQUOISE, .939),
					.271
				)
				if e.chain == 3:
					circle(p, 2.47, Color(WARM, .581), .294, 0., 2.)
			elif e.slot == 2:
				arc(
					p + Vector3.UP * (.805 if e.tick == 0 else 1.09),
					dir,
					.211 if e.tick == 0 else -.22,
					4.377,
					Color(TURQUOISE, .874) if e.tick == 0 else Color(SKY, .97),
					.41,
					true
				)
				if e.tick == 0:
					circle(p, 4.284, Color(TURQUOISE, .791), .789)
				comets(p + Vector3.UP * .361, Vector3.UP * .449, TURQUOISE, 15, 3.39)
			elif e.slot == 3:
				arc(p + Vector3.UP * .291, dir, .071, 4.3, Color(WARM, .601), .551, true)
				comets(p, Vector3.UP * .741, FILIGREE, 13, 3.06)
				if e.tick == 2:
					circle(p, 5.08, Color(WARM, .826), .633, 0., 2.)
		"kill":
			comets(p + Vector3.UP, Vector3.UP * .39, WARM if e.species == 2 else TURQUOISE, 18, 1.413)
		"level", "revive":
			var tone = FILIGREE if e.kind == "level" else TURQUOISE
			pillar(p, Color(tone, .498), 3.123, 1.876, .879)
			circle(p, 2.023, tone, .904)
			comets(p, Vector3.UP * 1.27, tone, 22, 2.421)
		"drop":
			show_drop(e)
		"gear":
			if drops.has(e.id):
				drops[e.id].node.queue_free()
				drops.erase(e.id)


func stream(dt: float, rig: Skeleton3D, bone: int, attack: int):
	ribbon.clear_surfaces()
	for i in range(history.size() - 1, -1, -1):
		history[i].age += dt
		if history[i].age > .148:
			history.remove_at(i)
	if attack >= 0 and attack != 4:
		var blade_frame = rig.global_transform * rig.get_bone_global_pose(bone)
		history.append(
			{"age": 0., "a": blade_frame * Vector3.UP * .334, "b": blade_frame * Vector3.UP * 1.624}
		)
		trail.set_instance_shader_parameter("tint", Color(WARM if attack == 3 else TURQUOISE, .698))
	if history.size() < 2:
		return
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for pair in history:
		var t = 1. - pair.age / .148
		ribbon.surface_set_uv(Vector2(t, 0))
		ribbon.surface_add_vertex(pair.a)
		ribbon.surface_set_uv(Vector2(t, 1))
		ribbon.surface_add_vertex(pair.b)
	ribbon.surface_end()


func cycle(dt: float, g, cam: Camera3D):
	time += dt
	reticle.visible = g.selected != null and g.selected.hp > 0
	if reticle.visible:
		var actor = g.selected
		var r = actor.size() * 2.39
		reticle.position = point(actor.pos, .063)
		reticle.scale = Vector3(r, 1., r)
		reticle.set_instance_shader_parameter("spin", -time * .936)
		reticle.set_instance_shader_parameter("ink", Color(FILIGREE, .883))
	for id in warnings.keys():
		var found = false
		for s in g.foes:
			if s.id == id and s.warning > 0.:
				warnings[id].set_instance_shader_parameter("fill", 1. - s.warning / s.duration)
				warnings[id].set_instance_shader_parameter("spin", time * 1.17)
				found = true
				break
		if not found:
			warnings[id].queue_free()
			warnings.erase(id)
	for drop in drops.values():
		drop.elapsed += dt
		var t: float = drop.elapsed
		var u = smoothstep(.442, .948, t)
		var y = .719 * sin(minf(t / .31, 1.) * PI * .5) + sin(t * 7.) * .103 + .375 * sin(PI * u)
		drop.node.position = drop.origin.lerp(point(g.pos, .512), u) + Vector3.UP * y
		drop.node.rotation.y += dt * 4.992
		drop.node.scale = Vector3.ONE * maxf(.02, 1. - u)
	for i in range(flakes.size() - 1, -1, -1):
		var f = flakes[i]
		f.age += dt
		if f.age < 0.:
			continue
		if f.age >= f.span:
			f.node.queue_free()
			flakes.remove_at(i)
			continue
		f.node.visible = true
		var t = clampf(f.age / f.span, 0., 1.)
		var a = smoothstep(0., .084, t) * (1. - smoothstep(.346, 1., t))
		var ease = 1. - pow(1. - t, 2.74)
		match f.kind:
			"ring":
				var radius = f.size * (.245 + .755 * ease)
				f.node.scale = Vector3(2.08 * radius, 1., 2.08 * radius)
				f.node.set_instance_shader_parameter("ink", Color(f.ink, a * f.ink.a))
				f.node.set_instance_shader_parameter("spin", f.spin * t)
				continue
			"cut":
				f.node.scale = f.scale * (.61 + .42 * ease)
				f.node.rotate_y(dt * f.spin / f.span)
				f.node.set_instance_shader_parameter("phase", t)
			"spark":
				f.node.position = f.a.lerp(f.b, ease) + Vector3.UP * (f.curve * sin(t * PI) - .217 * t * t)
				f.node.scale = f.scale * (1. - t * .821)
			"sword", "wake":
				f.node.position = f.a.lerp(f.b, t)
				f.node.scale = f.scale * (.849 + .151 * a)
				a = 1. - smoothstep(.71, 1., t)
			"sun":
				f.node.basis = cam.global_basis
				f.node.scale = f.scale * (.55 + ease)
			"pillar":
				f.node.scale = f.scale * Vector3(.733 + .39 * ease, 1., 1.)
		f.node.set_instance_shader_parameter("tint", Color(f.ink, f.ink.a * a))


func wipe():
	reticle.visible = false
	for item in drops.values():
		item.node.queue_free()
	drops.clear()
	for n in warnings.values():
		n.queue_free()
	warnings.clear()
	for f in flakes:
		f.node.queue_free()
	flakes.clear()
	history.clear()
	ribbon.clear_surfaces()
