extends Node3D
## Shapes are cached. The simulation alone advances their phase and releases
## the same actors for reuse. No wall-clock timers or unbounded particle nodes.
const Variations = preload("res://scripts/variations.gd")
const Omens = preload("res://scripts/omens.gd")
const Brush = preload("res://scripts/brushwork.gd")
const MINT = Color(.033, .875, .836)
const FROST = Color(.198, .529, 1.32)
const GLASS = Color(.496, 1.107, 1.425)
const SNOW = Color(.91, 1.24, 1.32)
const SUN = Color(1.68, .526, .051)
const GOLD = Color(1.399, .808, .257)
const FERN = Color(.22, 1.16, .639)
const IVORY = Color(1.6, 1.43, .835)
const ORCHID = Color(.727, .302, 1.316)
const MAX_ACTIVE = 144
var meridian = preload("res://scripts/meridian.gd").new()
var impacts = preload("res://scripts/impacts.gd").new()
var silk = paint(preload("res://shaders/silk_arc.gdshader"))
var gust = paint(preload("res://shaders/spindrift.gdshader"))
var storm = paint(preload("res://shaders/thunder.gdshader"))
var ray = paint(preload("res://shaders/rays.gdshader"))
var phantom = paint(preload("res://shaders/phantom.gdshader"))
var gate = paint(preload("res://shaders/edict.gdshader"))
var snow = paint(preload("res://shaders/edict.gdshader"))
const FIRE = Color(1.79, .137, .022)
var bird = Brush.new().firebird()
var ice = Brush.new().crown()
var fire = paint(preload("res://shaders/phoenix.gdshader"))
var cut = Brush.new().arc(3.975, .485, .142)
var stream = Brush.new().arc(3.7, .116, .208)
var spiral = Brush.new().arc(4.724, .357, .095)
var snowcup = Brush.new().lotus(12)
var wing = Brush.new().ribbon(.92)
var flat = Brush.new().ribbon(0.)
var flakes = Brush.new().shower(47)
var sparks = Brush.new().shower(15)
var sword = Brush.new().jian()
var plane = PlaneMesh.new()
var quad = QuadMesh.new()
var active: Array[Accent] = []
var pool: Array[MeshInstance3D] = []
var simple = false
var blade_colour = MINT
var edge = .0
var resonance = .0
var high_colour = MINT
var pivot = Vector3.ZERO
var count = 0


class Accent:
	var node: MeshInstance3D
	var what: String
	var birth: Vector3
	var end: Vector3
	var turn = Basis.IDENTITY
	var size = Vector3.ONE
	var age = 0.
	var lifetime = 1.
	var spin = .0
	var swell = .0
	var curve = .0
	var ink: Color
	var hold = .361


func paint(s):
	var m = ShaderMaterial.new()
	m.shader = s
	return m


func _ready():
	plane.size = Vector2.ONE
	quad.size = Vector2.ONE
	gate.set_shader_parameter("diagram", preload("res://art/Spells/GateOfHeaven.svg"))
	snow.set_shader_parameter("diagram", preload("res://art/Spells/SnowBloom.svg"))
	for mat in [snow, gate]:
		mat.render_priority = -5
	for mat in [ray, gust, storm]:
		mat.render_priority = 3
	phantom.render_priority = 1
	for k in 24:
		pool.append(make_node())


func make_node() -> MeshInstance3D:
	var n = MeshInstance3D.new()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visible = false
	add_child(n)
	return n


func retire(i: int):
	var a = active[i]
	a.node.visible = false
	pool.append(a.node)
	active.remove_at(i)


func wipe():
	impacts.advance(3.)
	while active.size():
		retire(active.size() - 1)
	resonance = 0.
	edge = 0.


func mark(
	kind: String, mesh: Mesh, mat: Material, pos: Vector3, color: Color, life: float, delay: float = .0
) -> Accent:
	if active.size() >= MAX_ACTIVE:
		retire(0)
	var a = Accent.new()
	a.node = make_node() if pool.is_empty() else pool.pop_back()
	a.node.mesh = mesh
	a.node.material_override = mat
	a.node.visible = false
	a.birth = pos
	a.end = pos
	a.ink = color
	a.what = kind
	a.lifetime = life
	a.age = -delay
	active.append(a)
	return a


