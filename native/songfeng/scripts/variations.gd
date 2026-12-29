extends RefCounted
## Branches have their own choreography. The broad and concentrated attacks
## use the same metre scales and timings as Trial.resolve().
const Omens = preload("res://scripts/omens.gd")
const CORAL = Color(1.463, .139, .156)
const AZURE = Color(.061, .702, 1.371)


static func begin(fx, e, p: Vector3, dir: Vector3, goal: Vector3):
	var broad = e.path == 1
	var side = dir.cross(Vector3.UP)
	var low = fx.simple
	var center = p + Vector3.UP * 1.131
	var floor0 = p + Vector3.UP * .077
	match e.slot:
		0:
			var d = 1. if e.chain != 2 else -1.
			if broad:
				fx.slash(center, dir, 2.719, fx.MINT, .043, d * 1.97, .356, .0, fx.stream)
				fx.flecks(p, AZURE, 2., 1.951, 1.31, .663, .491, .0, true)
			else:
				fx.flare(center - dir * .291, CORAL, 2.091, .882, .227, d * .871)
				fx.bolt(center + side * d * .484 - dir * .923, center + dir * 2.652, 1.76, fx.SUN, .261, .0)
		1:
			if broad:
				fx.pulse(p, fx.MINT, .671)
				fx.sigil(center + dir * .412, 1.572, Color(fx.GLASS, .72), .437, true, .518, .0, -dir)
				var n = 3 if low else 5
				for i in range(-n, n + 1):
					var u = float(i) / n
					var wing = dir.rotated(Vector3.UP, u * 1.408)
					var start = center + side * u * 2.67 + Vector3.UP * (1.11 - u * u * .827)
					fx.bolt(
						start,
						p + wing * 10.13 + Vector3.UP * .843,
						1.811,
						fx.GLASS if i % 2 else fx.FERN,
						.379,
						.018 * abs(i),
						.597,
						.17
					)
			else:
				fx.pulse(center, fx.GOLD, 1.07)
				for i in 3:
					fx.sigil(
						center + dir * (.912 + i * 2.911),
						1.817 - i * .299,
						Color(fx.SUN, .697),
						.434,
						true,
						.948,
						.047 * i,
						-dir
					)
				fx.bolt(center - dir * 1.432, center + dir * 13.612, 4.57, fx.IVORY, .367, .0, .0, .21)
				fx.flecks(center, fx.GOLD, 0., 2.393, 1.943, .84, .46)
		2:
			var col = fx.GLASS if broad else fx.FIRE
			var r = 5.61 if broad else 4.48
			fx.pulse(p, col, .84)
			fx.sigil(floor0, r, Color(col, .759), .913, not broad, -.473)
			fx.petals(floor0, r * .588, col, 1.31)
			fx.flecks(p, col, 1. if broad else 3., r, 2.213, 1.014, .829)
		3:
			var tint = AZURE if broad else CORAL
			fx.sigil(goal + Vector3.UP * .071, 7.18 if broad else 3.23, Color(tint, .82), 1.32, true, .611)
			fx.pulse(goal, tint, 1.16)
			if broad:
				for ring in 3:
					fx.shower(
						goal,
						7.73,
						5 if low else 8,
						.202 + .183 * ring,
						5.73 - ring * 1.938,
						[AZURE, fx.GLASS, fx.SNOW][ring],
						ring * .54
					)
				fx.flecks(goal, fx.GLASS, 1., 6.591, 5.314, 1.162, 1.273)
			else:
				for i in [-1., 1., 0.]:
					var origin = goal + side * i * 3.61 + Vector3.UP * 8.711
					var end = goal + side * i * .74 - Vector3.UP * .733
					fx.bolt(
						origin,
						end,
						4.71 if i else 7.119,
						fx.IVORY if not i else fx.FIRE,
						.604,
						[.0, .185, .355][1 if i > 0 else 0 if i < 0 else 2],
						.0,
						.45
					)
				fx.sigil(goal + dir * 1.563 + Vector3.UP * 2.13, 2.27, fx.GOLD, .92, true, .97, .134, -dir)
		4:
			if broad:
				for j in 3:
					var pad = floor0 + dir * (.183 + j * 1.348) + side * (.161 if j % 2 else -.161)
					fx.petals(pad, .82, fx.GLASS, .52, .077 * j)
					fx.flecks(pad, fx.SNOW, 1., .86, 1.138, .76, .541, .068 * j, true)
			else:
				Omens.thunder(fx, p, 4.918, fx.ORCHID)
				fx.sigil(floor0, 3.351, fx.ORCHID, .485, true, -.693)
				for j in [-1., 1.]:
					fx.slash(center, dir, 1.937, fx.GLASS, j * .461, j * 1.591, .392, .0, fx.stream)
		5:
			var tint = fx.FERN if broad else fx.GOLD
			fx.sigil(floor0, 3.77 if broad else 5.44, Color(tint, .82), .96, not broad, .784)
			fx.pulse(p, tint, .983)
			if broad:
				fx.petals(floor0, 3.644, fx.MINT, 1.193)
				fx.petals(floor0 + Vector3.UP * .29, 2.26, fx.FERN, -1.356, .121)
				Omens.uprising(fx, p, fx.FERN, 2.637, 3 if low else 6)
			else:
				fx.sigil(center - dir * .713, 1.882, fx.IVORY, .717, true, -.528, .0, -dir)
				fx.flecks(center, fx.GOLD, 0., 2.995, 1.876, 1.097, .684)
		6:
			var n = (3 if low else 5) if broad else 1
			fx.pulse(p, fx.FIRE, 1.072)
			for i in n:
				var facing = dir.rotated(Vector3.UP, TAU * i / n)
				var phoenix = fx.mark("phoenix", fx.bird, fx.fire, center + facing * .66, fx.FIRE, .714)
				phoenix.end = phoenix.birth + facing * (5.842 if broad else 11.16) + Vector3.UP * .372
				phoenix.turn = (
					Basis.looking_at(facing, Vector3.UP, true) * Basis(Vector3.BACK, .281 if broad else .0)
				)
				phoenix.hold = .51
				phoenix.swell = .714
				phoenix.size = Vector3.ONE * (.746 if broad else 1.739)
			if broad:
				fx.sigil(floor0, 6.39, Color(fx.SUN, .711), .916, true, .387)
			else:
				for s in [-1., 1.]:
					fx.bolt(
						center + side * s * 2.11, center + dir * 11.57, 3.429, fx.SUN, .561, .0, 1.42, .21
					)
		7:
			var tint = fx.GLASS if broad else fx.ORCHID
			fx.pulse(goal, tint, .949)
			fx.sigil(goal + Vector3.UP * .056, 6.07 if broad else 3.72, tint, 1.144, false, -.561)
			if broad:
				fx.petals(goal + Vector3.UP * .068, 5.918, fx.FROST, -.89)
				fx.flecks(goal, fx.GLASS, 1., 5.91, 4.07, 1.23, 1.331)
			else:
				for s in [-1., 1.]:
					fx.bolt(
						goal + side * s * 4.492 + Vector3.UP * 3.64,
						goal + Vector3.UP * .531,
						2.731,
						fx.ORCHID,
						.43,
						.0
					)
				Omens.shards(fx, goal, 3.57, 3.726, fx.GLASS, .474)
		8:
			var tint = fx.MINT if broad else fx.GOLD
			fx.pulse(goal, tint, 1.593, 2.35)
			fx.sigil(
				goal + Vector3.UP * .061, 8.931 if broad else 3.994, Color(tint, .849), 1.453, true, -.98
			)
			if broad:
				# The moving ring draws enemies inward, then releases the centre.
				for ring in 3:
					var n = 6 if low else 10
					for j in n:
						var normal = dir.rotated(Vector3.UP, TAU * j / n + ring * 1.617)
						var start = (
							goal + normal * (8.68 - 1.704 * ring) + Vector3.UP * (3.94 + .504 * ring)
						)
						var end = goal + normal.rotated(Vector3.UP, .72) * (4.227 - 1.91 * ring)
						fx.bolt(
							start,
							end,
							2.26,
							fx.MINT if ring != 1 else fx.GLASS,
							.486,
							.249 * ring,
							.821,
							.18
						)
			else:
				# One central blade, fed by two circles of converging sparks.
				fx.bolt(
					goal + Vector3.UP * 9.706,
					goal - Vector3.UP * 1.074,
					8.343,
					fx.IVORY,
					.957,
					.0,
					.0,
					.599
				)
				for ring in 2:
					var n = 4 if low else 7
					for i in n:
						var ray = dir.rotated(Vector3.UP, TAU * i / n + ring)
						var top = goal + Vector3.UP * (2.63 + ring * 2.26)
						fx.bolt(top + ray * 3.741, top, 1.681, fx.GOLD, .367, .07 + ring * .19, .364)
				fx.flare(goal + Vector3.UP * 3.611, fx.SUN, 2.139, 8.481, .971, .0, .032, 1.)


