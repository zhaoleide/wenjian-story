extends RefCounted
## One native plant and a contrasting companion in each of nine regions.
## Keep garden layouts independent of combat RNG and the order maps load.
const Atlas = preload("res://scripts/atlas.gd")
const NATIVE = [
	"AmberLily",
	"WhorlFern",
	"SilkLotus",
	"",
	"CapePeony",
	"GoldenReed",
	"SpringIris",
	"BlueOrchid",
	"SnowStar",
	"EmberFern"
]
const COMPANION = [4, 6, 5, -1, 0, 1, 4, 6, 7, 0]
const SIZE = [1.17, 1.31, 1.13, .0, 1.31, 1.09, 1.21, 1.13, 1.26, 1.19]
var beds = {}
var tint: ShaderMaterial
var rng = RandomNumberGenerator.new()
var scatter = preload("res://scripts/meadow.gd").new()


func build(r):
	tint = r.land.shader(preload("res://shaders/petals.gdshader"))
	r.sway.append(tint)
	r.lawns.append(tint)
	for k in Atlas.FIELDS + [0, 4]:
		beds[k] = []
		rng.seed = 77139 + 301 * k
		for companion in [false, true]:
			var species = COMPANION[k] if companion else k
			var raw = r.land.carving(NATIVE[species], false, true)
			var mesh = raw.find_children("*", "MeshInstance3D", true, false)[0].mesh
			var bins = {}
			for p in locations(k, companion):
				var root = Vector3(p.x, r.ground(k, p) - .039, p.y)
				var scale = SIZE[species] * rng.randf_range(.69, 1.39) * (.763 if companion else 1.)
				var entry = Basis(Vector3.UP, TAU * rng.randf()).scaled(Vector3.ONE * scale)
				var id = Vector2i((p / 25.).floor())
				if not bins.has(id):
					bins[id] = []
				bins[id].append(Transform3D(entry, root))
			for bin in bins.values():
				var patch = MultiMeshInstance3D.new()
				var batch = MultiMesh.new()
				batch.transform_format = MultiMesh.TRANSFORM_3D
				batch.mesh = mesh
				scatter.plant(batch, bin)
				patch.multimesh = batch
				patch.material_override = tint
				patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				patch.lod_bias = .51
				patch.visibility_range_end = 41.
				patch.visibility_range_end_margin = 2.
				r.zones[k].add_child(patch)
				r.layers.append([patch, 41.])
				beds[k].append(patch)
			raw.free()


func locations(k, second):
	var sites = []
	if k == 0:
		# Twin crescents against the outside of the courtyard parapet.
		for side in [-1., 1.]:
			for i in 19:
				var z = rng.randf_range(-6.52, 7.23)
				sites.append(Vector2(side * sqrt(144. - z * z) * rng.randf_range(.879, .978), z))
	elif k == 4:
		for side in [-1., 1.]:
			for row in [4.27, 10.11, 16.34, 22.46]:
				for sign0 in [-1., 1.]:
					for j in 3:
						sites.append(
							Vector2(side * (4.39 + rng.randf_range(-.56, .58)), sign0 * (row + j * .57))
						)
	else:
		var count = 28 if second else 50
		for i in count:
			var c = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(6., 21. if i < 13 else 68.)
			# Frame each trailhead. Leave room for nearby warning circles and
			# keep the painted boundary and the cave floor uncovered.
			if i < 4:
				c = (
					Atlas.stop(k)
					+ Vector2((1. if i % 2 else -1.) * rng.randf_range(2.83, 5.62), 3.26 if i < 2 else -.74)
				)
			elif i < 10:
				c = (
					Atlas.Country.site(k, 1 + (i % 2))
					+ Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3., 7.)
				)
			elif (
				minf(
					absf(c.x + sin(c.y * .183) * 4.137 + cos(c.y * .127) * 1.763),
					absf(c.y + sin(c.x * .169) * 5.53 + c.x * .47)
				)
				< 2.37
			):
				continue
			for j in rng.randi_range(3, 6):
				var p = c + Vector2.from_angle(2.4 * j) * rng.randf_range(.12, 1.41)
				if p.length() > Atlas.edge(k, p) - 1.66 or p.distance_to(Atlas.Country.site(k, 3)) < 11.32:
					continue
				sites.append(p)
	return sites


func quality(q):
	tint.set_shader_parameter("reach", [17.5, 31., 42.][q])
