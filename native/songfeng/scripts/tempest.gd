extends RefCounted
## World-space lightning. All ribbons, circles and particles rent nodes from
## the swordplay pool. Distances are in metres in the active district.
const Mandate = preload("res://scripts/mandate.gd")
const Thunder = preload("res://scripts/thunder.gd")
const Filament = preload("res://scripts/filament.gd")
const TINTS = [
	Color(.198, .636, 1.64),
	Color(.087, 1.14, 1.332),
	Color(.323, .542, 1.583),
	Color(.577, .257, 1.517),
	Color(.833, .424, 1.64)
]
const ICE = Color(.49, 1.467, 1.71)
const JADE = Color(.137, 1.298, .941)
const AMBER = Color(1.613, .71, .194)
var channel = ShaderMaterial.new()
var runes = ShaderMaterial.new()
var leaders = []
var light = []
var serial = 0
var storm = preload("res://scripts/thunder_art.gd").new()


func _init():
	channel.shader = preload("res://shaders/discharge.gdshader")
	runes.shader = preload("res://shaders/lei_seal.gdshader")
	channel.render_priority = 4
	runes.render_priority = -7
	for i in 6:
		leaders.append(Filament.new().bake(4627 + i * 221, false))
		light.append(Filament.new().bake(275 + i * 351, true))


static func tint(e: Dictionary) -> Color:
	if e.slot == Mandate.SOURCE:
		return Color(1.09, .636, 1.81)
	var base = TINTS[e.slot - Thunder.BOLT]
	match e.get("path", 0):
		1:
			return base.lerp(JADE, .63)
		2:
			return base.lerp(AMBER, .64)
	return base


static func align(a, start: Vector3):
	var line = a.end - start
	var len0 = line.length()
	if len0 < .004:
		line = Vector3.BACK * .004
		len0 = .004
	a.birth = start
	var dir = line / len0
	a.turn = Basis.looking_at(dir, Vector3.RIGHT if absf(dir.y) > .97 else Vector3.UP, true)
	var width = clampf(len0, .65, 11.)
	a.size = Vector3(width, width, len0)
	a.node.transform = Transform3D(a.turn.scaled_local(a.size), start)


func arc(fx, p: Vector3, q: Vector3, dye: Color, width: float, life: float, lag = .0, hand = false):
	if p.distance_squared_to(q) < .001:
		return
	var shape = light[serial % 6] if fx.simple else leaders[serial % 6]
	serial += 1
	var a = fx.mark("current", shape, channel, p, dye, life, lag)
	a.end = q
	a.hold = .27
	a.node.set_instance_shader_parameter("gauge", width)
	a.spin = 1. if hand else .0
	align(a, p)


func circle(b, p: Vector3, radius: float, dye: Color, time: float, air = false):
	var fx = b.arts
	var a = fx.mark("circle", fx.plane, runes, p + Vector3.UP * .073, dye, time)
	a.size = Vector3(2.09 * radius, 1., 2.09 * radius)
	a.hold = .81
	# Horizontal glyphs use the same fitted ground as enemy warnings. The
	# shader rotates the drawing inside those UVs, never the fitted mesh.
	if not air and b.district in b.Atlas.FIELDS:
		a.node.transform = Transform3D(Basis.from_scale(a.size), a.birth)
		a.node.mesh = b.warning_surface(a.node, p.y)


func begin(b, e, p: Vector3, dir: Vector3, goal: Vector3):
	var fx = b.arts
	var dye = tint(e)
	storm.gather(fx, e, goal, dye)
	var arm = p + Vector3.UP * 1.53 + dir * .47
	var side = dir.cross(Vector3.UP)
	var wake = Color(dye, .59)
	var hand = arm - side * .45
	fx.flare(hand, Color(ICE, .844), 1.337, 1.077, .239, .513)
	match e.slot:
		Thunder.BOLT:
			var tip = p + Vector3.UP * 3.32 + dir * .196 - side * .54
			arc(fx, tip + Vector3.UP * 3. - side, tip, wake, .157, .227)
			fx.flecks(hand, dye, 2., 1.11, 1.617, .681, .379, .0, true)
			circle(b, goal, 1.156, Color(dye, .641), .343)
		Thunder.CHAIN:
			for k in [-1., 1.]:
				arc(fx, arm + side * 1.476 * k + Vector3.UP * .697, arm, wake, .129, .214)
			fx.slash(arm - dir * .3, dir, 1.218, wake, .212, .879, .257, .0, fx.stream)
		Thunder.DASH:
			fx.pulse(p, dye, .58)
			fx.sigil(arm - dir * .726, 1.294, wake, .358, true, .49, .0, -dir)
			fx.flecks(p, dye, 2., 1.617, 1.92, .847, .381)
			for sign0 in [-1., 1.]:
				arc(
					fx,
					arm + side * sign0 * 1.18,
					goal + Vector3.UP * .858 + sign0 * side * .642,
					dye,
					.133,
					.32,
					.061
				)
		Thunder.FIELD:
			circle(b, goal + Vector3.UP * 2.974, 2.269, Color(dye, .428), .481, true)
			fx.flecks(goal, dye, 2., 2.486, 2.767, .982, .457)
			for i in 2 if fx.simple else 4:
				var axis = Vector3.BACK.rotated(Vector3.UP, PI * .5 * i + .42)
				arc(
					fx,
					goal + axis * 2.68 + Vector3.UP * .21,
					goal + Vector3.UP * 3.,
					wake,
					.135,
					.365,
					i * .026
				)
		Thunder.SKY:
			fx.pulse(p, dye, .638)
			circle(b, p, 2.516, Color(dye, .81), .919)
			circle(b, goal + Vector3.UP * 4.869, 4.193, Color(dye, .807), 1.133, true)
			fx.flecks(goal, dye, 2., 3.748, 3.031, 1.406, .796)
			fx.flare(goal + Vector3.UP * 4.837, fx.IVORY, 4.727, 1.38, .641, .06)
			for i in 3 if fx.simple else 6:
				var axis = Vector3.BACK.rotated(Vector3.UP, TAU * i / 6.)
				var summit = goal + Vector3.UP * 4.891
				arc(fx, summit + axis * 3.671 + Vector3.UP * 3., summit, dye, .194, .296, .061 * i)


