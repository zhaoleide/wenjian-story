extends RefCounted
const Atlas = preload("res://scripts/atlas.gd")
const Treasures = preload("res://scripts/treasures.gd")
const MAP = preload("res://art/Atlas.svg")
const PINS = [5, 6, 7, 8]
var editor = preload("res://scripts/itinerary.gd").new()


func project(p: Vector3):
	# Share the affine transform in tools/songfeng/scroll.py. It keeps even
	# the tips of the new islands and off-shore flight inside the chart.
	return Vector2(390. + p.x * .3125, 326. + p.z * .392)


func chart(h):
	var app = h.app
	var g = h.g
	var left = h.cx - 636.
	var top = h.cy - 370.
	var x = left + 858
	var right = left + 1272.
	var origin = Vector2(left, top + 71.)
	var target = app.next_port
	var site = Atlas.DISTRICTS[target]
	var guide = Atlas.next_stop(g)
	var from_sky = Atlas.celestial(g.zone)
	var here = origin + project(Atlas.origin(Atlas.TOWN) if from_sky else app.hero.position)
	var where = origin + project(Atlas.destination(target))
	var hard = app.pending_ordeal
	var clears = g.journal.ordeals if hard else g.journal.wins
	h.draw_rect(Rect2(0, 0, h.width, h.height), Color("#020b10bc"))
	h.slot(Rect2(left - 32, top - 19, 1336, 788), Color("#061d24f8"), Color(h.GOLD, .662), 15.)
	if editor.shown:
		editor.draw(h, self, left, top, origin)
		return
	h.shortcut("back", "返回", "Esc", left, top + 24, 138.)
	if app.map_return != "soar":
		h.shortcut("patrol", "巡猎", "R", left + 149, top + 24, 110.)
		if not editor.shown:
			h.shortcut("hunts", "星灾", "F5", left + 539, top + 24, 99.)
			h.shortcut("heaven", "仙界", "F6", left + 648, top + 24, 107.)
	h.studs(left + 407, top + 23, 135, 111)
	h.words("人 间 山 海 图", left + 407, top + 23, 30, h.GOLD, h.BRUSH)
	h.words(
		(
			("%d/14 印" % g.journal.total(hard))
			if app.map_return != "soar"
			else ("天劫" if hard else "人间") + "印   %d / 14" % g.journal.total(hard)
		),
		left + 829,
		top + 26,
		16,
		h.JADE,
		h.HEAVY,
		1
	)
	h.draw_texture_rect(MAP, Rect2(origin, Vector2(820, 660)), false)
	h.slot(Rect2(origin, Vector2(820, 660)), Color.TRANSPARENT, Color(h.GOLD, .62), 4.)
	if here.distance_to(where) > 12.:
		h.draw_dashed_line(here, where, Color(h.GOLD, .891), 2.2, 8., true, true)
	for j in Atlas.ORIGINS.size():
		var port = Atlas.port(j)
		var center = origin + project(Atlas.ORIGINS[j]) + Vector2(0., 27.)
		var box = Rect2(center - Vector2(64, 16), Vector2(128, 34))
		var hot = h.zone("point" + str(port), box.grow_individual(0., 46., 0., 0.))
		var marked = site == j
		var done = clears[j] or j == 4 and g.realm_mask & (1 << j)
		var tone = h.GOLD if marked else h.JADE if done else h.WHITE if Atlas.can_enter(j, g) else h.DIM
		h.slot(
			box,
			Color("#165256f4") if hot else Color("#07262eed"),
			Color(tone, 1. if hot or marked else .57),
			7.
		)
		for i in 3:
			if g.hunts.site(i) == j:
				var badge = center + Vector2(49, -16)
				h.draw_circle(badge, 13., Color("#071728"))
				h.draw_arc(badge, 12., .0, TAU, 24, g.Hunts.TONES[i], 1.3, true)
				h.words("星", badge.x, badge.y, 16, g.Hunts.TONES[i], h.BRUSH)
		if Atlas.dungeon(j):
			h.diamond(center.x - 51, center.y + 1, 4.6, h.ROSE)
			h.diamond(center.x + 51, center.y + 1, 4.6, h.ROSE)
		h.words(Atlas.name_of(j), center.x, center.y, 20, h.WHITE if hot else tone, h.BRUSH)
		if marked:
			h.slot(box.grow(3), Color.TRANSPARENT, Color(h.GOLD, .731), 8.)
			h.diamond(center.x, center.y + 19, 4., h.GOLD)
	h.draw_circle(here, 8., h.VOID)
	h.draw_arc(here, 11. + 1.4 * sin(h.time * 3.11), 0., TAU, 46, h.JADE, 1.56, true)
	h.diamond(here.x, here.y, 6.41, h.JADE)
	if target in PINS:
		h.diamond(where.x, where.y, 6.31, h.GOLD)
	h.words("玉色为所在处   ·   朱砂为秘境   ·   星标为当前星灾", left + 23, top + 96, 15, h.WHITE, h.TEXT, -1)
	h.words("御剑前往", x, top + 24, 24, h.WHITE, h.BRUSH, -1)
	h.words("↑ ↓ 选择    Enter 出发", right, top + 24, 16, h.DIM, h.TEXT, 1)
	for row in Atlas.ITINERARY.size():
		var j = Atlas.ITINERARY[row]
		var dest = Atlas.DISTRICTS[j]
		var y = top + 85. + row % 10 * 39
		var lx = x + (212 if row >= 10 else 0)
		var box = Rect2(lx, y - 17, 202, 34)
		var hot = h.zone("route" + str(j), box)
		var selected = j == target
		var done = clears[dest] > 0 if j not in PINS else j <= 7 and (g.relics & (1 << (j - 5))) != 0
		var hint = j == guide
		var col = h.GOLD if selected else h.JADE if hint or done else h.DIM
		h.slot(
			box,
			Color("#235055") if hot or selected else Color("#0f2d35"),
			Color(col, 1. if hot or selected else .218),
			5.
		)
		var level = "%02d" % Atlas.LEVEL[dest] if j not in PINS and j != 4 else "城" if j == 4 else "引"
		h.words(level, lx + 21, y, 15, h.ROSE if Atlas.dungeon(dest) else col, h.HEAVY)
		h.stroke(lx + 41, y - 9, lx + 41, y + 9, Color(col, .316))
		h.words(Atlas.ROUTES[j], lx + 52, y, 18, h.WHITE if Atlas.open(j, g) else h.DIM, h.BRUSH, -1)
		var desc = (
			"推荐"
			if hint
			else (
				"锁"
				if not Atlas.open(j, g)
				else (
					"已平"
					if done and j not in PINS
					else "已取" if done else "秘境" if Atlas.dungeon(dest) else ""
				)
			)
		)
		h.words(desc, lx + 190, y, 15, h.JADE if done or hint else h.DIM, h.TEXT, 1)
	if g.level >= 85 and g.journal.cleared():
		h.button("ordeal", "切换至常境" if hard else "切换至天劫", Rect2(x + 212, top + 419, 202, 34), false, "", 16)
	else:
		h.words("通关后 85 级解锁天劫", x + 314, top + 436, 15, h.DIM)
	var distance = roundi(Atlas.destination(target).distance_to(app.hero.position))
	var unlocked = Atlas.open(target, g)
	var visited = g.realm_mask & (1 << site) != 0
	h.stroke(x, top + 470, right, top + 470, Color(h.GOLD, .42))
	h.words(Atlas.ROUTES[target], x, top + 499, 24, h.GOLD, h.BRUSH, -1)
	var hint = ("跨界传送" if from_sky else "%d 米" % distance) if unlocked else Atlas.gate(site, g)
	h.words(hint, right, top + 499, 17, h.DIM if unlocked else h.ROSE, h.HEAVY, 1)
	h.words(Atlas.GUIDES[target], x, top + 534, 17, h.WHITE, h.TEXT, -1)
	var line = "抵达后按 Y 进入铸剑坊" if target == 8 else "城内休战，可在铸剑坊消耗灵玉和印记定制装备"
	if site != 4:
		line = (
			"掉落  ·  %s套     四件  %s"
			% [Treasures.SCHOOLS[Atlas.LOOT[site]], Treasures.BONUS[Atlas.LOOT[site]]]
		)
	h.words(line, x, top + 567, 16, h.JADE, h.TEXT, -1)
	var trail = "再次来访可直接传送"
	if Atlas.dungeon(site):
		var best = (g.journal.fastest if hard else g.journal.records)[site]
		trail = "限时 %d 秒    " % Atlas.TRIAL_SECONDS[site]
		trail += "最快 %.1f 秒" % (best * .1) if best else "首通必得仙品"
	elif site in Atlas.FIELDS:
		trail = (
			"采集  %s    ·    %s"
			% [Atlas.HERBS[site], "宝匣已取" if g.journal.secrets & (1 << site) else "藏有一处宝匣"]
		)
	elif site == 0:
		trail = "当前最高层数   %d" % g.best
	h.words(trail, x, top + 599, 16, h.DIM, h.TEXT, -1)
	if unlocked and from_sky:
		h.button("engage", "返回人间", Rect2(x, top + 636, 257, 57), true, "Enter", 19)
	elif unlocked:
		h.button("engage", "御剑", Rect2(x, top + 636, 164, 57), true, "Enter", 19)
		if visited:
			h.button("warp", "传送", Rect2(x + 174, top + 636, 104, 57), false, "", 19)
		else:
			h.words("初访御剑", x + 226, top + 665, 16, h.DIM)
	else:
		h.words("尚未开放", x + 135, top + 665, 20, h.ROSE, h.BRUSH)
	if from_sky:
		h.button("back", "取消", Rect2(right - 126, top + 636, 126, 57), false, "", 17)
	else:
		h.button("soar", "自由飞行", Rect2(right - 126, top + 636, 126, 57), false, "F", 17)
	var wish = g.journal.target(site)
	if wish >= 0:
		var msg = "定向寻%s    ·    再胜 %d 次必得，品质随机" % [g.EQUIPMENT[wish], g.journal.remaining(site, hard)]
		h.words(msg, x + 207, top + 724, 16, h.GOLD, h.HEAVY)
	else:
		h.words("先返回人间，再自由御剑飞行" if from_sky else "飞行中按 WASD 接手，Esc 返回起点", x + 207, top + 724, 15, h.DIM)