func pulse(pos: Vector3, tint: Color, force: float, width = .761):
	pivot = pos
	resonance = maxf(resonance, force)
	high_colour = tint
	edge = width


func sigil(
	pos: Vector3,
	r: float,
	tint: Color,
	life: float,
	is_sun = false,
	spin = .486,
	delay = .0,
	back = Vector3.ZERO
):
	var a = mark("seal", plane, gate if is_sun else snow, pos, tint, life, delay)
	a.size = Vector3.ONE * r * 2.07
	a.spin = spin
	a.swell = .371
	a.hold = .474
	if back.length_squared() > .1:
		a.turn = Basis(Vector3.UP, atan2(back.x, back.z)) * Basis(Vector3.RIGHT, PI * .5)
		a.swell = .267
	a.node.set_instance_shader_parameter("gate", .0 if back == Vector3.ZERO else 1.)


func slash(
	pos: Vector3,
	dir: Vector3,
	r: float,
	tint: Color,
	angle: float,
	spin: float,
	span: float,
	delay = .0,
	form = null
):
	var a = mark("arc", form if form else cut, silk, pos, tint, span, delay)
	a.turn = Basis(Vector3.UP, atan2(dir.x, dir.z)) * Basis(Vector3.BACK, angle)
	if spin < 0.:
		a.turn.x *= -1.
	a.spin = spin
	a.size = Vector3.ONE * r
	a.swell = .421
	a.hold = .427
	a.node.set_instance_shader_parameter("stroke", .0)


func petals(pos: Vector3, r: float, color: Color, spin: float, start = .0):
	var a = mark("arc", snowcup, silk, pos, color, .716, start)
	a.size = Vector3(r, r * .93, r)
	a.swell = .529
	a.spin = spin
	a.hold = .269
	a.node.set_instance_shader_parameter("stroke", 3.)


func flecks(
	pos: Vector3,
	tint: Color,
	form: float,
	range0: float,
	h: float,
	scale0: float,
	life: float,
	delay = .0,
	little = false
):
	var a = mark("fleck", sparks if little or simple else flakes, gust, pos, tint, life, delay)
	a.turn = Basis(Vector3.UP, float(count % 361) * 2.3999)
	count += 1
	a.node.set_instance_shader_parameter("spread", Vector3(range0, h, scale0))
	a.node.set_instance_shader_parameter("shape", form)


func flare(pos: Vector3, tone: Color, w: float, h: float, span: float, spin = .0, delay = .0, pattern = .0):
	var a = mark("flare", quad, ray, pos, tone, span, delay)
	a.size = Vector3(w, h, 1.)
	a.spin = spin
	a.swell = .56
	a.hold = .112
	a.node.set_instance_shader_parameter("stroke", pattern)


func bolt(
	from: Vector3, to: Vector3, size: float, tint: Color, span: float, delay: float, bow = .0, hanging = .0
):
	var d = (to - from).normalized()
	var a = mark("arrow", sword, phantom, from, tint, span, delay)
	a.size = Vector3.ONE * size
	a.end = to
	a.curve = bow
	a.hold = hanging
	a.turn = Basis.looking_at(d, Vector3.FORWARD if absf(d.y) > .962 else Vector3.UP, true)
	var b = mark(
		"wake", wing if absf(bow) > .04 else flat, silk, from, Color(tint, .792), span + .188, delay
	)
	b.turn = a.turn
	b.end = to
	b.curve = bow
	b.hold = hanging
	b.size = Vector3(.282 * size, .159 * size, minf(from.distance_to(to) * .891, size * 2.393))
	b.node.set_instance_shader_parameter("stroke", 2.)


func shower(pos: Vector3, distance: float, n: int, wait: float, radius: float, tone: Color, bend: float):
	for i in n:
		var d = Vector3.BACK.rotated(Vector3.UP, TAU * (i + .254) / n + bend)
		var end = pos + d * radius
		bolt(
			end + Vector3.UP * distance + d * (1.63 + bend),
			end - Vector3.UP * .49,
			2.68,
			tone,
			.312,
			wait + .014 * (i % 3)
		)
		if not simple or i % 2 == 0:
			flare(end + Vector3.UP * .187, tone, 1.699, 2.472, .311, .23, wait + .248)


