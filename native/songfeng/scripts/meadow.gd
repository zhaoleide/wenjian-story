extends RefCounted
## Three triangles form each blade. Plants on the same patch are rendered as
## one instanced mesh. Feather tips and bells use a second UV band.
const Atlas = preload("res://scripts/atlas.gd")
const BRUSH = preload("res://shaders/grass.gdshader")
var rng = RandomNumberGenerator.new()
var vertices = PackedVector3Array()
var uvs = PackedVector2Array()
var dyes = PackedColorArray()
var tris = PackedInt32Array()
var tone = Color.WHITE


func place(p: Vector3, t: float, seed = 0.):
	vertices.append(p)
	uvs.append(Vector2(seed, t))
	dyes.append(tone)


func blade(root: Vector3, dir: Vector3, span: Vector3, h: float, plume: bool):
	var start = vertices.size()
	var mid = root + dir * .337 + Vector3.UP * h * .62
	var tip = root + dir + Vector3.UP * h
	place(root - span, .0)
	place(root + span, .0)
	place(mid - span * .77, .63)
	place(mid + span * .77, .63)
	place(tip, 1.)
	tris.append_array(
		PackedInt32Array(
			[start, start + 1, start + 2, start + 1, start + 3, start + 2, start + 2, start + 3, start + 4]
		)
	)
	if plume:
		for j in 3:
			start = vertices.size()
			var angle = rng.randf_range(.0, TAU)
			var side = Vector3(cos(angle), .163, sin(angle)) * .068
			var point = tip + (dir.normalized() + Vector3(.0, 1.34, .0)) * .096 + side * .846
			place(tip, .791, 1.)
			place(tip.lerp(point, .62) + side * .489, .952, 1.)
			place(point, 1., 1.)
			place(tip.lerp(point, .62) - side * .489, .91, 1.)
			tris.append_array(PackedInt32Array([start, start + 1, start + 2, start, start + 2, start + 3]))


func tufts(lake: bool):
	rng.seed = 752 if lake else 147
	vertices.clear()
	uvs.clear()
	dyes.clear()
	tris.clear()
	for j in 15:
		var center = Vector3(rng.randf_range(-.88, .88), -.068, rng.randf_range(-.88, .88))
		var size0 = rng.randf_range(.201, .439)
		for i in 6:
			var a = rng.randf_range(.0, TAU)
			var d = Vector3(cos(a), 0., sin(a))
			var bright = rng.randf_range(.27, .97)
			tone = Color(bright, bright, bright)
			var spread = d * rng.randf_range(.091, .338)
			var side = Vector3(-d.z, .0, d.x)
			side = side.rotated(Vector3.UP, rng.randf_range(-.971, .971)) * .032
			var tip = i == 0 and j % (6 if lake else 8) == 0
			var h = size0 * rng.randf_range(.697, 1.221)
			blade(center + d * .102, spread, side, h if not tip else h * 1.46, tip)
	return finish()


func finish() -> ArrayMesh:
	var mesh = ArrayMesh.new()
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = uvs
	data[Mesh.ARRAY_COLOR] = dyes
	data[Mesh.ARRAY_INDEX] = tris
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return mesh


func spread(count: int) -> PackedInt32Array:
	# Interleave halves, quarters, ... of the spatially sorted patch.
	# Every quality tier draws a prefix spanning the same patch, and a
	# change of preset never moves an existing blade or consumes RNG.
	var order = PackedInt32Array()
	if count == 0:
		return order
	order.append(0)
	var stride = 1
	while stride < count:
		stride *= 2
	while stride > 1:
		var first = stride >> 1
		for j in range(first, count, stride):
			order.append(j)
		stride = first
	return order


func plant(batch: MultiMesh, poses: Array):
	batch.instance_count = poses.size()
	var order = spread(poses.size())
	for i in poses.size():
		batch.set_instance_transform(i, poses[order[i]])