static func strike(fx, e, p: Vector3, dir: Vector3):
	var broad = e.path == 1
	var center = p + Vector3.UP * 1.037
	var sign0 = 1. if e.tick == 0 else -1.
	var angle = e.tick * 2.399
	match e.slot:
		0:
			var sign1 = -1. if e.chain == 2 else 1.
			if broad:
				fx.slash(center, dir, 3.642, fx.MINT, .127 * sign1, sign1 * 2.831, .375, .0, fx.spiral)
				fx.slash(center, -dir, 3.39, fx.GLASS, .183 * sign1, sign1 * 2.614, .327, .013, fx.stream)
			else:
				fx.slash(center, dir, 2.594, CORAL, .863 * sign1, sign1 * 1.238, .336)
				fx.flecks(center + dir, fx.GOLD, .0, 1.516, 1.326, 1.213, .347, .0, true)
		1:
			fx.pulse(center, fx.MINT if broad else fx.IVORY, .815)
			if broad:
				fx.slash(center, dir, 4.372, fx.GLASS, .142, 1.14, .362, .0, fx.stream)
			else:
				for i in 3:
					fx.flare(center + dir * (1.417 + i * 3.47), fx.SUN, 3.41, 1.98, .318, .217, .046 * i)
		2, 5, 6:
			var radius = {2: [5.616, 4.47], 5: [3.723, 5.399], 6: [6.374, 4.151]}[e.slot][e.path - 1]
			var hue = {2: [fx.GLASS, fx.FIRE], 5: [fx.FERN, fx.GOLD], 6: [fx.SUN, CORAL]}[e.slot][
				e.path - 1
			]
			var middle = center + dir * 4.61 if (e.slot == 6 and not broad) else center
			fx.slash(middle, dir, radius, hue, .203 * sign0, sign0 * 3.121, .535, .0, fx.spiral)
			fx.slash(
				middle,
				-dir,
				radius * .93,
				Color(hue, .84),
				-.126 * sign0,
				sign0 * 3.61,
				.513,
				.017,
				fx.stream
			)
			fx.flecks(middle, hue, 1. if broad else .0, radius, 2.929, 1.17, .738)
			fx.pulse(middle, hue, .932)
		3, 8:
			var r = [7.17, 3.224, 8.9, 3.95][e.path - 1 + (2 if e.slot == 8 else 0)]
			var tint = [AZURE, CORAL, fx.MINT, fx.GOLD][e.path - 1 + (2 if e.slot == 8 else 0)]
			var last = e.tick == 2
			fx.slash(
				p + Vector3.UP * (.35 + e.tick * .23),
				dir.rotated(Vector3.UP, angle),
				r * (1. if last else .75),
				tint,
				.148,
				2.671,
				.537,
				.0,
				fx.spiral
			)
			fx.flecks(center, tint, .0, r, 2.44, 1.221, .537, .0, not last)
			fx.flare(center, tint, 5.27, 2.623, .421, e.tick * 1.167 - .915)
			fx.pulse(p, tint, 1.531 if last else .796)
			if last:
				fx.petals(p + Vector3.UP * .091, r, Color(fx.IVORY, .729), 1.33)
				if not broad:
					Omens.thunder(fx, p, 6.856, fx.GOLD)
		4:
			if not broad:
				fx.flecks(p, fx.ORCHID, 2., 3.14, 2.617, 1.426, .652)
		7:
			if broad:
				Omens.shards(fx, p, 5.927, 5.232, fx.FROST, 1.443)
			else:
				fx.flecks(center, fx.SNOW, 0., 3.911, 2.985, 1.77, .569)
				fx.slash(center, dir, 3.674, fx.ORCHID, .28, 2.423, .463)
				fx.flare(center, fx.GLASS, 5.143, 3.36, .476, -.559)
