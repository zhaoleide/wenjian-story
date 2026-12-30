extends RefCounted
## Celestial attacks are emitted in the combat layer's local space. The
## aerial lift belongs to its parent, so tells, strikes and targets agree.
const I = preload("res://scripts/firmament.gd")
const VIOLET = Color(.83, .37, 1.87)
const JADE = Color(.09, 1.24, .97)
const GOLD = Color(1.57, .93, .29)
const AZURE = Color(.23, .82, 1.73)
const PEARL = Color(1.36, 1.19, 1.75)
const INKS = [GOLD, AZURE, VIOLET, Color(.48, 1.07, 1.45), Color(.4, .6, 1.76), Color(1.73, .38, .08)]
const UP = Vector3.UP


static func emit(b, e, p: Vector3):
	var fx = b.arts
	var r = b.tempest
	match e.kind:
		"sky_chase":
			chase(b, e, p)
		"sky_invoke":
			var tone = INKS[e.zone - 15]
			var aim = b.point(e.to)
			var dir = p.direction_to(aim)
			if dir.length_squared() < .05:
				dir = Vector3.FORWARD
			var apex = p + UP * 3.68
			fx.sigil(apex, 1.81, Color(tone, .73), 1.16, true, -1.12, .0, dir)
			match I.theme(e.zone):
				0:
					fx.petals(p + UP * .352, 2.58, Color(tone, .65), .55)
				1:
					for i in 3 if fx.simple else 5:
						var d = dir.rotated(UP, (i - 2) * .64)
						fx.bolt(apex + d * 2.42, p + d * 1.65 + UP * 5.87, .8, tone, .68, i * .035, .18)
				2:
					for i in 3:
						r.arc(
							fx,
							apex + UP * 2.5 + dir.rotated(UP, i * TAU / 3.) * 2.45,
							apex,
							tone,
							.18,
							.59,
							.087 * i
						)
		"sky_bind":
			# The live gold circle belongs to Aerie and travels with the target.
			fx.flecks(p, GOLD, 2., 1.41, 1.27, .58, .37, .0, true)
		"sky_repel":
			fx.flecks(p, JADE, 2., 2.13, 3.3, .69, .81)
			b.circle(p, 2.18, JADE, .45)
			if not e.left:
				fx.petals(p, 2.18, Color(GOLD, .64), .61)
				fx.flare(p + UP * .31, GOLD, 3.48, .62, .38)
		"loft":
			fx.slash(p + UP * .14, Vector3.RIGHT, 1.17, Color(JADE, .54), -.061, -2.7, .75, .0, fx.spiral)
			fx.flecks(p, AZURE, 2., 1.84, 1.91, .65, .74, .0, true)
		"sky_seal":
			fx.petals(p, 2.52, Color(GOLD, .63), -.52)
			fx.sigil(p + UP * .164, 2.69, Color(JADE, .87), 1.3, true)
			fx.flecks(p, PEARL, 2., 2.11, 3.8, .92, 1.34)
		"rupture":
			rupture(b, p, e.zone, e.radius)


# Three oblique strokes converge from the vertices of a drifting triangle.
# The finisher lights the full damage radius and sends filaments outwards.
static func chase(b, e, p: Vector3):
	var fx = b.arts
	var r = b.tempest
	var k = e.beat
	var end = k == 2
	var d = Vector3.FORWARD.rotated(UP, .55 + k * TAU / 3.)
	var tint = [VIOLET, AZURE, VIOLET][k]
	var at = p + UP * .162
	var apex = at + UP * (9.4 if end else 6.18) + d * (1.92 if end else 3.43)
	if not k:
		r.circle(b, at, e.radius, Color(VIOLET, .73), .807, true)
		if not fx.simple:
			var from = b.point(e.to, 1.26)
			if at.distance_squared_to(from) < 17. * 17.:
				r.arc(fx, from, at + UP * .61, Color(PEARL, .78), .135, .233)
	r.arc(fx, apex, at, tint, .405 if end else .227, .416 if end else .294)
	if not fx.simple:
		r.arc(fx, apex - d * 2.46, at, Color(PEARL, .83), .245 if end else .153, .305, .036)
	fx.flare(at + UP * .24, tint, 5.123 if end else 3.143, 1.156 if end else .871, .319, .138 - k * .2)
	fx.flecks(at, PEARL, 4., 2.54 if end else 1.827, 1.386, .87, .575, .0, not end)
	fx.pulse(p, tint, .675 if end else .298)
	if not end:
		return
	b.circle(p, e.radius, Color(GOLD, .819), .564)
	fx.slash(at, d, e.radius, Color(VIOLET, .834), .071, 3.48, .55, .0, fx.stream)
	for i in 3 if fx.simple else 6:
		var spoke = d.rotated(UP, i * TAU / (3. if fx.simple else 6.))
		r.arc(
			fx,
			at + UP * .451,
			at + spoke * e.radius,
			Color(AZURE if i % 2 else VIOLET, .817),
			.175,
			.36,
			.031 * (i % 3)
		)


# The red warning circle is the hitbox. Keep the impact centred on it.
static func rupture(b, p: Vector3, z: int, r: float):
	var fx = b.arts
	var tone = INKS[z - 15]
	var at = p + UP * .108
	var d = Vector3.FORWARD.rotated(UP, p.x * 1.171 + p.z)
	match z:
		15:
			fx.petals(at, r, Color(tone, .82), .71)
			fx.flecks(at, GOLD, 2., r, 2.38, .84, .76, .0, true)
		16, 18:
			var slant = d * (1.99 if z == 18 else .48)
			fx.bolt(at + UP * 5.42 + slant, at, 1.42, tone, .275, .0)
			fx.flare(at, tone, r * 2.35, .717, .33, .14, .082)
			if not fx.simple:
				fx.slash(at, d, r * .947, Color(tone, .74), .334, 2.46, .43, .0, fx.stream)
		17, 19:
			b.tempest.arc(fx, at + UP * 6.8 + d * (2.9 if z == 17 else .39), at, tone, .263, .365)
			fx.flare(at, tone, 2. * r, .831, .336)
			if not fx.simple:
				fx.flecks(at, AZURE, 4., r, 1.31, .73, .487, .0, true)
		20:
			fx.sigil(at, r, Color(tone, .81), .589, true, -.91)
			fx.slash(at, d, r, Color(GOLD, .72), 1.28, 2.97, .475, .0, fx.stream)
			if not fx.simple:
				fx.flecks(at, GOLD, 2., r, 2.756, .88, .576, .0, true)
