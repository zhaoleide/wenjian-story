extends RefCounted
## The fixed landscape, its street plan and its collision grid are all built
## from District. Only water, lamps and the moving scenery tick in play.
const Atlas = preload("res://scripts/atlas.gd")
const P = Atlas.P
const Paths = preload("res://scripts/footpaths.gd")
const FLOW = preload("res://shaders/river.gdshader")
const WATERLINE = P.WATERLINE
var water = {}
var wheels = []
var boats = []
var beacons = {}
var lights = {}
var floating = []
var marks = []
var lit = -1
var rng = RandomNumberGenerator.new()


func terrain(r, z: int):
	var packed = load("res://art/Province%d.scn" % z)
	var pieces = packed.instantiate()
	r.zones[z].add_child(pieces)
	Paths.build(z, pieces.get_meta("blocked"))
	pieces.remove_meta("blocked")
	r.plain.grasses(r, pieces.get_meta("meadows"), z)
	pieces.remove_meta("meadows")
	var surface = r.ground_material(z)
	for chunk in pieces.get_children():
		chunk.material_override = surface
		chunk.visibility_range_end = 250.
	pieces.get_node("Land_0_0").reparent(r.zones[z])


func build(r):
	for z in P.AREAS:
		rng.seed = z * 1811 + 4931
		var plan = Atlas.District.at(z)
		water[z] = r.land.shader(FLOW)
		water[z].set_shader_parameter("district", z)
		for side in [-1., 1.] if z == P.CITY else [1.]:
			channel(r, z, side)
		if z in P.POOLS:
			pool(r, z)
		for row in plan.props:
			var model = row[0]
			var size = row[2]
			var reach = 85. if model in ["Lamp", "Garden", "TeaBooth", "LionPlinth"] else 186.
			var n = r.prop(z, model, row[1], row[4], row[3], size, row[5], reach)
			match model:
				"FallsMill":
					wheels.append(n.find_child("Waterwheel", true, false))
				"LanternArch", "TeaBooth", "RiverGate":
					r.land.air.source(z, n.global_position + Vector3.UP * size * 3.61)
				"RiverInn", "PhoenixHall", "ShellPavilion":
					r.land.air.source(z, n.to_global(Vector3(0, 3.7, 5.7)))
		if z == P.CITY:
			lanterns(r)
			continue
		for row in plan.trees:
			var p = row[1]
			var at = Atlas.world(z, p, row[4])
			var b = Basis(Vector3.UP, row[3]).scaled(Vector3.ONE * row[2])
			r.plain.batch(r, row[0], p, Transform3D(b, at - Atlas.ORIGINS[z]), 51.)
			r.ceiling(row[0], at, row[2], 1.)
		foliage(r, z, plan)
		r.plain.flush(r, z)
		stones(r, z)


func foliage(r, z, plan):
	# Bloom in clumps along the verges and change species at the river.
	var flower = r.botany.NATIVE[z]
	for i in 2050:
		var p = Vector2(rng.randf_range(-245., 245.), rng.randf_range(-195., 195.))
		if p.length() < 66. or p.length() > P.coast(z, p) - 3. or P.shore(z, p) < 11.:
			continue
		if not plan.free_ground(p, .34) or plan.path_distance(p) < 3.31:
			continue
		var cloud = sin(p.x * .143 + p.y * .063) + cos(p.y * .114 - z)
		if cloud < .36 and P.shore(z, p) > 16.:
			continue
		var model = "GoldenReed" if P.shore(z, p) < 16. and z in [1, 2, 5, 6] else flower
		for j in rng.randi_range(3, 8):
			var q = p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(.0, 1.761)
			var b = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(.74, 1.579))
			r.plain.batch(r, model, q, Transform3D(b, Vector3(q.x, Atlas.level(z, q) - .036, q.y)), 43.)


