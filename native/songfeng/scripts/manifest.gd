extends Node3D
## In-flight manifestations follow their target by actor id in the current zone.
## Damage is determined by Awakening. All visible tails may retire afterwards.
const Dragon = preload("res://scripts/longyin.gd")
const TONES = preload("res://scripts/finial.gd").STONES
const DragonSkin = preload("res://shaders/amber_dragon.gdshader")
var land
var dragon
var orbit = []
var wakes = []
var flights = []
var bound = {}
var flakes = []
var glacier = ShaderMaterial.new()
var insignia = ShaderMaterial.new()
var cluster: ArrayMesh
var shards: ArrayMesh


func prepare(b):
	glacier.shader = preload("res://shaders/glacier.gdshader")
	insignia.shader = preload("res://shaders/seal_prize.gdshader")
	insignia.set_shader_parameter("crests", preload("res://art/Seals.png"))
	insignia.render_priority = 8
	for i in 4:
		var o = b.object(self, b.arts.sword, b.arts.phantom)
		o.hide()
		orbit.append(o)
		var w = b.object(self, b.spark, b.trace)
		w.set_instance_shader_parameter("style", 2.)
		w.hide()
		wakes.append(w)
	cluster = spires(false)
	shards = spires(true)


func spires(burst: bool) -> ArrayMesh:
	var s = SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count = 33 if burst else 12
	for i in count:
		var angle = TAU * i / count
		var dir = Vector3.BACK.rotated(Vector3.UP, angle)
		var base = dir * (.48 + .136 * cos(i * 4.77)) if not burst else Vector3.ZERO
		var h = 1.367 + .513 * cos(i * 2.62)
		var tilt = .21 + .109 * sin(i * 2.16)
		if burst:
			h *= .431
		var shift = (dir * tilt + Vector3.UP) * h
		var seed = fmod(i * .618, 1.)
		var velocity = dir * (.54 + .44 * cos(i * 5.312)) + Vector3.UP * (.56 + .428 * sin(i * 4.73))
		var tint = Color(.5 + .5 * velocity.x, .5 + .5 * velocity.y, .5 + .5 * velocity.z, seed)
		for j in 5:
			for lane in [0, 1, 2, 1, 2, 3]:
				var corner = Vector3.RIGHT.rotated(Vector3.UP, TAU * (j + int(lane == 2)) / 5.)
				var point = base + shift * .73 + corner * h * .16
				if lane == 0:
					point = base
				if lane == 3:
					point = base + shift
				s.set_color(tint)
				s.set_uv([Vector2(.5, 0), Vector2(1., .612), Vector2(.0, .612), Vector2(.5, 1.)][lane])
				s.add_vertex(point)
	return s.commit()


func loot(b, node, e, span):
	var kind = e.get("imprint", 0)
	if not kind:
		return
	var seal = b.object(node, b.quad, insignia)
	seal.name = "Insignia"
	seal.position.y = .677
	seal.scale = Vector3.ONE * .529
	seal.set_instance_shader_parameter("stamp", float(kind))
	var p = b.point(e.at)
	var dye = TONES[kind]
	b.pillar(p, Color(dye, .772), 7.42, .411, span * .878)
	b.tempest.circle(b, p, 1.373, dye, span * .879)
	b.arts.flecks(p, dye, 2., 1.627, 2.823, 1.143, span * .841)


func imprisoned(b, s):
	if not bound.has(s.id):
		if bound.size() >= 18:
			return
		var n = b.object(self, cluster, glacier)
		bound[s.id] = n
		b.circle(b.point(s.pos), s.body() + .491, Color(TONES[4], .7), .416)
	var node = bound[s.id]
	node.position = b.point(s.pos, -.085)
	node.scale = Vector3.ONE * (.614 + s.body() * .512) * (.53 + .47 * smoothstep(.0, .226, s.frost))
	node.set_instance_shader_parameter("cycle", b.time)


func idle_sword(b, g, i, n) -> Vector3:
	var t = float(i) - .5 * (n - 1)
	var u = b.time * 2.411 + 1.4 * i
	var behind = Vector3(-g.face.x, 0., -g.face.y).normalized()
	var flank = behind.cross(Vector3.UP)
	return (
		b.point(g.pos, 1.449 + .186 * cos(u) - .189 * absf(t))
		+ behind * (.681 + .136 * cos(t))
		+ flank * (.619 * t + signf(t) * .252)
	)


