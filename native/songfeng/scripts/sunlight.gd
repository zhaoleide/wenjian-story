extends Node3D
## One local layer of drifting valley cloud, one of slanting light and a small
## shared set of lanterns. Recenter when travelling, never rebuild for each stop.
const Atlas = preload("res://scripts/atlas.gd")
const HAZE = preload("res://shaders/haze.gdshader")
const MIST = [
	"b3d4df",
	"a7decd",
	"f5bfcc",
	"c2d0ff",
	"f2dac2",
	"7bb6bc",
	"fabab6",
	"5485ac",
	"bcddfd",
	"cc6740",
	"db8a64",
	"6dd7ca",
	"456f9e",
	"9ec3fa",
	"ffdab3"
]
var zone = -1
var hue = Color.WHITE
var bank: MultiMeshInstance3D
var shafts: MultiMeshInstance3D
var lamps: Array[OmniLight3D] = []
var sites = {}
var target = Vector3.INF
var anchors = []
var night = .0
var detail = 1
var sun: DirectionalLight3D
var animation = .0
var density = 1.


func layer(num: int, rays: bool) -> MultiMeshInstance3D:
	var material = ShaderMaterial.new()
	material.shader = HAZE
	material.set_shader_parameter("shaft", rays)
	material.render_priority = -86 if rays else -91
	var shape = MultiMesh.new()
	shape.mesh = QuadMesh.new()
	shape.transform_format = MultiMesh.TRANSFORM_3D
	shape.use_custom_data = true
	shape.instance_count = num
	shape.custom_aabb = AABB(Vector3(-86., -5., -86.), Vector3(172., 41., 172.))
	var n = MultiMeshInstance3D.new()
	n.multimesh = shape
	n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func arrange(key: DirectionalLight3D, lanterns: Array):
	sun = key
	for pair in lanterns:
		source(0, pair[0])
	bank = layer(26, false)
	shafts = layer(13, true)
	for i in 6:
		var lamp = OmniLight3D.new()
		lamp.light_color = Color("#ffae67")
		lamp.omni_range = 5.3
		lamp.omni_attenuation = 1.126
		lamp.light_specular = .33
		lamp.shadow_enabled = false
		lamp.visible = false
		add_child(lamp)
		lamps.append(lamp)


func source(k: int, p: Vector3):
	if not sites.has(k):
		sites[k] = []
	sites[k].append(p)


func place(k: int):
	zone = k
	hue = Color(MIST[k]).srgb_to_linear()
	var rnd = RandomNumberGenerator.new()
	rnd.seed = 19373 + k * 777
	var field = k in Atlas.FIELDS or k == 4
	for node in [bank, shafts]:
		var rays = node == shafts
		var wide = 57. if k == Atlas.Storm.ZONE else Atlas.LIMITS[k]
		node.position = Atlas.ORIGINS[k]
		for i in node.multimesh.instance_count:
			var angle = i * 2.399963 + .722 * k
			var u = rnd.randf()
			var r = wide * (.313 + .711 * u) if field else wide * (1.076 + u * .36)
			if rays:
				r = wide * (.151 + .647 * u)
			var p = Vector2.from_angle(angle) * r
			if rays and i < 4:
				p = Vector2((-1. if i % 2 == 0 else 1.) * (4.1 + 2.87 * i), 1.713 - i * 3.8)
			var where = Vector3(p.x, Atlas.level(k, p), p.y)
			var pick = Color(rnd.randf(), rnd.randf(), rnd.randf(), rnd.randf())
			node.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, where))
			node.multimesh.set_instance_custom_data(i, pick)
		node.material_override.set_shader_parameter("mist", Vector3(hue.r, hue.g, hue.b))
		node.material_override.set_shader_parameter("gloom", k in [7, 9, 10, 11, 12])
		node.material_override.set_shader_parameter("valley", field)
	target = Vector3.INF
	anchors.clear()
	refresh()


func quality(q: int):
	detail = q
	target = Vector3.INF
	bank.multimesh.visible_instance_count = [8, 17, 26][detail]
	shafts.multimesh.visible_instance_count = [0, 8, 13][detail]
	refresh()


func hour(dusk: float):
	night = dusk
	for node in [bank, shafts]:
		node.material_override.set_shader_parameter("dusk", night)
	refresh()


func refresh():
	shafts.visible = detail > 0 and night < .994 and density > .01
	bank.visible = density > .01
	if detail == 0 or night <= .042:
		for lamp in lamps:
			lamp.visible = false


func wind(t: float):
	animation = t
	for node in [bank, shafts]:
		node.material_override.set_shader_parameter("breeze", t)


func focus(hero: Vector3):
	var best = INF
	var nearest = 0
	for k in Atlas.ORIGINS.size():
		var dist = Atlas.ORIGINS[k].distance_squared_to(hero)
		if k == Atlas.Storm.ZONE:
			var local = Atlas.local_point(k, hero)
			dist = pow(maxf(.0, local.length() - Atlas.edge(k, local)), 2.)
		if dist < best:
			nearest = k
			best = dist
	if zone != nearest:
		place(nearest)
	var width = Atlas.LIMITS[nearest]
	if nearest == Atlas.Storm.ZONE:
		width = 0.
	density = 1. - smoothstep(width + 7., width + 33., sqrt(best))
	refresh()
	if zone == Atlas.Storm.ZONE:
		var p = Atlas.local_point(zone, hero)
		bank.position = Atlas.world(zone, p, -Atlas.level(zone, Vector2.ZERO))
		shafts.position = bank.position
	for node in [bank, shafts]:
		node.material_override.set_shader_parameter("power", density)
	shafts.material_override.set_shader_parameter("beam", sun.basis.z.normalized())
	if detail == 0 or night <= .042:
		return
	var maximum = [0, 4, 6][detail]
	if target.distance_squared_to(hero) > 1.21:
		target = hero
		anchors.clear()
		for spot in sites.get(zone, []):
			var distance = spot.distance_squared_to(hero)
			if distance > 19. * 19.:
				continue
			var at = 0
			while at < anchors.size() and anchors[at][0] <= distance:
				at += 1
			if at < maximum:
				anchors.insert(at, [distance, spot])
				if anchors.size() > maximum:
					anchors.pop_back()
	for i in lamps.size():
		var light = lamps[i]
		light.visible = i < anchors.size() and i < maximum
		if not light.visible:
			continue
		light.position = anchors[i][1]
		var strength = 1. - smoothstep(8., 18., hero.distance_to(light.position))
		light.light_energy = night * strength * (1.426 + .09 * sin(animation * 7.12 + light.position.x))


func nearby(p: Vector3) -> Vector4:
	# The character paint is intentionally view-lit. Feed the nearest source
	# to the portrait shader explicitly, without flattening the face.
	var best = 31.
	var result = Vector4.ZERO
	for lamp in lamps:
		if not lamp.visible:
			continue
		var d = lamp.position.distance_squared_to(p)
		if d < best:
			best = d
			var q = lamp.position
			result = Vector4(q.x, q.y, q.z, lamp.light_energy)
	return result
