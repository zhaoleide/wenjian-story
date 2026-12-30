extends RefCounted
## Layout in the same local coordinate frame as the collision and spawn tables.
const Atlas = preload("res://scripts/atlas.gd")
const Meadow = preload("res://scripts/meadow.gd")
const INLAY = preload("res://shaders/sanctuary.gdshader")
const WEATHER = preload("res://shaders/weather.gdshader")
const PALETTE = [
	"8494b2",
	"8bdb91",
	"ffc0be",
	"b2b9ff",
	"eab071",
	"60bda9",
	"ffadc6",
	"68d5fd",
	"bfedff",
	"ff7538",
	"ff6439",
	"64e9c2",
	"55bcf9",
	"80d9ff",
	"ffc672"
]
const GROVE_MODELS = {
	5: ["Pine", "Pine", "Maple", "Pine", "MoonDrum"],
	6: ["Blossom", "Blossom", "Blossom", "Wisteria", "Blossom"],
	7: ["CloudSpire", "Pine", "Pine", "CloudSpire"],
	8: ["FrostFir", "GlassIce", "FrostFir", "GlassIce", "FrostFir"],
	9: ["CinderCrag", "CinderCrag", "Crucible", "CinderCrag"]
}
const HEIGHTS = {
	"MoonDrum": Vector2(4.5, 8.1),
	"WolfStockade": Vector2(4.8, 6.7),
	"Blossom": Vector2(6.3, 8.1),
	"MoonBridge": Vector2(12.4, 8.2),
	"ThunderHall": Vector2(16.2, 23.75),
	"CloudSpire": Vector2(2.72, 12.64),
	"DragonPier": Vector2(4.1, 27.1),
	"SkyClock": Vector2(7.8, 7.91),
	"Span": Vector2(6.68, 10.33),
	"FrostFir": Vector2(3.6, 9.51),
	"GlassIce": Vector2(3.29, 6.1),
	"CinderCrag": Vector2(3.22, 6.18),
	"Crucible": Vector2(5.82, 10.57),
	"VixenArch": Vector2(8.3, 11.),
	"SoulLight": Vector2(1.2, 5.91),
	"GraveArch": Vector2(9.4, 15.2),
	"SkyJian": Vector2(3.91, 18.1),
	"DragonGate": Vector2(11.4, 19.5),
	"Reliquary": Vector2(.68, .835)
}
var areas
var rng = RandomNumberGenerator.new()
var caches = {}


func arrange(regions):
	areas = weakref(regions)
	for k in range(5, 15):
		rng.seed = 8467 + 817 * k
		if k < 10:
			valley(k)
		else:
			chamber(k)
	for k in Atlas.FIELDS:
		var p = Atlas.SECRETS[k]
		var box = put(k, "Reliquary", p, -.041, atan2(-p.x, -p.y), 1.14)
		caches[k] = box
		var beam = regions.beacon(k, p, Vector3(1.19, .689, .151), .54)
		beam.reparent(box)
	for k in Atlas.CAMPAIGN:
		if k and k != 7:
			motes(k)


func show_caches(mask: int):
	for k in caches:
		caches[k].visible = not mask & (1 << k)


func put(k: int, model: String, p: Vector2, h = .0, turn = .0, size = 1., vertical = 1., distance = 135.):
	return areas.get_ref().prop(k, model, p, h, turn, size, vertical, distance)


func margin(k: int, angle: float, extra: float):
	var d = Vector2.from_angle(angle)
	return d * (Atlas.edge(k, d) + extra)


