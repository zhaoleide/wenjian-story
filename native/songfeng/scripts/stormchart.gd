extends RefCounted
## The engraved relief is immutable. Paths, encounters and fast travel are
## overlays, all projected from the same metre coordinates as combat.
const Atlas = preload("res://scripts/atlas.gd")
const C = Atlas.Country
const S = Atlas.Storm
const RELIEF = preload("res://art/StormRelief.webp")
const SCALE = 1.23
const LISTS = [S.CAMPS, [18, 19, 20, 5, 3], [4, 6, 7, 8]]
const TABS = ["猎场", "挑战", "寻宝", "妖谱"]
const COMPASS = [S.TEMPLE, S.ALTAR, S.EYE]
const EYES = ["南泽", "西林", "东麓"]
var page = 0
var resident = -1


func locate(site: int):
	resident = -1
	for k in LISTS.size():
		if site in LISTS[k]:
			page = k
			break


func find(g, survey, k: int):
	# Bookmarks point to the closest matching hunting ground. The three
	# named opponents have a single habitat, whether sealed or open.
	var choices = S.CAMPS if k < 9 else S.CHALLENGES
	var site = -1
	var near = INF
	for i in choices:
		if i >= 9 and k in g.wild.plain.FLOCKS[i - 9]:
			var d = g.pos.distance_squared_to(g.wild.location(7, i))
			if d < near:
				site = i
				near = d
	survey.select(g, site)
	page = 3
	resident = k


func receive(app, survey, id: String) -> bool:
	var g = app.game
	var i = survey.pick
	if id == "eye":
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
		var destination = Atlas.world(7, approach(g, i))
		app.resume_game()
		app.lift()
		if app.mode == "soar":
			app.sky.guide(Atlas.port(7), i, destination)
	else:
		return false
	return true


# The pin is the encounter centre. A vertical descent there can hit the
# roof, or go through a rotating armillary, lamp or unopened coffer.
func approach(g, i: int) -> Vector2:
	var p = g.wild.location(7, i)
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
	return g.pos.distance_to(p) > 3.1 and Atlas.suitable(7, p)


func compass(h, c: Vector2, yaw: float):
	var g = h.g
	for i in S.CAMPS + S.CHALLENGES:
		if not g.wild.available(g, i) or i == g.wild.camp:
			continue
		var v = g.wild.location(7, i) - g.pos
		if v.length() > 54.:
			continue
		var p = c + (v.rotated(yaw) * 3.443).limit_length(54.)
		h.draw_circle(p, 5., h.VOID)
		h.diamond(p.x, p.y, 3.67, colour(h, i))


func colour(h, i: int) -> Color:
	var w = h.g.wild
	if i in S.CAMPS:
		return h.JADE if w.plain.linked(i) else h.CHARGE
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


func marker(h, survey, c, i: int):
	var g = h.g
	var w = g.wild
	var p = c + w.location(7, i) * SCALE
	var t = colour(h, i)
	var hover = h.zone("local" + str(i), Rect2(p - Vector2(14, 14), Vector2(28, 28)), true)
	var chosen = survey.pick == i
	var battle = i in S.CAMPS
	var challenge = i in S.CHALLENGES or i in [C.KING, C.VAULT]
	if chosen or hover:
		h.draw_circle(p, 16., Color(h.GOLD, .17))
		h.draw_arc(p, 15.1 + sin(3. * h.time), 0., TAU, 30, h.GOLD, 2., true)
	if i == S.EYE and w.plain.open(i):
		h.draw_arc(p, 14. + 3. * sin(h.time * 3.), 0., TAU, 30, h.ROSE, 1.41, true)
	h.draw_circle(p, 10.74, h.VOID)
	if battle:
		h.diamond(p.x, p.y, 6.6, t, 1.26)
		if not w.plain.linked(i):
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
		var name0 = C.name_of(7, i)
		var label = p + Vector2(0., 23.)
		if i in [0, 1, 2, 4, 5, 15]:
			label.y = p.y - 23.
		if i == 5 and w.spots[7] == 1:
			label.x -= 21.
		var half = 8. * name0.length() + 7.
		h.slot(
			Rect2(label - Vector2(half, 10.7), Vector2(half * 2, 21.4)),
			Color("0c1725dc"),
			Color(t, .41 if chosen else .13),
			4.
		)
		h.words(name0, label.x, label.y, 15, h.GOLD if chosen else h.WHITE if battle else t, h.HEAVY)