func sow(regions, k: int):
	var brush = tufts(k in [2, 6, 7])
	var material = ShaderMaterial.new()
	material.shader = BRUSH
	material.set_shader_parameter("autumn", k in [2, 6, 7])
	material.set_shader_parameter("zone", k)
	regions.stalks.append(material)
	var cells = {}
	var clumps = []
	for x in range(-65, 66):
		for z in range(-42, 66):
			var p = Vector2(x + rng.randf_range(-.43, .43), z + rng.randf_range(-.43, .43)) * 1.191
			if k in Atlas.P.POOLS and Atlas.P.pool_distance(k, p) < 10.23:
				continue
			var margin = Atlas.edge(k, p) - p.length()
			if margin < .14 or (p.y > 37 and p.distance_to(Atlas.Country.site(k, 3)) < 12.):
				continue
			var road = absf(p.x + sin(p.y * .183) * 4.137 + cos(p.y * .127) * 1.763)
			var lane = absf(p.y + sin(p.x * .169) * 5.53 + p.x * .47)
			var f = smoothstep(1.591, 4.27, minf(road, lane) + rng.randf_range(-.313, .684))
			if f < .08:
				continue
			var tint = .769 + .167 * sin(p.x * .93) * cos(p.y * .264) + .24 * cos(p.x * .37 + p.y * .498)
			var h = clampf(tint * .96, .41, 1.48) * rng.randf_range(.817, 1.272) * f
			var at = Vector3(p.x, Atlas.level(k, p), p.y)
			var b = Basis(Vector3.UP, rng.randf_range(.0, TAU)).scaled(Vector3(1., h, 1.))
			var id = Vector2i((p / 15.).floor())
			if not cells.has(id):
				cells[id] = []
			cells[id].append(Transform3D(b, at))
			# Keep combat paths open. Cluster flowers along their shoulders.
			var flowers_nearby = sin(p.x * .553 + 1.14) * cos(p.y * .449) + .2 * sin(p.y * 1.978)
			if f > .35 and minf(road, lane) < 7.761 and flowers_nearby > .269:
				clumps.append(Transform3D(b, at))
	flowers(regions, k, material, clumps)
	for id in cells:
		var items = cells[id]
		var batch = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = brush
		plant(batch, items)
		var node = MultiMeshInstance3D.new()
		node.multimesh = batch
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 49.
		node.visibility_range_end_margin = 3.
		regions.zones[k].add_child(node)
		regions.layers.append([node, 49.])


func floret(at: Vector3, yaw: float, h: float, tint: float):
	var dir = Vector3(cos(yaw), .0, sin(yaw))
	var across = dir.cross(Vector3.UP)
	var top = at + dir * .086 + Vector3.UP * h
	tone = Color(.487, .0, .0)
	for span in [dir, across]:
		var i = vertices.size()
		place(at - span * .009, .0)
		place(at + span * .009, .0)
		place(top, .911)
		tris.append_array([i, i + 1, i + 2])
	for sign0 in [-1., 1.]:
		var root0 = at.lerp(top, .43 + .12 * sign0)
		blade(root0, across * .133 * sign0, dir * .024, .114, false)
	for i in 5:
		var angle = yaw + TAU * i / 5.
		var axis = Vector3(cos(angle), .0, sin(angle))
		var side = axis.cross(Vector3.UP)
		var n = vertices.size()
		var tip = top + axis * .086 + Vector3.UP * (.046 + .031 * dir.dot(axis))
		tone = Color(tint, .0, .0)
		place(top, .911, 2.)
		tone = Color(tint, .42, .0)
		place(top.lerp(tip, .671) - side * .032, .928, 2.)
		place(top.lerp(tip, .671) + side * .032, .928, 2.)
		tone = Color(tint, .911, .0)
		place(tip - side * .019, .937, 2.)
		place(tip + side * .019, .937, 2.)
		tris.append_array([n, n + 1, n + 2, n + 1, n + 3, n + 2, n + 2, n + 3, n + 4])
		tone = Color(tint, .0, 1.)
		n = vertices.size()
		place(top + axis * .024, .911, 2.)
		place(top + axis.rotated(Vector3.UP, TAU / 5.) * .024, .911, 2.)
		place(top + Vector3.UP * .029, .932, 2.)
		tris.append_array([n, n + 1, n + 2])


func flowers(regions, k: int, material: ShaderMaterial, clumps: Array):
	vertices.clear()
	uvs.clear()
	dyes.clear()
	tris.clear()
	for i in 4:
		var angle = i * 2.39996
		var at = Vector3(sin(angle) * .197, -.031, cos(angle) * .236)
		floret(at, angle, .361 + float(i % 3) * .083, .157 + .212 * i)
	var brush = finish()
	var batch = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = brush
	plant(batch, clumps)
	var patch = MultiMeshInstance3D.new()
	patch.multimesh = batch
	patch.add_to_group("blossom")
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end = 48.
	regions.zones[k].add_child(patch)
	regions.layers.append([patch, 48.])