func pool(r, z):
	# The baked basin clips this surface around the ends of the cove.
	var water_mesh = MeshInstance3D.new()
	water_mesh.name = "Pool"
	var surface = PlaneMesh.new()
	surface.size = Vector2((P.POOL_HALF[z] + P.WIDTH + .4) * 2., 2. * P.WIDTH + .8)
	var data = surface.get_mesh_arrays()
	var uv = PackedVector2Array()
	for p in data[Mesh.ARRAY_VERTEX]:
		uv.append(Vector2(p.z / 10., p.x))
	data[Mesh.ARRAY_TEX_UV] = uv
	water_mesh.mesh = ArrayMesh.new()
	water_mesh.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	water_mesh.material_override = water[z]
	water_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water_mesh.position = Vector3(P.POOLS[z].x, P.DECK[z] + WATERLINE, P.POOLS[z].y)
	water_mesh.rotation.y = -P.POOL_ANGLE[z]
	r.zones[z].add_child(water_mesh)
	# Vary the banks in patches. Reserve clear water along the hull and
	# leave both ends of the bridge open for foot traffic.
	var plants = RandomNumberGenerator.new()
	plants.seed = 733 + z
	var centre = P.POOLS[z]
	for i in 38:
		var a = TAU * (i + plants.randf_range(-.36, .36)) / 38.
		var point = Vector2.from_angle(a) * Vector2(P.POOL_HALF[z] + P.WIDTH, P.WIDTH)
		var edge = P.pool_offset(z, point)
		var normal0 = edge.normalized()
		var local = point - edge
		if z == 6 and absf(normal0.y) < .52:
			continue
		for j in plants.randi_range(1, 4):
			var kind = "Shoal" if j == 0 else "SilkLotus" if j == 1 and i % 3 == 0 else "GoldenReed"
			var radius = plants.randf_range(8.2, 9.07)
			var h = WATERLINE + .29
			var size = plants.randf_range(.47, .84)
			if kind == "SilkLotus":
				radius = plants.randf_range(5.8, 7.57)
				h = WATERLINE - .11
				size = plants.randf_range(1.15, 1.73)
			elif kind == "GoldenReed":
				radius = plants.randf_range(8.76, 9.44)
				h = -.69
				size = plants.randf_range(1.4, 2.5)
			var place = local + normal0 * radius + normal0.orthogonal() * plants.randf_range(-.93, .93)
			var p = centre + place.rotated(P.POOL_ANGLE[z])
			var b = Basis(Vector3.UP, plants.randf() * TAU).scaled(Vector3.ONE * size)
			r.plain.batch(r, kind, p, Transform3D(b, Vector3(p.x, P.DECK[z] + h, p.y)), 46.)


func channel(r, z, side):
	var stream = Node3D.new()
	stream.name = "EastWater" if side > 0. else "WestWater"
	r.zones[z].add_child(stream)
	var vertices = PackedVector3Array()
	var uv = PackedVector2Array()
	var idx = PackedInt32Array()
	var length0 = int(P.end_of_water(z)) + 1
	var along = Vector2.DOWN if z in P.SWAP else Vector2.RIGHT
	for t in range(-length0, length0 + 1):
		for sign0 in [-1., 1.]:
			var p = P.channel(z, t, side) + along * sign0 * 10.
			vertices.append(Vector3(p.x, P.DECK[z] + WATERLINE, p.y))
			uv.append(Vector2(sign0, t))
		if t > -length0:
			var j = vertices.size() - 1
			idx.append_array(PackedInt32Array([j - 3, j - 1, j, j - 3, j, j - 2]))
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_INDEX] = idx
	var river = MeshInstance3D.new()
	river.mesh = ArrayMesh.new()
	river.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	river.material_override = water[z]
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stream.add_child(river)
	for i in [-1, 0, 1]:
		var at = P.channel(z, i * P.spacing(z), side)
		var bridge = r.prop(z, "RainSpan", at, .0, PI * .5 if z in P.SWAP else .0, 1., 1., 179.)
		bridge.find_child("Causeway", true, false).material_override = r.land.deck
		for j in [-1., 1.]:
			for k in [-1., 1.]:
				r.land.air.source(z, bridge.to_global(Vector3(j * 8., 3.56, k * 3.62)))
	# Sight lines down the city canals alternate covered boats with lighted streets.
	if z == P.CITY:
		for t in [-147., -59., 51., 142.]:
			var p = P.channel(z, t, side) + Vector2(side * (3.7 if t < .0 else -3.7), 0)
			var n = r.prop(z, "SilkBarge", p, WATERLINE, side * PI * .5, .71, .91, 151.)
			boats.append([n, n.position, t + side])
			r.land.air.source(z, n.global_position + Vector3.UP * 2.7)
		return
	for i in range(-length0 + 9, length0 - 8, 6):
		if absf(P.bridge_delta(z, i)) < 7.:
			continue
		var p = P.channel(z, i) + along * (9.69 if i % 4 == 0 else -9.69)
		var model = "GlassIce" if z == 8 else "OchreStack" if z == 9 else "Shoal"
		r.prop(z, model, p, -1.721, rng.randf() * TAU, rng.randf_range(.53, .927) if z in [8, 9] else 1.27)


