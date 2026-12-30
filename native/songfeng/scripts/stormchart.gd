extends RefCounted
## The engraved relief is immutable. Paths, encounters and fast travel are
## overlays, all projected from the same metre coordinates as combat.
const Atlas = preload("res://scripts/atlas.gd")
const C = Atlas.Country
const S = Atlas.Storm
const P = Atlas.P
const PLATES = {
	1: preload("res://art/Relief1.webp"),
	2: preload("res://art/Relief2.webp"),
	4: preload("res://art/Relief4.webp"),
	5: preload("res://art/Relief5.webp"),
	6: preload("res://art/Relief6.webp"),
	7: preload("res://art/StormRelief.webp"),
	8: preload("res://art/Relief8.webp"),
	9: preload("res://art/Relief9.webp")
}
const SCALE = 1.23
const LISTS = [S.CAMPS, [18, 19, 20, 5, 3], [4, 6, 7, 8]]
const TABS = ["猎场", "挑战", "寻宝", "妖谱"]
const COMPASS = [S.TEMPLE, S.ALTAR, S.EYE]
const EYES = ["南泽", "西林", "东麓"]
var page = 0
var resident = -1
var captions = {}
var occupied = []
var pins = []


func locate(site: int):
	resident = -1
	for k in LISTS.size():
		if site in LISTS[k]:
			page = k
			break


func find(g, survey, k: int):
	if k < 0 or k >= 12:
		return
	if g.zone != S.ZONE:
		survey.select(g, k + 9)
		page = 3
		resident = k
		return
	# Bookmarks point to the closest matching hunting ground. The three
	# named opponents have a single habitat, whether sealed or open.
	var choices = S.CAMPS if k < 9 else S.CHALLENGES
	var site = -1
	var near = INF
	for i in choices:
		if i >= 9 and k in g.wild.plain.FLOCKS[i - 9]:
			var d = g.pos.distance_squared_to(g.wild.location(g.zone, i))
			if d < near:
				site = i
				near = d
	survey.select(g, site)
	page = 3
	resident = k


func receive(app, survey, id: String) -> bool:
	var g = app.game
	var i = survey.pick
	if id.begins_with("place"):
		survey.select(g, int(id.trim_prefix("place")))
	elif id == "eye":
		survey.select(g, S.EYE)
	elif id.begins_with("page"):
		var dest = posmod(page + 1, 4) if id == "pageNext" else int(id.trim_prefix("page"))
		if dest == 3:
			find(g, survey, 0)
		elif dest != page:
			survey.select(g, LISTS[dest][0])
	elif id.begins_with("species"):
		find(g, survey, int(id.trim_prefix("species")))
	elif id in ["forward", "previous"]:
		var delta = 1 if id == "forward" else -1
		if page == 3:
			find(g, survey, posmod(resident + delta, Atlas.storm_models.size()))
		else:
			var list = LISTS[page]
			survey.select(g, list[posmod(list.find(i) + delta, list.size())])
	elif id == "recall":
		app.at_stone(i)
	elif id == "overland":
		if not can_fly(g, survey):
			return true
		var destination = Atlas.world(g.zone, approach(g, i))
		app.resume_game()
		app.lift()
		if app.mode == "soar":
			app.sky.guide(Atlas.port(g.zone), i, destination)
	else:
		return false
	return true


# The pin is the encounter centre. A vertical descent there can hit the
# roof, or go through a rotating armillary, lamp or unopened coffer.
func approach(g, i: int) -> Vector2:
	var p = g.wild.location(g.zone, i)
	match i:
		C.VAULT:
			return p + Vector2.UP * 15.5
		S.ALTAR:
			return p + Vector2.DOWN * 10.5
		C.KING:
			return p + Vector2.DOWN * 3.3
		C.TALE, C.CACHE, C.HIDDEN, C.SECRET:
			return p + Vector2.DOWN * 1.92
	return p


func can_fly(g, survey) -> bool:
	var i = survey.pick
	if survey.can_answer(g) or not g.wild.available(g, i):
		return false
	var p = approach(g, i)
	return g.pos.distance_to(p) > 3.1 and Atlas.open_sky(g.zone, g.pos) and Atlas.can_land(g.zone, p)


