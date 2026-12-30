extends RefCounted
## Detailed pieces are shared only where their silhouettes or moving parts
## matter. Grove trunks are batched in cells and short grass fades first.
const Atlas = preload("res://scripts/atlas.gd")
const Plain = Atlas.Storm
const Grove = Atlas.Groves
const K = Plain.ZONE
const FLOW = preload("res://shaders/river.gdshader")
var dial
var pearl
var lights = {}
var posts = {}
var water: ShaderMaterial
var rng = RandomNumberGenerator.new()
var groups = {}
var source = {}


func build(r):
	rng.seed = 20335
	Grove.grow()
	channel(r)
	for row in Grove.HOUSES:
		var p = Vector2(row.x, row.y)
		var house = r.prop(K, "DrownedHouse", p, -.29, row.z, 1., 1., 151.)
		r.land.air.source(K, house.to_global(Vector3(-1.33, 2.91, 3.1)))
		r.prop(K, "Thicket", p + Vector2(3., -3.).rotated(-row.z), -.19, row.z, 1.8)
	for row in Grove.OUTCROPS:
		var p = Vector2(row[1], row[2])
		var n = r.prop(K, row[0], p, row[6], row[3], row[4], row[5], 186.)
		if row[0] == "CloudSpire":
			r.land.rain.conductor(n, Vector3(0, 12.29, 0))
		if row[0] == "Tower":
			r.land.rain.conductor(n, Vector3(0, 18.5, 0))
		if row[0] == "ThunderHall":
			r.land.rain.conductor(n, Vector3(0, 23.65, 0))
	r.prop(K, "TempestGate", Vector2(112, 112), -.19, 0., 1., 1., 196.)
	var top = r.prop(K, "SummitDial", Plain.SUMMIT, .04, 0., 1., 1., 217.)
	# Leave the floor intact while fading the orbit or railings in front of the player.
	top.find_child("Altar", true, false).material_override = r.land.deck
	dial = top.find_child("Meridian", true, false)
	pearl = top.find_child("Lodestar", true, false)
	r.land.rain.conductor(top, Vector3(0, 10, 0))
	for i in Plain.CAMPS:
		var anchor = Atlas.Country.site(K, i)
		var p = anchor + Vector2(-7., -6.)
		if i == 0:
			p = Vector2(8., 4.)
		var post = r.prop(K, "StormPost", p, -.03, 0., 1., 1., 82.)
		lights[i] = post.find_child("SpiritKey", true, false)
		posts[i] = r.beacon(K, p, Vector3(.121, 1.29, 1.07), .405)
		posts[i].visible = false
	for row in Grove.trees:
		var model = "MistCedar" if row[0] == "Pine" else row[0]
		var p = row[1]
		var scale0 = row[3]
		var root = Vector3(p.x, Atlas.level(K, p) - .19, p.y)
		var pose = Transform3D(Basis(Vector3.UP, row[2]).scaled(Vector3.ONE * scale0), root)
		batch(r, model, p, pose, 48.)
		r.ceiling(model, root + Atlas.ORIGINS[K], scale0, 1.)
	plant(r)
	flush(r, K)


# Flush once per district. Keep batches spatial so distant foliage can be culled.
func flush(r, zone):
	for name0 in groups:
		var raw = source[name0]
		var short = name0 == "Grass" or name0 in r.botany.NATIVE
		for part in raw.find_children("*", "MeshInstance3D", true, false):
			for cell in groups[name0].values():
				var batch0 = MultiMesh.new()
				batch0.transform_format = MultiMesh.TRANSFORM_3D
				batch0.mesh = part.mesh
				batch0.instance_count = cell.size()
				for i in cell.size():
					batch0.set_instance_transform(i, cell[i] * part.transform)
				var patch = MultiMeshInstance3D.new()
				if name0 == "MistCedar":
					patch.name = "Cedar" + str(patch.get_instance_id())
				patch.multimesh = batch0
				patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				patch.material_override = (
					r.botany.tint if short and name0 != "Grass" else part.material_override
				)
				patch.visibility_range_end = 43. if short else 147.
				patch.visibility_range_end_margin = 4.
				patch.lod_bias = .32
				r.zones[zone].add_child(patch)
				if short:
					r.layers.append([patch, 43.])
		raw.free()
	groups.clear()
	source.clear()


func batch(r, model, p, pose, span):
	if not source.has(model):
		source[model] = r.land.carving(model, false, true)
		groups[model] = {}
	var key0 = Vector2i((p / span).floor())
	if not groups[model].has(key0):
		groups[model][key0] = []
	groups[model][key0].append(pose)


