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
