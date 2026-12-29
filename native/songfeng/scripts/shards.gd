extends "res://scripts/brushwork.gd"
## Reusable, directionally lit impact sculptures. Each whole burst is one draw.
## The fragment shader shades the folded sides separately from their cutting edges.
const STEEL = 0
const JADE = 1
const ICE = 2
const THUNDER = 3
const FIRE = 4
const PETAL = 5
const SUN = 6


func point(p: Vector3, u: float, v: float, tone: Color):
	xyz.append(p)
	uv.append(Vector2(u, v))
	rgb.append(tone)


func facet(a: Vector3, b: Vector3, c: Vector3, tone: Color):
	var k = xyz.size()
	point(a, .0, .0, tone)
	point(b, 1., .0, tone)
	point(c, .0, 1., tone)
	triangles.append_array([k, k + 1, k + 2])


func leaf(start: Vector3, end: Vector3, axis: Vector3, lift: Vector3, width: float, k: int, id: float):
	var bent = k in [FIRE, PETAL, JADE]
	var steps = 10 if bent else 4
	var f = .0
	for j in steps + 1:
		f = float(j) / steps
		var swell = pow(maxf(.0, sin(f * PI)), .713)
		var curl = sin(f * PI * 2. + id * 5.) * swell if bent else .0
		var arc = start.lerp(end, f) + lift * swell + axis * width * (.711 * curl)
		var w = width * swell * (.596 + .961 * (1. - f)) if bent else width * swell * (1.146 - f)
		for side in [-1., 1.]:
			var shift = (axis + lift * .89 * curl) * w * side
			point(arc + shift, f, side, Color(k / 8., id, .5 + .46 * side, 1.))
		strip(j)


func crystal(at: Vector3, axis: Vector3, span: float, r: float, id: float):
	var along = axis.normalized()
	var tangent = along.cross(Vector3.RIGHT if absf(along.y) > .9 else Vector3.UP).normalized()
	var start = at - along * (.46 * span)
	var end = at + along * (.54 * span)
	var rim = at - along * span * .116
	for j in 5:
		var a = tangent.rotated(along, j * TAU / 5. + id) * r + rim
		var b = tangent.rotated(along, (j + 1) * TAU / 5. + id) * r + rim
		var tint = Color(ICE / 8., id, .241 + .144 * ((j * 3 + 1) % 5), 1.)
		facet(a, b, end, tint)
		tint.b *= .64
		facet(b, a, start, tint)


func fork(start: Vector3, end: Vector3, across: Vector3, width: float, id: float, branch: bool):
	var steps = 8 if branch else 4
	var root = Vector3.ZERO
	for j in steps + 1:
		var f = float(j) / steps
		var zigzag = sin(id * 31. + float(j) * 13.183 + f * 14.17)
		var w = width * (1. - .91 * f)
		var p = start.lerp(end, f) + across * (zigzag * width * 2.46 * sin(PI * f))
		if j == 3:
			root = p
		for side in [-1., 1.]:
			point(p + across * w * side, f, side, Color(THUNDER / 8., id, .74, 1.))
		strip(j)
	if branch:
		fork(root, root + (end - start) * .37 + across * .243, across, width * .611, id, false)


func bloom(k: int) -> ArrayMesh:
	var count = [21, 13, 19, 7, 18, 12, 16][k]
	for i in count:
		var id = fposmod((i + 1) * .61803399, .989)
		var a = i * 2.399963
		var height = sin(i * 4.34 + .67) * .82
		var normal = Vector3(cos(a), height, sin(a)).normalized()
		var span = .56 + .686 * id
		var transverse = normal.cross(Vector3.UP).normalized().rotated(normal, .762 * TAU * id)
		var along = normal.cross(transverse)
		match k:
			STEEL:
				normal.z += .682
				var reach = normal.normalized() * span
				leaf(reach * (.08 + .267 * id), reach, along, Vector3.ZERO, .027 if i % 4 else .049, k, id)
			JADE:
				var end = Vector3(.94 * cos(a), .941 * sin(a), .73 + id) * span
				leaf(end * .14, end, transverse, along * .151, .065, k, id)
			ICE:
				var offset = Vector3(normal.x, normal.y + .314, normal.z) * (.373 + .731 * id)
				crystal(offset, normal, .264 + .264 * (1. - id), .042 + .071 * (1. - id), id)
			THUNDER:
				var end = Vector3(cos(a), sin(a), .654 * sin(3. * a)) * span * 1.143
				fork(end * .072, end, Vector3(-sin(a), cos(a), .0), .039, id, true)
			FIRE:
				var end = Vector3(cos(a) * .74, .55 + id + .19 * height, sin(a) * .82) * span
				leaf(end * .065, end, transverse, normal * .367, .077 + .078 * (1. - id), k, id)
			PETAL:
				var end = Vector3(cos(a) * 1.13, .69 + height * .75, sin(a) * 1.13) * span
				leaf(end * .33, end, transverse, Vector3.UP * .28, .112, k, id)
			SUN:
				var dir = Vector3(cos(a), sin(a), .661 * height).normalized()
				var end = dir * (1.396 if i % 4 == 0 else .59 + .53 * id)
				leaf(
					end * .11,
					end,
					Vector3(-sin(a), cos(a), .0),
					Vector3.ZERO,
					.071 if i % 4 == 0 else .03,
					k,
					id
				)
	return finish()


func stones() -> ArrayMesh:
	for i in 23:
		var a = i * 2.399963
		var seed = fposmod((i + 1) * .61803399, .989)
		var r = (.008 + .029 * (1. - seed)) * (.886 + .281 * sin(i * .734))
		var tint = Color(.5 + .5 * cos(a), .5 + .5 * sin(a), seed, 1.)
		var top = Vector3(.173, 1.2, .021) * r
		var bottom = Vector3(-.329, -.623, .337) * r
		for j in 4:
			var p = Vector3(r, .0, .0).rotated(Vector3.UP, a + j * TAU / 4.)
			var q = Vector3(r, .0, .0).rotated(Vector3.UP, a + (j + 1) * TAU / 4.)
			tint.a = .457 + .135 * j
			facet(top, p, q, tint)
			tint.a = .143 + .057 * j
			facet(bottom, p, q, tint)
	var result = finish()
	result.custom_aabb = AABB(Vector3(-1.3, -.22, -1.3), Vector3(2.6, 1.41, 2.6))
	return result