func compass(h, c: Vector2, yaw: float):
	var g = h.g
	for i in S.CAMPS + S.CHALLENGES:
		if not g.wild.available(g, i) or i == g.wild.camp:
			continue
		var v = g.wild.location(g.zone, i) - g.pos
		if v.length() > 54.:
			continue
		var p = c + (v.rotated(yaw) * 3.443).limit_length(54.)
		h.draw_circle(p, 5., h.VOID)
		h.diamond(p.x, p.y, 3.67, colour(h, i))


func colour(h, i: int) -> Color:
	var g = h.g
	var w = g.wild
	if i in S.CAMPS:
		return h.JADE if w.book(g.zone).linked(i) else h.CHARGE
	if not w.available(h.g, i):
		return Color("92a1ae")
	if i in [S.ALTAR, S.EYE, S.TEMPLE, C.KING]:
		return h.ROSE
	return h.GOLD


func trail(h, c, route):
	var points = PackedVector2Array([h.g.pos])
	points.append_array(route)
	var ink = PackedVector2Array()
	for v in points:
		ink.append(c + v * SCALE)
	h.draw_polyline(ink, Color("051526ee"), 5.9, true)
	h.draw_polyline(ink, h.GOLD, 2.4, true)
	var dist0 = fposmod(h.time * 26., 21.)
	for j in range(1, ink.size()):
		var a = ink[j - 1]
		var b = ink[j]
		while dist0 < a.distance_to(b):
			h.draw_circle(a.move_toward(b, dist0), 2.74, h.WHITE)
			dist0 += 21.
		dist0 -= a.distance_to(b)


func district_ink(h, c):
	var d = Atlas.District.at(h.g.zone)
	for row in d.props:
		var p = c + row[1] * SCALE
		if row[0] in ["Ridge", "Peak", "CinderCrag", "GlassIce"]:
			var v = Vector2(5., 8.) * minf(row[2], 1.54)
			var a = PackedVector2Array(
				[p + v * Vector2(-1, .46), p - Vector2(0, v.y), p + v * Vector2(1, .46)]
			)
			h.draw_colored_polygon(a, Color("021a2872"))
			h.draw_line(a[0], a[1], Color("eadbb473"), 1.3, true)
			h.draw_line(a[1], a[2], Color("121726ae"), 1.57, true)
		elif row[0] in ["Maple", "Wisteria", "Blossom", "Bamboo", "Pine"]:
			h.draw_circle(p, 3.13, Color("072124ac"))
			h.draw_circle(p - Vector2(0, 1), 1.98, Color("84b998a5"))
		elif row[0] not in ["Garden", "Lamp", "LionPlinth", "LightRope", "QuayRail"]:
			var size = 8.7 if row[0] in ["WaterRow", "PhoenixHall", "RiverInn", "WardWall"] else 4.
			var normal = Vector2.RIGHT.rotated(-row[3])
			var w = size * row[2] * SCALE
			var height = 4.43 if row[0] == "WardWall" else 7.4
			h.draw_line(p - normal * w, p + normal * w, Color("271f21be"), height)
			h.draw_line(p - normal * w, p + normal * w, Color("d5ae749a"), 1.52)
			if row[0] in ["RiverGate", "PhoenixHall", "Tower"]:
				h.diamond(p.x, p.y, 4.42, h.GOLD, 1.1)
	for j in range(0, d.trees.size(), 3):
		var p = c + d.trees[j][1] * SCALE
		h.draw_circle(p, 2.64, Color("021418ab"))
		h.draw_circle(p - Vector2(0, 1.1), 1.46, Color("c1ceb890"))


func landmark(h, c):
	# Sparse symbols follow the same placed roofs and outcrops as the terrain.
	for row in Atlas.Groves.OUTCROPS:
		var p = c + Vector2(row[1], row[2]) * SCALE
		if row[0] in ["Peak", "Ridge"]:
			var v = Vector2(10., 14.) * row[4] * .64
			var a = PackedVector2Array(
				[p + v * Vector2(-1, .7), p - Vector2(0, v.y), p + v * Vector2(.87, .7)]
			)
			h.draw_colored_polygon(a, Color("0c192e71"))
			h.draw_line(a[0], a[1], Color("e5d9b474"), 1.45, true)
			h.draw_line(a[1], a[2], Color("091327a0"), 1.17, true)
		elif row[0] in ["Tower", "ThunderHall"]:
			for j in 3:
				var y = p.y + float(j - 1) * 4.
				h.stroke(p.x - 4 - j, y, p.x + 4 + j, y, Color(h.GOLD, .47), 1.5)
			h.stroke(p.x, p.y - 10, p.x, p.y + 9, Color(h.GOLD, .43), 1.1)
	for row in Atlas.Groves.HOUSES:
		var p = c + Vector2(row.x, row.y) * SCALE
		h.draw_rect(Rect2(p - Vector2(4, 3), Vector2(8, 6)), Color("362921aa"))
		h.stroke(p.x - 6, p.y - 3, p.x + 6, p.y - 3, Color(h.GOLD, .73), 1.4)
	for j in range(0, Atlas.Groves.trees.size(), 3):
		var p = c + Atlas.Groves.trees[j][1] * SCALE
		h.draw_circle(p, 2.82, Color("041f24a3"))
		h.draw_circle(p - Vector2(0, 1), 1.67, Color("9fb89287"))