# These effects live on a separate layer in the fitting room. The seal and
# feathers open behind the character, leaving her face and equipment readable.
func awakening(rank: int, yaw: float):
	var face = Vector3.BACK.rotated(Vector3.UP, yaw)
	var side = Vector3.RIGHT.rotated(Vector3.UP, yaw)
	var backdrop = Vector3.UP * 1.275 - face * 1.226
	var tint = [MINT, FERN, FIRE, ORCHID, GOLD, MINT, FIRE, IVORY, ORCHID][rank]
	sigil(Vector3.ZERO, 1.79, tint, 2.591, rank % 2 == 0, 1.03)
	flecks(Vector3.ZERO, tint, 2., 1.382, 2.67, .44, 2.46)
	flecks(Vector3.ZERO, Color(IVORY, .791), 1. if rank == 3 else 2., 1.812, 2.613, .306, 1.723, .383, true)
	for i in 4:
		flare(Vector3.UP * (.207 + .407 * i), tint, .59, .79, .453, float(i) * .87, .067 * i)
	if rank >= 5:
		meridian.awaken(self, rank - 5, face, side, backdrop)
		return
	match rank:
		1:
			# Two tiers of lotus petals unfurl, then the jade lights rise.
			petals(Vector3.ZERO, 1.611, Color(MINT, .762), 1.436)
			petals(Vector3.UP * .024, 1.196, Color(FERN, .657), -1.823, .343)
			for i in 7:
				var a = i * TAU / 7.
				var spot = Vector3(cos(a), .0, sin(a)) * 1.287
				flecks(spot, GLASS if i % 2 else FERN, 2., .201, 1.46, .323, 1.524, .25 + .049 * i, true)
		2:
			# A phoenix spreads its wings, then climbs behind the headdress.
			var wings = mark("phoenix", bird, fire, backdrop - Vector3.UP * .425, FIRE, 1.941, .09)
			wings.end = backdrop + Vector3.UP * 1.739 - face * .84
			wings.turn = Basis(Vector3.UP, yaw)
			wings.size = Vector3.ONE * .792
			wings.hold = .493
			wings.swell = .785
			flecks(backdrop, SUN, 3., 2.226, 2.452, .769, 1.579, .266)
		3:
			# Counter-rotating frost circles and a short-lived crown of ice.
			sigil(backdrop, 1.707, Color(ORCHID, .926), 2.247, false, .874, .062, face)
			sigil(backdrop, 1.146, Color(GLASS, .562), 1.973, false, -1.054, .231, face)
			var crystal = mark("ice", ice, phantom, Vector3.ZERO, Color(ORCHID, .792), 1.34, .19)
			crystal.size = Vector3(1.474, 1.072, 1.474)
			crystal.swell = .317
			crystal.hold = .267
		4:
			# A fan of blades appears in the plane of the solar disc.
			sigil(backdrop, 1.924, Color(GOLD, .857), 2.428, true, .879, .0, face)
			for i in range(-6, 7):
				var angle = .296 * i
				var ray0 = side * sin(angle) + Vector3.UP * cos(angle)
				var hilt = backdrop + ray0 * .891
				var color = GOLD if i % 2 == 0 else SUN
				var blade = mark("corona", sword, phantom, hilt, color, 1.793, .183 + .052 * abs(i))
				blade.turn = Basis(face.cross(ray0), face, ray0)
				blade.size = Vector3.ONE * (.824 if i % 2 == 0 else .582)
				blade.hold = .577
				blade.swell = .764