func grasses(r, cells, zone := K):
	if cells.is_empty():
		return
	var meadow = r.botany.scatter
	var brush = meadow.tufts(true)
	var mat = ShaderMaterial.new()
	mat.shader = meadow.BRUSH
	mat.set_shader_parameter("zone", zone)
	mat.set_shader_parameter("prairie", zone == K)
	mat.set_shader_parameter("autumn", zone == 2 or zone == 6 or zone == 9)
	mat.set_shader_parameter("plain_origin", Atlas.xz(Atlas.ORIGINS[zone]))
	r.stalks.append(mat)
	var random = RandomNumberGenerator.new()
	random.seed = 1747
	for cell in cells.values():
		var poses = []
		for v in cell:
			var p = Vector3(v.x, v.y, v.z)
			var b = Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3(1.21, v.w, 1.21))
			poses.append(Transform3D(b, p))
		var batch0 = MultiMesh.new()
		batch0.transform_format = MultiMesh.TRANSFORM_3D
		batch0.mesh = brush
		meadow.plant(batch0, poses)
		var patch = MultiMeshInstance3D.new()
		patch.multimesh = batch0
		patch.material_override = mat
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.visibility_range_end = 42.
		patch.visibility_range_end_margin = 3.
		r.zones[zone].add_child(patch)
		r.layers.append([patch, 42.])


func plant(r):
	# Island-wide patches follow the windward ridges, paths and stream.
	for i in 5600:
		var p = Vector2(rng.randf_range(-246., 246.), rng.randf_range(-196., 196.))
		if p.length() < 64. or p.length() > Plain.coast(p) - 3.41 or p.distance_to(Plain.SUMMIT) < 16.5:
			continue
		var river = absf(p.x - Plain.river(p.y))
		if river < 10.5 or Grove.path_distance(p) < 3.31:
			continue
		var blades = "Grass"
		var flourish = "BlueOrchid" if p.x > -81. else "AmberLily"
		if p.y > 82. or river < 20.:
			flourish = "GoldenReed"
		elif p.x > 94. and p.y < -86.:
			flourish = "SpringIris"
		var cloud = sin(p.x * .097) * sin(p.y * .134) + cos(p.y * .153 + p.x * .061)
		if cloud < -.41:
			continue
		for j in range(2, 7 if cloud > .261 else 4):
			var q = p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(.11, 1.842)
			var root = Vector3(q.x, Atlas.level(K, q) - .07, q.y)
			var size = rng.randf_range(.77, 1.84)
			var pose = Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), root)
			batch(r, flourish if j == 2 and cloud > .37 else blades, q, pose, 30.)


func channel(r):
	# The bank follows the same curve as the footpath solver. The ribbon
	# intersects the carved bed under each bank to avoid floating edges.
	var stream = Node3D.new()
	stream.name = "Watercourse"
	r.zones[K].add_child(stream)
	var points = PackedVector3Array()
	var uv = PackedVector2Array()
	var idx = PackedInt32Array()
	for z in range(-177, 178):
		for s in [-1., 1.]:
			points.append(Vector3(Plain.river(z) + s * 10., .17, z))
			uv.append(Vector2(s, z))
		if z > -177:
			var j = points.size() - 1
			idx.append_array(PackedInt32Array([j - 3, j - 1, j, j - 3, j, j - 2]))
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_INDEX] = idx
	var ribbon = MeshInstance3D.new()
	ribbon.name = "River"
	ribbon.mesh = ArrayMesh.new()
	ribbon.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	water = r.land.shader(FLOW)
	ribbon.material_override = water
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stream.add_child(ribbon)
	for z in Plain.BRIDGES:
		var bridge = r.prop(K, "RainSpan", Vector2(Plain.RIVER_X, z), .0, .0, 1., 1., 165.)
		bridge.find_child("Causeway", true, false).material_override = r.land.deck
		for side in [-1, 1]:
			for t in [-1, 1]:
				r.land.air.source(K, bridge.to_global(Vector3(t * 8., 3.56, side * 3.62)))
				r.prop(K, "Lamp", Vector2(Plain.RIVER_X + 14. * t, z + side * 4.16), -.07, .0, 1.37)
	for j in range(-2, 3):
		var n = MeshInstance3D.new()
		n.name = "Waterfall" if j == 0 else "Mist%d" % j
		n.mesh = QuadMesh.new()
		n.mesh.size = Vector2(4.1, 20. + j * 1.7)
		n.position = Vector3(Plain.river(-173.) + j * 2.66, 8.9 + j * .85, -173. + absf(j) * .7)
		n.rotation.x = -.179
		n.material_override = r.fall
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = 163.
		n.set_instance_shader_parameter("offset", j * 1.1)
		stream.add_child(n)
		r.register(n.global_position, 3.1, 14.)
	for i in 67:
		var z = -172. + 5.17 * i
		if Plain.crossing(z) < 12.:
			continue
		var s = -1 if i % 2 == 0 else 1
		r.prop(
			K,
			"Shoal",
			Vector2(Plain.river(z) + s * 9.48, z),
			-1.77,
			rng.randf() * TAU,
			rng.randf_range(.82, 1.6)
		)


func sync(g, all_areas := false):
	if all_areas or g.zone == K:
		for i in posts:
			posts[i].visible = g.wild.plain.done(i)


func wind(time: float, night: float, flash: float):
	if not is_instance_valid(dial) or not dial.is_visible_in_tree():
		return
	dial.rotation.y = time * .226
	pearl.rotation = Vector3(.17 * sin(time * .45), -time * .39, .16 * cos(time * .55))
	water.set_shader_parameter("clock", time)
	water.set_shader_parameter("dusk", night)
	water.set_shader_parameter("flash", flash)
	for i in lights:
		lights[i].rotation.y = .54 * time + i * .533
		lights[i].position.y = 2.53 + .126 * sin(time * 1.861 + i)