func relief(h, survey, c: Vector2):
	var g = h.g
	var box = Rect2(c - Vector2(332, 267), Vector2(664, 534))
	h.slot(box.grow(3.), h.VOID, Color(h.GOLD, .56), 3.)
	h.draw_texture_rect(RELIEF, box, false)
	for j in range(-5, 6):
		h.stroke(c.x + j * 61.5, box.position.y, c.x + j * 61.5, box.end.y, Color(h.WHITE, .064))
	for j in range(-4, 5):
		h.stroke(box.position.x, c.y + j * 61.5, box.end.x, c.y + j * 61.5, Color(h.WHITE, .064))
	var shore = PackedVector2Array()
	for i in 181:
		var v = Vector2.from_angle(i * TAU / 180.)
		shore.append(c + v * S.coast(v) * SCALE)
	h.draw_polyline(shore, Color(h.GOLD, .7), 1.46, true)
	landmark(h, c)
	for road in S.ROADS:
		var path = PackedVector2Array()
		for p in road:
			path.append(c + p * SCALE)
		h.draw_polyline(path, Color("1f231aa3"), 3.5, true)
		h.draw_polyline(path, Color("f7cd8ca8"), 1.3, true)
	for z in S.BRIDGES:
		var p = c + Vector2(S.RIVER_X, z) * SCALE
		h.draw_rect(Rect2(p - Vector2(13, 4), Vector2(26, 8)), Color("713723"))
		for j in [-4., 4.]:
			h.stroke(p.x - 13, p.y + j, p.x + 13, p.y + j, h.GOLD, 1.4)
	if survey.pick in S.CAMPS:
		var a = c + g.wild.location(7, survey.pick) * SCALE
		h.draw_arc(a, C.RANGES[g.wild.radius] * SCALE, .0, TAU, 40, Color(h.JADE, .83), 1.36, true)
	if not survey.route.is_empty() and survey.length0 > .4:
		trail(h, c, survey.route)
	for i in S.EYE + 1:
		if i != survey.pick:
			marker(h, survey, c, i)
	marker(h, survey, c, survey.pick)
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
		h.words(TABS[k], r.get_center().x, r.get_center().y, 18, h.GOLD if selected else h.WHITE, h.HEAVY)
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
		var name0 = Atlas.storm_models[i][0] if page == 3 else C.name_of(7, i)
		var t = colour(h, i) if page != 3 else h.ROSE if i >= 9 else h.JADE
		var stat = ""
		if page == 0:
			stat = "%d 级" % (g.field_tier + (S.UPLIFT[i - 9] if i >= 9 else C.UPLIFT[i]))
		elif page == 3:
			stat = "已斩" if w.plain.seen & (1 << i) else "未斩"
		elif i in S.CHALLENGES:
			if not w.plain.open(i):
				match i:
					S.TEMPLE:
						stat = "路石 %d / 3" % w.plain.total()
					S.ALTAR:
						stat = "路石 %d / 6" % w.plain.total() if w.plain.total() < 6 else "须通关古殿"
					S.EYE:
						stat = "%d 秒" % ceili(w.plain.timer)
			else:
				stat = (
					EYES[w.plain.eye] + "  ·  出现"
					if i == S.EYE
					else "已胜 %d 次" % w.plain.wins[i - 18] if w.plain.wins[i - 18] else "可挑战"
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
		if (page == 0 and not w.plain.linked(i)) or (page == 3 and not w.plain.seen & (1 << i)):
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
			t if page != 3 or w.plain.seen & (1 << i) else h.DIM,
			h.TEXT,
			1
		)
	h.stroke(x, y + 452, x + 408, y + 452, Color(h.GOLD, .37))
	h.words("Tab 切页    ·    方向键选择", x + 4, y + 476, 15, h.DIM, h.TEXT, -1)
	h.words(
		"妖谱  %d / 12" % String.num_int64(w.plain.seen, 2).count("1") if page == 3 else "锦缎  %d" % w.silk,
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
	var b = w.plain
	var i = survey.pick
	var text = []
	if i in S.CAMPS:
		var names = []
		for k in [0, 1, 3]:
			var kind = w.plain.variant(i, k)
			names.append(Atlas.storm_models[kind][0] if kind >= 0 else Atlas.OPPONENTS[7][k])
		text.append("  ·  ".join(names))
		text.append(
			"路石已点亮    ·    妖灵循环刷新" if b.done(i) else "首胜点亮路石   ·   锦缎 +%d" % (6 if b.total() == 11 else 2)
		)
	elif i in S.CHALLENGES:
		var boss = Atlas.storm_models[i - 9][0]
		text.append(
			boss + "   ·   " + S.SPELLS[i - 18] + "   ·   " + str(g.field_tier + S.UPLIFT[i - 9]) + " 级"
		)
		if not b.open(i):
			match i:
				S.TEMPLE:
					text.append("击败三处不同猎场的首领，开启古殿。")
				S.ALTAR:
					text.append("点亮六处路石，击败伏雷神将后开启。")
				S.EYE:
					text.append("在惊雷原活动 %d 秒后，蛟龙再临。" % ceili(b.timer))
		else:
			var note = ["先破四卫", "躲开落羽", EYES[b.eye] + "雷暴"][i - 18]
			text.append(note + "   ·   " + ("首胜必得仙品装备" if not b.wins[i - 18] else "掉落绝品或仙品装备"))
	else:
		text = survey.hint(g)
	if page == 3:
		text[0] = (
			Atlas.storm_models[resident][0]
			+ "    ·    "
			+ ("最近的出没地点" if resident < 9 else "首领    " + S.SPELLS[i - 18])
		)
	var title = C.name_of(7, i)
	h.words(title, x + 4, y + 518, 24, colour(h, i), h.BRUSH, -1)
	if not survey.route.is_empty():
		h.words(
			"步行 %.0f 米  ·  约 %d 秒" % [survey.length0, ceili(survey.length0 / 7.83)],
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
				survey.LETTERS[7][4 + j],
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
	if fly:
		h.button("overland", "御剑前往", Rect2(x, y + 689, 200 if warp else 408, 46), false, "F", 18)
	if warp:
		h.button(
			"recall",
			"路石传送",
			Rect2(x + (208 if fly else 0), y + 689, 200 if fly else 408, 46),
			false,
			"R",
			18
		)


func draw(h, survey):
	var x = h.cx - 602.
	var y = h.cy - 385.
	var w = h.g.wild
	var box = Rect2(x, y, 1204, 770)
	h.draw_rect(Rect2(0, 0, h.width, h.height), Color("020b17ad"))
	h.zone("block", box)
	h.slot(box, Color("071a24fc"), Color(h.GOLD, .84), 16.)
	h.slot(box.grow(-8.), Color.TRANSPARENT, Color(h.GOLD, .26), 12.)
	h.gradient(Rect2(x + 11, y + 11, 1182, 217), Color("15464caa"), Color(h.VOID, .0), true)
	h.words("惊 雷 原", x + 42, y + 53, 33, h.GOLD, h.BRUSH, -1)
	h.stroke(x + 204, y + 35, x + 204, y + 71, Color(h.GOLD, .43))
	h.words("500 × 400 米", x + 226, y + 54, 19, h.WHITE, h.HEAVY, -1)
	h.words("路石  %d / 12" % w.plain.total(), x + 411, y + 54, 19, h.JADE, h.HEAVY, -1)
	var on = w.plain.timer <= 0.
	var status = "噬雷蛟已现身" if on else "雷暴  %d 秒" % ceili(w.plain.timer)
	h.button("eye", status, Rect2(x + 582, y + 33, 174, 41), on, "", 17)
	h.shortcut("atlas", "人间行图", "M", x + 845, y + 53, 158)
	h.shortcut("back", "返回", "Y", x + 1031, y + 53, 119)
	h.stroke(x + 40, y + 91, x + 1164, y + 91, Color(h.GOLD, .42))
	h.stroke(x + 730, y + 110, x + 730, y + 730, Color(h.GOLD, .26))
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
