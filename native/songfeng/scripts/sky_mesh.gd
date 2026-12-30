extends RefCounted
## Shared terrain builder for the ornate circular courts and hanging roads.
const Skyline = preload("res://scripts/skyline.gd")
const I = preload("res://scripts/firmament.gd")
var points = PackedVector3Array()
var uv = PackedVector2Array()
var normals = PackedVector3Array()
var triangles = PackedInt32Array()


func vertex(p: Vector3, t: Vector2, n = Vector3.UP):
	points.append(p)
	uv.append(t)
	normals.append(n)


func quad(a: int, b: int, c: int, d: int):
	triangles.append_array(PackedInt32Array([a, b, c, c, b, d]))


func mesh() -> ArrayMesh:
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = triangles
	var result = ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result


func court() -> ArrayMesh:
	const N = 128
	vertex(Vector3.ZERO, Vector2(.5, .5))
	for j in range(1, 7):
		for i in N:
			var a = Vector2.from_angle(float(i) * TAU / N) * float(j) / 6.
			var n = points.size()
			vertex(Vector3(a.x, 0., a.y), a * .5 + Vector2(.5, .5))
			var next = n + 1 if i < N - 1 else n - N + 1
			if j == 1:
				triangles.append_array(PackedInt32Array([0, n, next]))
			else:
				quad(n - N, n, next - N, next)
	return mesh()


func join_row(j: int, bands: int):
	if j == 0:
		return
	for k in bands:
		var n = points.size() - 1 - k
		quad(n - bands - 2, n - bands - 1, n - 1, n)


func deck(z: int, link: Vector2i, sides: bool) -> ArrayMesh:
	var a = I.site(z, link.x)
	var b = I.site(z, link.y)
	var dir = (b - a).normalized()
	var across = dir.orthogonal()
	var edge = Vector3(across.x, 0., across.y)
	var start = a + dir * (I.radius(z, link.x) - .53)
	var finish = b - dir * (I.radius(z, link.y) - .53)
	var length = (finish - start).length()
	var steps = ceili(length * .6)
	var profile = [
		Vector2(-4.09, -.11),
		Vector2(-4.09, .13),
		Vector2(-4.56, .13),
		Vector2(-4.66, -.113),
		Vector2(-4.44, -.25),
		Vector2(-4.2, -1.03),
		Vector2(-4.4, -1.091),
		Vector2(-4.32, -1.28),
		Vector2(-2.91, -1.674),
		Vector2(2.91, -1.674),
		Vector2(4.32, -1.28),
		Vector2(4.4, -1.091),
		Vector2(4.2, -1.03),
		Vector2(4.44, -.25),
		Vector2(4.66, -.113),
		Vector2(4.56, .13),
		Vector2(4.09, .13),
		Vector2(4.09, -.11)
	]
	if not sides:
		profile = [Vector2(-I.WIDTH, 0), Vector2(0, 0), Vector2(I.WIDTH, 0)]
	for i in steps + 1:
		var w = float(i) / steps
		var p = start.lerp(finish, w)
		var h = I.height(z, p)
		var slope = (I.height(z, p + dir * .24) - I.height(z, p - dir * .24)) / .48
		var normal = Vector3(-dir.x * slope, 1., -dir.y * slope).normalized()
		var base = Vector3(p.x, h + .018, p.y)
		for k in profile.size():
			var v = profile[k]
			var n = normal if not sides else (edge * signf(v.x) + Vector3.UP * .268).normalized()
			var depth = sin(w * PI) * maxf(.0, -v.y - .6) * .738
			vertex(
				base + edge * v.x + Vector3.UP * (v.y - depth),
				Vector2(float(k) / (profile.size() - 1), length * w * .65),
				n
			)
		join_row(i, profile.size() - 1)
	return mesh()


func current(z: int, link: Vector2i) -> ArrayMesh:
	var a = I.site(z, link.x)
	var b = I.site(z, link.y)
	var heading = (b - a).normalized()
	var side = Vector3(-heading.y, 0., heading.x)
	var start = a + heading * 31.
	var end = b - heading * 31.
	var length = start.distance_to(end)
	for i in 47:
		var w = i / 46.
		var p = start.lerp(end, w)
		var floor0 = I.height(z, p)
		var h = floor0 + Skyline.survey(z).lift(p, floor0) - 1.247
		for d in [-1, 1]:
			vertex(Vector3(p.x, h, p.y) + side * d * 2.816, Vector2(.5 + .5 * d, w * length))
		join_row(i, 1)
	return mesh()


func waterfall() -> ArrayMesh:
	for j in 21:
		var t = j / 20.
		for i in 9:
			var u = i / 8.
			var x = (u * 2. - 1.) * (.82 + .3 * t)
			var y = -t * (.46 + .54 * t)
			vertex(Vector3(x, y, sqrt(t) * .32 - .03 * cos(8.34 * u)), Vector2(u, t))
		join_row(j, 8)
	return mesh()
