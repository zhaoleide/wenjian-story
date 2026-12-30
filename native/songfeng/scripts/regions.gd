extends Node3D
## Terrain and scenery beyond the court. Cluster grass by cell, with lower
## density at a distance. All models and height fields are shared by routes.
const Atlas = preload("res://scripts/atlas.gd")
const TERRAIN = preload("res://shaders/trails.gdshader")
const FALL = preload("res://shaders/cascade.gdshader")
const BEACON = preload("res://shaders/beacon.gdshader")
const SURFACES = {
	"turf": preload("res://art/Nature/grass_ground_diff_1k.jpg"),
	"sand": preload("res://art/Nature/grass_path_3_diff_1k.jpg"),
	"street": preload("res://art/Nature/grey_stone_path_diff_1k.jpg"),
	"moss": preload("res://art/Nature/mossy_cobblestone_diff_1k.jpg")
}
const HEIGHTS = {
	"Grotto": Vector2(14., 14.7),
	"Wayflag": Vector2(.919, 5.13),
	"OathLamp": Vector2(.87, 2.52),
	"RiftBell": Vector2(2.37, 4.613),
	"Tower": Vector2(6., 20.),
	"RainSpan": Vector2(12., 5.1),
	"StormPost": Vector2(1.1, 3.32),
	"SummitDial": Vector2(8.58, 16.3),
	"DrownedHouse": Vector2(5.8, 6.7),
	"TempestGate": Vector2(9.8, 14.),
	"StormMast": Vector2(2.8, 7.1),
	"House": Vector2(5.32, 8.2),
	"Hall": Vector2(5.3, 7.2),
	"Gate": Vector2(8., 9.1),
	"Bridge": Vector2(6., 2.7),
	"Maple": Vector2(4.61, 7.41),
	"Wisteria": Vector2(5.1, 7.8),
	"Pine": Vector2(2.64, 6.1),
	"MistCedar": Vector2(4.92, 7.37),
	"Bamboo": Vector2(2.45, 11.),
	"Ridge": Vector2(8.411, 15.),
	"Peak": Vector2(8.121, 16.3),
	"Stele": Vector2(1.82, 5.),
	"Forge": Vector2(2.38, 3.45),
	"Stall": Vector2(2.38, 3.45),
	"Pottery": Vector2(2.38, 3.45),
	"Bank": Vector2(5.7, 1.76),
	"Quay": Vector2(5.63, .44),
	"Pillar": Vector2(2.52, 12.53),
	"Shoal": Vector2(3., 1.41),
	"Lamp": Vector2(.89, 2.62)
}
var land
const Frontier = preload("res://scripts/frontier.gd")
var sway = []
var frontier = Frontier.new()
var plain = preload("res://scripts/stormscape.gd").new()
var posts = preload("res://scripts/wayposts.gd").new()
var market = preload("res://scripts/market.gd").new()
var zones = []
var botany = preload("res://scripts/botany.gd").new()
var vistas = preload("res://scripts/vistas.gd").new()
var lawns = []
var stalks = []
var rng = RandomNumberGenerator.new()
var fall
var levels = {}
var layers = []
var detail = 1
var marker_materials = []
var signs = []


func setup(stage, layout):
	land = stage
	rng.seed = 3793
	for item in layout.pieces:
		ceiling(item.model, Vector3(item.x, item.y, item.z), item.scale, item.vertical)
	for t in [-1, 1]:
		for j in 5:
			ceiling("Bridge", Vector3(.0, .0, t * (15. + 6. * j)), 1., 1.)
	fall = land.shader(FALL)
	for i in Atlas.ORIGINS.size():
		var root = Node3D.new()
		root.name = "Region" + str(i)
		add_child(root)
		root.position = Atlas.ORIGINS[i]
		zones.append(root)
		if i in Atlas.FIELDS or i == Atlas.TOWN:
			if i == Atlas.Storm.ZONE:
				storm_coast()
			else:
				terrain(i)
	field(1)
	field(2)
	town()
	summit()
	posts.build(self)
	frontier.arrange(self)
	vistas.build(self)
	botany.build(self)
	plain.build(self)
	sway.append_array(stalks)
	for mat in lawns:
		if mat.shader == TERRAIN:
			sway.append(mat)
	for mat in land.natural.values():
		if mat.shader == preload("res://shaders/sprays.gdshader"):
			sway.append(mat)
	skylines()
	for i in 3:
		signet(i)
	update_signs(0)


