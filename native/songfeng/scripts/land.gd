extends Node3D

const Atlas = preload("res://scripts/atlas.gd")
# The local palette fades well before reaching another island.
const WEATHER = [
	Vector3(1., 1., 1.),
	Vector3(.86, 1., .97),
	Vector3(1.082, .876, .948),
	Vector3(.87, .919, 1.159),
	Vector3.ONE,
	Vector3(.671, .887, .991),
	Vector3(1.161, .827, .871),
	Vector3(.224, .383, .641),
	Vector3(.873, 1.17, 1.38),
	Vector3(1.143, .571, .366),
	Vector3(1.22, .594, .464),
	Vector3(.367, .736, .689),
	Vector3(.167, .289, .559),
	Vector3(.681, .839, 1.21),
	Vector3(1.194, 1.019, .81)
]
var aerie = preload("res://scripts/aerie.gd").new()
var tracks = preload("res://scripts/tracks.gd").new()
var regions = preload("res://scripts/regions.gd").new()
var rain = preload("res://scripts/monsoon.gd").new()
var air = preload("res://scripts/sunlight.gd").new()
var season = preload("res://scripts/season.gd").new()
var water: ShaderMaterial
var heavens: ShaderMaterial
var dusk = 0.
var env: Environment
var key: DirectionalLight3D
var habitat: Node3D
var distant: Node3D
var lacquer: ShaderMaterial
var deck: ShaderMaterial
var leaves: ShaderMaterial
var props: Dictionary = {}
var details = []
var natural = {}
var detail = 1
var viewpoint = Vector3.ZERO
var horizon = Vector3.INF
const SCANS = {
	"Meadow": "grass_medium_01",
	"Lace": "flower_heliophila",
	"Ursinia": "flower_ursinia",
	"Granite": "boulder_01",
	"Limestone": "rock_face_01",
	"Slate": "rock_face_02",
	"MossRock": "rock_moss_set_01",
	"Needles": "pine_tree_01_twig",
	"Fern": "fern_02",
	"Sorrel": "shrub_sorrel_01"
}


