extends "res://scripts/brushwork.gd"
## Meshes are static and shared. Keep the projection of the storm funnel,
## pressure lip and coiled rush in 3D, including at the 36 m overhead view.


func round_sheet(bowl: bool) -> ArrayMesh:
	var bands = 12 if bowl else 5
	var segments = 88 if bowl else 72
	for j in bands + 1:
		var v = float(j) / bands
		var r = .012 + .988 * v if bowl else 1.
		for i in segments + 1:
			var u = float(i) / segments
			var a = TAU * u
			var rise = (.631 * sqrt(r) + .263 * r + .096 * v * sin(3. * a - 2. * v)) if bowl else v
			xyz.append(Vector3(r * cos(a), rise, r * sin(a)))
			uv.append(Vector2(u, v))
			if j and i:
				var n = xyz.size() - 1
				var k = n - segments - 1
				triangles.append_array([n, k, k - 1, n, k - 1, n - 1])
	return finish()


func breakers() -> ArrayMesh:
	# Rolled lip followed by rain and small thrown shards. Widths, initial
	# velocity and peak heights are baked once, never sampled from gameplay.
	var rng = RandomNumberGenerator.new()
	rng.seed = 8013
	for row in 3:
		for i in 81:
			var a = TAU * i / 80.
			for j in 2:
				xyz.append(Vector3(cos(a), float(j), sin(a)))
				uv.append(Vector2(float(i) / 80., float(j)))
				rgb.append(Color(row * .25, .5, .5))
			strip(i)
	for k in 59:
		var angle = 2.39996 * k
		var offset = rng.randf_range(.005, .031)
		var seed = Color(1., rng.randf(), rng.randf())
		for i in 7:
			for a in [angle - offset, angle + offset]:
				xyz.append(Vector3(cos(a), float(i) / 6., sin(a)))
				uv.append(Vector2(float(a > angle), float(i) / 6.))
				rgb.append(seed)
			strip(i)
	var mesh = finish()
	mesh.custom_aabb = AABB(Vector3(-1.6, -.23, -1.6), Vector3(3.2, 2.16, 3.2))
	return mesh


func helix() -> ArrayMesh:
	for k in 3:
		for i in 73:
			var t = float(i) / 72.
			var turn = TAU * (t * 1.31 + float(k) / 3.)
			var r = sin(PI * t) * (.104 + .017 * sin(t * TAU * 3. + k))
			for side in [-1., 1.]:
				xyz.append(Vector3(cos(turn) * r, sin(turn) * r, t))
				uv.append(Vector2(side, t))
				rgb.append(Color(float(k) / 2., 0., 0.))
			strip(i)
	var mesh = finish()
	mesh.custom_aabb = AABB(Vector3(-.5, -.5, -.1), Vector3(1., 1., 1.2))
	return mesh