# Reserve all true positions before adding place names. Camps, quest sites
# and the moving eye can be very close to one another on a shrunken atlas.
func prepare_labels(g, c):
	captions.clear()
	occupied = [
		Rect2(c + Vector2(-329., 209.), Vector2(88., 50.)),
		Rect2(c + Vector2(284., -258.), Vector2(42., 62.))
	]
	occupied.append(Rect2(c + g.pos * SCALE - Vector2(14., 14.), Vector2(28., 28.)))
	for span in spans(g.zone):
		var deck = Rect2(c + span[0] * SCALE, (span[1] - span[0]) * SCALE)
		occupied.append(deck.abs().grow(6.))
	pins.clear()
	for i in S.EYE + 1:
		var p = c + g.wild.location(g.zone, i) * SCALE
		pins.append(p)
		occupied.append(Rect2(p - Vector2(14., 14.), Vector2(28., 28.)))


func fit_name(c, p, half, i):
	var bounds = Rect2(c - Vector2(327., 262.), Vector2(654., 524.))
	var above = -1. if i in [0, 1, 2, 4, 5, 15] else 1.
	var size = Vector2(half, 11.)
	for height in [27., 54., 81., 108.]:
		for shift in [.0, 18., -18., 38., -38., 59., -59., 82., -82.]:
			for side in [above, -above]:
				var at = p + Vector2(shift, side * height)
				var box = Rect2(at - size, size * 2.)
				if not bounds.encloses(box):
					continue
				var room = true
				for earlier in occupied:
					if box.intersects(earlier):
						room = false
						break
				if room:
					occupied.append(box.grow(2.))
					captions[i] = box
					return box
	return Rect2()


func marker(h, survey, c, i: int):
	var g = h.g
	var w = g.wild
	var p = pins[i]
	var t = colour(h, i)
	var hover = h.zone("local" + str(i), Rect2(p - Vector2(14, 14), Vector2(28, 28)), true)
	var chosen = survey.pick == i
	var battle = i in S.CAMPS
	var challenge = i in S.CHALLENGES or i in [C.KING, C.VAULT]
	if chosen or hover:
		h.draw_circle(p, 16., Color(h.GOLD, .17))
		h.draw_arc(p, 15.1 + sin(3. * h.time), 0., TAU, 30, h.GOLD, 2., true)
	if i == S.EYE and w.book(g.zone).open(i):
		h.draw_arc(p, 14. + 3. * sin(h.time * 3.), 0., TAU, 30, h.ROSE, 1.41, true)
	h.draw_circle(p, 10.74, h.VOID)
	if battle:
		h.diamond(p.x, p.y, 6.6, t, 1.26)
		if not w.book(g.zone).linked(i):
			h.diamond(p.x, p.y, 4.15, h.VOID, 1.2)
	elif challenge:
		h.draw_arc(p, 8., 0., TAU, 6, t, 1.47, true)
		h.diamond(p.x, p.y, 3.74, t, 1.46)
	elif i == C.TALE:
		h.words("缘", p.x, p.y, 13, t, h.HEAVY)
	else:
		h.draw_rect(Rect2(p - Vector2(5., 3.81), Vector2(10., 7.61)), t, false, 1.15)
		h.stroke(p.x - 5., p.y - .91, p.x + 5., p.y - .91, t, 1.4)
	if battle or i in S.CHALLENGES or hover or chosen:
		var name0 = C.name_of(g.zone, i)
		var box = fit_name(c, p, 8. * name0.length() + 7., i)
		if not box.has_area():
			return
		var label = box.get_center()
		var active = h.zone("place" + str(i), box) or chosen or hover
		if absf(label.x - p.x) > 7. or absf(label.y - p.y) > 29.:
			var start = p.move_toward(label, 12.)
			h.draw_line(start, label, h.VOID, 3.1, true)
			h.draw_line(start, label, Color(t, .9), 1.4, true)
		h.slot(box, Color("0c1725ec"), Color(t, .81 if active else .27), 4.)
		h.words(name0, label.x, label.y, 15, h.GOLD if active else h.WHITE if battle else t, h.HEAVY)


