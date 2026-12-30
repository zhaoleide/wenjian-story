extends RefCounted
## The realm overview and a live chart of the selected province. The latter
## projects the actual walking graph, air currents and player coordinates.
const A = preload("res://scripts/atlas.gd")
const I = A.Isles
const PLATES = [
	preload("res://art/Courts/Celestial0.webp"),
	preload("res://art/Courts/Celestial1.webp"),
	preload("res://art/Courts/Celestial2.webp"),
	preload("res://art/Courts/Celestial3.webp"),
	preload("res://art/Courts/Celestial4.webp"),
	preload("res://art/Courts/Celestial5.webp")
]
const INK = [Color("#ffcb73"), Color("#d1bafe"), Color("#84e0ff")]
const KEYSTONE = [Color("#296362"), Color("#554e88"), Color("#215079")]
const CLUES = [
	["接引台的金册上，少了照水城三个字。", "鹤足系着的玉简，刻着你的旧名。"],
	["万剑皆有主人，唯独一柄木剑无名。", "握紧它时，你听见了城南的打铁声。"],
	["劫雷落处，天书上现出一层旧墨。", "有人正用朱笔，抹去凡人来时的路。"],
	["百剑出鞘，要你舍下那柄凡铁。", "木剑上歪歪扭扭的刻痕，是谁的字？"],
	["雷狱关着的，是被划去姓名的人。", "让雷沿残字奔走，劈开封死的天门。"],
	["执笔官许你长生，要你交出凡名。", "身后的万家灯火，还在等一个答复。"]
]
const ANSWERS = [
	["玉简托起第一枚仙印，映出一座剑山。", "仙尊低语道，去找那柄没有主人的剑。"],
	["道君认得那木剑，是照水城的孩子所刻。", "它寻了九百年，只为带回一个名字。"],
	["三印合于掌心，劫雷自此认你为主。", "现在可以沿着天书上的裂痕追查落笔人。"],
	["木剑折断，剑心却是一枚照水城的门钉。", "你从剑林带走了开门的钥匙。"],
	["雷狱散开，千万个姓名涌回天书。", "唯独为首那一行，依旧是一片空白。"],
	["你夺过朱笔，先写照水城，再写云行舟。", "城南一声锤响。今夜，人人皆可叩天门。"]
]
var site = 15
var chosen = 0
var back = "home"
var hard = false
var note = ""
var paths = []
const Notes = preload("res://scripts/cloud_letters.gd")
var postcard = preload("res://scripts/postcard.gd").new()
var reading = false


static func passed(g, z: int) -> bool:
	return g.immortal.won(z, I.LORD) if z in I.FIELDS else g.journal.wins[z] + g.journal.ordeals[z] > 0


static func suggest(g) -> int:
	if A.celestial(g.zone):
		return g.zone
	var last = 15
	for z in [15, 16, 17, 18, 19, 20]:
		if not A.can_enter(z, g):
			continue
		last = z
		if not passed(g, z):
			break
	return last


func open(app, z: int, local: bool):
	reading = false
	var g = app.game
	if app.mode not in ["heaven", "islands"]:
		back = app.mode
		hard = app.pending_ordeal if back == "map" else g.journal.ordeal
	site = z if z in I.ZONES else suggest(g)
	hidden_input(app)
	note = ""
	if local and g.zone in I.FIELDS:
		site = g.zone
		app.mode = "islands"
		select(g, g.wild.target if g.wild.walking() else g.immortal.next_camp(g.zone))
	else:
		app.mode = "heaven"
	app.hud.queue_redraw()


func hidden_input(app):
	app.hidden = false
	app.pressed = 0
	app.hold_time = .0


func close(app):
	reading = false
	app.mode = back
	hidden_input(app)
	app.hud.queue_redraw()


func select(g, i: int):
	note = ""
	chosen = i
	paths = I.route(site, g.pos, i)


func letters(app):
	if app.mode != "heaven":
		open(app, app.game.zone, false)
	reading = true
	postcard.begin(app.game)
	app.hud.queue_redraw()


func key(app, k):
	if reading:
		postcard.key(app, k)
		return
	if k in [KEY_SLASH, KEY_F1]:
		letters(app)
		return
	if k == KEY_F3 or k == KEY_F11:
		return
	var local = app.mode == "islands"
	match k:
		KEY_ESCAPE:
			app.tap("back")
		KEY_M, KEY_F6:
			app.tap("heaven" if local else "back")
		KEY_Y:
			if local:
				app.tap("back")
			elif app.game.zone in I.FIELDS:
				app.tap("visit")
		KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_DOWN, KEY_UP:
			var dir = -1 if k in [KEY_LEFT, KEY_UP] else 1
			if not local and k in [KEY_DOWN, KEY_UP]:
				dir *= 3
			if local:
				app.tap("isle" + str(I.COURTS[posmod(I.COURTS.find(chosen) + dir, I.COURTS.size())]))
			else:
				app.tap("sky" + str(15 + posmod(site - 15 + dir, 6)))
		KEY_ENTER, KEY_KP_ENTER:
			app.tap("go" if local else "ascendSky")
		KEY_C:
			if local and Notes.number(site, chosen) >= 0:
				app.tap("trace")
		KEY_F:
			if local:
				app.tap("overland")
		KEY_9:
			if not local and (site in I.FIELDS or site == 20):
				app.tap("skyFashion")
		KEY_U:
			if not local:
				app.tap("skyAuto")
		KEY_P:
			if local:
				app.tap("sweep")
		KEY_R:
			if local:
				app.tap("recall")
			elif A.celestial(app.game.zone):
				app.tap("returnGate")
		_:
			if not local and k >= KEY_1 and k <= KEY_6:
				app.tap("sky" + str(k - KEY_1 + 15))