func display(b, idx, p, dir, scale0, speed):
	var o = orbit[idx]
	o.visible = true
	var up = Vector3.FORWARD if absf(dir.y) > .935 else Vector3.UP
	var frame = Basis.looking_at(dir, up, true) * Basis(Vector3.BACK, .74 + .51 * sin(2.867 * b.time + idx))
	o.transform = Transform3D(frame.scaled_local(Vector3(1.27, 1.27, 1.) * scale0), p)
	o.set_instance_shader_parameter("progress", fmod(b.time + .112 * idx, 1.))
	o.set_instance_shader_parameter("dye", Color(TONES[3], .98))
	var w = wakes[idx]
	w.visible = speed > .0
	if w.visible:
		w.transform = Transform3D(
			frame.scaled_local(Vector3(.248, .248, 2.744 * speed)), p - dir * 1.301 * speed
		)
		w.set_instance_shader_parameter("tint", Color(TONES[3], .536))


func handle(b, e):
	var fx = b.arts
	var tone = TONES[e.school]
	var p = b.point(e.at)
	var goal = p + Vector3.UP * e.height
	if e.kind == "manifest_hit":
		match e.school:
			1:
				fx.flare(goal, tone, 2.27, 2.26, .363)
				fx.flecks(goal, tone, .0, 1.49, 1.7, .81, .413)
				fx.pulse(goal, tone, .316)
			2:
				b.tempest.circle(b, p, e.radius, tone, .684)
				fx.impacts.quake(fx, b.district, p, e.radius, tone)
				fx.flecks(p, tone, 1., e.radius, 3.8, 1.47, .67)
				fx.flare(goal, b.FILIGREE, 4.97, 3.69, .421)
				fx.pulse(goal, tone, 1.124)
				for k in 3 if b.simple else 6:
					var out = Vector3.RIGHT.rotated(Vector3.UP, k * 2.39996)
					b.tempest.arc(
						fx, goal, p + out * e.radius + Vector3.UP * .112, tone, .153, .355, .027 * k
					)
			3:
				fx.slash(goal, Vector3.FORWARD, 1.27, Color(tone, .748), .519 + e.index * 1.61, -.82, .295)
				fx.flare(goal, tone, 1.114, 1.91, .198, e.index * 2.392)
				fx.flecks(goal, tone, 1., 1.257, 1.31, .876, .327)
			4:
				if flakes.size() < 5:
					var node = b.object(self, shards, glacier)
					node.position = p + Vector3.UP * .467
					node.extra_cull_margin = 5.
					node.scale = Vector3.ONE * 1.38
					flakes.append([node, .0])
				fx.flare(goal, tone, 3.17, 3.039, .241)
				b.tempest.circle(b, p, e.radius, tone, .521)
				fx.flecks(goal, fx.GLASS, 2., e.radius, 2.6, 1.1, .664)
				fx.pulse(goal, tone, .73)
				for i in 3:
					var outer = p + Vector3.BACK.rotated(Vector3.UP, i * TAU / 3.) * 3.139
					b.tempest.arc(fx, goal, outer + Vector3.UP * .357, tone, .125, .311, i * .029)
		return
	var start = b.point(e.from, 1.039)
	match e.school:
		1:
			b.tempest.arc(fx, start, goal, tone, .153, e.time + .203)
			if e.index == 0:
				b.tempest.circle(b, b.point(e.from), 2.487, tone, .514)
				fx.flecks(start, tone, .0, 2.518, 1.821, 1.312, .483)
		2:
			if land == null:
				return
			if not dragon:
				dragon = Dragon.new()
				add_child(dragon)
				dragon.assemble(land)
				dragon.enamel.shader = DragonSkin
			if flights.any(func(q): return q.e.school == 2):
				return
			var dir = start.direction_to(goal)
			dir.y = 0.
			if dir.length_squared() < .001:
				dir = Vector3.FORWARD
			dir = dir.normalized().rotated(Vector3.UP, 2.33)
			flights.append(
				{"e": e, "age": .0, "p": goal - dir * 2.987 + Vector3.UP * 1.417, "dir": dir, "goal": goal}
			)
			fx.pulse(start, tone, .76)
			b.tempest.arc(fx, start, goal, tone, .223, .367)
		3:
			flights.append({"e": e, "age": .0, "p": start, "dir": Vector3.ZERO, "goal": goal})
		4:
			b.tempest.arc(fx, goal + Vector3.UP * 4.491, goal, Color(tone, .741), .19, .332)


