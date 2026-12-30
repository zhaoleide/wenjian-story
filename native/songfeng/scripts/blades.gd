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
const GRADES = preload("res://scripts/wardrobe.gd").GLEAM

const Decree = preload("res://scripts/decree.gd")
const Tempest = preload("res://scripts/tempest.gd")
var tempest = Tempest.new()
var constellation = preload("res://scripts/constellation.gd").new()
var school = preload("res://scripts/manifest.gd").new()
var extras = preload("res://scripts/offerings.gd").new()
var rng = RandomNumberGenerator.new()
var trace = shader(TRACE)
var emblem = shader(EMBLEM)
var shade = shader(CONTACT)
var charge = shader(preload("res://shaders/charge.gdshader"))
var plane: PlaneMesh
var warning_grid: Array
var quad: QuadMesh
var crescent: ArrayMesh
var wheel: ArrayMesh
var arts = preload("res://scripts/swordplay.gd").new()
var spark: ArrayMesh
var crystal: PrismMesh
var trail: MeshInstance3D
var corona: MeshInstance3D
var ribbon: ImmediateMesh
var district = 0
const Atlas = preload("res://scripts/atlas.gd")
var history = []
var blade_length = 1.619
var weapon: Mesh
var previous_slot = -1
const LIFETIME = .183
const SAMPLE_LIMIT = 32
var warnings = {}
var drops = {}
var flakes: Array[Flash] = []
var reticle: MeshInstance3D
var petals = []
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
	var grid = PlaneMesh.new()
	grid.size = Vector2.ONE
	grid.subdivide_width = 9
	grid.subdivide_depth = 9
	warning_grid = grid.get_mesh_arrays()
	quad = QuadMesh.new()
	quad.size = Vector2.ONE
	crescent = sweep_mesh(3.514, 32, 1.4)
	wheel = sweep_mesh(6.199, 64, .694)
	add_child(arts)
	extras.ready(self)
	spark = ray_mesh()
	add_child(school)
	school.prepare(self)
	crystal = PrismMesh.new()
	crystal.size = Vector3(.193, .361, .195)
	add_child(constellation)
	constellation.prepare(self)
	reticle = sigil(Vector3.ZERO, 1., 2., TURQUOISE)
	reticle.visible = false
	for i in 3:
		var petal = object(self, arts.stream, arts.silk)
		petal.set_instance_shader_parameter("stroke", .0)
		petal.set_instance_shader_parameter("progress", .373)
		petal.visible = false
		petals.append(petal)
	ribbon = ImmediateMesh.new()
	corona = object(self, tempest.storm.helix, shader(preload("res://shaders/live_edge.gdshader")))
	corona.visible = false
	trail = object(self, ribbon, arts.silk)
	trail.set_instance_shader_parameter("stroke", 1.)
	trail.set_instance_shader_parameter("dye", Color(TURQUOISE, .714))


func point(p: Vector2, h: float = .0) -> Vector3:
	return Vector3(p.x, h + Atlas.level(district, p), p.y)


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


func warning_surface(stamp: MeshInstance3D, center_height: float) -> ArrayMesh:
	# Fit once at spawn. The shader still counts down in the original UV
	# space, so the outer edge keeps the gameplay radius on a slope.
	var arrays = warning_grid.duplicate()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		var p = stamp.transform * vertices[i]
		vertices[i].y = Atlas.level(district, Vector2(p.x, p.z)) - center_height
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func orient(n: Node3D, direction: Vector3):
	if direction.length_squared() < .0001:
		return
	var up = Vector3.FORWARD if absf(direction.normalized().y) > .982 else Vector3.UP
	n.basis = Basis.looking_at(direction, up, true)


func flash(
	type: String, shape: Mesh, style: int, p: Vector3, tone: Color, span: float, delay = 0.
) -> Flash:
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
	p: Vector3,
	dir: Vector3,
	angle: float,
	radius: float,
	color: Color,
	span: float,
	full = false,
	delay = 0.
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
	# Payment can happen in the same tick as the drop at a dungeon exit.
	# Give the visible reward its own clock even when the bag is settled.
	var trophy = e.get("trophy", false)
	var span = 1.78 if trophy else 1.25 if e.rank >= 3 else .958
	drops[e.id] = {
		"node": node,
		"origin": node.position,
		"elapsed": .0,
		"span": span,
		"paid": false,
		"trophy": trophy,
		"rank": e.rank,
		"family": e.family,
		"slot": e.slot
	}
	pillar(point(e.at), Color(color, .789), 3.96 if trophy else 2.32, .817 if trophy else .55, span * .927)
	circle(point(e.at), 1.31 if trophy else .614, color, span * .879)
	school.loot(self, node, e, span)
	if e.rank >= 3:
		extras.rare_drop(self, point(e.at), e, span)
	if trophy or e.rank >= 3:
		arts.flecks(node.position, color, 1., 1.82, 2.55, .905, span * .836, .085)
		circle(point(e.at), .837, FILIGREE, span * .69, .178, 2.)