func ceiling(model: String, place: Vector3, size: float, vertical: float):
	if not HEIGHTS.has(model) and not Frontier.HEIGHTS.has(model):
		return
	var dims = HEIGHTS.get(model, Frontier.HEIGHTS.get(model))
	register(place, dims.x * size, dims.y * size * vertical)


func register(place: Vector3, r: float, h: float):
	var p = Atlas.xz(place)
	var height = place.y + h
	var data = Vector4(p.x, p.y, r, height)
	var reach = r + 13.
	for x in range(floori((p.x - reach) / 12.), ceili((p.x + reach) / 12.)):
		for z in range(floori((p.y - reach) / 12.), ceili((p.y + reach) / 12.)):
			var id = Vector2i(x, z)
			if not levels.has(id):
				levels[id] = []
			levels[id].append(data)


func clearance(p: Vector2) -> float:
	var id = Vector2i((p / 12.).floor())
	var span = p - Atlas.xz(Atlas.ORIGINS[Atlas.TOWN])
	var top = 5.45 if absf(span.x) < 7.22 and absf(absf(span.y) - 6.45) < 1.72 else -.12
	for item in levels.get(id, []):
		var delta = p - Vector2(item.x, item.y)
		var dist = delta.length() - item.z
		if dist < 12.:
			top = maxf(top, (item.w + .851) * (1. - smoothstep(.62, 11.9, dist)))
	for i in Atlas.DUNGEONS:
		var d = p.distance_squared_to(Atlas.xz(Atlas.ORIGINS[i]))
		var edge = Atlas.LIMITS[i] + 4.
		if d < (edge + 17.) * (edge + 17.):
			top = maxf(top, (Atlas.ORIGINS[i].y + 1.16) * (1. - smoothstep(edge, edge + 17., sqrt(d))))
	for i in range(1, 10):
		if i == 3:
			continue
		var delta = p - Atlas.xz(Atlas.ORIGINS[i])
		if i == Atlas.Storm.ZONE:
			if absf(delta.x) < 260. and absf(delta.y) < 210.:
				top = maxf(top, ground(i, delta) + Atlas.ORIGINS[i].y + 1.1)
		elif delta.length_squared() < 8100.:
			top = maxf(top, ground(i, delta) + Atlas.ORIGINS[i].y + 1.1)
	return top


func prop(
	k: int, model: String, point: Vector2, offset = .0, turn = .0, weight = 1., vertical = 1., range0 = 116.
):
	var minor = model in ["Thicket", "Garden", "Shoal", "Lamp", "Lantern", "OathLamp"]
	var n = land.carving(model, false, minor or model in ["Peak", "Ridge"])
	zones[k].add_child(n)
	n.position = Vector3(point.x, offset + Atlas.level(k, point), point.y)
	n.rotation.y = turn
	n.scale = Vector3(1., vertical, 1.) * weight
	for part in n.find_children("*", "MeshInstance3D", true, false):
		if part.visibility_range_end == .0:
			part.visibility_range_end = range0
			part.visibility_range_end_margin = minf(6., range0 * .16)
			part.lod_bias = .36 if model in ["Bamboo", "Wisteria", "FrostFir", "Maple", "Pine"] else .683
	if model == "Lamp" or model == "Lantern":
		var h = 1.373 * weight * vertical if model == "Lamp" else .0
		land.air.source(k, n.global_position + Vector3.UP * h)
	ceiling(model, n.global_position, weight, vertical)
	return n


func ground(k: int, p: Vector2) -> float:
	var radius = p.length()
	var margin = radius - Atlas.edge(k, p)
	var taper = smoothstep(.0, 8.3, margin)
	var rise = .0 if k == 4 else .871 * sin(.44 * p.x + .13 * p.y) * cos(.43 * p.y - .21 * p.x)
	return Atlas.level(k, p) + taper * (-6.16 + rise)


