extends RefCounted
const Atlas = preload("res://scripts/atlas.gd")
const MAP = preload("res://art/Atlas.svg")
const KINDS = ["试剑", "野外", "野外", "副本", "市集", "访碑", "潮印", "潮印", "铸造"]
const HINTS = ["入门", "推荐 5 级", "推荐 10 级", "16 级开放", "休战区", "金丹历练", "元婴历练", "元婴历练", "装备图鉴"]


func chart(h):
	var app = h.app
	var g = h.g
	var left = h.cx - 636.
	var top = h.cy - 370.
	var right = left + 1272.
	var origin = Vector2(left + 410., top + 433.)
	var target = app.next_port
	var site = Atlas.DISTRICTS[target]
	var p = Atlas.xz(app.hero.position)
	var here = origin + p * 1.5
	var where = origin + Atlas.xz(Atlas.destination(target)) * 1.5
	h.draw_rect(Rect2(0, 0, h.width, h.height), Color("#020b10bc"))
	h.slot(Rect2(left - 32, top - 19, 1336, 788), Color("#061d24f8"), Color(h.GOLD, .662), 15.)
	h.shortcut("back", "返回", "Esc", left, top + 24, 138.)
	h.studs(left + 407, top + 23, 153, 97)
	h.words("山 海 行 图", left + 407, top + 23, 32, h.GOLD, h.BRUSH)
	h.words("玉色标记为当前位置", left + 815, top + 26, 15, h.DIM, h.TEXT, 1)
	h.draw_texture_rect(MAP, Rect2(left, top + 71, 820, 660), false)
	h.slot(Rect2(left, top + 71, 820, 660), Color.TRANSPARENT, Color(h.GOLD, .62), 4.)
	if here.distance_to(where) > 12.:
		h.draw_dashed_line(here, where, Color(h.GOLD, .891), 2.2, 8., true, true)
	for j in 5:
		var center = origin + Atlas.xz(Atlas.ORIGINS[j]) * 1.5 + Vector2(0., 46.)
		var box = Rect2(center - Vector2(69, 19), Vector2(138, 41))
		var hot = h.zone("point" + str(j), box.grow_individual(0., 46., 0., 0.))
		var marked = site == j
		var tone = h.GOLD if marked else h.JADE if (g.realm_mask & (1 << j)) != 0 else h.DIM
		h.slot(box, Color("#165256f4") if hot else Color("#07262eed"), tone, 8.)
		h.diamond(center.x - 52, center.y + 2, 5.1, tone)
		h.words(Atlas.ROUTES[j], center.x + 3, center.y, 22, h.WHITE if hot else tone, h.BRUSH)
		if marked:
			h.slot(box.grow(4), Color.TRANSPARENT, Color(h.GOLD, .731), 10.)
			h.diamond(center.x, center.y - 24, 5., h.GOLD)
	h.draw_circle(here, 8., h.VOID)
	h.draw_arc(here, 12. + 1.924 * sin(h.time * 3.11), 0., TAU, 46, h.JADE, 1.56, true)
	h.diamond(here.x, here.y, 6.41, h.JADE)
	if target in [6, 7]:
		h.diamond(where.x, where.y, 6.31, h.GOLD)
	var x = left + 858
	h.words("御剑前往", x, top + 24, 24, h.WHITE, h.BRUSH, -1)
	h.words("↑ ↓ 选择    Enter 出发", right, top + 24, 16, h.DIM, h.TEXT, 1)
	for j in Atlas.ROUTES.size():
		var y = top + 96. + j * 53 + (16. if j >= 5 else .0)
		var box = Rect2(x, y - 22, 414, 44)
		var hot = h.zone("route" + str(j), box)
		var selected = j == target
		var marker = j >= 5 and j <= 7 and (g.relics & (1 << (j - 5))) != 0
		var guide = Atlas.next_stop(g) == j and g.realm < 4 and not g.ready()
		var visited = j < 5 and (g.realm_mask & (1 << j)) != 0
		var col = h.GOLD if selected else h.JADE if guide or visited or marker else h.DIM
		h.slot(
			box,
			Color("#235055") if hot or selected else Color("#0f2d35"),
			Color(col, 1. if hot or selected else .218),
			5.
		)
		h.words(KINDS[j], x + 41, y, 15, col, h.TEXT)
		h.stroke(x + 75, y - 10, x + 75, y + 10, Color(col, .316))
		h.words(Atlas.ROUTES[j], x + 96, y, 20, h.WHITE, h.BRUSH, -1)
		var desc = "已完成" if marker else "当前历练" if guide else HINTS[j]
		h.words(desc, right - 18, y, 16, h.JADE if guide or marker else h.DIM, h.TEXT, 1)
	var distance = roundi(Atlas.destination(target).distance_to(app.hero.position))
	h.words(Atlas.GUIDES[target], x + 207, top + 590, 17, h.WHITE)
	var unlocked = Atlas.open(target, g)
	if unlocked:
		h.button(
			"engage", "前往  ·  " + str(distance) + " 米", Rect2(x, top + 641, 260, 63), true, "Enter", 20
		)
	else:
		h.words("达到 16 级后开放", x + 130, top + 671, 20, h.ROSE, h.BRUSH)
	h.button("soar", "自由御剑", Rect2(right - 141, top + 641, 141, 63), false, "F", 19)
	h.words("飞行中按WASD 可接手，Esc 返回起点", x + 207, top + 732, 15, h.DIM)


func labels(h, air: bool):
	var app = h.app
	var camera = app.camera
	var g = h.g
	var interest = Atlas.next_stop(g)
	var points = []
	for i in Atlas.ROUTES.size():
		if air:
			if i >= 5 and i != app.sky.route:
				continue
			if i < 5 and app.sky.route >= 5 and Atlas.DISTRICTS[app.sky.route] == i:
				continue
		else:
			if i < 5 or Atlas.DISTRICTS[i] != g.zone:
				continue
			if i in [6, 7] and (g.relics & (1 << (i - 5))) != 0:
				continue
		var pos = Atlas.destination(i)
		if i < 5:
			pos = Atlas.ORIGINS[i]
		if i == 5:
			pos = Atlas.ORIGINS[4]
		if i == 8:
			pos = Atlas.world(4, app.land.regions.market.BENCH)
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
		var tone = h.GOLD if active else h.JADE
		h.slot(Rect2(p.x - 76, p.y - 17, 152, 34), Color(h.VOID, .811), Color(tone, .516), 6.)
		var name0 = Atlas.ROUTES[i] + "   " + str(roundi(dist)) + " 米"
		if not air and i == 8 and app.smith():
			name0 = "铸剑师 · 阿砚"
		h.words(name0, p.x, p.y, 16, tone, h.HEAVY)
		h.diamond(p.x, p.y + 19, 4., tone, 1.38)


func air(h):
	var app = h.app
	var sky = app.sky
	var game = app.game
	var dest = sky.route
	h.gradient(Rect2(0, 0, h.width, 162), Color("#061c24bc"), Color("#04131a00"), true)
	h.gradient(Rect2(0, h.height - 187, h.width, 187), Color("#031e2600"), Color("#04161fe9"), true)
	labels(h, true)
	var zone = Atlas.seek(Atlas.xz(sky.at))
	var under = Atlas.ROUTES[zone] if zone >= 0 else "云海"
	var topic = "御剑  ·  " + under
	if dest >= 0:
		topic = "引路  ·  " + Atlas.ROUTES[dest]
	elif sky.landing >= 0:
		topic = "落剑  ·  " + Atlas.ROUTES[sky.landing]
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