func tap(app, id: String):
	if reading:
		postcard.tap(self, app, id)
		return
	if id == "readPost":
		letters(app)
		return
	var g = app.game
	var local = app.mode == "islands"
	note = ""
	if id in ["back", "leaveAtlas"]:
		close(app)
	elif id == "heaven":
		open(app, g.zone, false)
	elif id == "visit":
		open(app, g.zone, true)
	elif id == "skyFashion" and not local and (site in I.FIELDS or site == 20):
		var index = site - 7 if site != 20 else 11
		close(app)
		if app.mode == "map":
			app.tap("back")
		app.tap("fashion")
		app.tap("look" + str(index))
	elif id == "returnGate" and A.celestial(g.zone):
		if g.immortal.guest:
			app.home()
		else:
			app.start(false, A.TOWN)
			app.hud.notice("已返回照水城    ·    M 山海地图")
	elif local:
		if id.begins_with("isle") and int(id.substr(4)) in I.COURTS:
			select(g, int(id.substr(4)))
			return
		if g.revive > .0:
			note = "稍候片刻，待气血恢复"
			return
		if id == "trace":
			var i = Notes.number(site, chosen)
			if i >= 0:
				if g.immortal.found(i):
					letters(app)
					postcard.index = i
				else:
					postcard.trace(self, app, i)
			return
		if id == "sweep":
			close(app)
			app.tap("flight")
			return
		if not g.wild.available(g, chosen):
			note = "先平定三座不同的猎岛"
			return
		if id == "recall":
			if not g.wild.warp(g, chosen):
				note = "先到访此岛，点亮传送标记"
				return
			close(app)
			app.recalled()
			app.hud.notice("传送至" + I.title(site, chosen) + "   ·   U 停止修行")
		elif id in ["go", "overland"]:
			if not g.cloud.guide(g, chosen, id == "overland"):
				note = "云中无法步行，按 F 御剑前往"
				return
			close(app)
	elif id.begins_with("sky") and id.substr(3).is_valid_int() and int(id.substr(3)) in I.ZONES:
		site = int(id.substr(3))
	elif id == "skyHard" and g.level >= 85 and g.journal.cleared():
		hard = not hard
	elif id in ["ascendSky", "skyAuto"]:
		if not A.can_enter(site, g):
			note = A.gate(site, g)
		elif g.revive > .0:
			note = "待气血恢复后再启程"
		else:
			app.navigate_sky(site, id == "skyAuto")


func draw(h):
	var g = h.g
	var local = h.app.mode == "islands"
	var x = h.cx - 635.
	var y = h.cy - 364.
	h.draw_rect(Rect2(0, 0, h.width, h.height), Color("#020912bc"))
	h.slot(Rect2(x - 32, y - 26, 1334, 780), Color("#081926f9"), Color(h.GOLD, .77), 17.)
	h.slot(Rect2(x - 24, y - 18, 1318, 764), Color.TRANSPARENT, Color(h.GOLD, .194), 14.)
	if reading:
		postcard.draw(h, x, y)
		return
	h.shortcut("back", "返回", "Esc", x, y + 20, 130.)
	var title = A.name_of(site) + "   ·   浮岛图" if local else "九 霄 仙 途"
	h.studs(x + 419, y + 19, 217, 142)
	h.words(title, x + 419, y + 19, 30, h.GOLD, h.BRUSH)
	if local:
		h.shortcut("heaven", "仙界图", "M", x + 676, y + 20, 150)
	elif g.zone in I.FIELDS:
		h.shortcut("visit", "浮岛图", "Y", x + 676, y + 20, 150)
	else:
		h.words("三域六境   ·   仙界", x + 826, y + 20, 18, h.CHARGE, h.BRUSH, 1)
	if g.immortal.guest:
		h.words("独立试玩  ·  不保存", x + 868, y + 20, 17, h.JADE, h.HEAVY, -1)
	else:
		h.words("仙印    %d / 3" % g.immortal.seals(), x + 868, y + 20, 20, h.JADE, h.BRUSH, -1)
	if A.celestial(g.zone):
		h.shortcut(
			"returnGate",
			"结束试玩" if g.immortal.guest else "回照水城",
			"R" if not local else "",
			x + 1091,
			y + 20,
			179
		)
	else:
		h.words(g.REALMS[g.realm] + "    %d 级" % g.level, x + 1267, y + 20, 19, h.WHITE, h.BRUSH, 1)
	h.stroke(x, y + 58, x + 1270, y + 58, Color(h.GOLD, .41))
	h.stroke(x + 847, y + 75, x + 847, y + 713, Color(h.GOLD, .34))
	if local:
		local_map(h, x, y)
		destination(h, x + 873, y)
	else:
		overview(h, x, y)
		district(h, x + 873, y)


