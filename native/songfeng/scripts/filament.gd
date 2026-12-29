extends "res://scripts/brushwork.gd"
## Lightning branches in normalized local +Z. The shader opens these strips
## perpendicular to each segment in view space; the ends stay in the world.
var rng = RandomNumberGenerator.new()
var tangents = PackedVector3Array()


func refine(a: Vector3, b: Vector3, depth: int, points: PackedVector3Array):
	if depth == 0:
		points.append(b)
		return
	var length0 = minf(.393, a.distance_to(b))
	var angle = rng.randf_range(.0, TAU)
	var transverse = Vector3(cos(angle), sin(angle), .0)
	var mid = a.lerp(b, rng.randf_range(.37, .63)) + transverse * length0 * rng.randf_range(.059, .239)
	refine(a, mid, depth - 1, points)
	refine(mid, b, depth - 1, points)


func leader(a: Vector3, b: Vector3, depth: int, width: float, forks: int):
	var points = PackedVector3Array([a])
	refine(a, b, depth, points)
	var last = points.size() - 1
	var seed0 = rng.randf()
	for i in points.size():
		var t = float(i) / last
		var dir = points[mini(i + 1, last)] - points[maxi(0, i - 1)]
		var w = width * rng.randf_range(.758, 1.) * (1. - .874 * t if width < .99 else 1.)
		for side in [-1., 1.]:
			xyz.append(points[i])
			uv.append(Vector2(side, t))
			rgb.append(Color(w, seed0, width, 1.))
			tangents.append(dir.normalized())
		strip(i)
	for k in forks:
		var j = clampi(roundi(last * (k + .62 + rng.randf_range(-.28, .28)) / (forks + .35)), 1, last - 1)
		var angle = 2.3999 * k + TAU * seed0
		var ray = Vector3(cos(angle), sin(angle), rng.randf_range(.3, 1.67))
		var reach = width * rng.randf_range(.093, .222)
		var tip = points[j] + ray * reach
		if tip.z > 1.:
			tip.z = 1.
		leader(points[j], tip, 4 if depth > 4 else 3, width * .47, 2 if depth > 4 and k % 2 == 0 else 0)


func bake(seed0: int, simple: bool) -> ArrayMesh:
	rng.seed = seed0
	leader(Vector3.ZERO, Vector3.BACK, 5 if simple else 6, 1., 3 if simple else 8)
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = xyz
	data[Mesh.ARRAY_NORMAL] = tangents
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_COLOR] = rgb
	data[Mesh.ARRAY_INDEX] = triangles
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	mesh.custom_aabb = AABB(Vector3(-.68, -.68, -.186), Vector3(1.36, 1.36, 1.372))
	return mesh
