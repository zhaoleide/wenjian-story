extends RefCounted
## Waypoints live under the same culling roots as the terrain they mark.
const Atlas = preload("res://scripts/atlas.gd")
const Country = Atlas.Country
const TREES = {
	1: ["Bamboo", "Pine"],
	2: ["Maple", "Wisteria"],
	5: ["Pine", "Maple"],
	6: ["Blossom", "Wisteria"],
	7: ["StormMast", "CinderCrag"],
	8: ["FrostFir", "GlassIce"],
	9: ["CinderCrag", "CinderCrag"]
}
var chambers = {}
var dyes = {}
var chests = {}
var lamps = {}
var kings = {}
var trails = {}
var banners = {}


func build(r):
	for k in Atlas.FIELDS:
		var tone = Color.from_string(r.Frontier.PALETTE[k], Color.WHITE).srgb_to_linear()
		var tint = Vector3(tone.r, tone.g, tone.b)
		var c = Country.site(k, Country.VAULT)
		var gate = r.prop(k, "Grotto", c, -.017, PI, 1., 1., 123.)
		chambers[k] = gate.find_child("Roof", true, false)
		var stone = gate.find_child("Druses", true, false)
		var glaze = r.land.lacquer.duplicate()
		glaze.set_shader_parameter("spirit_light", tint * .94 + Vector3(.1, .078, .045))
		dyes[k] = glaze
		stone.material_override = glaze
		stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.land.air.source(k, gate.global_position + Vector3(4.81, 2.57, -11.1))
		r.land.air.source(k, gate.global_position + Vector3(-4.81, 2.57, -11.1))
		chests[k] = []
		banners[k] = []
		for j in [1, 2]:
			var s = -1 if j == 1 else 1
			var p = Country.site(k, j)
			var banner = r.prop(k, "Wayflag", p + Vector2(s * 2.75, -3.42), -.09, -s * .539, 1., 1., 90.)
			banners[k].append(banner)
			r.prop(k, "Thicket", p + Vector2(s * 2.75, -3.42), -.066, 1., 1.31)
			var marker = Country.site(k, j + 5)
			var chest = r.prop(k, "Reliquary", marker, -.043, atan2(-marker.x, -marker.y), 1.08)
			r.beacon(k, marker, Vector3(1.41, .748, .241), .37).reparent(chest)
			chests[k].append(chest)
		var at = Country.site(k, Country.TALE)
		lamps[k] = r.prop(k, "OathLamp", at, 1.16, 0., 1.23)
		r.beacon(k, at, Vector3(.36, 1.31, 1.276), .594).reparent(lamps[k])
		kings[k] = r.prop(k, "RiftBell", Country.site(k, Country.KING), .0, -Country.side(k) * .64)
		r.beacon(k, Country.site(k, Country.KING), Vector3(1.523, .218, .051), .817).reparent(kings[k])
		kings[k].hide()
		var guide = r.beacon(k, Vector2.ZERO, Vector3(.226, .926, .741), .431)
		guide.hide()
		trails[k] = guide
		# Individual copses double as collision and route-planning landmarks.
		for j in Country.OUTER.size():
			var stand = Country.OUTER[j]
			var p = Vector2(stand.x, stand.y)
			var tree = TREES[k][j % 2]
			var size = .61 if tree in ["StormMast", "CinderCrag"] else 1.193 if tree == "Bamboo" else 1.
			r.prop(k, tree, p, -.243, 2.39 * j, size, 1., 81.)
			r.prop(k, "Shoal", p, -.812, j * .846, 1.276)
			if k <= 6:
				for sign0 in [-1, 1]:
					r.prop(k, "Thicket", p + Vector2(sign0, 0.), -.093, j * 1.65, 1.22)
					r.prop(k, "Garden", p + Vector2(0., sign0), -.052, j * .73, 1.41)
		for j in range(27):
			var d = Vector2.DOWN.rotated(j * .198 - 2.477)
			var p = d * (Atlas.edge(k, d) + 1.88)
			var tree = TREES[k][j % 2]
			var size = .66 if tree in ["StormMast", "CinderCrag"] else 1.09
			r.prop(k, tree, p, -.618, 1.77 * j, size, 1., 87.)
			if j % 2 == 0:
				r.prop(k, "Shoal", p + d * 1.37, -1.016, j * 1.341, 1.427)
		# A second ridge gives the grotto a silhouette against the sky.
		for j in range(-2, 3):
			var top = c + Vector2(j * 9.171, 23. - absf(j) * 1.39)
			r.prop(k, "Ridge" if j % 2 == 0 else "Peak", top, -6.91, j * .329, 1.311, 1.34, 149.)


func put(node, z: int, p: Vector2, y: float):
	node.position = Vector3(p.x, Atlas.level(z, p) + y, p.y)


func hide_trail(zone: int):
	if trails.has(zone):
		trails[zone].hide()


func restore(g):
	for area in Atlas.FIELDS:
		sync(g, area)


func sync(g, area = -1):
	var z = g.zone if area < 0 else area
	if z not in Atlas.FIELDS:
		return
	var w = g.wild
	for i in 2:
		chests[z][i].visible = not w.claimed(z, i + Country.CACHE)
	lamps[z].visible = not w.claimed(z, Country.TALE)
	if lamps[z].visible:
		put(lamps[z], z, w.location(z, Country.TALE), 1.16 + sin(g.clock * 1.773) * .147)
		lamps[z].rotation.y = g.clock * .392
	kings[z].visible = w.ready(z) and (z != g.zone or w.camp != Country.KING)
	if kings[z].visible:
		put(kings[z], z, w.location(z, Country.KING), .0)
	trails[z].visible = z == g.zone and w.walking()
	if trails[z].visible:
		put(trails[z], z, w.route[0], .056)


func roofs(r, p: Vector3, actor: Vector3):
	for k in chambers:
		var n = chambers[k]
		var d = actor.distance_squared_to(n.global_position)
		n.visible = d > 237. or p.y < 6. + n.global_position.y
		var surface = dyes[k]
		if d < 1800.:
			surface.set_shader_parameter("dusk", r.land.dusk)
			surface.set_shader_parameter(
				"camera_space", r.land.lacquer.get_shader_parameter("camera_space")
			)
