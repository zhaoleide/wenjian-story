extends "storm_terrain.gd"
## Run in Godot headless mode. Optional zone ids let the modeller regenerate
## a single landscape without churning the binary scenes of its neighbours.
const P = Atlas.P
const Paths = preload("res://scripts/footpaths.gd")
var z: int
var district
var crown: Vector2


func paving(p: Vector2) -> float:
	if z != P.CITY:
		return p.distance_to(crown)
	# Reserve courtyards at the temple, training ground and market.
	return minf(
		p.distance_to(Vector2(156, -108)) * .76,
		minf(p.distance_to(Vector2(-157, 0)), p.distance_to(Vector2(0, -120)) * .71)
	)


func plot(parent, center: Vector2):
	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	var uv = PackedVector2Array()
	var uv2 = PackedVector2Array()
	var idx = PackedInt32Array()
	var stride = W + 1
	for y in range(-H / 2, H / 2 + 1):
		for x in range(-W / 2, W / 2 + 1):
			var p = center + Vector2(x, y)
			var border = P.coast(z, p) - p.length()
			var shore = P.shore(z, p)
			var cutoff = smoothstep(.0, 8.3, -border)
			# Keep the stream bed below the raised wooden bridge.
			var top = P.DECK[z] if z == 6 and P.pool_distance(z, p) <= 14. else Atlas.level(z, p)
			var cut = 4.24 * (1. - smoothstep(6.7, 9.47, shore))
			var h = top - cut - cutoff * (6.7 + maxf(.0, top))
			vertices.append(Vector3(p.x, h, p.y))
			uv.append(Vector2(border, district.path_distance(p)))
			uv2.append(Vector2(shore, paving(p)))
			if border > -9.7 and x > -W / 2 and y > -H / 2:
				var j = vertices.size() - 1
				idx.append_array(
					PackedInt32Array([j - stride - 1, j - stride, j, j - stride - 1, j, j - 1])
				)
	save_tile(parent, center, vertices, normals, uv, uv2, idx, stride)


func grassland(parent):
	var cells = {}
	var rng = RandomNumberGenerator.new()
	rng.seed = 1479 + z * 116
	var roots = 0
	if z != P.CITY:
		for x in range(-135, 136):
			for y in range(-107, 108):
				var p = Vector2(x + rng.randf_range(-.4, .4), y + rng.randf_range(-.4, .4)) * 1.841
				if p.length() < 63. or p.length() > P.coast(z, p) - 1.72:
					continue
				var bank = P.shore(z, p)
				if bank < 10.48 or p.distance_to(crown) < 15. or not district.free_ground(p, .07):
					continue
				var d = district.path_distance(p)
				if d < 2.56:
					continue
				var a = .91 + .36 * sin(p.x * .267 + p.y * .16) + .22 * cos(p.y * .291)
				if z == 8 or z == 9:
					if a < 1.09 and bank > 19.:
						continue
					a *= .52
				if bank < 16.:
					a *= 1.26
				a *= smoothstep(2.32, 4.27, d) * rng.randf_range(.79, 1.32)
				var id = Vector2i((p / 23.).floor())
				if not cells.has(id):
					cells[id] = PackedVector4Array()
				cells[id].append(Vector4(p.x, Atlas.level(z, p), p.y, a))
				roots += 1
	parent.set_meta("meadows", cells)
	print(z, " meadow ", roots, " roots in ", cells.size(), " cells")


func bake(zone: int) -> int:
	z = zone
	district = Atlas.District.at(z)
	crown = Vector2.ZERO if z == P.CITY else P.site(z, 19)
	chunks = 0
	triangles = 0
	var parent = Node3D.new()
	parent.name = "Province%d" % z
	for y in range(-3, 4):
		for x in range(-4, 5):
			plot(parent, Vector2(x * W, y * H))
	if chunks < 55 or triangles < 370000:
		parent.free()
		return FAILED
	grassland(parent)
	parent.set_meta("blocked", Paths.mask(z))
	var scene = PackedScene.new()
	var status = scene.pack(parent)
	parent.free()
	if status == OK:
		status = ResourceSaver.save(scene, "res://art/Province%d.scn" % z, ResourceSaver.FLAG_COMPRESS)
	print(z, " ground ", chunks, " patches / ", triangles, " triangles / ", error_string(status))
	return status


func _initialize():
	var args = OS.get_cmdline_user_args()
	var targets = P.AREAS if args.is_empty() else Array(args).map(func(s): return int(s))
	for zone in targets:
		if zone not in P.AREAS or bake(zone) != OK:
			quit(1)
			return
	quit()