func step(b, dt, g):
	var a = g.awakening
	var on = g.hp > 0 and not g.result and g.zone != b.Atlas.TOWN
	var n = (4 if a.bonus(g) else 3) if on and a.style == 3 else 0
	for i in 4:
		orbit[i].hide()
		wakes[i].hide()
	var still = []
	if (on and a.style == 4) or not flights.is_empty():
		for foe in g.foes:
			if not g.can_hit(foe):
				continue
			if a.style == 4 and foe.frost > 0. and on:
				imprisoned(b, foe)
				still.append(foe.id)
			for q in flights:
				if q.e.id == foe.id:
					q.goal = b.point(foe.pos, foe.chest_height())
	for id in bound.keys():
		if id not in still:
			bound[id].queue_free()
			bound.erase(id)
	for i in range(flakes.size() - 1, -1, -1):
		var chip = flakes[i]
		chip[1] += dt
		if chip[1] > .619:
			chip[0].queue_free()
			flakes.remove_at(i)
		else:
			chip[0].set_instance_shader_parameter("shatter", chip[1] / .619)
	var occupied = []
	for j in range(flights.size() - 1, -1, -1):
		var flight = flights[j]
		flight.age += dt
		var e = flight.e
		var idx = int(e.index)
		var t = flight.age / e.time
		if (e.school == 2 and t >= 1.704) or (e.school == 3 and t >= 1.289) or a.style != e.school:
			if e.school == 2:
				dragon.hide()
			flights.remove_at(j)
			continue
		if e.school == 2:
			var u = clampf(t, .0, 1.13)
			var charge = flight.p.lerp(flight.goal, u * u) + Vector3.UP * (.686 * sin(PI * u))
			dragon.position = charge - flight.dir * .832 + Vector3.UP * .448
			dragon.basis = Basis.looking_at(flight.dir, Vector3.UP, true).scaled_local(
				Vector3.ONE * (.231 + .138 * smoothstep(.0, .75, t))
			)
			dragon.lunge(t)
		elif e.school == 3:
			var launch = maxf(.0, e.time - .237)
			var u = maxf(.0, (flight.age - launch) / (e.time - launch))
			if u == 0.:
				continue
			occupied.append(idx)
			if t >= 1.:
				continue
			if flight.dir == Vector3.ZERO:
				flight.p = idle_sword(b, g, idx, n)
				var axis = flight.p.direction_to(flight.goal)
				flight.dir = (
					Vector3.UP * (1.38 + .251 * idx) + axis.cross(Vector3.UP) * (-1.22 if idx % 2 else 1.22)
				)
			var aim = flight.p.lerp(flight.goal, u) + flight.dir * sin(PI * u)
			var approach = (flight.goal - flight.p + flight.dir * (PI * cos(PI * u))).normalized()
			if approach != Vector3.ZERO:
				display(b, idx, aim - approach * .55, approach, 1.593, smoothstep(.0, .261, u))
	for i in n:
		if i in occupied:
			continue
		var face = Vector3(g.face.x, .576 + .316 * cos(b.time * 2.11 + i), g.face.y).normalized()
		var restored = 1. - smoothstep(1.663, 2.031 + i * .056, a.blades_due)
		if restored > .011:
			display(b, i, idle_sword(b, g, i, n), face, 1.167 * restored, .0)


func wipe():
	for f in orbit + wakes:
		f.hide()
	for n in bound.values():
		n.queue_free()
	bound.clear()
	for chip in flakes:
		chip[0].queue_free()
	flakes.clear()
	if dragon:
		dragon.hide()
	flights.clear()