func overview(h, x, y):
	h.shortcut("readPost", "鹤书 %d/9" % h.g.immortal.pages(), "/", x, y + 696, 168)
	for idx in 6:
		var z = idx + 15
		var j = idx % 3
		var pos = Vector2(x + j * 279, y + 82 + (idx / 3) * 279)
		var box = Rect2(pos, Vector2(265, 257))
		var hot = h.zone("sky" + str(z), box)
		var selected = site == z
		var unlocked = A.can_enter(z, h.g)
		var ink = INK[I.theme(z)]
		var done = passed(h.g, z)
		h.draw_texture_rect(PLATES[idx], Rect2(pos, Vector2(265, 232)), false)
		h.gradient(Rect2(pos, Vector2(265, 86)), Color("#031125ac"), Color("#03112500"), true)
		h.gradient(
			Rect2(pos + Vector2(.0, 93.), Vector2(265, 139)), Color("#03132200"), Color("#031322ff"), true
		)
		h.draw_rect(Rect2(pos + Vector2(0, 231), Vector2(265, 26)), Color("#031322"))
		if not unlocked:
			h.draw_rect(box, Color("#06102065"))
		h.slot(box, Color.TRANSPARENT, h.GOLD if selected or hot else Color(ink, .47), 3)
		if selected:
			h.slot(box.grow(4), Color.TRANSPARENT, h.GOLD, 6)
			h.diamond(pos.x + 132.5, pos.y - 3, 6., h.GOLD)
		h.keycap(str(idx + 1), pos.x + 24, pos.y + 24, selected)
		h.words("猎场" if idx < 3 else "秘境", pos.x + 51, pos.y + 23, 16, h.WHITE, h.HEAVY, -1)
		h.words("%d 级" % A.REQUIRED[z], pos.x + 246, pos.y + 23, 17, ink, h.HEAVY, 1)
		h.words(A.name_of(z), pos.x + 132.5, pos.y + 181, 29, h.GOLD if selected else h.WHITE, h.BRUSH)
		var line = ""
		if idx < 3:
			line = "平定 %d / 12" % h.g.immortal.count(z)
		else:
			line = "限时 %d 秒" % A.TRIAL_SECONDS[z]
		if done:
			line += ("   ·   已获印" if idx < 3 else "   ·   已通关")
		if h.g.zone == z:
			line = "所在之处    ·    " + line.get_slice("   ·", 0)
		h.words(
			line if unlocked else A.gate(z, h.g),
			pos.x + 132.5,
			pos.y + 224,
			17,
			h.JADE if done else h.DIM if unlocked else h.ROSE,
			h.TEXT
		)
	h.words("方向键或 1 至 6 选图    ·    Enter 进入    U 进入并自动修行", x + 412, y + 656, 18, h.DIM, h.TEXT)
	h.words(
		"试玩时可按左右键直接换图" if h.g.immortal.guest else "初入仙界需 48 级且达到化神境",
		x + 494,
		y + 697,
		17,
		h.CHARGE,
		h.HEAVY
	)


