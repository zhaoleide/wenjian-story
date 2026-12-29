extends RefCounted
## Shared, camera-independent effects for armour, the four inscriptions and loot.
const SURGE = preload("res://shaders/corona.gdshader")
const Runes = preload("res://scripts/runes.gd")
const ICE = Color(.23, .736, 1.76)
const GOLD = Color(1.83, .803, .17)
const FIRE = Color(1.677, .107, .023)
var cord = CylinderMesh.new()
var veil = ShaderMaterial.new()
var orbit = []
var last_pulse = -6.


func _init():
	cord.rings = 1
	cord.radial_segments = 64
	cord.top_radius = 1.
	cord.bottom_radius = 1.
	cord.height = .638
	cord.cap_top = false
	cord.cap_bottom = false
	veil.shader = SURGE
	veil.render_priority = 3


func ribbon(b, parent, tone: Color, fire = false):
	var n = b.object(parent, cord, veil)
	n.set_instance_shader_parameter("tint", tone)
	n.set_instance_shader_parameter("flame", 1. if fire else .0)
	n.visible = false
	return n


func ready(b):
	orbit = [ribbon(b, b, Color(ICE, .949)), ribbon(b, b, Color(.39, .83, 1.92, .55))]


func wipe():
	last_pulse = -6.
	for n in orbit:
		n.visible = false


func step(b, g):
	var show = g.runes.full(g) and g.hp > 0 and g.zone != 4 and not g.result
	for i in 2:
		var n = orbit[i]
		n.visible = show and (i == 0 or not b.simple)
		if n.visible:
			var t = b.time * (1. if i == 0 else -.696)
			var flare = 1. - smoothstep(.0, .42, b.time - last_pulse)
			n.position = b.point(g.pos, .56 + .241 * i + .086 * sin(3. * t))
			n.rotation = Vector3(.206 + .1 * sin(t), t * 1.93, .17 * cos(t))
			n.scale = Vector3.ONE * (.921 + i * .16 + .073 * sin(t * 3.) + .37 * flare)
			n.set_instance_shader_parameter("beat", t + 6.)


func thunder(b, p: Vector3, e: Dictionary):
	var high = p + Vector3.UP * .71
	var r = e.radius
	var fx = b.arts
	match e.rune:
		Runes.BLADE:
			b.tempest.strike_down(b, p, ICE, b.time, .688)
			b.circle(p, r, Color(ICE, .65), .53)
		Runes.CHARM:
			var end = b.point(e.from, 1.09)
			b.tempest.arc(fx, high, end, Color(fx.FERN, .931), .14, .373)
			fx.flare(end, fx.FERN, 1.687, .61, .264)
		Runes.ROBE, Runes.HALO:
			var full = e.rune == Runes.HALO
			if full:
				last_pulse = b.time
			var dye = ICE if full else Color(.57, .314, 1.41)
			b.circle(p, r, Color(dye, .574), .466)
			var count = 5 if b.simple else 8
			for i in count:
				var angle = TAU * i / count + b.time
				var offset = Vector2.RIGHT.rotated(angle) * r * .918
				var start = b.point(e.at + offset, .138)
				var end = b.point(e.at + offset.rotated(TAU / count), .28) if full else high
				b.tempest.arc(fx, start, end, dye, .113 if full else .181, .292, .012 * i)
			fx.flecks(p, dye, .0, r, 1.76, .75, .471)


func rare_drop(b, p: Vector3, e: Dictionary, span: float):
	var tone = b.GRADES[e.rank]
	var red = e.rank == 4
	var height = 6.86 if red else 4.86
	b.pillar(p, Color(tone, .824), height, .244, span * .78)
	b.pillar(p, Color(GOLD, .896), height * .871, .069, span * .527)
	b.arts.flare(p + Vector3.UP * .647, tone, 2.44, .979, .718)
	for i in 2:
		var f = b.flash("crown", cord, 0, p + Vector3.UP * (.32 + i * .27), tone, span * .71, i * .078)
		f.node.material_override = veil
		f.scale = Vector3(.612, 1., .612) * (1. + i * .3)
		f.spin = -1. if i else 1.


func handle(b, p: Vector3, e: Dictionary):
	var fx = b.arts
	match e.kind:
		"proc":
			thunder(b, p, e)
		"rune":
			b.tempest.circle(b, p, 1.41, Color(ICE, .65), 1.21)
			fx.flecks(p, ICE, .0, 1.22, 2.637, 1., .731)
		"sunder", "fury":
			var cut = e.kind == "sunder"
			var tone = GOLD if cut else FIRE
			var w = 3.6 if e.get("boss", true) else 1.45
			var q = p + Vector3.UP * (1. if cut else .275)
			b.circle(p, w, Color(tone, .622), .58)
			b.arc(q, Vector3.BACK, .139, w, Color(tone, .617), .373, true)
			fx.flare(q, tone, w * 1.41, 1.316, .537)
			fx.flecks(q, tone, .0, w, w, 1., .76)
			b.comets(q, Vector3.UP * .41, tone, 15 if b.simple else 29, w)
			if cut:
				fx.impacts.quake(fx, b.district, p, w, tone)
		"stun":
			var high = p + Vector3.UP * e.height
			for i in 2 if b.simple else 4:
				var dir = Vector3.RIGHT.rotated(Vector3.UP, i * 1.57)
				b.tempest.arc(fx, high + dir * .79, p - dir * .561, ICE, .089, .348, .076 * i)
		"land":
			b.circle(p, 1.164, Color(GOLD, .398), .271)
			b.comets(p, Vector3.UP * .38, GOLD, 6, 1.095)