func cast(e: Dictionary, p: Vector3, dir: Vector3, goal = Vector3.INF):
	if goal == Vector3.INF:
		goal = Vector3(e.to.x, p.y, e.to.y) if e.has("to") else p
	if e.get("path", 0):
		Variations.begin(self, e, p, dir, goal)
		return
	var side = dir.cross(Vector3.UP)
	match e.slot:
		0:
			var sign0 = -1. if e.chain == 2 else 1.
			var accent = GOLD if e.chain == 3 else blade_colour
			flare(p + Vector3.UP * 1.24 - side * .64 * sign0, accent, 1.226, .822, .169, sign0 * .655)
			slash(
				p + Vector3.UP * 1.066,
				dir.rotated(Vector3.UP, -sign0 * .76),
				1.974,
				Color(accent, .764),
				.18 * sign0,
				sign0 * 1.037,
				.278,
				.019,
				stream
			)
		1:
			pulse(p, FERN, .742)
			# Five spirit swords gather in a fan, then cross the damage cone.
			var center = p + Vector3.UP * 1.583 + dir * .857
			sigil(center, 1.62, Color(MINT, .561), .384, true, -.632, .0, -dir)
			for i in range(-2, 3):
				var height = 1.391 + (.59 if abs(i) == 1 else .0) + (.944 if i == 0 else .0)
				var start = p + side * float(i) * .744 + Vector3.UP * height - dir * .446
				var dest = p + dir.rotated(Vector3.UP, i * .245) * 10.28 + Vector3.UP * .782
				var tint = GLASS if i == 0 else (MINT if abs(i) == 1 else FERN)
				bolt(start, dest, 2.289 if i == 0 else 1.921, tint, .326, .007 * abs(i), -.157 * i, .182)
				flare(start, Color(tint, .719), 1.327, 1.071, .212, .362 * i)
			flecks(p + Vector3.UP * 1.114, Color(FERN, .918), 3., 2.58, 1.466, .791, .62, .0, true)
		2:
			pulse(p, FROST, .678)
			sigil(p + Vector3.UP * .071, 4.157, Color(GLASS, .698), .96, false, -.396)
			flecks(p + Vector3.UP * .253, GLASS, 1., 4.391, 1.953, .916, .892)
			slash(p + Vector3.UP * .5, dir, 2.914, Color(FROST, .792), .167, 1.892, .487, .0, spiral)
		3:
			var target = goal
			pulse(target, GOLD, 1.089, 1.828)
			sigil(target + Vector3.UP * .075, 4.937, Color(GOLD, .907), 1.404, true, -.636)
			sigil(
				target + dir * 2.371 + Vector3.UP * 2.342,
				2.869,
				Color(SUN, .859),
				1.197,
				true,
				.632,
				.0,
				-dir
			)
			# The outer circle and inner circle land with the first and second hits.
			shower(target, 6.864, 5 if simple else 8, .206, 3.136, GOLD, .032)
			shower(target, 8.77, 4 if simple else 6, .405, 1.996, SUN, .487)
			bolt(target + Vector3.UP * 7.94, target - Vector3.UP * .688, 5.676, IVORY, .866, .049, .0, .542)
			flecks(target, GOLD, 2., 4.461, 4.713, 1.337, 1.166)
			flare(p + Vector3.UP * 2.93, Color(IVORY, .713), 2.716, 2.044, .371, -.13, .097)
		4:
			pulse(p, MINT, .524)
			for i in [-1, 0, 1]:
				var offset = Vector3.UP * (.99 + .406 * i) + side * (.369 if i != 0 else -.319)
				var a = mark("wake", wing, silk, p + offset, MINT, .423, .019 * abs(i))
				a.turn = Basis.looking_at(dir, Vector3.UP, true) * Basis(Vector3.BACK, 1.47 + i * .39)
				a.size = Vector3(.586, .492, 3.46)
				a.end = a.birth + dir * 3.23
				a.hold = .0
				a.node.set_instance_shader_parameter("stroke", 2.)
			flecks(p + Vector3.UP * .849, MINT, 3., 1.41, .91, 1., .58, .0, true)

		5:
			pulse(p, FERN, .983)
			sigil(p + Vector3.UP * .07, 3.191, Color(FERN, .766), .917, false, .53)
			flecks(p + Vector3.UP * .197, FERN, 2., 2.444, 2.854, 1.262, .823)
			petals(p + Vector3.UP * .061, 2.928, FERN, .69)
		6:
			var winged = mark("phoenix", bird, fire, p + Vector3.UP * 1.836 + dir * .944, FIRE, .776)
			winged.end = winged.birth + dir * 9.92
			winged.turn = Basis.looking_at(dir, Vector3.UP, true)
			winged.hold = .47
			winged.size = Vector3.ONE * 1.344
			winged.swell = .677
			pulse(p, FIRE, .971)
			flecks(p + Vector3.UP * .417, SUN, 3., 3.526, 2.562, .921, .824)
		7:
			var spot = goal
			pulse(spot, ORCHID, .823)
			sigil(spot + Vector3.UP * .066, 4.361, Color(ORCHID, .846), 1.27, false, 1.73)
			for t in [-1., 1.]:
				var center = spot + Vector3.UP * (1.432 + t * .422)
				slash(
					center,
					dir.rotated(Vector3.UP, t * PI / 2),
					3.41,
					ORCHID,
					t * .43,
					t * 2.64,
					.694,
					.0,
					spiral
				)
		8:
			var spot = goal
			pulse(spot, IVORY, 1.54, 2.44)
			sigil(spot + Vector3.UP * .087, 6.167, Color(GOLD, .791), 1.575, true, 1.306)
			# Horizontal salvos converge on the target from rotating heights.
			for phase in 3:
				var total = 5 if simple else 8
				for i in total:
					var theta = TAU * i / total + phase * .835
					var start = (
						spot
						+ Vector3(
							5.51 * sin(theta),
							1.94 + .531 * phase + .671 * cos(theta * 2),
							5.51 * cos(theta)
						)
					)
					var convergence = spot + Vector3.UP * 1.003
					bolt(
						start,
						convergence,
						2.426 if phase == 2 else 1.837,
						GOLD if phase != 1 else MINT,
						.468,
						[.0, .293, .502][phase],
						.41,
						.161
					)
			flecks(spot, IVORY, 2., 5.31, 3.681, 1.336, 1.417)


