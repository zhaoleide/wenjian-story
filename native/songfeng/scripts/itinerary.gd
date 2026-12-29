extends RefCounted
## Drafting is isolated from the current encounter. Escape discards any edits.
const Atlas = preload("res://scripts/atlas.gd")
const Items = preload("res://scripts/treasures.gd")
const MEADOWS = [1, 5, 2, 6, 7, 8, 9]
var shown = false
var draft = []
var limit = 3


func fill(g, places):
	draft = places.filter(func(z): return g.patrol.available(z, g))


func tap(app, id: String):
	var g = app.game
	if id == "back" or (id == "patrol" and shown):
		shown = false
	elif id == "patrol":
		if app.map_return == "soar":
			return
		shown = true
		draft = g.patrol.route.duplicate()
		limit = g.patrol.quota
		if draft.is_empty():
			fill(g, MEADOWS)
	elif id == "empty":
		draft.clear()
	elif id in ["fields", "vaults"]:
		fill(g, MEADOWS if id == "fields" else Atlas.DUNGEONS)
	elif id.begins_with("stop"):
		var z = id.substr(4).to_int()
		if z in draft:
			draft.erase(z)
		elif g.patrol.available(z, g):
			draft.append(z)
	elif id.begins_with("limit"):
		limit = id.substr(5).to_int()
	elif id == "depart" and vacant(app) == "" and g.patrol.launch(g, draft, limit):
		shown = false
		app.resume_game()
		g.set_ordeal(app.pending_ordeal)
		app.depart()
		app.profile.write(g)


func vacant(app) -> String:
	if app.game.realm < 4:
		return "突破至化神后开放巡猎"
	if app.map_return == "play" and app.game.revive > 0:
		return "回气后方可出发"
	if draft.size() < 2:
		return "请选择至少两处已击败首领的区域"
	return ""


func stamp(h, p: Vector2, z: int):
	var chosen = z in draft
	var enabled = h.g.patrol.available(z, h.g)
	var tone = h.GOLD if chosen else h.DIM if enabled else h.FAWN
	h.draw_circle(p, 14, tone if chosen else h.VOID, true, -1., true)
	h.draw_arc(p, 14., 0., TAU, 40, tone, 1.17, true)
	h.words(
		str(draft.find(z) + 1) if chosen else "＋" if enabled else "锁",
		p.x,
		p.y,
		15,
		h.VOID if chosen else tone,
		h.HEAVY,
		0,
		false
	)


func draw(h, travel, left, top, origin):
	var g = h.g
	var x = left + 858
	var right = left + 1272
	h.shortcut("back", "地图", "Esc", left, top + 24, 138.)
	h.studs(left + 407, top + 23, 180, 119)
	h.words("人 间 巡 猎", left + 407, top + 23, 30, h.GOLD, h.BRUSH)
	h.words(
		("天劫" if h.app.pending_ordeal else "常境") + "    ·    循环历练",
		left + 814,
		top + 25,
		17,
		h.JADE,
		h.HEAVY,
		1
	)
	var mapbox = Rect2(origin, Vector2(820, 660))
	h.draw_texture_rect(travel.MAP, mapbox, false)
	h.slot(mapbox, Color("#00131642"), Color(h.GOLD, .6), 4.)
	var points = {}
	var areas = MEADOWS + Atlas.DUNGEONS
	for z in areas:
		points[z] = origin + travel.project(Atlas.ORIGINS[z]) + Vector2(0., 27.)
	if draft.size() > 1:
		for i in draft.size():
			var start = points[draft[i]]
			var end = points[draft[(i + 1) % draft.size()]]
			var d = start.direction_to(end)
			var shade = h.GOLD if i < draft.size() - 1 else h.JADE
			var a = start + d.orthogonal() * 4.5
			var b = end + d.orthogonal() * 4.5
			h.draw_dashed_line(a, b, Color(shade, .72), 2.1, 8., true, true)
			var pulse = a.lerp(b, fmod(.421 * h.time + float(i) * .292, 1.))
			h.diamond(pulse.x, pulse.y, 4.7, shade)
			var mid = a.lerp(b, .561)
			for side in [-1, 1]:
				h.draw_line(mid, mid - d * 10. + d.orthogonal() * side * 5., shade, 2.4, true)
	for z in areas:
		var c = points[z]
		var box = Rect2(c - Vector2(68, 20), Vector2(136, 40))
		var hot = h.zone("stop" + str(z), box.grow_individual(0., 34., 0., 0.))
		var tone = h.GOLD if z in draft else h.DIM if g.patrol.available(z, g) else h.FAWN
		h.slot(box, Color("#15464a") if hot else Color("#051a20f7"), tone, 6.)
		stamp(h, c - Vector2(46, 0), z)
		h.words(Atlas.name_of(z), c.x + 15, c.y, 18, tone, h.BRUSH)
	h.words("依次点选地图    ·    再点移除", left + 20, top + 96, 16, h.WHITE, h.TEXT, -1)
	h.words("路线    %d 处" % draft.size(), x, top + 24, 24, h.WHITE, h.BRUSH, -1)
	h.button("empty", "清空路线", Rect2(right - 113, top + 4, 113, 38), false, "", 16)
	for i in 2:
		var forest = i == 0
		var col = x + i * 212.
		var group = MEADOWS if forest else Atlas.DUNGEONS
		h.button(
			"fields" if forest else "vaults",
			"选取已通野外" if forest else "选取已通秘境",
			Rect2(col, top + 71, 202, 41),
			false,
			"",
			17
		)
		for j in group.size():
			var z = group[j]
			var y = top + 143 + j * 43.
			var box = Rect2(col, y - 18, 202, 36)
			var hot = h.zone("stop" + str(z), box)
			var tone = h.GOLD if z in draft else h.DIM if g.patrol.available(z, g) else h.FAWN
			h.slot(
				box,
				Color("#225557") if hot else Color("#143638") if z in draft else Color("#0b272c"),
				Color(tone, .42),
				3.
			)
			stamp(h, Vector2(col + 20, y), z)
			h.words(Atlas.name_of(z), col + 43, y, 17, tone, h.HEAVY, -1)
			h.words(
				Items.SCHOOLS[Atlas.LOOT[z]] + "套",
				col + 192,
				y,
				15,
				h.JADE if z in draft else tone,
				h.TEXT,
				1
			)
	h.words("每站胜场", x, top + 458, 18, h.WHITE, h.HEAVY, -1)
	for i in 3:
		var n = g.patrol.QUOTAS[i]
		h.button(
			"limit" + str(n), str(n) + " 次", Rect2(x + 109 + i * 104, top + 437, 97, 42), limit == n, "", 17
		)
	h.stroke(x, top + 501, right, top + 501, Color(h.GOLD, .36))
	h.words("自动换图，按序循环。秘境超时将前往下一站。", x, top + 533, 16, h.WHITE, h.TEXT, -1)
	h.words("常境的妖灵和掉落跟随角色等级，套系仍按当地。", x, top + 566, 16, h.DIM, h.TEXT, -1)
	h.words("每站三胜可配合图鉴的定向掉落。", x, top + 600, 16, h.JADE, h.TEXT, -1)
	var locked = vacant(h.app)
	if locked:
		h.words(locked, x + 207, top + 656, 19, h.ROSE, h.HEAVY)
	else:
		h.button(
			"depart",
			"开始巡猎    ·    " + Atlas.name_of(draft[0]),
			Rect2(x, top + 634, 414, 58),
			true,
			"Enter",
			19
		)
	h.words("U 或移动停止巡猎    ·    出发时保存路线", x + 207, top + 721, 16, h.GOLD, h.TEXT)