func labels(h, air: bool, occupied: Array = []):
	var app = h.app
	var camera = app.camera
	var g = h.g
	var interest = Atlas.next_stop(g)
	var points = []
	for i in Atlas.ROUTES.size():
		if air:
			if i in PINS and i != app.sky.route:
				continue
			if (
				i not in PINS
				and app.sky.route in PINS
				and Atlas.DISTRICTS[app.sky.route] == Atlas.DISTRICTS[i]
			):
				continue
		else:
			if i not in PINS or Atlas.DISTRICTS[i] != g.zone:
				continue
			if i in [6, 7] and (g.relics & (1 << (i - 5))) != 0:
				continue
		var pos = Atlas.destination(i)
		if i not in PINS:
			pos = Atlas.ORIGINS[Atlas.DISTRICTS[i]]
		if i == 5:
			pos = Atlas.ORIGINS[4]
		if i == 8:
			pos = Atlas.world(4, app.land.regions.market.BENCH)
		var local = air and app.sky.waypoint >= 0 and app.sky.route == i
		if local:
			pos = app.sky.goal
		var dist = app.hero.position.distance_to(pos)
		if dist < 3. or dist > 270. or not air and dist > 54.:
			continue
		var target = pos + Vector3.UP * (9.76 if air else 5.32 if i == 5 else 4.33 if i == 8 else 3.168)
		var active = app.sky.route == i if air else i == interest
		if camera.is_position_behind(target):
			continue
		var p = camera.unproject_position(target)
		if p.x < 82. or p.y < 66. or p.x > h.width - 82. or p.y > h.height - 146.:
			continue
		if not air and (p.y < 143. and (p.x < 412. or p.x > h.width - 376.)):
			continue
		var skip = false
		for earlier in points:
			if absf(earlier.x - p.x) < 147. and absf(earlier.y - p.y) < 42.:
				skip = true
		if skip and not active:
			continue
		points.append(p)
		occupied.append(Rect2(p.x - 78., p.y - 19., 156., 43.))
		var tone = h.GOLD if active else h.JADE
		h.slot(Rect2(p.x - 76, p.y - 17, 152, 34), Color(h.VOID, .811), Color(tone, .516), 6.)
		var dest = g.wild.label(g.zone, app.sky.waypoint) if local else Atlas.ROUTES[i]
		var name0 = dest + "   " + str(roundi(dist)) + " 米"
		if not air and i == 8 and app.smith():
			name0 = "铸剑师 · 阿砚"
		h.words(name0, p.x, p.y, 16, tone, h.HEAVY)
		h.diamond(p.x, p.y + 19, 4., tone, 1.38)

	if not air and g.zone == Atlas.TOWN and g.wild.town.drill == .0:
		place_names(h, occupied)