func ground(h, c: Vector2):
	var g = h.g
	var box = Rect2(c - Vector2(332, 267), Vector2(664, 534))
	h.slot(box.grow(3.), h.VOID, Color(h.GOLD, .56), 3.)
	h.draw_texture_rect(PLATES[g.zone], box, false)
	for j in range(-5, 6):
		h.stroke(c.x + j * 61.5, box.position.y, c.x + j * 61.5, box.end.y, Color(h.WHITE, .064))
	for j in range(-4, 5):
		h.stroke(box.position.x, c.y + j * 61.5, box.end.x, c.y + j * 61.5, Color(h.WHITE, .064))
	var shore = PackedVector2Array()
	for i in 181:
		var v = Vector2.from_angle(i * TAU / 180.)
		shore.append(c + v * Atlas.edge(g.zone, v) * SCALE)
	h.draw_polyline(shore, Color(h.GOLD, .7), 1.46, true)
	var roads = S.ROADS if g.zone == S.ZONE else Atlas.District.at(g.zone).roads
	for road in roads:
		var path = PackedVector2Array()
		for p in road:
			path.append(c + p * SCALE)
		h.draw_polyline(path, Color("1f231aa3"), 3.5, true)
		h.draw_polyline(path, Color("f7cd8ca8"), 1.3, true)
	if g.zone == S.ZONE:
		landmark(h, c)
	else:
		district_ink(h, c)
	for span in spans(g.zone):
		var a = c + span[0] * SCALE
		var b = c + span[1] * SCALE
		var rail = a.direction_to(b).orthogonal() * 4.
		var arch = g.zone == 6 and span[0].lerp(span[1], .5).is_equal_approx(P.POOLS[6])
		h.draw_line(a, b, Color("af432d") if arch else Color("713723"), 8.)
		for s in [-1., 1.]:
			h.draw_line(a + rail * s, b + rail * s, h.GOLD, 1.4)


func spans(zone: int) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	var half = (Vector2.DOWN if zone in P.SWAP else Vector2.RIGHT) * 10.56
	for side in [-1., 1.] if zone == P.CITY else [1.]:
		for j in [-1, 0, 1]:
			var at = (
				Vector2(S.RIVER_X, S.BRIDGES[j + 1])
				if zone == S.ZONE
				else P.channel(zone, P.spacing(zone) * j, side)
			)
			result.append(PackedVector2Array([at - half, at + half]))
	if zone == 6:
		var arch = Vector2.from_angle(P.POOL_ANGLE[zone]) * P.ARCH_SCALE * 12.
		result.append(PackedVector2Array([P.POOLS[zone] - arch, P.POOLS[zone] + arch]))
	return result


func relief(h, survey, c: Vector2):
	var g = h.g
	ground(h, c)
	if survey.pick in S.CAMPS:
		var a = c + g.wild.location(g.zone, survey.pick) * SCALE
		h.draw_arc(a, C.RANGES[g.wild.radius] * SCALE, .0, TAU, 40, Color(h.JADE, .83), 1.36, true)
	if not survey.route.is_empty() and survey.length0 > .4:
		trail(h, c, survey.route)
	prepare_labels(g, c)
	for i in S.EYE + 1:
		if i != survey.pick:
			marker(h, survey, c, i)
	marker(h, survey, c, survey.pick)
	compass_actor(h, c)


