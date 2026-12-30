extends Node3D
## The telegraph on the ground stays red. Coloured rims and live strands
## identify the casting guardian and the surviving sources of its shield.
const Hunts = preload("res://scripts/hunts.gd")
const SCREEN = preload("res://shaders/starward.gdshader")
var ward
var charm
var jewel
var lines = []
var linked = 0
var clasp = []
var last = -1


func prepare(b):
	var mat = b.shader(SCREEN)
	var drum = CylinderMesh.new()
	drum.height = 1.
	drum.top_radius = 1.
	drum.bottom_radius = 1.
	drum.cap_bottom = false
	drum.cap_top = false
	drum.radial_segments = 64
	drum.rings = 1
	ward = b.object(self, drum, mat)
	ward.visible = false
	var chain = CylinderMesh.new()
	chain.height = 1.
	chain.top_radius = .044
	chain.bottom_radius = .044
	chain.cap_bottom = false
	chain.cap_top = false
	chain.radial_segments = 6
	chain.rings = 18
	for j in 3:
		var n = b.object(self, chain, mat)
		n.set_instance_shader_parameter("strand", 1.)
		n.visible = false
		lines.append(n)
	charm = Node3D.new()
	add_child(charm)
	charm.hide()
	var link = TorusMesh.new()
	link.inner_radius = .128
	link.outer_radius = .145
	link.rings = 24
	link.ring_segments = 6
	for i in 2:
		var band = b.object(charm, link, b.trace)
		band.rotation = Vector3(PI * .5, .38 if i else -.38, .0)
		band.scale = Vector3(1., 1., .83 if i else 1.14)
		band.set_instance_shader_parameter("style", 5.)
		band.set_instance_shader_parameter("tint", b.FILIGREE)
		var gem = b.object(charm, b.crystal, b.trace)
		gem.rotation.z = i * PI
		gem.scale = Vector3(.443, .312, .443)
		gem.position.y = .056 if not i else -.056
		gem.set_instance_shader_parameter("style", 5.)
		clasp.append(gem)
	jewel = b.object(charm, b.quad, b.trace)
	jewel.scale = Vector3.ONE * .47
	jewel.set_instance_shader_parameter("style", 3.)


func step(b, g):
	var k = g.hunts.equipped
	charm.visible = k >= 0 and g.hp > 0
	if charm.visible:
		var t = b.time
		var right = Vector2(-g.face.y, g.face.x)
		var pos = b.point(g.pos, 1.49 + .073 * sin(t * 2.4))
		charm.position = pos + Vector3(right.x, .0, right.y) * .61 - Vector3(g.face.x, .0, g.face.y) * .23
		charm.rotation = Vector3(
			.16 * cos(t), atan2(g.face.x, g.face.y) + .57 * sin(t * 1.767), .14 * sin(t)
		)
		if k != last:
			var tint = Hunts.TONES[k]
			for n in clasp:
				n.set_instance_shader_parameter("tint", tint)
			jewel.set_instance_shader_parameter("tint", Color(tint, .749))
			last = k
	linked = 0
	var s = g.boss
	ward.visible = s != null and s.guardian >= 0 and s.hp > 0 and (s.warning > .0 or s.veiled)
	if ward.visible:
		var tint = Hunts.TONES[s.guardian]
		var center = b.point(s.pos)
		var r = s.body() + 1.23
		var height = 3.817 if s.veiled else 1.646
		ward.position = center + Vector3.UP * height * .5
		ward.scale = Vector3(r, height, r)
		ward.set_instance_shader_parameter("dye", tint)
		ward.set_instance_shader_parameter("clock", b.time)
		ward.set_instance_shader_parameter("charge", 1. if s.veiled else 1. - s.warning / s.duration)
		if s.veiled:
			var p = center + Vector3.UP * 2.4
			for minion in g.foes:
				if minion == s or minion.hp <= 0 or linked >= lines.size():
					continue
				var q = b.point(minion.pos, minion.chest_height())
				if q.distance_squared_to(p) < .01:
					continue
				var n = lines[linked]
				var d = q - p
				n.visible = true
				n.transform = Transform3D(
					Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1., d.length(), 1.)),
					p.lerp(q, .5)
				)
				n.set_instance_shader_parameter("dye", tint)
				n.set_instance_shader_parameter("clock", b.time)
				linked += 1
	for j in range(linked, lines.size()):
		lines[j].hide()


func handle(b, e, p):
	var k = e.index
	var c = Hunts.TONES[k]
	var fx = b.arts
	match e.kind:
		"descent", "fall", "unseal", "veil":
			var high = e.kind in ["descent", "veil"]
			fx.flecks(p, c, .0, 3.91, 3.51, 1.256, 1.098)
			b.circle(p, 3.66, Color(c, .63), .952)
			b.arc(p + Vector3.UP * .41, Vector3.FORWARD, .103, 3.117, c, .751, true)
			if high:
				b.pillar(p, Color(c, .413), 6.337, 2.73, 1.049)
			else:
				fx.impacts.quake(fx, b.district, p, 2.91, c)
		"omen":
			var top = p + Vector3.UP * ([3.8, 4.1, 3.3, 4.73][k])
			fx.flare(top, c, 4.41, 1.77, e.time, .24)
			fx.flecks(p, c, 2., 3.1, 3.81, .87, e.time)
		"stormbreak":
			var q = b.point(e.to, .37)
			match k:
				0:
					for j in 3:
						b.arc(
							q + Vector3.UP * (.217 * j),
							Vector3.FORWARD,
							.031 * j,
							3.86 + .568 * j,
							c,
							.531,
							true,
							.074 * j
						)
				1:
					b.tempest.arc(fx, p + Vector3.UP * 2.34, q, c, 1.394, .427)
					fx.flecks(p, c, 1., 2.19, 1.27, 1.32, .612)
				2:
					for j in 4:
						var from = q + Vector3(1., 6.7, .0).rotated(Vector3.UP, TAU * .25 * j)
						fx.bolt(from, q, 1.18, c, .213, .067 * j, .33)
				3:
					for j in 6:
						var start = p + Vector3(2.55, 4.63, .0).rotated(Vector3.UP, TAU * j / 6.)
						fx.bolt(start, q, 1.373, c, .272, .037 * j, .219)
		"pursuit":
			fx.flare(p + Vector3.UP * .2, b.ROSE, 2.922, 1.692, .453)
		"sigil":
			fx.flecks(p, c, .0, 2., 2.721, 1.202, 1.056)
			b.circle(p, 2.18, c, 1.153)
		"aura":
			if k == 0:
				b.circle(p, 1.836, c, .64)
				b.comets(p, Vector3.UP * 1.31, c, 12, 1.251)
			if k == 1:
				b.tempest.arc(fx, p + Vector3.UP * 5.73, p, c, .913, .341)
			if k == 3:
				for j in 3:
					fx.bolt(
						p + Vector3(.817, 5.33, .187).rotated(Vector3.UP, j * TAU / 3.),
						p,
						1.235,
						c,
						.327,
						.015 * j
					)
		"aurahit":
			b.circle(p, e.radius, Color(c, .627), .451)
			fx.flecks(p, c, .0, 2.37, 1.59, 1.156, .57)
			fx.flare(p + Vector3.UP * .7, c, 3.962, 1.964, .374)


func wipe():
	charm.hide()
	ward.hide()
	for line in lines:
		line.hide()
	linked = 0