func piece(mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var n = MeshInstance3D.new()
	n.mesh = mesh
	n.position = at
	n.material_override = mat
	add_child(n)
	return n


func shader(s: Shader):
	var m = ShaderMaterial.new()
	m.shader = s
	return m


func _ready():
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	heavens = shader(preload("res://shaders/sky.gdshader"))
	heavens.set_shader_parameter("range_map", preload("res://art/ranges.webp"))
	env.sky.sky_material = heavens
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#dde8fc")
	env.ambient_light_energy = .69
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.glow_enabled = true
	env.glow_intensity = .49
	env.glow_bloom = .024
	env.glow_hdr_threshold = 1.08
	var world = WorldEnvironment.new()
	world.environment = env
	add_child(world)
	key = DirectionalLight3D.new()
	key.light_color = Color("#ffe7ca")
	key.light_energy = .908
	key.rotation_degrees = Vector3(-32, -38, 0)
	key.shadow_enabled = true
	key.shadow_opacity = .859
	key.directional_shadow_blend_splits = true
	key.shadow_blur = 1.43
	key.light_angular_distance = .62
	key.shadow_bias = .045
	key.shadow_normal_bias = 1.18
	key.directional_shadow_max_distance = 37
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(key)
	lacquer = shader(preload("res://shaders/lacquer.gdshader"))
	lacquer.set_shader_parameter("spring", preload("res://art/Spring.png"))
	lacquer.set_shader_parameter("silk", preload("res://art/brocade.png"))
	lacquer.set_shader_parameter("grain", preload("res://art/lands.png"))
	lacquer.set_shader_parameter("court", preload("res://art/court.webp"))
	# Walkable surfaces share one variant. An instance uniform here would
	# reserve a global shader slot for every individual roof, plant and actor.
	deck = lacquer.duplicate()
	deck.set_shader_parameter("walkable", true)
	leaves = shader(preload("res://shaders/maple.gdshader"))
	leaves.set_shader_parameter("foliage", preload("res://art/maple.webp"))
	for kind in SCANS:
		var base = "res://art/Nature/" + SCANS[kind]
		var plant = kind in ["Needles", "Fern", "Sorrel", "Meadow", "Lace", "Ursinia"]
		var surface = shader(
			preload("res://shaders/sprays.gdshader") if plant else preload("res://shaders/ravine.gdshader")
		)
		surface.set_shader_parameter("surface_map", load(base + "_diff_1k.jpg"))
		if plant:
			surface.set_shader_parameter("opacity_map", load(base + "_alpha_1k.jpg"))
			surface.set_shader_parameter("pine", kind == "Needles")
		else:
			surface.set_shader_parameter("coast", kind == "MossRock")
		natural[kind] = surface
	habitat = Node3D.new()
	distant = Node3D.new()
	add_child(habitat)
	add_child(distant)
	var layout = JSON.parse_string(FileAccess.get_file_as_string("res://art/Terrace.json"))
	for row in layout.pieces:
		var obj = carving(row.model, row.grade == 1, row.x * row.x + row.z * row.z > 29 * 29)
		var layer = distant if row.grade == 1 else habitat
		layer.add_child(obj)
		for part in obj.find_children("*", "MeshInstance3D", true, false):
			part.lod_bias = .281 if row.grade == 1 else .648
		obj.position = Vector3(row.x, row.y, row.z)
		obj.rotation.y = deg_to_rad(row.angle)
		obj.scale = Vector3(1., row.vertical, 1.) * row.scale
	var lake = PlaneMesh.new()
	lake.size = Vector2(3600, 3200)
	water = shader(preload("res://shaders/water.gdshader"))
	water.render_priority = -116
	water.set_shader_parameter("range_map", preload("res://art/ranges.webp"))
	var ripples = piece(lake, Vector3(50, -1.57, 0), water)
	ripples.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(season)
	season.arrange(layout)
	add_child(air)
	air.arrange(key, season.lanterns)
	add_child(rain)
	rain.arrange(heavens)
	add_child(tracks)
	add_child(regions)
	regions.setup(self, layout)
	regions.zones[12].add_child(rain.dragon)
	rain.dragon.assemble(self)
	add_child(aerie)


func enter(g):
	aerie.enter(self, g.zone)
	if not aerie.visible:
		regions.restore(g)


func carving(model: String, horizon: bool, shadowless: bool) -> Node3D:
	if not props.has(model):
		props[model] = load("res://art/Stage/" + model + ".glb")
	var obj: Node3D = props[model].instantiate()
	for part: MeshInstance3D in obj.find_children("*", "MeshInstance3D", true, false):
		part.material_override = natural.get(
			String(part.name), leaves if part.name == "Leaves" else lacquer
		)
		if model in ["Thicket", "Garden"]:
			details.append([part, model == "Thicket"])
			part.visibility_range_end = 21. if model == "Thicket" else 31.
			part.visibility_range_end_margin = 3.
		if model == "Shoal":
			part.visibility_range_end = 82.
		if horizon or shadowless or model in ["Garden", "Parapet", "Thicket", "Shoal"]:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif part.name == "Leaves":
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	return obj


func hour(amount: float):
	dusk = amount
	for m in [heavens, lacquer, deck, leaves, water] + natural.values():
		m.set_shader_parameter("dusk", dusk)
	tracks.material_override.set_shader_parameter("dusk", amount)
	regions.hour(amount)
	season.hour(amount)
	air.hour(amount)
	key.light_color = Color("#ffe7ca").lerp(Color("#95c8ff"), dusk)
	key.light_energy = lerpf(.908, .422, dusk)
	env.glow_intensity = lerpf(.473, .757, dusk)
	env.glow_hdr_threshold = lerpf(1.08, .918, dusk)


func quality(level: int):
	aerie.quality(level)
	regions.quality(level)
	season.quality(level)
	air.quality(level)
	rain.quality(level)
	regions.plain.water.set_shader_parameter("steps", [0, 8, 14][level])
	detail = level
	# The two lower presets keep filtered cascades without per-pixel
	# contact-hardening shadow searches. High keeps the broad penumbra.
	key.light_angular_distance = [.0, .0, .811][level]
	for item in details:
		var plant: GeometryInstance3D = item[0]
		plant.visibility_range_end = [11., 21., 35.][level] if item[1] else [19., 29., 45.][level]
	terrace(viewpoint)
	key.directional_shadow_max_distance = [18., 29., 46.][level]
	env.glow_enabled = level > 0


func wind(t: float):
	if aerie.visible:
		aerie.wind(t)
		return
	season.wind(t)
	regions.vistas.wind(t)
	air.wind(t)
	rain.wind(t)
	regions.plain.wind(t, dusk, rain.flash)
	regions.outlands.wind(t, dusk)
	leaves.set_shader_parameter("breeze", t)
	lacquer.set_shader_parameter("breeze", t)
	deck.set_shader_parameter("breeze", t)
	for mat in regions.sway:
		mat.set_shader_parameter("breeze", t)


func terrace(camera_pos: Vector3):
	# The terrace is an island too. Cull both of its groups just as the
	# outlying maps are culled, retaining the skyline during sword flight.
	viewpoint = camera_pos
	var distance = camera_pos.length()
	var sky = smoothstep(8., 28., camera_pos.y)
	habitat.visible = distance < [81., 111., 164.][detail] + 65. * sky
	distant.visible = detail > 0 and distance < [.0, 137., 219.][detail] + 53. * sky
	season.visible = habitat.visible


func eye(camera_pos: Vector3, actor: Vector3):
	if aerie.visible:
		aerie.focus(camera_pos, actor)
		return
	terrace(camera_pos)
	regions.update_camera(camera_pos, actor)
	air.focus(actor)
	var tone = Vector3.ONE
	var storm = .0
	var site = 0
	for i in range(1, Atlas.ORIGINS.size()):
		var d = actor.distance_squared_to(Atlas.ORIGINS[i])
		if Atlas.expanded(i):
			var local = Atlas.local_point(i, actor)
			var margin = maxf(0., local.length() - Atlas.edge(i, local))
			d = pow(Atlas.LIMITS[i] + margin, 2.)
		if d >= (Atlas.LIMITS[i] + 36.) * (Atlas.LIMITS[i] + 36.):
			continue
		var f = 1. - smoothstep(Atlas.LIMITS[i], Atlas.LIMITS[i] + 36., sqrt(d))
		tone = tone.lerp(WEATHER[i], f)
		if i in [7, 12] and f > storm:
			site = i
			storm = f
	rain.focus(site, storm, camera_pos)
	var spark = rain.flash
	env.adjustment_enabled = storm > .001
	if env.adjustment_enabled:
		env.adjustment_contrast = 1. + storm * .127
		env.adjustment_saturation = 1. + storm * .127
	env.glow_intensity = lerpf(.473, .757, dusk) + storm * .209
	env.glow_hdr_threshold = lerpf(1.08, .918, dusk) - .206 * storm
	heavens.set_shader_parameter("abyss", site == 12)
	heavens.set_shader_parameter("local_tint", tone)
	deck.set_shader_parameter("local_tint", tone)
	lacquer.set_shader_parameter("local_tint", tone)
	water.set_shader_parameter("local_tint", tone)
	for m in natural.values():
		m.set_shader_parameter("local_tint", tone)
	heavens.set_shader_parameter("storm", storm)
	var base = Color("#d4deea").srgb_to_linear()
	var wash = base.lerp(air.hue, .451 * air.density)
	var mist = Vector3(wash.r, wash.g, wash.b)
	for mat in [lacquer, deck, leaves, heavens]:
		mat.set_shader_parameter("mist", mist)
	# In the high passes the next coast may already be visible. Its far
	# slopes, the sea and the sky should share the observer's atmosphere.
	var bank = (mist * .869).lerp(Vector3(.036, .086, .149), dusk) * tone
	bank = bank.lerp(Vector3(.113, .198, .337) * (1. - .39 * dusk), storm)
	if not bank.is_equal_approx(horizon):
		horizon = bank
		for mat in [water, lacquer, deck, regions.plain.water]:
			mat.set_shader_parameter("horizon", bank)
		for mat in regions.outlands.water.values():
			mat.set_shader_parameter("horizon", bank)
		for mat in regions.lawns:
			if mat.shader == regions.TERRAIN:
				mat.set_shader_parameter("horizon", bank)
	var sun = Color("#ffe7ca").lerp(Color("#95c8ff"), dusk)
	key.light_color = sun.lerp(sun * Color(tone.x, tone.y, tone.z), .61)
	key.light_color = key.light_color.lerp(Color("#adcffb"), storm * .62)
	key.light_energy = lerpf(.908, .422, dusk) * (1. - .249 * storm) + .723 * spark
	for mat in [lacquer, deck]:
		mat.set_shader_parameter("storm", storm)
		mat.set_shader_parameter("lightning", spark)
	var eye_level = actor + Vector3.UP * 1.36
	var dist = camera_pos.distance_to(eye_level)
	var wide = smoothstep(10.4, 35., dist)
	RenderingServer.global_shader_parameter_set(
		"combat_view", Vector4(eye_level.x, eye_level.y, eye_level.z, wide)
	)
	var threshold = maxf(0., dist - 1.224) if camera_pos.length_squared() > 135. else .0
	lacquer.set_shader_parameter("camera_space", threshold)
	leaves.set_shader_parameter("camera_space", threshold)
	for m in natural.values():
		m.set_shader_parameter("camera_space", threshold)