func compass_actor(h, c: Vector2):
	var g = h.g
	var here = c + g.pos * SCALE
	var face = g.face.normalized()
	h.draw_circle(here, 7., h.VOID)
	h.draw_colored_polygon(
		PackedVector2Array(
			[here + face * 9., here + face.rotated(2.27) * 7., here + face.rotated(-2.27) * 7.]
		),
		h.WHITE
	)
	h.draw_arc(here, 11. + sin(h.time * 3.), .0, TAU, 25, h.WHITE, 1.23, true)
	var north = c + Vector2(301, -225)
	h.diamond(north.x, north.y, 4., h.GOLD, 3.1)
	h.words("北", north.x, north.y - 21, 15, h.GOLD, h.BRUSH)
	var a = c + Vector2(-316, 242)
	h.stroke(a.x, a.y, a.x + 61.5, a.y, h.GOLD, 1.68)
	for k in [0., 61.5]:
		h.stroke(a.x + k, a.y - 5, a.x + k, a.y + 2, h.GOLD, 1.42)
	h.words("50 米", a.x + 30., a.y - 13., 14, h.WHITE, h.TEXT)


func list_sites(h, survey, x, y):
	var g = h.g
	var w = g.wild
	var journal = w.book(g.zone)
	var storm = g.zone == S.ZONE
	var eyes = EYES if storm else P.EVENTS[g.zone]
	var logbook = "妖谱" if storm else "猎记"
	for k in TABS.size():
		var r = Rect2(x + k * 104, y + 105, 96, 38)
		var selected = page == k
		var hot = h.zone("page" + str(k), r)
		h.slot(
			r,
			Color("175353") if selected else Color("102e36") if hot else h.VOID,
			Color(h.GOLD if selected else h.DIM, .67 if hot or selected else .21),
			6
		)
		h.words(
			logbook if k == 3 else TABS[k],
			r.get_center().x,
			r.get_center().y,
			18,
			h.GOLD if selected else h.WHITE,
			h.HEAVY
		)
	var list = LISTS[page] if page != 3 else range(Atlas.storm_models.size())
	var compact = page in [0, 3]
	for j in list.size():
		var i = list[j]
		var r = Rect2(x, y + 158 + 57 * j, 408, 49)
		if compact:
			r = Rect2(x + (j % 2) * 208, y + 158 + 47 * floori(j * .5), 200, 41)
		var selected = survey.pick == i if page != 3 else resident == i
		var id = ("species" if page == 3 else "site") + str(i)
		var hot = h.zone(id, r)
		var mid = r.get_center().y
		var name0 = C.name_of(g.zone, i)
		if page == 3:
			name0 = (
				Atlas.storm_models[i][0]
				if storm
				else C.name_of(g.zone, i + 9) if i < 9 else P.GUARDIANS[g.zone][i - 9]
			)
		var t = colour(h, i) if page != 3 else h.ROSE if i >= 9 else h.JADE
		var stat = ""
		if page == 0:
			stat = "%d 级" % (g.field_tier + (S.UPLIFT[i - 9] if i >= 9 else C.UPLIFT[i]))
		elif page == 3:
			stat = "已斩" if journal.seen & (1 << i) else "未斩"
		elif i in S.CHALLENGES:
			if not journal.open(i):
				match i:
					S.TEMPLE:
						stat = "路石 %d / 3" % journal.total()
					S.ALTAR:
						stat = (
							"路石 %d / 6" % journal.total()
							if journal.total() < 6
							else "须先胜" + C.name_of(g.zone, S.TEMPLE)
						)
					S.EYE:
						stat = "%d 秒" % ceili(journal.timer)
			else:
				stat = (
					eyes[journal.eye] + "  ·  出现"
					if i == S.EYE
					else "已胜 %d 次" % journal.wins[i - 18] if journal.wins[i - 18] else "可挑战"
				)
		else:
			stat = survey.note(g, i)
		h.slot(
			r,
			Color("17444b") if selected else Color("113638") if hot else Color("091e29"),
			Color(t, .82 if selected else .43 if hot else .17),
			6.
		)
		var left = r.position.x
		h.diamond(left + 16, mid, 5.1, t, 1.32)
		if (page == 0 and not journal.linked(i)) or (page == 3 and not journal.seen & (1 << i)):
			h.diamond(left + 16, mid, 3.16, h.VOID, 1.29)
		h.words(name0, left + 30, mid, 17 if compact else 19, h.GOLD if selected else h.WHITE, h.BRUSH, -1)
		if not compact:
			var what = "洞窟" if i == 3 else "奇遇" if i == 4 else "游灵" if i == 5 else "宝匣" if i < 9 else "首领"
			h.words(what, left + 193, mid, 15, t, h.TEXT)
		h.words(
			stat,
			r.end.x - 14,
			mid,
			15 if compact else 17,
			t if page != 3 or journal.seen & (1 << i) else h.DIM,
			h.TEXT,
			1
		)
	h.stroke(x, y + 452, x + 408, y + 452, Color(h.GOLD, .37))
	h.words("Tab 切页    ·    方向键选择", x + 4, y + 476, 15, h.DIM, h.TEXT, -1)
	h.words(
		(
			logbook + "  %d / 12" % String.num_int64(journal.seen, 2).count("1")
			if page == 3
			else "锦缎  %d" % w.silk
		),
		x + 404,
		y + 476,
		16,
		h.JADE,
		h.TEXT,
		1
	)