func valley(k: int):
	var regions = areas.get_ref()
	# Internal cover must always correspond to a collidable grove.
	var stands = Atlas.groves(k)
	for j in stands.size():
		var at = Vector2(stands[j].x, stands[j].y)
		var model = GROVE_MODELS[k][j]
		var size = (
			.452
			if model in ["Crucible", "MoonDrum"]
			else .769 if model in ["CloudSpire", "CinderCrag"] else 1.131
		)
		var yaw = atan2(-at.x, -at.y)
		put(k, model, at, -.13, yaw, size)
		if k <= 6:
			for s in [-1, 1]:
				put(k, "Garden", at + Vector2(s * 1.3, .013), -.08, j * 2.47, 1.461)
				put(k, "Thicket", at + Vector2(.016, s * 1.19), -.08, j * 2.31, 1.123)
		else:
			put(k, "Shoal", at, -.587, yaw + .79, 1.11)
			if k == 8:
				put(k, "GlassIce", at + Vector2(.78, .91), -.03, yaw, .42)
	# The southern edge is low so pilots can see the battlefield on approach.
	for i in 50:
		var a = TAU * i / 50. + rng.randf_range(-.018, .018)
		var d = Vector2.from_angle(a)
		var yaw = -PI * .5 - a
		var size = rng.randf_range(.861, 1.659)
		var p = margin(k, a, 2.29)
		if i % 2 == 0:
			put(k, "Shoal", margin(k, a, 4.327), -1.42, yaw, 1.734 * size)
		if d.y < -.77 or d.y > .56 and i % 3 != 1:
			continue
		match k:
			5:
				put(k, "Pine" if i % 6 != 0 else "Maple", p, -.336, a, size * 1.211)
				if i % 3 == 0:
					put(k, "WolfStockade", margin(k, a, 1.26), -.221, yaw, 1.123)
			6:
				put(k, "Blossom" if i % 3 else "Wisteria", p, -.314, a, size)
				if i % 4 == 0:
					put(k, "Lamp", margin(k, a, .57), -.121, yaw, 1.317)
			7:
				if i % 6 == 0:
					put(k, "CloudSpire", p, -.43, yaw, .55 + size * .432)
				elif i % 3 == 0:
					put(k, "Pine", p, -.38, a, size * 1.47)
				else:
					put(k, "Ridge", margin(k, a, 6.41), -3.53, yaw, .721 * size, .658)
			8:
				put(k, "FrostFir", p, -.336, a, size * 1.262)
				if i % 2 == 0:
					put(k, "GlassIce", p, -.36, a, .91)
			9:
				put(k, "CinderCrag", p, -.528, a, size, 1.28)
				if i % 7 == 0:
					put(k, "Crucible", p, -1.37, yaw, .816)
	for i in range(-7, 8):
		var a = -PI * .5 + i * .246
		if abs(i) < 2:
			continue
		var p = margin(k, a, rng.randf_range(14., 19.))
		if k == 7:
			p += Vector2.from_angle(a) * 22.
			if abs(i) == 2:
				p.y -= 13.
		var size = rng.randf_range(1.294, 2.286)
		put(k, "Peak" if i % 2 else "Ridge", p, -6.14, a, size, 1.34 if k == 8 else .914, 179.)
		if k == 8:
			put(k, "GlassIce", p, -1.111, a, 2.44, 2.11, 167.)
		if k == 9:
			put(k, "CinderCrag", p + Vector2(0, -18.) if abs(i) < 3 else p, -2.24, a, 3.68, 1.711, 161.)
	match k:
		5:
			put(k, "MoonDrum", Vector2(0, -44), -.75, 0, 2.246)
			for s in [-1, 1]:
				for i in 3:
					put(
						k,
						"WolfStockade",
						Vector2(s * (10.67 + i * 9.76), -41.82 + 3.68 * i),
						-.416,
						-s * .281,
						1.326
					)
				if s == 1:
					put(k, "Tower", Vector2(s * 18.6, -45.), -1.476, -s * .216, 1.14)
				put(k, "Pine", Vector2(s * 23., -41.7), -.76, -s * .17, 2.26)
		6:
			var p0 = Atlas.P
			var bridge = put(
				k,
				"MoonBridge",
				p0.POOLS[k],
				-4.91 * p0.ARCH_SCALE * p0.ARCH_HEIGHT,
				-p0.POOL_ANGLE[k],
				p0.ARCH_SCALE,
				p0.ARCH_HEIGHT
			)
			for part in bridge.find_children("*", "MeshInstance3D", true, false):
				part.material_override = regions.land.deck
			for s in [-1, 1]:
				var p = Vector2(s * 30., -46. + s * 4.42)
				put(k, "Quay", p, -1.15, 0., 2.32)
				put(k, "Tower", p, -1.12, -s * .38, 1.413)
				put(k, "Hall", p + Vector2(s * 11., 5.), -1.25, -s * .28, 1.372)
				for i in 4:
					put(k, "Blossom", p + Vector2((2 + i * 5.81) * s, 6.3), -.943, i * .827, 1.78)
		7:
			var hall = put(k, "ThunderHall", Vector2(-1.6, -54.2), -1.46, .041, 1.183, 1., 204.)
			regions.land.rain.conductor(hall, Vector3(0, 23.65, 0))
			for s in [-1, 1]:
				var spire = put(
					k, "CloudSpire", Vector2(17.8 * s, -39.86), -.313, -s * .39, 1.381 if s < 0 else 1.149
				)
				regions.land.rain.conductor(spire, Vector3(0, 12.29, 0))
				put(k, "Pine", Vector2(s * 22.5, -39.16), -.57, -s * .46, 1.841)
				put(k, "Pine", Vector2(s * 26., -37.66), -.48, .847, 1.316)
				put(k, "Tower", Vector2(s * 30.6, -47.68), -1.06, -s * .44, 1.193 if s < 0 else .913)
				put(k, "Ridge", Vector2(s * 33.6, -61.17), -7.61, .78 * s, 1.292, 1.143)
				for i in 3:
					put(
						k, "Shoal", Vector2(s * (19.43 + i * 4.23), -38.4 + 1.2 * i), -.932, -s * .29, 1.677
					)
				for i in 4:
					put(
						k,
						"Lamp",
						Vector2(s * (4.79 + i * .66), -42.1 + i * 2.),
						-.21,
						s * .141,
						1.321 - .08 * i
					)
			regions.land.rain.shrine(hall)
		8:
			for i in range(-5, 6):
				if abs(i) < 3:
					continue
				var p = Vector2(8. * i, -52. + 1.36 * abs(i) + rng.randf_range(-2., 2.))
				put(k, "GlassIce", p, -1.42, .379 * i, 2.97 + 1.34 * cos(i * 1.39), 1.463)
				put(
					k,
					"FrostFir",
					p + Vector2(1.171, 6.8 + rng.randf_range(-1., 3.)),
					-.541,
					i * .211,
					rng.randf_range(.98, 2.141)
				)
		9:
			put(k, "Crucible", Vector2(0, -42.), -1.4, 0., 2.29)
			for s in [-1, 1]:
				for i in 4:
					put(
						k,
						"CinderCrag",
						Vector2(s * (13. + i * 7.6), -70. + i * 5.121),
						-2.016,
						i * .384,
						3.71 - i * .31,
						1.688
					)
	if k in [5, 6, 7]:
		Meadow.new().sow(regions, k)
	if k in [5, 6]:
		regions.populate(k, "Grass", 1142, 33., .827)
		regions.populate(k, "Calendula" if k == 5 else "Lace", 466, 24., 1.17)