func place_names(h, occupied):
	var g = h.g
	var t = g.wild.town
	var camera = h.app.camera
	for i in t.W.STOPS.size():
		# These two original quest pins already carry their own labels.
		if i in [1, 2]:
			continue
		var at = t.W.STOPS[i]
		var meters = at.distance_to(g.pos)
		var active = g.wild.target == i + t.START
		if meters < 4.2 or meters > (85. if active else 39.):
			continue
		var aim = Atlas.world(Atlas.TOWN, at, 5.31 if t.done(i) else 3.86)
		if camera.is_position_behind(aim):
			continue
		var point = camera.unproject_position(aim)
		var box = Rect2(point - Vector2(82, 17), Vector2(164, 34))
		if not Rect2(20., 132., h.width - 40., h.height - 261.).encloses(box):
			continue
		if (point.x < 443. or point.x > h.width - 462.) and point.y < 329.:
			continue
		if occupied.any(func(other): return box.grow(5.).intersects(other)):
			continue
		occupied.append(box)
		var tint = h.JADE if t.done(i) else h.GOLD
		h.slot(box, Color(h.VOID, .84), Color(tint, .83 if active else .45), 6.)
		h.words("%s   %d 米" % [t.W.NAMES[i], roundi(meters)], point.x, point.y, 16, tint, h.HEAVY)
		h.diamond(point.x, point.y + 19., 4.27, tint, 1.31)