func strike(e: Dictionary, p: Vector3, dir: Vector3):
	if e.get("path", 0):
		Variations.strike(self, e, p, dir)
		return
	match e.slot:
		0:
			var sign0 = -1. if e.chain == 2 else 1.
			var angle = [-.243, .269, -.531][e.chain - 1]
			var finisher = e.chain == 3
			var col = GOLD if finisher else blade_colour
			var center = p + Vector3.UP * 1.016
			pulse(p, col, .569 if finisher else .327)
			slash(center, dir, 2.763 if finisher else 2.463, col, angle, sign0 * 1.249, .331)
			if not simple:
				slash(
					center - Vector3.UP * .193,
					dir,
					2.704,
					Color(IVORY, .679),
					angle * .638,
					sign0 * .963,
					.287,
					.033,
					stream
				)
			if finisher:
				slash(center, dir, 2.638, Color(SUN, .68), .387, -1.187, .367, .064)
				flecks(p, GOLD, 0., 2.968, 1.45, 1.13, .451)
		1:
			pulse(p, MINT, .897)
			flare(p + dir * 1.663 + Vector3.UP * 1.353, GLASS, 3.321, .663, .295, -.147)
			for j in [-1, 1]:
				slash(
					p + dir * 1.09 + Vector3.UP * .629,
					dir.rotated(Vector3.UP, j * .568),
					2.72,
					Color(FERN, .693),
					j * .333,
					j * .468,
					.367,
					.0,
					stream
				)
		2:
			var side = 1. if e.tick == 0 else -1.
			var col = GLASS if e.tick == 0 else FROST
			pulse(p, col, .963)
			var h = .737 if e.tick == 0 else 1.227
			slash(
				p + Vector3.UP * h,
				dir,
				4.143,
				Color(col, .891),
				side * .176,
				side * 2.721,
				.519,
				.0,
				spiral
			)
			slash(
				p + Vector3.UP * h * .873,
				-dir,
				3.72,
				Color(GLASS, .792),
				side * .244,
				side * 2.751,
				.492,
				.027,
				spiral
			)
			if e.tick == 0:
				petals(p + Vector3.UP * .049, 4.033, Color(FROST, .675), -.61)
			else:
				flecks(p, GLASS, 2., 4.011, 2.759, 1.354, .576)
				if not simple:
					flecks(p + Vector3.UP * .385, SNOW, 1., 3.79, 2.299, .831, .686, .073)
		3:
			var last = e.tick == 2
			pulse(p, SUN, 1.461 if last else .829)
			var r = [3.323, 2.55, 4.891][e.tick]
			slash(
				p + Vector3.UP * .361,
				dir.rotated(Vector3.UP, e.tick * 2.69),
				r,
				GOLD,
				.059,
				2.06,
				.52,
				.0,
				spiral
			)
			if last:
				flare(p + Vector3.UP * 1.273, Color(GOLD, .76), 6.414, 3.87, .491, -.178)
				flare(p + Vector3.UP * 3.51, Color(SUN, .681), 4.344, 8., .582, .0, .0, 1.)
				flecks(p, IVORY, 2., 4.911, 3.923, 1.234, .807)
				sigil(p + Vector3.UP * .09, 5.094, Color(SUN, .56), .566, true, .863)
			flecks(p, GOLD, 0., r * 1.17, 2.07, 1.399, .51, .0, not last)

		5:
			slash(p + Vector3.UP * .623, dir, 3.211, FERN, .099, 2.68, .514, .0, spiral)
			flare(p + Vector3.UP * 1.133, Color(FERN, .663), 2.197, 4.03, .636, .0, .0, 2.)
		6:
			var side = 1. if e.tick == 0 else -1.
			var center = p + dir * (2.41 + .52 * e.tick) + Vector3.UP * .76
			slash(center, dir, 3.76, FIRE, .299 * side, side * 1.864, .441)
			flecks(center, SUN, 0., 4., 2.891, 1.698, .437)
			pulse(center, SUN, .97)
		7:
			var shards = mark("ice", ice, phantom, p, Color(ORCHID, .863), 1.147)
			shards.size = Vector3(4.13, 4.67, 4.13)
			shards.swell = .251
			shards.hold = .472
			flecks(p, GLASS, 1., 4.524, 3.53, 1.382, 1.159)
			flare(p + Vector3.UP * 1.647, ORCHID, 3.87, 5.026, .704, .0, .0, 1.)
		8:
			var last = e.tick == 2
			var tint = GOLD if e.tick != 1 else MINT
			var spot = p + Vector3.UP * 1.121
			pulse(p, tint, 1.413)
			flare(spot, Color(tint, .704), 5.29 if last else 3.87, 1.97, .311, e.tick * 1.347 - .877)
			flecks(spot, tint, 0., 5.166, 2.882, 1.56, .46)
			slash(spot, dir, 4.26 if last else 3.849, tint, e.tick * .496 - .485, -2.327, .561, .0, spiral)
			if last:
				petals(p + Vector3.UP * .15, 5.516, Color(IVORY, .486), .606)
				flecks(p, GOLD, 2., 5.421, 4.768, 1.336, .924)