func storm_coast():
	var k = Atlas.Storm.ZONE
	var surface = ground_material(k)
	var pieces = preload("res://art/StormCoast.scn").instantiate()
	zones[k].add_child(pieces)
	preload("res://scripts/footpaths.gd").build(k, pieces.get_meta("blocked"))
	pieces.remove_meta("blocked")
	plain.grasses(self, pieces.get_meta("meadows"))
	pieces.remove_meta("meadows")
	var centre = pieces.get_node("Land_0_0")
	centre.reparent(zones[k])
	centre.material_override = surface
	land.rain.coat(k, centre)
	var mirror = land.rain.mirrors[k]
	for chunk in pieces.get_children():
		chunk.material_override = surface
		chunk.visibility_range_end = 250.
		var wet = MeshInstance3D.new()
		wet.mesh = chunk.mesh
		wet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wet.material_override = mirror.material_override
		wet.visibility_range_end = 100.
		mirror.add_child(wet)


func terrain(k: int):
	var points = PackedVector3Array()
	var normals = PackedVector3Array()
	var tex = PackedVector2Array()
	var indices = PackedInt32Array()
	var step = 1.18 if k in Atlas.FIELDS else .93
	var res = 77 if k in Atlas.FIELDS else 56
	var side = 2 * res + 1
	for z in range(-res, res + 1):
		for x in range(-res, res + 1):
			var p = Vector2(x, z) * step
			points.append(Vector3(p.x, ground(k, p), p.y))
			var a = ground(k, p - Vector2.RIGHT * .42) - ground(k, p + Vector2.RIGHT * .42)
			var b = ground(k, p - Vector2.DOWN * .42) - ground(k, p + Vector2.DOWN * .42)
			normals.append(Vector3(a, .84, b).normalized())
			var border = Atlas.edge(k, p) - p.length()
			tex.append(Vector2(border, 0.))
			if x > -res and z > -res and border > -8.6:
				var end = points.size() - 1
				indices.append_array(
					PackedInt32Array([end - side - 1, end - side, end, end - side - 1, end, end - 1])
				)
	var mesh = ArrayMesh.new()
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_TEX_UV] = tex
	data[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var m = ground_material(k)
	var model = MeshInstance3D.new()
	model.mesh = mesh
	model.material_override = m
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zones[k].add_child(model)


func ground_material(k: int) -> ShaderMaterial:
	var mat = land.shader(TERRAIN)
	mat.set_shader_parameter("zone", k)
	for key in SURFACES:
		mat.set_shader_parameter(key, SURFACES[key])
	lawns.append(mat)
	return mat


func populate(k: int, model: String, full: int, cutoff: float, height: float):
	var raw = land.carving(model, false, true)
	var part = raw.find_children("*", "MeshInstance3D", true, false)[0]
	var bins = {}
	var span = 75. if k in Atlas.FIELDS else 44.
	for j in full * 2 if k in Atlas.FIELDS else full:
		var p = Vector2(rng.randf_range(-span, span), rng.randf_range(-span, span))
		if k in Atlas.FIELDS and p.distance_to(Atlas.Country.site(k, 3)) < 11.:
			continue
		var margin = Atlas.edge(k, p) - p.length()
		if margin < -.41:
			continue
		var path = absf(p.x + sin(p.y * .183) * 4.137 + cos(p.y * .127) * 1.763)
		var lane = absf(p.y + sin(p.x * .169) * 5.53 + p.x * .47)
		if k == 4:
			if margin > 3.6:
				continue
		elif minf(path, lane) < 3.38:
			continue
		var patch = sin(p.x * .562) * sin(p.y * .623)
		if patch < -.37 and model != "Grass":
			continue
		var size = rng.randf_range(.55, 1.367) * height * (1. + .283 * patch)
		var pivot = Vector3(p.x, ground(k, p) - .021, p.y)
		var basis0 = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
		var id = Vector2i((p / 18.).floor())
		if not bins.has(id):
			bins[id] = []
		bins[id].append(Transform3D(basis0, pivot))
	for id in bins:
		var batch = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = part.mesh
		var all = bins[id]
		batch.instance_count = all.size()
		for j in all.size():
			batch.set_instance_transform(j, all[j])
		var patch = MultiMeshInstance3D.new()
		patch.multimesh = batch
		patch.material_override = part.material_override
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.lod_bias = .43
		patch.visibility_range_end = cutoff
		patch.visibility_range_end_margin = 3.
		zones[k].add_child(patch)
		layers.append([patch, cutoff])
	raw.free()


func field(k: int):
	var lake = k == Atlas.LAKE
	for j in 60:
		var angle = j * TAU / 60. + rng.randf_range(-.024, .024)
		var d = Vector2.from_angle(angle)
		var p = d * Atlas.edge(k, d)
		var facing = angle + PI * .5
		if j % 2 == 0:
			prop(k, "Shoal", p + d * 4.76, -1.711, facing, rng.randf_range(1.16, 2.062))
		if j % 3 == 1:
			prop(k, "Thicket", p, -.142, facing, rng.randf_range(1.29, 2.45))
		if j % 7 == 0 or (d.y > .34 and j % 3 != 1) or (not lake and d.y < -.86):
			continue
		var tree = "Wisteria" if lake else "Bamboo"
		if lake and j % 3 == 2:
			tree = "Maple"
		if j % 8 == 1:
			tree = "Pine"
		var s = rng.randf_range(.852, 1.216) if lake else rng.randf_range(.927, 1.61)
		if lake and absf(p.x) < 16.3 and p.y < .0:
			continue
		var at = p + d * (2.52 if tree != "Bamboo" else 2.86)
		prop(k, tree, at, -.212, rng.randf_range(.0, TAU), s, 1., 88.)
		if not lake and j % 3 == 1:
			prop(k, "Bamboo", p + d * 5., -1., angle + .74, 1.66, 1., 95.)
		if j % 3 == 0:
			prop(k, "Garden", p - d * .439, -.09, facing, 1.52)
	for i in 11:
		var dir = Vector2.from_angle(-PI + .31 * i)
		var length0 = Atlas.edge(k, dir) + rng.randf_range(12., 17.)
		var size = rng.randf_range(1.138, 2.179)
		var base = dir * length0
		if i in [4, 5, 6] and not lake:
			continue
		if lake and i in [3, 4, 5]:
			prop(k, "Quay", base, -1.51, i * .28, 1.711)
			prop(k, "Tower" if i == 4 else "Hall", base, -1.37, i * .764, size * .89)
			prop(k, "Maple", base + Vector2(3., 2.), -1.331, i * .61, 1.68)
		else:
			prop(k, "Peak" if i % 2 else "Ridge", base, -4.24, i * .536, size, 1.13, 161.)
	if lake:
		for p in [Vector2(-71., -6.), Vector2(69., 14.), Vector2(-23., -37.)]:
			prop(k, "Bank", p, -1.479, 1., 1.527)
			prop(k, "Wisteria", p, -.632, 2., 1.549)
		for p in [Vector2(-26., 9.), Vector2(21., -20.), Vector2(9., 22.)]:
			prop(k, "Lantern", p, 2.41, 1., .782)
	else:
		waterfall()
	for i in Atlas.GROVES.size():
		var row = Atlas.GROVES[i]
		var p = Vector2(row.x, row.y)
		prop(k, "Bank", p, -1.211, i * .317, .364)
		prop(
			k,
			"Wisteria" if lake and i % 4 else "Maple" if lake else "Bamboo",
			p,
			-.19,
			i * 2.38,
			1.05 if lake else 1.317
		)
		if not lake:
			prop(k, "Bamboo", p + Vector2(.851, 0.), -.26, i * 1.938, .906)
		for side in [-1, 1]:
			prop(k, "Thicket", p + Vector2(0., side * 1.36), -.09, i * 1.214, 1.39)
			prop(k, "Garden", p + Vector2(side * 1.62, 0.), -.08, i * 1.527, 1.516)
	if not lake:
		for side in [-1, 1]:
			for j in range(7):
				prop(k, "Bamboo", Vector2(side * (12. + 4.713 * j), -30. - 3. * j), -.27, j * 1.073, 1.244)
			var q = Vector2(side * 21., -36.)
			prop(k, "Quay", q, -.486, 1., 1.394)
			prop(k, "Hall", q, -.376, side * -.527, .981)
			prop(k, "Pine", q + Vector2(3.6 * side, -3.), -.518, 1., 1.519)
		var stream = Vector2(.41, -32.)
		for side in [-1, 1]:
			prop(k, "Lamp", stream + Vector2(side * 3.54, 6.), -.134, 0., 1.33)
	preload("res://scripts/meadow.gd").new().sow(self, k)
	populate(k, "Grass", 1640 if lake else 2090, 33., .889 if lake else .883)
	populate(k, "Calendula", 821 if lake else 263, 27., 1.173)
	populate(k, "Lace", 554 if lake else 267, 29., 1.172)


func waterfall():
	var k = Atlas.FOREST
	for i in range(-3, 4):
		var p = Vector2(i * 6.761, -53. + abs(i) * 1.214)
		prop(k, "Ridge", p, -4.9, .121 * i, 1.66, 1.178 + abs(i) * .317, 171.)
		prop(k, "Peak", p - Vector2(0., 14.), -6., i * .41, 2.164, 1.473, 191.)
	var plane = QuadMesh.new()
	plane.size = Vector2.ONE
	for j in range(-3, 4):
		var x = j * 3.31
		var h = 20.7 + abs(j) * 3.736 + .371 * sin(j * 1.482)
		var n = MeshInstance3D.new()
		zones[k].add_child(n)
		n.position = Vector3(x, h * .5 - 1.88, -39.3 - abs(j) * .86)
		n.scale = Vector3(rng.randf_range(3.16, 5.71), h, 1.)
		n.rotation.x = -.167
		n.rotation.y = .19 * cos(j * 2.)
		n.mesh = plane
		n.material_override = fall
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.set_instance_shader_parameter("offset", float(j) * .691)
		ceiling("Peak", n.global_position - Vector3.UP * (h * .34), 1., h / 16.3)
		prop(k, "Shoal", Vector2(x, -36.1), -1.079, j * 1.53, rng.randf_range(1.461, 2.171))


func town():
	var k = Atlas.TOWN
	prop(k, "Stele", Vector2.ZERO)
	prop(k, "Hall", Vector2(0., -23.), .0, .0, 1.17)
	prop(k, "Hall", Vector2(0., 27.), .0, PI, 1.091)
	prop(k, "Stall", Vector2(-10.8, -1.), .0, PI / 2., 1.42)
	market.setup(self)
	for j in [-1, 1]:
		prop(k, "Tower", Vector2(26. * j, 0.), .0, 0., 1.336)
		for m in [-1, 1]:
			prop(k, "House", Vector2(17. * j, 11. * m), 0., -j * PI / 2.)
			prop(k, "House", Vector2(9.6 * j, 21.5 * m), 0., PI if m == 1 else 0.)
			prop(k, "Stall" if m * j < 0 else "Pottery", Vector2(8. * j, 10.5 * m), 0., -j * PI / 2.)
			prop(
				k,
				"Wisteria" if m * j < 0 else "Maple",
				Vector2(4. * j, 16. * m),
				-.091,
				.36 * j,
				.829,
				1.372
			)
			prop(k, "Garden", Vector2(4. * j, 16. * m), -.066, .481, 1.354)
			for z in [6., 13., 19.]:
				prop(k, "Lamp", Vector2(5.83 * j, z * m), -.163, 0., .896, 1., 65.)
			for i in 6:
				prop(
					k,
					"Lantern",
					Vector2(j * (.493 + .924 * i), m * (6.1 if m < 0 else 6.81)),
					3.926 + .027 * i * i,
					0.,
					.652
				)
		prop(k, "House", Vector2(19. * j, .0), 0., -j * PI / 2.)
	for j in 36:
		var d = Vector2.from_angle(j * TAU / 36.)
		var p = d * Atlas.edge(k, d)
		prop(k, "Shoal", p + d * 3.66, -1.42, j * .83, 1.826)
		if j % 4 != 0:
			prop(k, "Wisteria" if j % 3 == 0 else "Maple", p + d * 1.76, -.479, j * .61, 1.288)
		if j % 2 == 0:
			prop(k, "Thicket", p - d * .273, -.09, j * .754, 1.868)
	populate(k, "Grass", 1762, 29., 1.12)


func summit():
	var k = Atlas.SUMMIT
	var dais = prop(k, "Court", Vector2.ZERO, 0., 0., 1.261, 1., 169.)
	dais.find_child("Paving", true, false).material_override = frontier.inlay(self, k, 9.94 / 15.66)
	for j in 12:
		var a = j * TAU / 12.
		var d = Vector2.from_angle(a)
		if j != 9:
			prop(k, "Pillar", d * 17.617, -.821, a, 1.11 if j % 3 else 1.647, 1., 158.)
		prop(k, "Ridge" if j % 2 else "Peak", d * 11., -30.4, a, 1.49, 1.106, 169.)
	for j in 3:
		prop(k, "Peak", Vector2.from_angle(j * TAU / 3.) * 3., -28., j * 1.56, 1.82, .864, 164.)
	for j in range(-2, 3):
		if j == 0:
			continue
		var p = Vector2(j * 19., -41. + abs(j) * 2.)
		prop(k, "Peak", p, -26., j * .71, 2.516, 1.11 + .19 * (2 - abs(j)), 179.)


func skylines():
	for j in 85:
		var p = Vector2.from_angle(j * TAU / 85.) * Vector2(434., 426.) - Vector2(0., 37.)
		var scale0 = rng.randf_range(1.16, 3.178)
		# The skyline is shared with the outlying islands. Push each peak
		# along its original bearing past the far edge of every camera orbit.
		var bearing = p.normalized()
		for k in range(1, Atlas.ORIGINS.size()):
			var center = Atlas.xz(Atlas.ORIGINS[k])
			var radius = Atlas.Storm.HALF.length() if k == Atlas.Storm.ZONE else Atlas.LIMITS[k]
			var reach = radius + 38. + 8.5 * scale0
			var perpendicular = center.cross(bearing)
			if absf(perpendicular) < reach:
				var outer = center.dot(bearing) + sqrt(reach * reach - perpendicular * perpendicular)
				p = bearing * maxf(p.length(), outer)
		prop(0, "Ridge" if j % 3 else "Peak", p, -6., j * .452, scale0, 1.22, 184.)


func signet(j: int):
	var k = 4 if j == 0 else 2
	var p = Atlas.LANDMARKS[j]
	var tint = [Vector3(.237, .97, .861), Vector3(.253, .682, 1.34), Vector3(1.23, .741, .143)][j]
	signs.append(beacon(k, p, tint, 1.39 if j == 0 else 1.))


func beacon(k: int, p: Vector2, tint: Vector3, scale0: float):
	var parent = Node3D.new()
	zones[k].add_child(parent)
	parent.position = Vector3(p.x, Atlas.level(k, p) + .063, p.y)
	var material = land.shader(BEACON)
	material.set_shader_parameter("tint", tint)
	marker_materials.append(material)
	for i in 2:
		var node = MeshInstance3D.new()
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)
		if i == 0:
			var disc = PlaneMesh.new()
			disc.size = Vector2(5.17, 5.17) * scale0
			node.mesh = disc
		else:
			var light = CylinderMesh.new()
			light.top_radius = 1.61 * scale0
			light.bottom_radius = .881 * scale0
			light.height = 10. * scale0
			light.cap_top = false
			light.cap_bottom = false
			node.mesh = light
			node.position.y = 5. * scale0
		node.set_instance_shader_parameter("beam", float(i))
	return parent