func air(h):
	var app = h.app
	var sky = app.sky
	var game = app.game
	var dest = sky.route
	h.gradient(Rect2(0, 0, h.width, 162), Color("#061c24bc"), Color("#04131a00"), true)
	h.gradient(Rect2(0, h.height - 187, h.width, 187), Color("#031e2600"), Color("#04161fe9"), true)
	labels(h, true)
	var zone = Atlas.seek(Atlas.xz(sky.at))
	var under = Atlas.name_of(zone) if zone >= 0 else "云海"
	var topic = "御剑  ·  " + under
	if sky.waypoint >= 0:
		topic = ("引路" if dest >= 0 else "落剑") + "  ·  " + game.wild.label(game.zone, sky.waypoint)
	elif dest >= 0:
		topic = "引路  ·  " + Atlas.ROUTES[dest]
	elif sky.landing >= 0:
		topic = "落剑  ·  " + Atlas.name_of(sky.landing)
	h.studs(h.cx, 52, 229, 141)
	h.words(topic, h.cx, 52, 29, h.GOLD, h.BRUSH)
	var tip = (
		"高度  %d 米     ·     时速  %d 千米" % [maxi(0, roundi(sky.at.y)), roundi(sky.velocity.length() * 3.6)]
	)
	if dest >= 0:
		tip = "距目的地  %d 米      WASD 接手" % roundi(sky.at.distance_to(sky.goal))
	h.words(tip, h.cx, 92, 17, h.WHITE)
	h.shortcut("back", "回到起点", "Esc", 39, 54, 173)
	h.shortcut("map", "地图", "M", 226, 54, 113)
	h.shortcut("night", "清晨" if app.profile.options.night else "月夜", "L", h.width - 151, 54, 112)
	var y = h.height - 54.
	var land = sky.possible(game) >= 0
	h.shortcut("center", "回正视角", "C", 41, y, 157.)
	h.words("WASD 飞行    空格上升    Shift 下降    拖动环视    滚轮缩放    H 隐藏界面", h.cx, y, 18, h.WHITE)
	h.button("land", "落地" if land else "降落", Rect2(h.width - 206, y - 26, 166, 52), land, "F", 19)
	if sky.warn_time > .0:
		h.words(sky.warn, h.cx, y - 62, 19, h.ROSE, h.HEAVY)
	elif dest < 0 and sky.landing < 0:
		h.words(
			"可在" + under + "落地" if land else "移至任一地点的空地上空即可落地",
			h.cx,
			y - 57,
			19,
			h.JADE if land else h.DIM,
			h.HEAVY
		)