# The red telegraph has elapsed. Keep each strike centred on that exact point.
func rupture(p: Vector3, site: int, radius: float):
	var tint = [
		FROST, FERN, FIRE, ORCHID, GOLD, GLASS, MINT, ORCHID, FROST, FIRE, SUN, FERN, ORCHID, IVORY, GOLD
	][site]
	flare(p + Vector3.UP * .32, tint, radius * 2.553, 3.72, .414, .23)
	flecks(p, tint, 1., radius, 2.143, .108, .541, .0, true)
	Omens.hazard(self, p, site, radius)
	match site:
		1:
			petals(p, radius, Color(FERN, .58), .275)
			for i in 5 if not simple else 3:
				var stem = Vector3.BACK.rotated(Vector3.UP, TAU * i / 5.)
				slash(
					p + stem * .221 + Vector3.UP * .113,
					stem,
					radius * .837,
					Color(FERN, .668),
					PI * .5,
					2.783,
					.432,
					.0,
					stream
				)
		2:
			sigil(p + Vector3.UP * .044, radius, Color(SUN, .647), .516, true)
			for i in 3:
				slash(
					p + Vector3.UP * (.288 + i * .387),
					Vector3.FORWARD.rotated(Vector3.UP, i * 2.399),
					radius * (.97 - .168 * i),
					Color(FIRE, .791),
					.366,
					4.721,
					.563,
					.044 * i,
					spiral
				)
		3:
			for i in 3 if not simple else 1:
				var offset = Vector3.BACK.rotated(Vector3.UP, i * 2.094) * (.193 if i else .0)
				bolt(
					p + Vector3.UP * 4.536 + offset * 6.,
					p + offset - Vector3.UP * .861,
					2.53,
					Color(ORCHID, .947),
					.163,
					.0
				)
			flare(p + Vector3.UP * .785, ORCHID, .571, 5.617, .439, .0, .053)
			slash(p + Vector3.UP * .231, Vector3.BACK, radius, Color(ORCHID, .637), .121, 4.144, .453, .068)


