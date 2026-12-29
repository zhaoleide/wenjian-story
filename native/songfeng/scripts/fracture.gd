extends "res://scripts/brushwork.gd"
## Stamp branching cracks and one wave into a single mesh in terrain coordinates.
const Atlas = preload("res://scripts/atlas.gd")
var zone: int
var center: Vector3
var span: float
var rng = RandomNumberGenerator.new()


func vertex(p: Vector2, width: float, ring: bool, seed: float):
	var h = Atlas.level(zone, p + Vector2(center.x, center.z)) - center.y
	xyz.append(Vector3(p.x, h + (.037 if ring else .029), p.y))
	uv.append(Vector2(p.length() / span, width))
	rgb.append(Color(1. if ring else .0, seed, .0))


func fissure(origin: Vector2, angle: float, reach: float, thick: float, branch: bool):
	var n = 8 if branch else 5
	var at = origin
	var limb = at
	var seed = rng.randf()
	for i in n + 1:
		var f = float(i) / n
		var axis = Vector2.from_angle(angle + rng.randf_range(-.67, .67))
		if i > 0:
			at += axis * (reach / n) * rng.randf_range(.65, 1.354)
		var across = axis.orthogonal() * thick * (1. - .847 * f) * rng.randf_range(.69, 1.354)
		vertex(at - across, -1., false, seed)
		vertex(at + across, 1., false, seed)
		strip(i)
		if i == 3:
			limb = at
	if branch:
		fissure(
			limb,
			angle + (-1. if seed < .5 else 1.) * rng.randf_range(.64, 1.34),
			reach * .47,
			thick * .48,
			false
		)


func lay(district: int, where: Vector3, radius: float, rotation: float, simple: bool) -> ArrayMesh:
	zone = district
	center = where
	span = radius
	rng.seed = roundi(429. * where.x + 783. * where.z + 117. * rotation) + 2962
	var sides = 28 if simple else 48
	var rings = 2 if zone not in Atlas.FIELDS else (4 if simple else 7)
	for band in rings:
		for j in sides + 1:
			var dir = Vector2.from_angle(TAU * j / sides)
			for side in 2:
				vertex(dir * radius * (band + side) / rings, .0, true, .0)
			strip(j)
	var count = 6 if simple else 9
	for j in count:
		var angle = rotation + TAU * j / count + rng.randf_range(-.279, .279)
		fissure(
			Vector2.ZERO, angle, span * rng.randf_range(.793, 1.121), clampf(.041 * span, .064, .184), true
		)
	return finish()