func lanterns(r):
	for i in Atlas.District.Wards.STOPS.size():
		var p = Atlas.District.Wards.STOPS[i]
		var marker = r.beacon(P.CITY, p, Vector3(1.56, .896, .334), .348)
		var lamp = r.land.carving("Lantern", false, true)
		marker.add_child(lamp)
		lamp.position.y = 3.89
		lamp.scale = Vector3.ONE * .84
		lamp.hide()
		floating.append(lamp)
		marks.append(marker.get_child(0).material_override)


func stones(r, z):
	beacons[z] = {}
	lights[z] = []
	for i in Atlas.Storm.CAMPS:
		var p = Atlas.Country.site(z, i) + Vector2(7., -6.)
		if i < 3:
			p = Atlas.Country.site(z, i) + Vector2(4.3, 4.7)
		var post = r.prop(z, "StormPost", p, -.06, .0, .89, 1., 87.)
		lights[z].append(post.find_child("SpiritKey", true, false))
		var beacon = r.beacon(z, p, Vector3(.183, 1.236, .965), .385)
		beacon.visible = false
		beacons[z][i] = beacon
	for i in [18, 19]:
		r.beacon(z, P.site(z, i), Vector3(1.337, .331, .065), .71)


func sync(g, all_areas := false):
	var city = all_areas or g.zone == P.CITY
	if city and lit != g.wild.town.lanterns:
		lit = g.wild.town.lanterns
		for i in floating.size():
			var visited = g.wild.town.done(i)
			floating[i].visible = visited
			marks[i].set_shader_parameter(
				"tint", Vector3(.087, .753, .586) if visited else Vector3(1.56, .896, .334)
			)
	if city:
		var t = g.wild.town
		floating[t.YARD].visible = t.done(t.YARD) and t.drill <= .0
	if all_areas:
		for z in beacons:
			sync_field(z, g.wild.book(z))
	elif beacons.has(g.zone):
		sync_field(g.zone, g.wild.book(g.zone))


func sync_field(z: int, book):
	for i in beacons[z]:
		beacons[z][i].visible = book.done(i)


func quality(q):
	for surface in water.values():
		surface.set_shader_parameter("steps", [0, 8, 14][q])


func wind(t: float, dusk: float):
	for surface in water.values():
		surface.set_shader_parameter("dusk", dusk)
		surface.set_shader_parameter("clock", t)
	if lit > 0 and floating[0].get_parent().is_visible_in_tree():
		for i in floating.size():
			if floating[i].visible:
				floating[i].position.y = 3.97 + .203 * sin(t * 1.66 + i)
				floating[i].rotation.z = .108 * sin(t * 2.315 + i * .89)
				floating[i].rotation.y = t * .541 + i * 2.4
	for wheel in wheels:
		wheel.rotation.x = -.183 * t
	for row in boats:
		var boat = row[0]
		var phase = t * .72 + row[2]
		boat.position = (
			row[1] + Vector3(.051 * cos(phase), .067 * sin(phase * 1.65), .54 * sin(phase * .23))
		)
		boat.rotation.z = .019 * sin(phase + .53)
	for group in lights.values():
		if not group[0].is_visible_in_tree():
			continue
		for j in group.size():
			group[j].rotation.y = .69 * t + j * .787
			group[j].position.y = 2.53 + .109 * sin(t * 1.882 + j)