func district(h, x, y):
	var g = h.g
	var index = site - 15
	var field = site in I.FIELDS
	var done = passed(g, site)
	var unlocked = A.can_enter(site, g)
	var ink = INK[I.theme(site)]
	var t = g.Treasures
	var family = A.LOOT[site]
	h.words(
		"野外猎场   ·   500 × 400 米" if field else "三重秘境   ·   限时 %d 秒" % A.TRIAL_SECONDS[site],
		x,
		y + 100,
		17,
		ink,
		h.HEAVY,
		-1
	)
	h.words(A.name_of(site), x, y + 153, 38, h.WHITE, h.BRUSH, -1)
	h.words(
		"已获仙印" if done and field else "已通关" if done else "待探寻" if unlocked else "尚未开启",
		x + 393,
		y + 154,
		18,
		h.JADE if done else h.DIM,
		h.TEXT,
		1
	)
	h.stroke(x, y + 191, x + 393, y + 191, Color(ink, .38))
	var lines = ANSWERS[index] if done else CLUES[index]
	for k in 2:
		h.words(lines[k], x, y + 224 + k * 34, 18, h.WHITE, h.BRUSH, -1)
	h.words("镇守者", x, y + 319, 17, h.DIM, h.TEXT, -1)
	var who = I.LORDS[index] if field else A.OPPONENTS[site][2]
	h.words(who, x + 393, y + 319, 20, h.GOLD, h.BRUSH, 1)
	h.words("破阵", x, y + 364, 17, h.DIM, h.TEXT, -1)
	h.words(
		g.mandate.HINTS[index] + "    ·    " + A.INVOCATIONS[site], x + 393, y + 364, 17, h.WHITE, h.TEXT, 1
	)
	h.words("四件套", x, y + 410, 17, h.DIM, h.TEXT, -1)
	h.words(t.SCHOOLS[family] + "    " + t.BONUS[family], x + 393, y + 410, 17, h.JADE, h.HEAVY, 1)
	if field or site == 20:
		var look = site - 7 if field else 11
		var need = "十二岛" if field else "首通"
		if g.fashion.owns(look):
			need = "已收藏"
		elif g.fashion.available(g, look):
			need = "可领取"
		h.shortcut("skyFashion", "时装", "9", x, y + 450, 111)
		h.words(g.Fashion.NAMES[look] + "    ·    " + need, x + 393, y + 450, 17, h.GOLD, h.HEAVY, 1)
	else:
		h.stroke(x, y + 449, x + 393, y + 449, Color(h.GOLD, .42))
	var line1 = (
		"平定任意三座猎岛后，前往" + I.TITLES[index][-1]
		if field
		else "依次攻破" + g.mandate.ROOMS[index - 3][0] + "、" + g.mandate.ROOMS[index - 3][1]
	)
	var line2 = "集齐三枚仙印，习得天律追雷" if not g.immortal.arts() else "雷诀命中后，可引三道追雷"
	if not field:
		line2 = "终关    " + g.mandate.ROOMS[index - 3][2] + "    ·    Y 重新挑战"
	if g.immortal.guest and field:
		line1 = "试玩可直接前往" + I.TITLES[index][-1]
	h.words(line1, x, y + 489, 18, h.WHITE, h.TEXT, -1)
	h.words(line2, x, y + 528, 17, h.CHARGE, h.TEXT, -1)
	if g.level >= 85 and g.journal.cleared():
		h.button(
			"skyHard",
			"天劫   ·   切换至常境" if hard else "常境   ·   切换至天劫",
			Rect2(x, y + 560, 393, 38),
			false,
			"",
			17
		)
	var status = A.gate(site, g)
	if note:
		status = note
	if status:
		h.words(status, x + 196, y + 622, 17, h.ROSE, h.HEAVY)
	elif g.zone == site:
		h.words("再次进入将重置本场战斗", x + 196, y + 622, 16, h.DIM, h.TEXT)
	if unlocked:
		h.button("ascendSky", "启程", Rect2(x, y + 656, 210, 56), true, "Enter", 21)
		h.button("skyAuto", "自动修行", Rect2(x + 225, y + 656, 168, 56), false, "U", 18)
	else:
		h.button("leaveAtlas", "返回", Rect2(x, y + 656, 393, 56), false, "Esc", 20)


func map_point(center, p):
	return center + p * Vector2(1.57, 1.318)


func local_map(h, x, y):
	var g = h.g
	var data = g.immortal
	var theme = I.theme(site)
	var tint = INK[theme]
	var box = Rect2(x, y + 76, 824, 579)
	var center = box.get_center()
	h.slot(box, Color("#0d2431"), Color(tint, .52), 9.)
	var palette = KEYSTONE[theme]
	for j in range(-5, 6):
		var px = center.x + 78.5 * j
		h.stroke(px, box.position.y + 10, px, box.end.y - 10, Color(tint, .087))
	for j in range(-4, 5):
		var py = center.y + 65.9 * j
		h.stroke(x + 12, py, x + 812, py, Color(tint, .087))
	for r in [87., 158., 236.]:
		h.draw_arc(center, r, .0, TAU, 112, Color(tint, .065), 1.3, true)
	for ray in I.links(site):
		var a = map_point(center, I.site(site, ray.x))
		var b = map_point(center, I.site(site, ray.y))
		h.draw_line(a, b, Color(tint, .484), 5., true)
		h.draw_line(a, b, Color("#203747"), 2.7, true)
	for lane in I.winds(site):
		var a = map_point(center, I.site(site, lane.x))
		var b = map_point(center, I.site(site, lane.y))
		h.draw_dashed_line(a, b, Color(h.CHARGE, .409), 1.514, 6., true, true)
		var d = a.direction_to(b)
		var n = d.orthogonal()
		var pt = a.lerp(b, .12 + .76 * fposmod(h.time * .24, 1.))
		for step in [-7., .0]:
			h.draw_polyline(
				PackedVector2Array(
					[pt + d * step - 6. * d + n * 4., pt + d * step, pt + d * step - 6. * d - n * 4.]
				),
				h.CHARGE,
				1.9,
				true
			)
	var source = map_point(center, g.pos)
	var dest = map_point(center, I.site(site, chosen))
	h.draw_dashed_line(source, dest, Color(h.JADE, .612), 2., 6., true, true)
	var prev = source
	for target in paths:
		var p = map_point(center, target)
		h.draw_line(prev, p, Color(h.GOLD, .89), 3., true)
		prev = p
	for id in I.COURTS:
		var p = map_point(center, I.site(site, id))
		var done = data.won(site, id)
		var lord = id == I.LORD
		var unlocked = data.lit(site, id) if not lord else data.ready(site)
		var tone = h.ROSE if lord else h.JADE if done else tint if unlocked else h.DIM
		var selected = id == chosen
		var hot = h.zone("isle" + str(id), Rect2(p.x - 57, p.y - 43, 114., 85.))
		var radius = I.radius(site, id) * .857
		h.draw_circle(p + Vector2.DOWN * 6., radius + 3., Color("#07101bce"))
		h.draw_circle(p, radius + 1., Color("#0f2533"))
		h.draw_circle(p, radius - 3., palette.lightened(.176) if hot or selected else palette)
		h.draw_arc(p, radius, .0, TAU, 48, Color(tone, .81), 1.3, true)
		h.draw_arc(p, radius - 6., .0, TAU, 48, Color(tone, .366), 1.4, true)
		if selected:
			for j in 4:
				var angle = h.time * .547 + j * PI * .5
				h.draw_arc(p, radius + 6., angle, angle + .91, 16, h.GOLD, 2.7, true)
				h.diamond(p.x + (radius + 6.) * cos(angle), p.y + (radius + 6.) * sin(angle), 3., h.GOLD)
		var label = "仙印" if lord else "已平定" if done else "已到访" if unlocked else "未到访"
		h.words(label, p.x, p.y - 9, 15, tone, h.HEAVY)
		var caption = I.title(site, id)
		h.slot(
			Rect2(p.x - 49, p.y + 6, 98., 29.),
			Color("#061625ee"),
			Color(h.GOLD if selected else tone, .83),
			5
		)
		h.words(caption, p.x, p.y + 19, 17, h.GOLD if selected else h.WHITE, h.BRUSH)
		var letter = Notes.number(site, id)
		if letter >= 0 and not data.found(letter):
			var q = p + Vector2(39, -23)
			h.draw_circle(q, 14., h.VOID)
			postcard.fold(h, q, .191)
	# Point marks grow toward the camera only for the player's precise position.
	h.draw_circle(source, 9., Color("#032c37"))
	h.draw_arc(source, 10.5 + 1.571 * sin(h.time * 3.), .0, TAU, 32, h.JADE, 1.66, true)
	h.diamond(source.x, source.y, 6.4, h.JADE, 1.11)
	h.shortcut("readPost", "鹤书 %d/9" % data.pages(), "/", x + 1, y + 696, 168)
	h.words("玉色光点为你的位置    金线为步行路线    蓝色箭头为顺风航线", x + 500, y + 696, 16, h.DIM, h.TEXT)


