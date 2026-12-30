extends SceneTree
## Bake immutable, shared ground in one-metre cells, chunked for frustum
## culling. Keep the rendered riverbed separate from the level bridge deck.
const Atlas = preload("res://scripts/atlas.gd")
const Storm = Atlas.Storm
const OUTPUT = "res://art/StormCoast.scn"
const W = 60
const H = 62
var chunks = 0
var triangles = 0


func depth(p: Vector2) -> float:
	if absf(p.x - Storm.RIVER_X) > 22. or absf(p.y) > 177.:
		return .0
	var shore = maxf(absf(p.x - Storm.river(p.y)), absf(p.y) - 165.5)
	return 4.21 * (1. - smoothstep(6.6, 10.1, shore))


func tile(parent, center: Vector2):
	var lines = []
	var box = Rect2(center - Vector2(W, H) * .5, Vector2(W, H)).grow(10.)
	for road in Storm.ROADS:
		for i in range(1, road.size()):
			var a = road[i - 1]
			var b = road[i]
			if box.intersects(Rect2(a, b - a).abs(), true):
				lines.append([a, b])
	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	var uv = PackedVector2Array()
	var uv2 = PackedVector2Array()
	var idx = PackedInt32Array()
	var stride = W + 1
	for y in range(-H / 2, H / 2 + 1):
		for x in range(-W / 2, W / 2 + 1):
			var p = center + Vector2(x, y)
			var border = Storm.coast(p) - p.length()
			var r = smoothstep(.0, 8.3, -border)
			var h = Atlas.level(7, p) - depth(p) - r * (6.5 + maxf(.0, Atlas.level(7, p)))
			vertices.append(Vector3(p.x, h, p.y))
			var path = 10.
			for l in lines:
				var point = Geometry2D.get_closest_point_to_segment(p, l[0], l[1])
				path = minf(path, point.distance_to(p))
			uv.append(Vector2(border, path))
			var shore = maxf(absf(p.x - Storm.river(p.y)), absf(p.y) - 165.5)
			uv2.append(Vector2(shore, p.distance_to(Storm.SUMMIT)))
			if border > -9.7 and x > -W / 2 and y > -H / 2:
				var j = vertices.size() - 1
				idx.append_array(
					PackedInt32Array([j - stride - 1, j - stride, j, j - stride - 1, j, j - 1])
				)
	save_tile(parent, center, vertices, normals, uv, uv2, idx, stride)


func save_tile(parent, center, vertices, normals, uv, uv2, idx, stride):
	if idx.is_empty():
		return
	for j in vertices.size():
		var v = vertices[j]
		var a = vertices[j - 1].y if j % stride != 0 else 2. * v.y - vertices[j + 1].y
		var b = vertices[j + 1].y if j % stride != W else 2. * v.y - vertices[j - 1].y
		var c = vertices[j - stride].y if j >= stride else 2. * v.y - vertices[j + stride].y
		var d = (
			vertices[j + stride].y if j + stride < vertices.size() else 2. * v.y - vertices[j - stride].y
		)
		normals.append(Vector3(a - b, 2., c - d).normalized())
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_TEX_UV2] = uv2
	data[Mesh.ARRAY_INDEX] = idx
	var n = MeshInstance3D.new()
	n.name = "Land_%d_%d" % [center.x, center.y]
	n.mesh = ArrayMesh.new()
	n.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	n.owner = parent
	chunks += 1
	triangles += idx.size() / 3


func meadows(parent):
	# Place only short-lived ground cover here. Roots use the same height
	# sample as walking and exclude the road shoulders and the altar dais.
	Atlas.Groves.grow()
	var cells = {}
	var rng = RandomNumberGenerator.new()
	rng.seed = 17891
	var count = 0
	for x in range(-135, 136):
		for z in range(-107, 108):
			var p = Vector2(x + rng.randf_range(-.4, .4), z + rng.randf_range(-.4, .4)) * 1.841
			if p.length() < 67. or p.length() > Storm.coast(p) - 1.9:
				continue
			if p.distance_to(Storm.SUMMIT) < 16.5 or p.distance_to(Vector2(112, 92)) < 19.:
				continue
			var river = maxf(absf(p.x - Storm.river(p.y)), absf(p.y) - 165.5)
			if river < 10.42:
				continue
			var d = Atlas.Groves.path_distance(p)
			if d < 2.64:
				continue
			var scale0 = .98 + .33 * sin(p.x * .267 + p.y * .16) + .18 * cos(p.y * .291)
			if p.x > 100. or p.y < -85.:
				scale0 *= .72
			if river < 16.:
				scale0 *= 1.51
			scale0 *= smoothstep(2.32, 4.27, d) * rng.randf_range(.82, 1.32)
			var key = Vector2i((p / 19.).floor())
			if not cells.has(key):
				cells[key] = PackedVector4Array()
			cells[key].append(Vector4(p.x, Atlas.level(7, p), p.y, scale0))
			count += 1
	parent.set_meta("meadows", cells)
	print("Meadows ", count, " roots in ", cells.size(), " cells")


func _initialize():
	var parent = Node3D.new()
	parent.name = "StormCoast"
	for y in range(-3, 4):
		for x in range(-4, 5):
			tile(parent, Vector2(x * W, y * H))
	if chunks < 55 or triangles < 370000:
		parent.free()
		quit(1)
		return
	meadows(parent)
	var mask = preload("res://scripts/footpaths.gd").mask()
	parent.set_meta("blocked", mask)
	var scene = PackedScene.new()
	var status = scene.pack(parent)
	parent.free()
	if status == OK:
		status = ResourceSaver.save(scene, OUTPUT, ResourceSaver.FLAG_COMPRESS)
	print("Coast: ", chunks, " patches / ", triangles, " triangles / ", error_string(status))
	quit(status)