func strike(b, e, p: Vector3, dir: Vector3):
	var fx = b.arts
	var dye = tint(e)
	storm.hit(b, e, p, dye)
	var high = p + Vector3.UP * .899
	var beat = e.tick
	var side = dir.cross(Vector3.UP)
	var r = e.radius
	var pivot = atan2(dir.x, dir.z)
	match e.slot:
		Thunder.BOLT:
			strike_down(b, p, dye, .0, 1.)
			fx.impacts.quake(fx, b.district, p, clampf(r * 1.36, 1.86, 3.64), dye, pivot, true)
		Thunder.CHAIN:
			var from = b.point(e.from, e.start_height)
			var to = p + Vector3.UP * e.height
			arc(fx, from, to, dye, .324 if not beat else .263, .398, .0, beat == 0)
			fx.pulse(p, dye, .612)
			fx.flare(to, ICE, 1.941, 1.177, .191, .226 + beat * 1.48)
			if not fx.simple:
				fx.flecks(to, ICE, .0, .971, .682, .727, .329, .0, true)
		Thunder.DASH:
			var from = b.point(e.from, 1.11)
			arc(fx, from, high + dir * 1.63, ICE, .329, .46)
			fx.pulse(p, dye, .97)
			fx.slash(high, dir, 2.776, dye, -.367, 1.519, .388)
			fx.slash(high, dir, 2.632, ICE, .408, -1.047, .332, .041, fx.stream)
			fx.flare(high + dir * 1.17, Color(ICE, .76), 4.314, 1.489, .242, -.364)
			fx.impacts.quake(fx, b.district, b.point(e.at + e.face), 1.89, dye, pivot, true)
		Thunder.FIELD:
			if beat == 0:
				circle(b, p, r, Color(dye, .931), 1.674)
			fx.pulse(p, dye, .884)
			var count = 3 if fx.simple else 5
			for j in count:
				var axis = Vector3.BACK.rotated(Vector3.UP, (j + beat * .386) * TAU / count)
				var w = Vector2(axis.x, axis.z)
				var foot = b.point(e.at + w * r * .831, .123)
				var upper = p + axis * r * .437 + Vector3.UP * (3.73 + sin(j * 2.46))
				arc(fx, upper, foot, dye, .214, .47, .029 * j)
				if not fx.simple:
					fx.flare(foot, dye, 1.736, .961, .278, .0, .029 * j)
			strike_down(b, p, dye, beat * 1.299, .649)
			fx.impacts.quake(fx, b.district, p, r * .747, dye, pivot + beat * .731, true)
		Thunder.SKY:
			if beat < 2:
				var hand = -1. if beat == 0 else 1.
				arc(fx, p + Vector3.UP * 9. + side * hand * 4.036, high, dye, .346, .391)
				fx.pulse(p, dye, .927)
				fx.slash(high, dir, 3.421, Color(dye, .651), hand * .573, 1.68 * hand, .383)
				if beat == 1:
					fx.bolt(
						p + Vector3.UP * 9.187, p + Vector3.UP * .143, 5.719, fx.IVORY, .402, .0, .0, .292
					)
			else:
				strike_down(b, p, dye, pivot, 1.547)
				fx.impacts.quake(
					fx, b.district, p, r * 1.013, AMBER, pivot, false, e.get("contacts", 0) > 0
				)
				circle(b, p, r, Color(AMBER, .582), .683)
				for j in 3 if fx.simple else 6:
					var axis = Vector3.BACK.rotated(Vector3.UP, j * TAU / 6. + pivot)
					var w = Vector2(axis.x, axis.z)
					var foot = b.point(e.at + w * r * .693, .103)
					arc(
						fx,
						p + Vector3.UP * 4.91,
						foot,
						Color(ICE if j % 2 else dye, .768),
						.183,
						.447,
						.031 * j
					)
				if e.get("contacts", 0):
					fx.flecks(p + Vector3.UP * .194, AMBER, 4., r, 2.71, 1.20, .923)


func strike_down(b, p: Vector3, dye: Color, turn: float, weight: float):
	var fx = b.arts
	var base = p + Vector3.UP * .117
	var top = base + Vector3.UP * (9.73 * weight)
	var dir = Vector3.FORWARD.rotated(Vector3.UP, turn + .543)
	arc(fx, top + dir * 1.32, base, dye, minf(.435, .396 * weight), .483)
	if not fx.simple:
		arc(fx, top - dir * 1.47, base, Color(ICE, .61), minf(.26, .219 * weight), .347, .041)
	fx.flare(base + Vector3.UP * .29, dye, 3.98 * weight, 1.47 * weight, .328)
	fx.flecks(base, ICE, 4., 2.71 * weight, 1.379 * weight, .834 * weight, .636)
	fx.pulse(p, dye, .779 * weight)


func explode(fx, center: Vector3, tone: Color):
	fx.flare(center, AMBER, 2.917, .886, .242, .634)
	fx.flecks(center, AMBER, .0, 1.838, 1.172, 1., .461, .0, true)
	for j in 2 if fx.simple else 4:
		var v = Vector3.RIGHT.rotated(Vector3.UP, PI * .5 * j + .773)
		arc(fx, center, center + v * 1.69 + Vector3.UP * .393, tone, .129, .235)
