extends RefCounted
## Static forms in blade-local metres. Keep meshes shared between casts.
var xyz := PackedVector3Array()
var uv := PackedVector2Array()
var rgb := PackedColorArray()
var triangles := PackedInt32Array()


func finish() -> ArrayMesh:
	var out = ArrayMesh.new()
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = xyz
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_INDEX] = triangles
	if rgb.size():
		data[Mesh.ARRAY_COLOR] = rgb
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return out


func strip(i: int):
	if i == 0:
		return
	var n = xyz.size()
	triangles.append_array([n - 4, n - 3, n - 2, n - 2, n - 3, n - 1])


func arc(radians: float, width: float, rise: float, steps: int = 66) -> ArrayMesh:
	for i in range(steps + 1):
		var t := float(i) / steps
		var a := (t - .5) * radians
		var along := Vector3(sin(a), 0., cos(a))
		var energy := pow(maxf(.0, sin(PI * t)), .74)
		for edge in [0., 1.]:
			var radius = 1. - width * energy * (.88 - edge)
			var lift = (t - .5) * rise + energy * (edge - .47) * .098
			xyz.append(along * radius + Vector3.UP * lift)
			uv.append(Vector2(t, edge))
		strip(i)
	return finish()


func lotus(n: int) -> ArrayMesh:
	for k in n:
		var dir = Vector3.BACK.rotated(Vector3.UP, k * TAU / n)
		for i in 21:
			var t = float(i) / 20.
			var width = .217 * pow(maxf(.0, sin(PI * t)), .75)
			var h = .138 * t + .179 * pow(t, 5.)
			var p = dir * (.083 + .917 * t) + Vector3.UP * h
			for side in [-1., 1.]:
				xyz.append(p + dir.cross(Vector3.UP) * side * width)
				uv.append(Vector2(t, .5 + .5 * side))
			strip(i)
	return finish()


func shower(count: int) -> ArrayMesh:
	var rng = RandomNumberGenerator.new()
	rng.seed = 3409
	for k in count:
		var seed0 := Color(fmod(k * .61803399, 1.), rng.randf(), rng.randf(), rng.randf())
		for point in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
			xyz.append(Vector3(point.x - .5, point.y - .5, 0.))
			uv.append(point)
			rgb.append(seed0)
		var j = k * 4
		triangles.append_array([j, j + 1, j + 2, j, j + 2, j + 3])
	var mesh = finish()
	mesh.custom_aabb = AABB(Vector3(-9, -3, -9), Vector3(18, 12, 18))
	return mesh


func ribbon(side: float) -> ArrayMesh:
	for i in 33:
		var t = float(i) / 32.
		for k in [0., 1.]:
			var bend = sin(PI * t)
			xyz.append(Vector3((k - .5) * (.39 + .61 * t) + bend * side, .47 * sin(t * PI), t - 1.))
			uv.append(Vector2(t, k))
		strip(i)
	return finish()


# Folded rice paper. Red is the wing mask, green the face value, blue the ink.
func fold(a: Vector3, b: Vector3, c: Vector3, paint: Color):
	for p in [a, b, c]:
		triangles.append(xyz.size())
		xyz.append(p)
		uv.append(Vector2(absf(p.x), p.z))
		rgb.append(paint)


func paper_crane() -> ArrayMesh:
	var chest = Vector3(.0, .0, .193)
	var back = Vector3(.0, .167, -.063)
	var keel = Vector3(.0, -.103, -.074)
	var tail = Vector3(.0, .282, -.781)
	var neck = Vector3(.0, .447, .366)
	var beak = Vector3(.0, .355, .665)
	for sign0 in [-1., 1.]:
		var root = Vector3(sign0 * .105, .053, -.126)
		var inner = Vector3(sign0 * .165, .045, .014)
		var edge = Vector3(sign0 * .684, .093, -.046)
		var peak = Vector3(sign0 * .743, .111, -.221)
		fold(chest, back, root, Color(0, .62, 0))
		fold(root, keel, chest, Color(0, .36, .22))
		fold(back, root, tail, Color(0, .97, .23))
		fold(root, keel, tail, Color(0, .27, .57))
		fold(back, chest, neck, Color(0, .67, .21))
		fold(neck, chest, Vector3(sign0 * .042, .351, .273), Color(0, .43, .14))
		fold(neck, beak, Vector3(sign0 * .044, .367, .338), Color(0, .85, .92))
		fold(root, inner, chest, Color(0, .78, .21))
		fold(root, peak, back, Color(1., .75, .06))
		fold(inner, peak, root, Color(1., .83, .0))
		fold(inner, edge, peak, Color(1., .51, .08))
		for n in 8:
			var u = float(n) / 8.
			var tip = Vector3(sign0 * (.929 - .513 * u), .116, -.095 - u * .4)
			var a = Vector3(sign0 * (.57 - .37 * u), .093, -.057 - u * .114)
			var foot = a + Vector3(-sign0 * .147, -.02, -.046)
			fold(a, tip, foot, Color(1., .79, .715 + u * .185))
			fold(a, tip, tip + Vector3(sign0 * .023, .01, .018), Color(1., 1., .0))
	var shape = finish()
	shape.custom_aabb = AABB(Vector3(-1.4, -1.2, -1.), Vector3(2.8, 2.4, 2.))
	return shape