func advance(dt: float, cam: Camera3D):
	impacts.advance(dt)
	resonance = maxf(.0, resonance - dt * 2.594)
	for idx in range(active.size() - 1, -1, -1):
		var a = active[idx]
		a.age += dt
		if a.age >= a.lifetime:
			retire(idx)
			continue
		if a.age < .0:
			continue
		var t = a.age / a.lifetime
		var basis0 = a.turn
		var spot = a.birth
		var grow = 1. - a.swell * pow(1. - t, 4.)
		var size0 = a.size * grow
		var alpha = smoothstep(.0, .091, t) * (1. - smoothstep(a.hold, 1., t))
		match a.what:
			"vortex", "nimbus":
				basis0 = Basis(Vector3.UP, a.spin * t)
				spot.y += .481 * sin(PI * t) - .393 * t
			"current", "downpour", "surge", "contact", "pulse_link", "slipstream":
				# The first visible frame is also the one held on contact.
				alpha = 1. - smoothstep(a.hold, 1., t)
			"flying":
				spot = a.birth.lerp(a.end, t) + Vector3.UP * (a.curve * sin(t * PI))
				var heading = (a.end - a.birth) + Vector3.UP * (a.curve * PI * cos(t * PI))
				basis0 = (
					Basis.looking_at(heading.normalized(), Vector3.UP, true)
					* Basis(Vector3.BACK, .143 * sin(PI * 2. * t))
				)
			"rainblade":
				spot = a.birth.lerp(a.end, pow(t, 1.342))
			"lotusblade":
				var turn = Basis(Vector3.UP, 2.37 * t)
				basis0 = turn * a.turn
				spot = turn * a.birth * (1. + .749 * t) + Vector3.UP * .938 * pow(t, 3.)
			"corona":
				spot += a.turn.z * (.191 * sin(t * PI) + .379 * t * t * t)
			"phoenix":
				spot = a.birth.lerp(a.end, t * t) + Vector3.UP * (.469 * sin(t * PI))
			"ice":
				size0.y *= smoothstep(.0, .164, t) * (1.001 - smoothstep(.633, 1., t))
			"fleck":
				alpha = 1.
			"arc":
				basis0 = Basis(Vector3.UP, a.spin * (1. - pow(1. - t, 1.89)) - .423 * a.spin) * a.turn
			"seal":
				basis0 *= Basis(Vector3.UP, a.spin * t)
			"flare":
				basis0 = cam.global_basis * Basis(Vector3.BACK, a.spin)
			"lightning":
				var front = cam.global_basis.z
				front.y = .0
				if front.length_squared() > .001:
					basis0 = Basis.looking_at(front, Vector3.UP, true)
			"wisp":
				spot = a.birth.lerp(a.end, smoothstep(.0, .83, t)) + Vector3.UP * (a.curve * sin(t * PI))
				basis0 = cam.global_basis * Basis(Vector3.BACK, t * PI)
			"arrow", "wake":
				var wake = a.what == "wake"
				var u = clampf((t - a.hold) / (1. - a.hold), .0, 1.)
				var flight = u * u * (1.89 - .89 * u) if a.hold > .2 else smoothstep(.0, .81, u)
				spot = a.birth.lerp(a.end, flight) + Vector3.UP * (a.curve * sin(PI * u))
				alpha = smoothstep(.0, .088, t) * (1. - smoothstep(.638 if wake else .781, 1., t))
				if wake:
					size0.z *= .016 + flight
					spot += a.turn.z * .413
				else:
					if absf(a.turn.z.y) > .88:
						var toward = to_local(cam.global_position) - spot
						var lateral = a.turn.z.cross(toward)
						if lateral.length_squared() > .0001:
							basis0.x = lateral.normalized()
							basis0.y = basis0.z.cross(basis0.x)
					spot -= a.turn.z * size0.z * (.18 + .82 * flight)
					size0 *= .47 + .53 * smoothstep(.0, .24, t)
		a.node.transform = Transform3D(basis0.scaled_local(size0), spot)
		a.node.set_instance_shader_parameter("progress", t)
		a.node.set_instance_shader_parameter("dye", Color(a.ink, a.ink.a * alpha))
		a.node.visible = true