func clear_storm():
	corona.visible = false
	for i in range(arts.active.size() - 1, -1, -1):
		if arts.active[i].what in ["circle", "current"] or arts.active[i].what in tempest.storm.FORMS:
			arts.retire(i)


func handle(e: Dictionary):
	arts.simple = simple
	var p = point(e.get("at", Vector2.ZERO))
	match e.kind:
		"mirror_ready", "mirror_enter", "mirror_cast", "mirror_turn", "lineage", "innate":
			arts.meridian.emit(self, e, p)
		"proc", "rune", "sunder", "fury", "stun", "land":
			extras.handle(self, p, e)
		"descent", "fall", "veil", "unseal", "omen", "stormbreak", "pursuit", "sigil", "aura", "aurahit":
			constellation.handle(self, e, p)
		"manifest", "manifest_hit":
			school.handle(self, e)
		"down", "verdict", "round":
			school.wipe()
			clear_storm()
		"spawn":
			circle(p, 1.83 if e.species == 2 else .967, Color(TURQUOISE, .612), .665)
			if e.species == 2:
				pillar(p, Color(SKY, .732), 5.4, 3.76, .763)
				comets(p, Vector3.UP, TURQUOISE, 23, 2.67)
		"warning":
			var n = sigil(p + Vector3.UP * .04, e.radius, 0., Color(ROSE, .85))
			if district in Atlas.FIELDS:
				n.mesh = warning_surface(n, p.y)
			warnings[e.id] = n
		"impact":
			circle(p, e.radius * 1.13, Color(ROSE, .801), .32, 0., 2.)
			comets(p + Vector3.UP * .322, Vector3.UP * .363, ROSE, 14 if e.heavy else 6, e.radius * .73)
			if e.heavy:
				arts.impacts.quake(arts, district, p, e.radius, ROSE)
				arc(p + Vector3.UP * .306, Vector3.FORWARD, .094, e.radius, Color(ROSE, .691), .443, true)
				if district == 0:
					arts.rupture(p, 0, e.radius)
		"first", "cache", "reaction", "remedy":
			arts.Omens.blessing(arts, e, p)
		"rupture":
			if Atlas.celestial(e.zone):
				Decree.emit(self, e, p)
			else:
				arts.rupture(p, e.zone, e.radius)
		"sky_letter":
			circle(p, 2.39, FILIGREE, .965)
			arts.flecks(p, TURQUOISE, 2., 1.89, 2.619, 1., 1.16)
		"sky_chase", "sky_invoke", "sky_bind", "sky_repel", "loft", "sky_seal":
			Decree.emit(self, e, p)
		"hit":
			var where = p + Vector3.UP * e.height
			arts.impacts.contact(arts, e, where)
			if e.get("discharge", false):
				tempest.explode(arts, where, Tempest.tint(e))
		"cast":
			var dir = Vector3(e.face.x, .0, e.face.y)
			var goal = point(e.get("to", e.at))
			if e.slot >= 9:
				corona.set_instance_shader_parameter("dye", tempest.tint(e))
				tempest.begin(self, e, p, dir, goal)
			else:
				arts.cast(e, p, dir, goal)
		"effect":
			var heading = Vector3(e.face.x, 0., e.face.y)
			if e.slot >= 9:
				tempest.strike(self, e, p, heading)
			else:
				arts.strike(e, p, heading)
				arts.impacts.landing(arts, e, district, p, heading)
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
				drops[e.id].paid = true


func equip(item: MeshInstance3D, rest: Transform3D):
	if weapon == item.mesh:
		return
	# The tip lies along local +Y. Project the actual bound, excluding the tassel.
	weapon = item.mesh
	blade_length = (rest.affine_inverse() * item.transform * weapon.get_aabb()).end.y
	history.clear()
	ribbon.clear_surfaces()


func edge(a: Vector3, b: Vector3, t: float):
	ribbon.surface_set_uv(Vector2(t, .0))
	ribbon.surface_add_vertex(a.lerp(b, .58 * (1. - smoothstep(.03, .91, t))))
	ribbon.surface_set_uv(Vector2(t, 1.))
	ribbon.surface_add_vertex(b)


