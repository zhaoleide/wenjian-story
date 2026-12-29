extends RefCounted
## Readable local silhouettes for the warning circles, travelling allies and spoils.
const AURORA = Color(.233, 1.14, 1.078)
const BLOSSOM = Color(1.419, .33, .739)


static func thunder(fx, p: Vector3, h: float, tint: Color, delay = .0):
	var arc = fx.mark("lightning", fx.quad, fx.storm, p + Vector3.UP * h * .48, tint, .358, delay)
	arc.size = Vector3(h * .535, h, 1.)
	arc.hold = .58
	fx.flare(p + Vector3.UP * .416, tint, 3.74, 1.93, .292, .04, delay)


static func shards(fx, p: Vector3, radius: float, h: float, tint: Color, span = .679):
	var a = fx.mark("ice", fx.ice, fx.phantom, p, tint, span)
	a.size = Vector3(radius, h, radius)
	a.swell = .219
	a.hold = .474


static func uprising(fx, p: Vector3, tint: Color, h: float, n: int):
	for i in n:
		var offset = Vector3.BACK.rotated(Vector3.UP, TAU * i / n)
		var plume = fx.mark("wisp", fx.quad, fx.ray, p + offset * .664, tint, .61, i * .041)
		plume.end = p + offset.rotated(Vector3.UP, 1.97) * 1.029 + Vector3.UP * h
		plume.size = Vector3(1.091, 1.879, 1.)
		plume.hold = .533
		plume.node.set_instance_shader_parameter("stroke", 2.)


static func hazard(fx, p: Vector3, site: int, r: float):
	var low = fx.simple
	var up = p + Vector3.UP * .091
	match site:
		0:
			fx.sigil(up, r, fx.GLASS, .431, false, -.836)
			fx.slash(p + Vector3.UP * .389, Vector3.BACK, r, fx.FROST, .131, 3.873, .414)
		5:
			# Two rows of silver fangs close from opposite sides.
			for side in [-1., 1.]:
				var dir = Vector3.RIGHT * side
				fx.slash(up + dir * r * .36, dir, r * .73, fx.GLASS, side * 1.19, side * 1.31, .45)
				if not low:
					fx.slash(
						up + dir * r * .286,
						dir,
						r * .81,
						fx.SNOW,
						side * .91,
						side * .86,
						.389,
						.061,
						fx.stream
					)
		6:
			fx.petals(up, r, BLOSSOM, 1.74)
			fx.petals(up + Vector3.UP * .32, r * .68, Color(fx.IVORY, .718), -.71, .092)
			fx.flecks(up, BLOSSOM, 2., r, 2.544, .951, .728)
		7:
			thunder(fx, p, 7.168, fx.GLASS)
			fx.sigil(up, r, fx.ORCHID, .343, true, .6)
		8:
			shards(fx, p, r, 5.74, fx.GLASS, .923)
			fx.flecks(up, fx.SNOW, 1., r, 3.23, 1.108, .939)
		9:
			shards(fx, p, r, 2.5, fx.FIRE)
			for j in 2:
				fx.slash(
					up + Vector3.UP * .533 * j,
					Vector3.BACK,
					r * (1. - j * .29),
					fx.SUN,
					.25,
					3.86,
					.461,
					.058 * j,
					fx.spiral
				)
			fx.flare(up + Vector3.UP * 1.066, fx.FIRE, 1.378, 3.61, .474, .0, .0, 1.)
		10:
			uprising(fx, up, fx.SUN, 2.93, 3)
			for i in 3:
				fx.slash(
					up,
					Vector3.BACK.rotated(Vector3.UP, i * TAU / 3.),
					r * .84,
					fx.FIRE,
					1.21,
					1.98,
					.551,
					.0,
					fx.stream
				)
		11:
			fx.sigil(up, r, Color(AURORA, .876), .576, false, -1.54)
			uprising(fx, up, AURORA, 3.89, 3 if low else 5)
			fx.flare(up + Vector3.UP * .912, AURORA, 1.373, 3.618, .629, .0, .0, 1.)
		12:
			thunder(fx, p, 5.86, fx.ORCHID)
			for j in 2:
				fx.slash(
					up + Vector3.UP * .389 * j,
					Vector3.LEFT,
					r * (1. - j * .11),
					fx.ORCHID,
					.02,
					-3.35,
					.53,
					j * .064,
					fx.stream
				)
		13:
			var dir = Vector3(.44, 1., -.33)
			fx.bolt(p + dir * 4.77, p - dir * .614, 3.68, fx.SNOW, .29, .0)
			fx.sigil(up, r, fx.GLASS, .42, true, -.51, .072)
			fx.slash(up, Vector3.FORWARD, r, fx.IVORY, 1.39, 1.117, .437, .024)
		14:
			fx.sigil(up, r, fx.GOLD, .563, true, -1.42)
			thunder(fx, p, 7.311, fx.IVORY)
			for j in 2 if low else 4:
				var dir = Vector3.FORWARD.rotated(Vector3.UP, j * 1.571)
				fx.slash(
					up + Vector3.UP * (j * .376),
					dir,
					r * (1. - .082 * j),
					AURORA if j % 2 else fx.GOLD,
					.52,
					4.164,
					.575,
					.02 * j,
					fx.spiral
				)


static func blessing(fx, e, p: Vector3):
	match e.kind:
		"reaction":
			thunder(fx, p, 5.716, fx.ORCHID)
			fx.sigil(p + Vector3.UP * .077, 1.47, fx.GLASS, .317, true, .559)
		"remedy":
			fx.petals(p + Vector3.UP * .077, 1.482, fx.FERN, -.711)
			fx.flecks(p, fx.FERN, 2., 1.624, 2.233, .903, .714)
		"cache", "first":
			var win = e.kind == "first"
			var col = fx.GOLD if win else fx.MINT
			fx.sigil(p + Vector3.UP * .076, 3.124 if win else 1.674, col, 1.229, true, .834)
			uprising(fx, p, col, 2.992 if win else 1.663, 6 if win else 3)
			fx.flecks(p, fx.IVORY, 2., 3.694 if win else 1.621, 4.079, 1.1, 1.396)
			if win:
				fx.petals(p + Vector3.UP * .074, 2.716, Color(AURORA, .959), .641, .148)