func steel(sections: Array, tone: Color, depth = .011):
	for i in sections.size():
		var v = sections[i]
		var offset = xyz.size()
		for j in 4:
			var u = sin(PI * .5 * j)
			xyz.append(Vector3(v[1] + v[2] * u, depth * cos(PI * .5 * j), v[0]))
			uv.append(Vector2(u, v[0]))
			rgb.append(tone)
			if i:
				var p = offset + j
				var q = offset + (j + 1) % 4
				triangles.append_array([p - 4, q - 4, p, p, q - 4, q])


func jian() -> ArrayMesh:
	# The local +Z tip is exactly 1 length unit beyond the pommel.
	steel([[.0, 0., .004], [.044, 0., .03], [.066, 0., .009], [.196, 0., .011]], Color.RED)
	steel(
		[[.154, 0., .021], [.222, 0., .049], [.384, 0., .037], [.837, 0., .023], [1., 0., .0]], Color.BLACK
	)
	for d in [-1, 1]:
		steel(
			[[.163, .0, .005], [.183, .043 * d, .047], [.144, .096 * d, .016], [.073, .163 * d, .0]],
			Color.RED
		)
		steel(
			[[.238, .028 * d, .0], [.201, .071 * d, .038], [.224, .104 * d, .021], [.252, .136 * d, .0]],
			Color.RED
		)
		steel([[.197, .036 * d, .011], [.247, .062 * d, .006], [.388, .088 * d, .0]], Color.GREEN)
		steel([[.197, .016 * d, .002], [.245, .029 * d, .011], [.33, .01 * d, .0]], Color.RED, .021)
	steel([[.101, 0., 0.], [.182, 0., .033], [.242, 0., 0.]], Color.GREEN, .036)
	return finish()


func firebird() -> ArrayMesh:
	# Paired wings, neck, crest and tail. Each pen has a tapered flame tip.
	for d in [-1., 1.]:
		for index in range(12):
			var t = float(index) / 11.
			var start = Vector3(.079 * d, .0, .067)
			var tip = Vector3(
				(.447 + 2.191 * t) * d, 1.923 * t - .615 + sin(t * 3.) * .21, -1.61 + 1.738 * t
			)
			plume(start, tip, Vector3(.09 * d, -.136, -.148), .32 * sin(t * 1.9))
			plume(
				start + Vector3.UP * .096,
				tip * .683 + Vector3.UP * .23,
				Vector3(.051 * d, -.113, .101),
				.26
			)
		for j in 3:
			var aim = Vector3((.412 + j * .337) * d, .141 + j * .171, -2.84 + .37 * j)
			plume(Vector3.ZERO, aim, Vector3(.115 * d, -.039, .0), -.361)
			plume(
				Vector3(.0, .492, .604),
				Vector3(j * d * .109, .889, .303),
				Vector3(.036 * d, .023, .016),
				.12
			)
		plume(Vector3(.0, .421, .666), Vector3(.0, .397, 1.221), Vector3(.051 * d, -.092, -.013), .062)
	plume(Vector3(.0, .0, -2.7), Vector3(.0, .494, .944), Vector3(.163, .12, 0.), -.28)
	plume(Vector3(.0, .024, -.73), Vector3(.0, .581, .721), Vector3(-.21, .101, 0.), .173)
	return finish()


func plume(head: Vector3, tip: Vector3, axis: Vector3, arc_height: float):
	for j in 16:
		var t = j / 15.
		var p = head.lerp(tip, t) + Vector3.UP * (sin(PI * t) * arc_height)
		for d in [-1., 1.]:
			xyz.append(p + axis * d * pow(maxf(.0, sin(PI * t)), .698))
			uv.append(Vector2(t, (1. + d) * .5))
		strip(j)


func crown() -> ArrayMesh:
	for i in 18:
		var dir = Vector3.BACK.rotated(Vector3.UP, TAU * i / 18.)
		var foot = dir * (.69 + .22 * sin(2.351 * i))
		var tip = foot + dir * .139 + Vector3.UP * (.369 + .166 * sin(i * 1.958))
		for j in 4:
			var n = xyz.size()
			xyz.append(foot + Vector3.BACK.rotated(Vector3.UP, PI * .5 * j) * .076)
			xyz.append(foot + Vector3.BACK.rotated(Vector3.UP, PI * .5 * (j + 1)) * .076)
			xyz.append(tip)
			triangles.append_array([n, n + 1, n + 2])
			uv.append_array([Vector2(0., .031), Vector2(1., .031), Vector2(.0, 1.)])
			rgb.append_array([Color.BLACK, Color.BLACK, Color.GREEN])
	return finish()