func stream(dt: float, rig: Skeleton3D, bone: int, attack: int, phase = .0):
	if dt <= .0:
		return
	if ribbon.get_surface_count():
		ribbon.clear_surfaces()
	for i in range(history.size() - 1, -1, -1):
		history[i].age += dt
		if history[i].age > LIFETIME:
			history.remove_at(i)
	corona.visible = attack >= 9
	if attack >= 0 and attack != 4:
		var hand = global_transform.affine_inverse() * rig.global_transform * rig.get_bone_global_pose(bone)
		var a = hand * (Vector3.UP * .273)
		var b = hand * (Vector3.UP * blade_length)
		if corona.visible:
			var span = a.distance_to(b)
			var axis = Basis.looking_at(b - a, hand.basis.z, true)
			corona.transform = Transform3D(axis.scaled_local(Vector3(.849, .849, span)), a)
			corona.set_instance_shader_parameter("phase", phase)
		if attack == 10:
			# Attach after the animation has been posed for this frame.
			for link in arts.active:
				if link.spin == 1. and link.age < .128:
					if link.what == "current":
						Tempest.align(link, b)
					elif link.what == "pulse_link":
						tempest.storm.fit(link, b, false)
		if previous_slot != attack or (history.size() and history.back().a.distance_to(a) > 1.494):
			history.clear()
		if history.size() >= SAMPLE_LIMIT:
			history.pop_front()
		history.append({"age": .0, "a": a, "b": b})
		var colour = [
			arts.blade_colour,
			arts.MINT,
			arts.GLASS,
			arts.GOLD,
			arts.MINT,
			arts.FERN,
			arts.FIRE,
			arts.ORCHID,
			arts.GOLD,
			arts.GLASS,
			arts.MINT,
			arts.FROST,
			arts.ORCHID,
			arts.IVORY
		][attack]
		trail.set_instance_shader_parameter("dye", Color(colour, .887))
	previous_slot = attack
	if history.size() < 2:
		return
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in history.size() - 1:
		var v = history[i]
		var w = history[i + 1]
		var span = v.b.distance_to(w.b)
		var sections = clampi(ceili(span / .127), 1 if simple else 2, 3 if simple else 9)
		var before = history[maxi(0, i - 1)]
		var after = history[mini(i + 2, history.size() - 1)]
		for j in sections:
			var f = float(j) / sections
			var root0 = v.a.cubic_interpolate(w.a, before.a, after.a, f)
			var tip = v.b.cubic_interpolate(w.b, before.b, after.b, f)
			var delta = tip - root0
			# The between-frame edge cannot stretch away from the moving hilt.
			var reach = lerpf(v.b.distance_to(v.a), w.b.distance_to(w.a), f)
			edge(root0, root0 + delta.normalized() * reach, 1. - lerpf(v.age, w.age, f) / LIFETIME)
	var latest = history.back()
	edge(latest.a, latest.b, 1. - latest.age / LIFETIME)
	ribbon.surface_end()


func cycle(dt: float, g, cam: Camera3D):
	time += dt
	arts.advance(dt, cam)
	extras.step(self, g)
	school.step(self, dt, g)
	constellation.step(self, g)
	for i in petals.size():
		var petal = petals[i]
		petal.visible = g.shield > 0
		if petal.visible:
			var angle = time * 2.469 + i * TAU / 3.
			var tilt = Basis(Vector3.UP, angle) * Basis(Vector3.BACK, .241)
			petal.basis = tilt.scaled_local(Vector3.ONE * (1.082 + .063 * sin(time * 4.38)))
			petal.position = point(g.pos, .905 + .392 * sin(angle))
			petal.set_instance_shader_parameter(
				"dye", Color(arts.FERN, .461 * smoothstep(.0, .471, g.protected_for))
			)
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
		for s in g.hazards if id < 0 else g.foes:
			if s.id == id and s.warning > 0.:
				warnings[id].set_instance_shader_parameter("fill", 1. - s.warning / s.duration)
				warnings[id].set_instance_shader_parameter("spin", time * 1.17)
				found = true
				break
		if not found:
			warnings[id].queue_free()
			warnings.erase(id)
	for id in drops.keys():
		var drop = drops[id]
		drop.elapsed += dt
		var t: float = drop.elapsed
		if (drop.paid and t >= drop.span) or t > 2.4:
			drop.node.queue_free()
			drops.erase(id)
			continue
		var u = smoothstep(drop.span * .509, drop.span, t)
		var y = .719 * sin(minf(t / .31, 1.) * PI * .5) + sin(t * 7.) * .103 + .375 * sin(PI * u)
		drop.node.position = drop.origin.lerp(point(g.pos, .512), u) + Vector3.UP * y
		drop.node.rotation.y += dt * 4.992
		drop.node.scale = Vector3.ONE * maxf(.02, 1. - u) * (1.393 if drop.trophy else 1.)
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
			"crown":
				f.node.rotation.y += dt * 4.47 * f.spin
				f.node.position.y = f.a.y + 1.74 * t * t
				f.node.scale = f.scale * (.654 + .573 * ease)
				f.node.set_instance_shader_parameter("beat", t * 3.)
			"pillar":
				f.node.scale = f.scale * Vector3(.733 + .39 * ease, 1., 1.)
		f.node.set_instance_shader_parameter("tint", Color(f.ink, f.ink.a * a))


func wipe():
	constellation.wipe()
	corona.visible = false
	arts.wipe()
	extras.wipe()
	school.wipe()
	for petal in petals:
		petal.visible = false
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