func detail(h, survey, x, y):
	var g = h.g
	var w = g.wild
	var b = w.book(g.zone)
	var i = survey.pick
	var text = []
	var storm = g.zone == S.ZONE
	var skills = S.SPELLS if storm else P.SKILLS[g.zone]
	if i in S.CAMPS:
		var names = []
		for k in [0, 1, 3]:
			if storm:
				var kind = b.variant(i, k)
				names.append(Atlas.storm_models[kind][0] if kind >= 0 else Atlas.OPPONENTS[g.zone][k])
			else:
				var form = g.FieldFights.model(g.zone, i, k)
				names.append(
					(
						Atlas.OPPONENTS[g.zone][k]
						if form == g.FieldFights.LOCAL
						else Atlas.OPPONENTS[form.x][form.y]
					)
				)
		text.append("  ·  ".join(names))
		text.append("路石已点亮    ·    妖灵循环刷新" if b.done(i) else "首胜点亮路石   ·   锦缎 +%d" % b.next_reward(g.zone))
	elif i in S.CHALLENGES:
		var boss = Atlas.storm_models[i - 9][0] if storm else P.GUARDIANS[g.zone][i - 18]
		text.append(
			boss + "   ·   " + skills[i - 18] + "   ·   " + str(g.field_tier + S.UPLIFT[i - 9]) + " 级"
		)
		if not b.open(i):
			match i:
				S.TEMPLE:
					text.append("击败三处不同猎场的首领，点亮路石。")
				S.ALTAR:
					text.append("点亮六处路石，通关" + C.name_of(g.zone, S.TEMPLE) + "。")
				S.EYE:
					text.append("在%s活动 %d 秒后，首领现身。" % [Atlas.name_of(g.zone), ceili(b.timer)])
		else:
			var where0 = EYES[b.eye] + "雷暴" if storm else P.EVENTS[g.zone][b.eye] + "现身"
			var note = ["先破四卫", "躲开落羽" if storm else "山巅决战", where0][i - 18]
			text.append(note + "   ·   " + ("首胜必得仙品装备" if not b.wins[i - 18] else "掉落绝品或仙品装备"))
	else:
		text = survey.hint(g)
	if page == 3 and storm:
		text[0] = (
			Atlas.storm_models[resident][0]
			+ "    ·    "
			+ ("最近的出没地点" if resident < 9 else "首领    " + skills[i - 18])
		)
	var title = C.name_of(g.zone, i)
	h.words(title, x + 4, y + 518, 24, colour(h, i), h.BRUSH, -1)
	if not survey.route.is_empty():
		h.words(
			(
				"已抵达"
				if survey.length0 < .55
				else "步行 %.0f 米  ·  约 %d 秒" % [survey.length0, ceili(survey.length0 / 7.83)]
			),
			x + 404,
			y + 518,
			16,
			h.DIM,
			h.TEXT,
			1
		)
	h.words(text[0], x + 4, y + 560, 18, h.WHITE, h.TEXT, -1)
	h.words(text[1], x + 4, y + 594, 17, h.JADE, h.TEXT, -1)
	if survey.can_answer(g):
		for j in 2:
			h.button(
				"answer" + str(j),
				survey.LETTERS[g.zone][4 + j],
				Rect2(x + 208 * j, y + 646, 200, 51),
				j == 0,
				str(j + 1),
				18
			)
			h.words(["灵草 +18", "妖丹 +3"][j], x + 101 + j * 208, y + 719, 15, h.DIM)
		return
	var fly = can_fly(g, survey)
	var warp = b.linked(i) and w.camp != i and w.available(g, i)
	if not survey.route.is_empty():
		var where = (
			"前往修行"
			if i in S.CAMPS
			else "前往挑战" if i in S.CHALLENGES or i in [3, 5] else "追踪灯火" if i == 4 else "前往取宝"
		)
		h.button("go", where, Rect2(x, y + 628, 408, 49), true, "Enter", 20)
	elif not fly:
		h.words(
			"凝神回气中" if g.revive > 0. else "回到野外继续游历" if i in S.CHALLENGES or i == C.KING else "已收录",
			x + 204,
			y + 670,
			18,
			h.DIM,
			h.TEXT
		)
	transport(h, x, y, fly, warp, "路石传送")