func destination(h, x, y):
	var g = h.g
	var data = g.immortal
	var lord = chosen == I.LORD
	var allowed = g.wild.available(g, chosen)
	var linked = data.lit(site, chosen)
	var p = I.site(site, chosen)
	var amount = data.count(site)
	var direct = g.pos.distance_to(p)
	var distance = 0.
	var prev = g.pos
	for entry in paths:
		distance += entry.distance_to(prev)
		prev = entry
	h.words(
		"猎岛   %d / 12    ·    仙印   %d / 3" % [amount, data.seals()], x, y + 101, 18, h.JADE, h.HEAVY, -1
	)
	h.words(I.title(site, chosen), x, y + 157, 37, h.GOLD, h.BRUSH, -1)
	h.words(
		"已平定" if data.won(site, chosen) else "首领" if lord else "猎岛",
		x + 391,
		y + 157,
		18,
		h.JADE if data.won(site, chosen) else h.ROSE if lord else h.DIM,
		h.TEXT,
		1
	)
	h.stroke(x, y + 194, x + 393, y + 194, Color(h.GOLD, .418))
	var foe = I.LORDS[site - 15] if lord else A.OPPONENTS[site][2]
	h.words("镇守", x, y + 230, 17, h.DIM, h.TEXT, -1)
	h.words(foe, x + 393, y + 230, 20, h.WHITE, h.BRUSH, 1)
	h.words("御剑", x, y + 272, 17, h.DIM, h.TEXT, -1)
	h.words(
		"%d 米    ·    直飞约 %d 秒" % [ceili(direct), ceili(direct / g.cloud.SPEED)],
		x + 393,
		y + 272,
		18,
		h.CHARGE,
		h.HEAVY,
		1
	)
	h.words("步行", x, y + 314, 17, h.DIM, h.TEXT, -1)
	h.words(
		"%d 米    ·    经石桥" % ceili(distance) if paths else "请先在桥上或岛上落剑",
		x + 393,
		y + 314,
		18,
		h.GOLD,
		h.HEAVY,
		1
	)
	h.stroke(x, y + 351, x + 393, y + 351, Color(h.GOLD, .371))
	var line = "此地已点亮，可直接传送" if linked else "初次到访点亮传送标记"
	if lord:
		line = "首领半血，进入金色法阵" if allowed else "平定三岛后可挑战镇守者"
	h.words(line, x, y + 390, 19, h.WHITE, h.TEXT, -1)
	var index = Notes.number(site, chosen)
	if index >= 0:
		h.shortcut("trace", "读信" if data.found(index) else "寻笺", "C", x, y + 451, 122)
		h.words("鹤书  ·  " + Notes.HEADINGS[index], x + 152, y + 451, 18, h.GOLD, h.BRUSH, -1)
	else:
		h.words("巡天会自动换岛和战斗，按 U 随时停止", x, y + 428, 17, h.DIM, h.TEXT, -1)
		h.words("方向键选择    ·    到达后自动修行", x, y + 463, 17, h.DIM, h.TEXT, -1)
	var hint = note if note else "当前在云中，可御剑前往" if not paths else ""
	if hint:
		h.words(hint, x + 196, y + 509, 17, h.ROSE if note else h.CHARGE, h.HEAVY)
	if allowed:
		h.button("overland", "御剑前往", Rect2(x, y + 550, 180, 55), true, "F", 19)
		if paths:
			h.button("go", "步行", Rect2(x + 195, y + 550, 198, 55), false, "Enter", 20)
		else:
			h.slot(Rect2(x + 195, y + 550, 198, 55), Color("#081726"), Color(h.DIM, .237))
	else:
		h.words("平定进度    %d / 3" % mini(3, amount), x + 195, y + 577, 21, h.ROSE, h.HEAVY)
	h.button("sweep", "停止巡天" if g.cloud.cruising else "自动巡天", Rect2(x, y + 637, 180, 55), false, "P", 19)
	if linked:
		h.button("recall", "传送", Rect2(x + 195, y + 637, 198, 55), false, "R", 20)
	else:
		h.words("无法传送" if lord else "尚未点亮", x + 294, y + 665, 17, h.DIM, h.TEXT)