func update_signs(mask: int):
	for i in signs.size():
		signs[i].visible = (mask & (1 << i)) == 0


func hour(night: float):
	fall.set_shader_parameter("dusk", night)
	for m in lawns + stalks:
		m.set_shader_parameter("dusk", night)


func quality(q: int):
	detail = q
	botany.quality(q)
	for mat in stalks:
		mat.set_shader_parameter("clip_distance", [23., 37., 46.][q])
	for row in layers:
		var patch = row[0]
		patch.visibility_range_end = row[1] * [.597, 1., 1.316][q]
		var batch = patch.multimesh
		batch.visible_instance_count = ceili(batch.instance_count * [.38, .71, 1.][q])


func update_camera(p: Vector3, hero: Vector3):
	posts.roofs(self, p, hero)
	botany.tint.set_shader_parameter("traveler", hero)
	for k in range(1, zones.size()):
		var dist = zones[k].global_position.distance_to(p)
		if k == Atlas.Storm.ZONE:
			var local = Atlas.local_point(k, p)
			dist = (local.abs() - Atlas.Storm.HALF).max(Vector2.ZERO).length()
		zones[k].visible = dist < [117., 179., 217.][detail]
	for mat in stalks:
		mat.set_shader_parameter("traveler", hero)
	for m in lawns:
		m.set_shader_parameter("aura", land.lacquer.get_shader_parameter("aura"))
		m.set_shader_parameter("origin", land.lacquer.get_shader_parameter("origin"))