func inlay(r, k: int, size: float):
	var mat = r.land.shader(INLAY)
	mat.set_shader_parameter("zone", k)
	mat.set_shader_parameter("tint", Color(PALETTE[k]))
	mat.set_shader_parameter("scale0", size)
	mat.set_shader_parameter("stone", r.SURFACES.street)
	mat.set_shader_parameter("decor", preload("res://art/court.webp"))
	mat.set_shader_parameter("inlay", load("res://art/Courts/Inlay%d.png" % k))
	r.lawns.append(mat)
	r.sway.append(mat)
	return mat


func chamber(k: int):
	var r = areas.get_ref()
	var edge = Atlas.LIMITS[k]
	var size = (edge + .69) / 15.67
	put(k, "Dais", Vector2.ZERO, 0., 0., size, 1., 184.)
	var mat = inlay(r, k, size)
	var floor0 = MeshInstance3D.new()
	floor0.mesh = PlaneMesh.new()
	floor0.mesh.size = Vector2(31.76, 31.76) * size
	floor0.material_override = mat
	floor0.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.zones[k].add_child(floor0)
	if k == 12:
		r.land.rain.coat(k, floor0, size)
		vault(r)
		return
	var shrine = ["VixenArch", "GraveArch", "", "SkyJian", "DragonGate"][k - 10]
	var pillar = ["Lamp", "SoulLight", "", "SkyJian", "Pillar"][k - 10]
	var y0 = Atlas.ORIGINS[k].y
	for j in 16:
		var angle = TAU * j / 16
		var d = Vector2.from_angle(angle)
		var yaw = -PI * .5 - angle
		var is_gate = j in [11, 12, 13]
		var base = d * (edge + 6.13)
		var block = "CinderCrag" if k == 10 else "Ridge" if k in [11, 12] else "Peak"
		var scale0 = rng.randf_range(.86, 1.59)
		if not is_gate:
			var far = d * (edge + rng.randf_range(16.2, 25.1))
			if k == 10:
				put(k, block, far, -y0 - 2.3, angle, 3.67, scale0 * 1.49, 156.)
				put(k, "Maple", base, -3., angle, 1.74)
			elif k == 11:
				put(k, block, far, -y0 - 3.3, angle, 1.76, scale0 * 1.24, 162.)
				if j % 2:
					put(k, "Pine", base, -1.4, angle, 1.146)
			else:
				put(k, block, far, -y0 - 6.4, angle, 2.11, scale0 * 1.278, 182.)
			if j % 2 == 0 or k in [10, 11, 13]:
				var height = [1.81, 1.149, .827, .617, 1.057][k - 10]
				put(k, pillar, d * (edge + 2.35), -.12, yaw, scale0 * height, 1., 152.)
			if k == 10:
				put(k, "Lantern", d * (edge + 1.76), 4.721 + 1.13 * sin(angle * 3.), angle, 1.35)
			if k == 13:
				for i in 3:
					put(
						k,
						pillar,
						d.rotated(.095 * i) * (edge + 4.78 + i * .73),
						-1.1,
						yaw + .477 * i,
						.239 + scale0 * .121
					)
		# The foot of each elevated temple meets the water.
		put(k, "Peak", d * (edge * .69), -y0 - 6.36, angle, (y0 + 4.43) / 16.4, 1., 151.)
	var anchor = Vector2(0., -edge - [5., 6.7, 4.9, 4.2, 5.6][k - 10])
	put(
		k,
		shrine,
		anchor,
		-.743,
		0.,
		1.147 if k == 13 else .92 if k == 14 else 1.127 if k in [11, 12] else 1.282,
		1.,
		179.
	)
	for s in [-1, 1]:
		var p = anchor + Vector2(17.8 * s, -4.)
		put(k, "Ridge", p, -y0 - 5., .81 * s, 1.913, (y0 + 22.) / 29., 184.)
		match k:
			10:
				put(k, "VixenArch", Vector2(s * (edge + 5.1), -7.), -.418, -s * 1.31, .821)
				put(k, "Crucible", Vector2(s * 13.44, -edge), -.572, 0., .76)
			11:
				for i in 4:
					put(
						k,
						"SoulLight",
						Vector2(s * (4.68 + 3.109 * i), -edge - 2.41 + .58 * i),
						-.284,
						0.,
						1.621 - .213 * i
					)
			13:
				for i in 5:
					put(
						k,
						"SkyJian",
						Vector2(s * (3.9 + i * 3.94), anchor.y - 2.2 + 1.16 * i),
						-1.5,
						-s * .33,
						1.023 - .146 * i
					)
			14:
				for i in 5:
					var n = MeshInstance3D.new()
					n.mesh = QuadMesh.new()
					n.mesh.size = Vector2(5.86, 42.)
					n.position = Vector3((10.6 + i * 3.21) * s, 1.89, anchor.y - 6.3 + i * 2.84)
					n.material_override = r.fall
					n.rotation.y = -s * .61
					n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					n.set_instance_shader_parameter("offset", i * .427)
					r.zones[k].add_child(n)
					r.ceiling("Peak", n.global_position, .72, 1.964)