func courier_icons(h, c, yaw, scale0):
	var g = h.g
	if g.cloud.tracing >= 0 or g.auto_hunt or g.boss or g.cloud.cruising:
		return
	for j in 3:
		var i = 3 * (g.zone - 15) + j
		if g.immortal.found(i):
			continue
		var v = Notes.at(i) - g.pos
		if v.length_squared() > 134. * 134.:
			continue
		var p = c + (v.rotated(yaw) * scale0).limit_length(52.)
		h.draw_circle(p, 11., h.VOID)
		postcard.fold(h, p, .151)


func compass(h, c, yaw) -> float:
	var g = h.g
	var w = g.wild
	if not w.walking() and w.camp >= 0 and not g.cloud.flying:
		courier_icons(h, c, yaw, 3.443)
		return 3.443
	if not w.walking() and w.camp >= 0 and (g.auto_hunt or g.boss):
		return 3.443
	# A 150 m horizon while crossing open sky, then zoom back in to the fight.
	var scale0 = .36
	for lane in I.winds(g.zone):
		var a = I.site(g.zone, lane.x)
		var b = I.site(g.zone, lane.y)
		var p = Geometry2D.get_closest_point_to_segment(g.pos, a, b)
		if g.pos.distance_to(p) > 117.:
			continue
		var at = c + ((p - g.pos).rotated(yaw) * scale0)
		var d = a.direction_to(b).rotated(yaw)
		var n = d.orthogonal()
		var color = h.JADE if g.cloud.wind and g.pos.distance_to(p) < I.WIND_WIDTH else h.CHARGE
		for j in [-1, 0, 1]:
			var q = at + d * (j * 8. + 8. * fposmod(h.time, 1.))
			if q.distance_to(c) < 53.:
				h.draw_polyline(
					PackedVector2Array([q - 4. * d - 2.5 * n, q, q - 4. * d + 2.5 * n]),
					Color(color, .89),
					1.7,
					true
				)
	for id in I.COURTS:
		var dir = (I.site(g.zone, id) - g.pos).rotated(yaw) * scale0
		if dir.length() > 51.:
			continue
		var p = c + dir
		var color = h.ROSE if id == I.LORD else h.JADE if g.immortal.won(g.zone, id) else h.GOLD
		h.draw_circle(p, 7., Color(color, .19))
		h.draw_arc(p, 7., 0., TAU, 24, Color(color, .9), 1.46, true)
	courier_icons(h, c, yaw, scale0)
	return scale0


func tracker(h, x, c, yaw):
	var g = h.g
	var land = g.zone in I.FIELDS
	var w = g.wild
	var r = g.mandate
	var sub = ""
	var goal = ""
	var bottom = ""
	if land:
		sub = w.label(g.zone, w.camp)
		goal = "平定 %d / 12" % g.immortal.count(g.zone)
		bottom = "第 %d 轮    ·    斩妖 %d / %d" % [g.wave, g.count, g.threshold()]
		if w.walking():
			sub = "御剑前往" if g.cloud.flying else "步行前往"
			if g.cloud.cruising:
				sub = "自动巡天"
			goal = (
				I.title(g.zone, w.target) + "   %d 米" % ceili(g.pos.distance_to(I.site(g.zone, w.target)))
			)
			if g.cloud.tracing >= 0:
				sub = "循鹤寻笺"
				goal = Notes.HEADINGS[g.cloud.tracing] + "   %d 米" % ceili(g.pos.distance_to(w.route[0]))
			bottom = "U 停止"
			mark(h, c, yaw, w.route[0], .36)
		elif w.camp < 0:
			goal = "Y  选择浮岛"
			bottom = "顺风加速" if g.cloud.wind else "寻找青色风道" if g.cloud.flying else "F  御剑"
		elif w.cleared:
			bottom = "即将前往下一岛" if g.cloud.cruising else "已平定   ·   Y 选岛"
		elif g.boss or g.boss_ready:
			bottom = "击败" + g.title(2).get_slice(" ", 0)
	else:
		sub = "剩余 %.1f 秒" % g.time_left if not g.result else "已通关" if g.result > 0 else "挑战未成"
		var k = r.room(g)
		goal = "第 %d 关   ·   " % (k + 1) + r.ROOMS[g.zone - 18][k]
		bottom = "斩妖 %d / %d" % [g.count, g.threshold()] if k < 2 else "击败" + g.title(2).get_slice(" ", 0)
		if g.result:
			bottom = "M 选择下一程"
	if r.active():
		mark(h, c, yaw, r.point)
		bottom = r.HINTS[g.zone - 15] + "   %d 处" % r.left
	if g.journal.ordeal:
		sub = "天劫  " + sub
	h.words(sub, x, 81, 19, h.ROSE if not land and g.time_left <= 15. else h.GOLD, h.BRUSH, 1)
	h.words(goal, x, 112, 17, h.WHITE, h.TEXT, 1)
	h.words(bottom, x, 141, 16, h.JADE, h.TEXT, 1)