func transport(h, x: float, y: float, fly: bool, warp: bool, label: String):
	var covered = not fly and not Atlas.open_sky(h.g.zone, h.g.pos)
	if fly:
		h.button("overland", "御剑前往", Rect2(x, y + 689, 200 if warp else 408, 46), false, "F", 18)
	elif covered:
		h.words(Atlas.TAKEOFF_HINT, x + (100 if warp else 204), y + 712, 17, h.DIM, h.TEXT)
	if warp:
		var split = fly or covered
		h.button(
			"recall",
			label,
			Rect2(x + (208 if split else 0), y + 689, 200 if split else 408, 46),
			false,
			"R",
			18
		)


func frame(h, x, y):
	var g = h.g
	var w = g.wild
	var box = Rect2(x, y, 1204, 770)
	h.draw_rect(Rect2(0, 0, h.width, h.height), Color("020b17ad"))
	h.zone("block", box)
	h.slot(box, Color("071a24fc"), Color(h.GOLD, .84), 16.)
	h.slot(box.grow(-8.), Color.TRANSPARENT, Color(h.GOLD, .26), 12.)
	h.gradient(Rect2(x + 11, y + 11, 1182, 217), Color("15464caa"), Color(h.VOID, .0), true)
	h.words(Atlas.name_of(g.zone), x + 42, y + 53, 33, h.GOLD, h.BRUSH, -1)
	h.stroke(x + 204, y + 35, x + 204, y + 71, Color(h.GOLD, .43))
	h.words("500 × 400 米", x + 226, y + 54, 19, h.WHITE, h.HEAVY, -1)
	if g.zone == Atlas.TOWN:
		h.words("巡灯  %d / 16" % w.town.total(), x + 411, y + 54, 19, h.JADE, h.HEAVY, -1)
		h.words("照水城坊市图", x + 674, y + 54, 20, h.GOLD, h.BRUSH)
	else:
		h.words("路石  %d / 12" % w.book(g.zone).total(), x + 411, y + 54, 19, h.JADE, h.HEAVY, -1)
		var on = w.book(g.zone).timer <= 0.
		var boss = "噬雷蛟" if g.zone == S.ZONE else P.GUARDIANS[g.zone][2]
		var status = boss + "已现身" if on else "游猎  %d 秒" % ceili(w.book(g.zone).timer)
		h.button("eye", status, Rect2(x + 582, y + 33, 174, 41), on, "", 17)
	h.shortcut("atlas", "人间行图", "M", x + 845, y + 53, 158)
	h.shortcut("back", "返回", "Y", x + 1031, y + 53, 119)
	h.stroke(x + 40, y + 91, x + 1164, y + 91, Color(h.GOLD, .42))
	h.stroke(x + 730, y + 110, x + 730, y + 730, Color(h.GOLD, .26))


func draw(h, survey):
	var x = h.cx - 602.
	var y = h.cy - 385.
	var w = h.g.wild
	frame(h, x, y)
	relief(h, survey, Vector2(x + 370, y + 374))
	h.words("自动修行范围", x + 39, y + 681, 19, h.GOLD, h.BRUSH, -1)
	for j in 3:
		h.button(
			"radius" + str(j),
			"%d 米" % C.RANGES[j],
			Rect2(x + 187 + j * 105, y + 660, 94, 42),
			j == w.radius,
			"",
			17
		)
	h.diamond(x + 528, y + 681, 5.61, h.JADE, 1.32)
	h.words("可传送", x + 542, y + 681, 16, h.JADE, h.TEXT, -1)
	h.diamond(x + 621, y + 681, 5.61, h.ROSE, 1.32)
	h.words("挑战", x + 636, y + 681, 16, h.ROSE, h.TEXT, -1)
	h.words("点选地标查看路线    ·    移动可接管寻路和御剑    ·    步行抵达猎场后自动战斗", x + 42, y + 730, 16, h.DIM, h.TEXT, -1)
	list_sites(h, survey, x + 754, y)
	detail(h, survey, x + 754, y)
