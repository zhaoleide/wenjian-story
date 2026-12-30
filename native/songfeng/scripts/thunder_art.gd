extends RefCounted
## Storm clouds, travelling charges and shedding shock fronts. The effects
## share swordplay's bounded pool with the non-electric schools.
const Meshes = preload("res://scripts/ion_mesh.gd")
const Thunder = preload("res://scripts/thunder.gd")
const FORMS = ["vortex", "nimbus", "surge", "pulse_link", "slipstream", "cage", "downpour"]
var bowl = Meshes.new().round_sheet(true)
var drum = Meshes.new().round_sheet(false)
var breakers = Meshes.new().breakers()
var helix = Meshes.new().helix()
var cloud = material(preload("res://shaders/cyclone.gdshader"), -21)
var barrier = material(preload("res://shaders/cage.gdshader"), -13)
var spray = material(preload("res://shaders/breakers.gdshader"), -5)
var wire = material(preload("res://shaders/helix.gdshader"), 3)
var lance = material(preload("res://shaders/downpour.gdshader"), 1)


func material(shader: Shader, order: int):
	var m = ShaderMaterial.new()
	m.shader = shader
	m.render_priority = order
	return m


func gather(fx, e, goal: Vector3, tone: Color):
	if e.slot not in [Thunder.SKY, Thunder.BOLT]:
		return
	var big = e.slot == Thunder.SKY
	var spot = goal + Vector3.UP * (3.28 if big else 2.89)
	var type = "vortex" if big else "nimbus"
	var a = fx.mark(type, bowl, cloud, spot, Color(tone, .921 if big else .837), 1.221 if big else .547)
	var r = 5.91 if big else 2.473
	a.size = Vector3(r, 2.571 if big else 1.56, r)
	a.hold = .721 if big else .366
	a.swell = .484
	a.spin = -.64 if big else .58


func fit(a, start: Vector3, rush: bool):
	var d = a.end - start
	if d.length_squared() < .0001:
		a.node.visible = false
		return
	a.birth = start
	var span = d.length()
	a.turn = Basis.looking_at(d, Vector3.RIGHT if absf(d.normalized().y) > .97 else Vector3.UP, true)
	var w = clampf(span, 1., 8.) * (1.136 if rush else .552)
	a.size = Vector3(w, w, span)
	a.node.transform = Transform3D(a.turn.scaled_local(a.size), a.birth)


func travel(fx, start: Vector3, end: Vector3, tint: Color, rush: bool, anchored = false):
	if start.distance_to(end) < .051:
		return
	var name0 = "slipstream" if rush else "pulse_link"
	var a = fx.mark(name0, helix, wire, start, Color(tint, .91), .431 if rush else .234)
	a.end = end
	a.spin = 1. if anchored else .0
	fit(a, start, rush)
	a.hold = .51
	a.node.set_instance_shader_parameter("rush", rush)


func hit(b, e, p: Vector3, tone: Color):
	var fx = b.arts
	var big = e.slot == Thunder.SKY and e.tick == 2
	var marked = e.get("bursts", 0) > 0
	var focus = e.get("focus", e.at)
	var impact = b.point(focus)
	if e.slot == Thunder.FIELD and e.tick == 0:
		var cage = fx.mark("cage", drum, barrier, p + Vector3.UP * .034, Color(tone, .843), 1.649)
		cage.size = Vector3(e.radius, 2.62, e.radius)
		cage.hold = .826
		cage.swell = .139
		cage.node.set_instance_shader_parameter("period", Thunder.PULSE)
	if e.slot == Thunder.CHAIN:
		travel(fx, b.point(e.from, e.start_height), p + Vector3.UP * e.height, tone, false, e.tick == 0)
	elif e.slot == Thunder.DASH:
		travel(
			fx,
			b.point(e.from, 1.09),
			p + Vector3.UP * 1.026 + Vector3(e.face.x, 0, e.face.y) * 1.173,
			tone,
			true
		)
	if e.get("contacts", 0) == 0:
		return
	if big or e.slot == Thunder.BOLT:
		var width = 1.619 if big else .69
		var column = fx.mark("downpour", drum, lance, p, Color(tone, .893), .57 if big else .391)
		column.size = Vector3(width, 9.17 if big else 6.72, width)
		column.hold = .283
	if e.slot == Thunder.CHAIN and e.tick > 1 and not marked and fx.simple:
		return
	var spot = impact if e.slot in [Thunder.DASH, Thunder.CHAIN] else p
	var radius = [2.84, 1.16, 2.26, minf(5.93, e.radius * .924), 5.92 if big else 2.238][e.slot - 9]
	if marked and not big:
		radius *= 1.184
	var color = tone.lerp(Color(1.57, .776, .26), .47) if marked else tone
	var wave = fx.mark(
		"surge",
		breakers,
		spray,
		spot + Vector3.UP * .036,
		Color(color, .919 if big else .789),
		.711 if big else .459
	)
	wave.size = Vector3(radius, radius * .341, radius)
	wave.turn = Basis(Vector3.UP, .431 * e.tick + atan2(e.face.x, e.face.y))
	wave.hold = .719
	wave.node.set_instance_shader_parameter("wet", b.district in [7, 12])