func mark(h, c, yaw, p, scale0 = 3.443):
	var at = c + ((p - h.g.pos).rotated(yaw) * scale0).limit_length(54.)
	h.diamond(at.x, at.y, 8., h.VOID)
	h.diamond(at.x, at.y, 5.6, h.GOLD)
	h.draw_arc(at, 10. + sin(h.time * 3.), .0, TAU, 24, Color(h.GOLD, .73), 1.45, true)


func mission(h):
	var g = h.g
	var reward = g.immortal
	var field = g.zone in I.FIELDS
	var header = "九霄仙途    ·    仙印 %d / 3" % reward.seals()
	var line = "Y 平定三座不同的猎岛"
	if reward.guest:
		header = "仙界试玩    ·    不保存"
	if not field:
		line = "首领半血后，进入金色法阵"
		if g.result:
			line = "M 查看仙界图    ·    Y 再战"
	elif reward.won(g.zone, I.LORD):
		var idx = g.zone - 7
		line = "已获仙印    ·    M 选择下一程"
		if reward.count(g.zone) < 12:
			line = "平定十二岛可领「" + g.Fashion.NAMES[idx] + "」"
		elif not g.fashion.owns(idx):
			line = "按 9 领取「" + g.Fashion.NAMES[idx] + "」"
	elif reward.ready(g.zone):
		line = "前往" + I.TITLES[g.zone - 15][-1] + "挑战" + I.LORDS[g.zone - 15]
	else:
		line = "平定三座不同猎岛   %d / 3" % reward.count(g.zone)
	if reward.guest and not g.mandate.active():
		header = "试玩不保存   ·   ← → 换图"
	if field and g.cloud.flying and g.wild.camp < 0:
		line = "顺风加速" if g.cloud.wind else "沿蓝色箭头飞行可加速"
	var box = Rect2(37, 216, 376, 66)
	var hot = h.zone("visit" if field else "heaven", box)
	h.gradient(box, Color("#17384fed") if hot else Color("#072236ed"), Color("#06192200"))
	h.words(header, 49, 232, 18, h.CHARGE, h.HEAVY, -1)
	h.words(line, 49, 262, 16, h.WHITE, h.TEXT, -1)


func news(h, e):
	var g = h.g
	var z = g.zone
	var data = g.immortal
	match e.kind:
		"sky_letter":
			postcard.last = e.letter
			h.prize("%s印记 +3    灵砂 +2    灵玉 +240" % g.Treasures.SCHOOLS[A.LOOT[z]], h.JADE)
			var label = "鹤书   %d / 9   ·   " % data.pages() + Notes.HEADINGS[e.letter]
			h.milestone = false
			h.announce(label, "按 / 读信    ·    Y 选岛    P 继续巡天", 3.75, true)
		"sky_lock":
			h.notice("守门结界    ·    先平定三座不同的猎岛    Y 选岛")
		"sky_miss":
			h.announce("错过阵眼", "首领回复 8% 气血   ·   继续进攻", 2.147, true)
		"sky_repel":
			if not e.left:
				h.announce("破阵", "护甲已破   ·   趁势进攻", 1.543, true)
		"sky_camp", "sky_seal", "sky_repeat":
			var family = g.Treasures.SCHOOLS[A.LOOT[z]]
			h.prize("%s印记 +%d   灵砂 +%d   灵玉 +%d" % [family, e.seals, e.dust, e.jade], h.GOLD)
			var tip = I.title(z, e.place)
			match e.kind:
				"sky_camp":
					var n = data.count(z)
					var more = "猎岛 %d / 12   ·   Y 选岛   P 巡天" % n
					if n == 12:
						h.milestone = false
						h.announce("十二岛齐明", "时装「" + g.Fashion.NAMES[z - 7] + "」   ·   按 9 领取", 4.25, true)
						h.milestone = true
					if n == 3:
						more = "通往" + I.title(z, I.LORD) + "的结界已解"
					h.notice(tip + "已平定    ·    " + more, 2.54)
				"sky_seal":
					h.alert_age = .0
					var title = I.NAMES[z - 15] + "   ·   仙印 " + str(data.seals()) + "/3"
					var more = ANSWERS[z - 15][0] + "   M 查看"
					if data.arts():
						title = "三印齐聚   ·   天律追雷"
						more = "雷诀命中会追加三道天雷   ·   M 查看仙界图"
					h.milestone = false
					h.announce(title, more, 4.75, true)
					h.milestone = true
				"sky_repeat":
					h.notice(I.LORDS[z - 15] + "已退   ·   " + ("自动巡天" if g.cloud.cruising else "留在此地可再战"))
		"first":
			h.alert_age = .0
			var title = A.name_of(z) + ("   ·   天劫初胜" if e.ordeal else "   ·   初胜")
			var caption = ANSWERS[z - 15][0] + "   M 查看"
			if z in I.FIELDS:
				caption = "初战告捷    ·    平定三座猎岛后挑战" + I.LORDS[z - 15]
			elif z == 20:
				title = "照水城   ·   重入天书"
				caption = "九封信都到了   ·   按 / 读尾声「灯火归人」" if data.afterword(g) else ANSWERS[5][1]
				h.prize("时装「照水长歌」   ·   按 9 领取", h.GOLD)
			h.milestone = false
			h.announce(title, caption, 4.281, true)
			h.milestone = true
		"verdict":
			var detail = "用时 %.1f 秒    ·    灵玉 +%d    ·    Y 再战" % [e.used * .1, e.jade]
			if e.won and h.milestone:
				h.notice(detail, 3.86)
			else:
				h.announce(
					A.name_of(z) + ("   ·   胜" if e.won else "   ·   超时"),
					detail if e.won else "Y 再战    ·    M 仙界图",
					3.72,
					true
				)