func vault(regions):
	var k = 12
	var clock = put(k, "SkyClock", Vector2(0, -24.), 7.46, .0, 1.)
	regions.land.rain.orrery(clock)
	var points = []
	for j in 12:
		# A continuous chain hangs between the piers, outside the dodge space.
		var a = j * TAU / 12.
		var b = a + PI / 12.
		var d = Vector2(sin(a), -cos(a))
		var e = Vector2(sin(b), -cos(b))
		var pier = put(k, "DragonPier", e * 25.2, -.51, -b, 1., 1., 165.)
		points.append([pier.to_global(Vector3(0, 9.85, 3.883)), 7.71, 8.481, 1.])
		points.append([pier.to_global(Vector3(0, 2.56, 2.947)), 4.63, 6.16, 1.])
		put(k, "Span", d * (25.2 * cos(PI / 12)), 13.02, -a, 1., 1., 165.)
		put(k, "Peak", d * 12., -19.46, a, 1.064, 1., 156.)
		put(
			k,
			"Ridge",
			d * (56.64 + 5.14 * cos(a * 3.)),
			-18.8,
			a * .879,
			1.912,
			1.336 + .214 * cos(a * 5.),
			183.
		)
		if j % 3 == 2:
			put(k, "Tower", d * 33.5, -8.94, -a + .485, 1.28, 1.06, 155.)
		if j != 0:
			var n = MeshInstance3D.new()
			n.mesh = QuadMesh.new()
			n.mesh.size = Vector2(4.7 if j % 2 else 7.3, 39.1)
			n.position = Vector3(d.x * 31., 3.24, d.y * 31.)
			n.rotation.y = -a
			n.material_override = regions.fall
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.set_instance_shader_parameter("offset", j * .343)
			n.set_instance_shader_parameter("subterranean", true)
			regions.zones[k].add_child(n)
	regions.land.rain.scatter(12, points)


func motes(k: int):
	var r = areas.get_ref()
	var node = MultiMeshInstance3D.new()
	var batch = MultiMesh.new()
	var mat = r.land.shader(WEATHER)
	r.sway.append(mat)
	mat.set_shader_parameter("zone", k)
	mat.set_shader_parameter("tint", Color(PALETTE[k]))
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = QuadMesh.new()
	batch.instance_count = 1800 if k in [6, 8] else 1040 if k in [7, 9] else 522
	var width = Atlas.LIMITS[k] + 3.
	for i in batch.instance_count:
		var p = Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * width
		batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(p.x, Atlas.level(k, p), p.y)))
		batch.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	node.multimesh = batch
	node.custom_aabb = AABB(
		Vector3(-width - 4., -3., -width - 4.), Vector3(2. * width + 8., 19., 2. * width + 8.)
	)
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 82.
	r.zones[k].add_child(node)
	r.layers.append([node, 82.])