func charge(h):
	var r = h.g.mandate
	var x = h.width - 426.
	var y = h.height - 377.
	var ready = r.recharge <= .0
	var ink = Color("#cbadff")
	h.slot(Rect2(x, y - 17., 330., 35.), Color("#0c1628e3"), Color(ink, .55), 9.)
	for i in 3:
		var on = ready or i < r.beats or (not r.beats and r.recharge < (2 - i) * r.RECOVERY / 3.)
		h.diamond(x + 20. + i * 16., y, 5.7, ink if on else Color("#57506d"))
	h.words(r.ART, x + 69., y, 17, ink, h.HEAVY, -1)
	var note = "雷诀命中追加三雷" if ready else "追击中" if r.beats else "冷却 %.1f 秒" % r.recharge
	h.words(note, x + 309., y, 15, h.WHITE, h.TEXT, 1)


func counter(h):
	var g = h.g
	var r = g.mandate
	var x = h.cx
	var span = r.steps(g.zone)
	var t = r.until
	var ink = h.GOLD if t > 3. else h.ROSE
	var dx = g.pos.distance_to(r.point)
	var amount = clampf(r.held / r.hold_time(g.zone), .0, 1.)
	var verb = "停留阵中" if dx <= r.REACH else ("自动破阵" if g.auto_hunt else "进入金阵")
	h.slot(Rect2(x - 194., 132., 388., 67.), Color("#10202bf1"), Color(ink, .77), 10.)
	h.words(
		r.HINTS[g.zone - 15] + "   %d/%d" % [1 + span - r.left, span],
		x - 172.,
		151.,
		18,
		h.GOLD,
		h.HEAVY,
		-1
	)
	h.words("%.1f 秒" % t, x + 171., 151., 18, ink, h.HEAVY, 1)
	h.gauge(x - 168, 168, 336, 5., t / r.LIMIT, h.FAWN, ink, false)
	h.words(
		verb + ("   %.1f 米" % dx if dx > r.REACH else "   %.1f 秒" % maxf(.0, r.hold_time(g.zone) - r.held)),
		x,
		185.,
		15,
		h.JADE,
		h.TEXT
	)
	var lens = h.app.camera
	var goal = A.world(g.zone, r.point, g.cloud.lift + .91)
	var marker = guide_marker(
		h, (r.point - g.pos).rotated(lens.yaw), not lens.is_position_behind(goal), goal
	)
	var p = marker[0]
	var direction = marker[1]
	var n = direction.orthogonal()
	p += direction * sin(h.time * 6.) * 3.
	h.draw_circle(p - direction * 8., 18., Color("#162133ed"))
	h.draw_arc(p - direction * 8., 18., .0, TAU, 32, h.GOLD, 1.7, true)
	var wedge = PackedVector2Array(
		[
			p - n * 10. - direction * 16.,
			p + direction * 4.,
			p + n * 10. - direction * 16.,
			p - direction * 11.
		]
	)
	h.draw_colored_polygon(wedge, h.GOLD)
	if amount > .001:
		h.draw_arc(p - direction * 9., 21., -PI / 2., TAU * amount - PI / 2., 32, h.JADE, 3., true)


func guide_marker(h, direction: Vector2, project: bool, goal = Vector3.ZERO) -> Array:
	if project:
		var point = h.app.camera.unproject_position(goal)
		var frame = Rect2(250., 260., h.width - 586., h.height - 450.)
		if (
			frame.has_point(point)
			or Rect2(64., 351., h.width - 128., h.height * .542 - 351.).has_point(point)
		):
			return [point - Vector2.DOWN * 24., Vector2.DOWN]
	# Never project a goal behind the camera. Perspective flips its bearing.
	var unit = direction.normalized() if direction.length_squared() > .001 else Vector2.DOWN
	return [Vector2(h.cx, h.cy) + unit * minf(h.cy - 244., 208.), unit]
