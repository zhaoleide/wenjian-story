extends RefCounted
## The panel edits the active character only. A visitor owns a separate ledger
## and album and goes through exactly the same buttons as the campaign.
const A = preload("res://scripts/awakening.gd")
const Icons = preload("res://art/Seals.png")
const TABS = ["流派", "觉醒", "出招", "配装"]
const METHOD = [
	["雷爆或带印击杀时", "电弧传向附近四敌", "引爆余威能继续传导"],
	["击碎敌方护甲时", "雷龙俯冲震伤周围", "削甲速度提高 35%"],
	["接敌后每隔 2.64 秒", "三柄飞剑追击附近敌人", "多一柄飞剑参与追击"],
	["引雷诀、雷狱可冻结", "再用雷诀击碎冰层", "碎冰还会冻住周围小妖"]
]
const EXAMPLES = [[12, 9, 10, 11, 13], [9, 10, 13, 12, 11], [1, 2, 8, 3, 6], [7, 9, 10, 12, 13]]
var page = 0
var roles = [0, 1]
var notice = ""
var confirm = -1


static func crest(h, index: int, at: Vector2, size: float, alpha = 1.):
	if index < 1 or index > 4:
		return
	h.draw_texture_rect_region(
		Icons,
		Rect2(at - Vector2.ONE * size * .5, Vector2.ONE * size),
		Rect2((index - 1) * 256, 0, 256, 256),
		Color(Color.WHITE, alpha)
	)


static func traits(bits: int) -> String:
	var found = []
	if bits & A.AWAKE:
		found.append("觉醒")
	for i in 4:
		if bits & (1 << i):
			found.append(A.TRAITS[i + 1])
	return " · ".join(found)


static func sequence(slots: Array) -> String:
	var labels = []
	for slot in slots:
		labels.append(A.HOTKEYS[slot])
	return "  ".join(labels) if labels else "智能出招"


static func visitor(g, site, rating = 174):
	var a = g.awakening
	for i in 4:
		var family = [3, 7, 8, 5][i]
		for part in 4:
			g.equip(
				{"id": -1, "slot": part, "rank": 4, "rating": rating, "family": family, "imprint": i + 1}
			)
		g.wear_set(family, 4)
		a.activate(g, i + 1)
		g.seals[family] = 10
		g.dust += 20
		a.temper(g, 0)
		a.priority(g, EXAMPLES[i])
		match i:
			1:
				g.fashion.remove()
			2:
				g.fashion.wear(g, 0, [1, 8, 1, 1])
			3:
				g.wild.silk += g.Fashion.COSTS[5]
				g.fashion.wear(g, 5, [2, 10, 2, 1])
		a.save_build(g, i)
	a.load_build(g, 0 if site == 7 else 1)
	a.order.clear()


func open(g):
	page = 0
	notice = ""
	confirm = -1
	roles = g.awakening.pair.duplicate() if g.awakening.pair else [0, 1]


func key(app, keycode):
	if keycode in [KEY_ESCAPE, KEY_F4]:
		app.tap("back")
	elif keycode in [KEY_LEFT, KEY_RIGHT, KEY_TAB]:
		app.tap("tab" + str(posmod(page + (-1 if keycode == KEY_LEFT else 1), 4)))
	elif keycode >= KEY_1 and keycode <= KEY_4:
		var idx = keycode - KEY_1
		if page == 0:
			app.tap("learn" + str(idx + 1))
		elif page == 3:
			app.tap("wear" + str(idx))


func manual(a):
	if a.pair:
		a.pair.clear()
		a.current = -1
		notice += "    ·    已暂停自动换装"


func tap(app, id: String):
	var g = app.game
	var a = g.awakening
	var prior = confirm
	confirm = -1
	var n = int(id.right(1)) if id.right(1).is_valid_int() else -1
	notice = ""
	if id.begins_with("tab"):
		page = n
		return
	if id.begins_with("learn"):
		if not a.activate(g, n):
			notice = "先击败" + A.SOURCES[n] + "，或获得「" + A.TRAITS[n] + "」词条"
			return
		notice = "流派已停用" if not n else "已启用  " + A.NAMES[n]
		manual(a)
	elif id.begins_with("forge"):
		if not g.gear[n] or g.rarity[n] != 4:
			notice = "请在图鉴中穿戴红色仙品"
		elif a.insignia[A.worn(g, n)] & A.AWAKE:
			notice = "这件仙品已觉醒"
		elif not a.temper(g, n):
			notice = "需要同系印记 2 枚和灵砂 4 份"
		else:
			notice = "觉醒成功    ·    " + g.tag(n, 4, g.families[n])
			app.song.play("prize", .6)
	elif id.begins_with("cast"):
		var slot = int(id.substr(4))
		if not g.unlocked(slot):
			notice = g.REALMS[g.Cultivation.GATES[slot]] + "解锁「" + g.SKILLS[slot] + "」"
			return
		var draft = a.order.duplicate()
		if slot in draft:
			draft.erase(slot)
		else:
			draft.append(slot)
		if a.priority(g, draft):
			notice = "顺序已保存" if draft else "已恢复智能出招"
			manual(a)
	elif id in ["clearorder", "recommend"]:
		var slots = []
		if id == "recommend":
			for slot in EXAMPLES[maxi(0, a.style - 1)]:
				if g.unlocked(slot):
					slots.append(slot)
		a.priority(g, slots)
		notice = "已恢复智能出招" if slots.is_empty() else "已按流派推荐顺序排列"
		manual(a)
	elif id.begins_with("store"):
		if not a.builds[n].is_empty() and prior != n:
			confirm = n
			notice = "再次点击保存，替换方案" + A.TITLES[n]
			return
		if not a.save_build(g, n):
			notice = "请先穿齐剑、戒、衣、佩"
			return
		notice = "已保存方案" + A.TITLES[n]
		a.current = -1
	elif id.begins_with("wear"):
		if not a.load_build(g, n):
			notice = "方案为空，请先保存"
			return
		notice = "已穿戴方案" + A.TITLES[n] + "    ·    已锁定四个部位"
		manual(a)
	elif id.begins_with("field") or id.begins_with("boss"):
		if a.builds[n].is_empty():
			notice = "请先在这一行保存方案"
			return
		var role = 0 if id.begins_with("field") else 1
		if roles[1 - role] == n:
			roles[1 - role] = roles[role]
		roles[role] = n
		notice = "已选择方案，点击下方开启自动换装"
		if a.pair and a.dual(g, roles[0], roles[1]):
			notice = "已调整自动换装"
	elif id == "switching":
		if a.pair:
			a.pair.clear()
			a.current = -1
			notice = "自动换装已关闭"
		elif a.dual(g, roles[0], roles[1]):
			notice = "自动换装已开启    ·    按 U 修行时生效"
		else:
			notice = "请先为清怪和首领各保存一套配装"
	else:
		return
	app.update_attire()
	app.profile.write(g)


func draw(h):
	var x = h.cx - 568.
	var y = h.cy - 364.
	var g = h.g
	var a = g.awakening
	h.draw_rect(Rect2(0, 0, h.width, h.height), Color("#030a13bd"))
	var box = Rect2(x, y, 1136, 728)
	h.zone("block", box)
	h.slot(box, Color("#051723fc"), Color(h.GOLD, .87), 20.)
	h.slot(box.grow(-9.), Color.TRANSPARENT, Color(h.GOLD, .27), 16.)
	h.gradient(Rect2(x + 14, y + 14, 1108, 227), Color(A.TONES[a.style], .119), Color(h.VOID, .0), true)
	h.words("雷 霆 觉 醒", x + 47, y + 64, 30, h.GOLD, h.BRUSH, -1)
	for i in 4:
		var xx = x + 332 + i * 126
		var hot = h.zone("tab" + str(i), Rect2(xx - 58, y + 39, 116, 49))
		var tint = h.JADE if page == i else h.WHITE if hot else h.DIM
		h.words(TABS[i], xx, y + 63, 22, tint, h.BRUSH)
		if page == i:
			h.stroke(xx - 40, y + 88, xx + 40, y + 88, tint, 1.8)
			h.diamond(xx, y + 88, 4.77, tint)
	h.words(
		"独立试玩   ·   不保存" if h.app.campaign else "化神剑修" if g.realm == 4 else g.REALMS[g.realm] + "剑修",
		x + 1090,
		y + 61,
		17,
		h.DIM,
		h.TEXT,
		1
	)
	h.stroke(x + 42, y + 103, x + 1094, y + 103, Color(h.GOLD, .36))
	match page:
		0:
			styles(h, g, a, x, y)
		1:
			awaken(h, g, a, x, y)
		2:
			order(h, g, a, x, y)
		3:
			plans(h, g, a, x, y)
	h.stroke(x + 42, y + 625, x + 1094, y + 625, Color(h.GOLD, .36))
	h.words(
		(
			notice
			if notice
			else [
				"点选流派或按 1 至 4 切换    ·    佩戴同名词条或已觉醒的仙品可增强流派",
				"觉醒随这款装备保留，同款提分会继承。返回后按 I 查看图鉴。",
				"从左到右选择可用招式，全部冷却时用普攻。自动闪避和急救护体优先。",
				"每套保留装备、时装、流派、招式变化和挂机顺序。切换不重置调息。"
			][page]
		),
		x + 48,
		y + 669,
		17,
		h.JADE if notice else h.DIM,
		h.TEXT,
		-1
	)
	h.button("back", "返回", Rect2(x + 914, y + 646, 176, 48), true, "Esc", 18)


func styles(h, g, a, x, y):
	for k in 4:
		var n = k + 1
		var xx = x + 45 + 264 * k
		var c = A.TONES[n]
		var rect = Rect2(xx, y + 132, 252, 400)
		var hot = h.zone("learn" + str(n), rect)
		var enabled = a.owns(g, n)
		var chosen = n == a.style
		h.slot(
			rect, Color(c, .105 if chosen else .041), Color(c, 1. if chosen else .72 if hot else .3), 13.
		)
		if chosen:
			h.slot(rect.grow(-4.), Color.TRANSPARENT, Color(c, .46), 10.)
		h.gradient(Rect2(xx + 7, y + 141, 238, 176), Color(c, .14 if enabled else .043), Color(c, .0), true)
		var mid = xx + 126.
		crest(h, n, Vector2(mid, y + 216), 148. if hot or chosen else 136., 1. if enabled else .526)
		h.keycap(str(n), xx + 28, y + 159, chosen)
		h.words(A.NAMES[n], mid, y + 314, 26, c, h.BRUSH)
		for j in 2:
			h.words(METHOD[k][j], mid, y + 353 + 26 * j, 17, h.WHITE, h.TEXT)
		h.stroke(xx + 24, y + 405, xx + 228, y + 405, Color(c, .31))
		h.words("「" + A.TRAITS[n] + "」  " + METHOD[k][2], mid, y + 435, 15, c, h.HEAVY)
		h.words(
			(
				"生效中   ·   词条已激活"
				if chosen and a.bonus(g)
				else "生效中" if chosen else "点击启用" if enabled else A.SOURCES[n]
			),
			mid,
			y + 489,
			17,
			h.GOLD if chosen else h.WHITE if enabled else h.DIM,
			h.BRUSH
		)
	h.words("首领专属词条会随装备入藏。同款低分掉落也可补齐词条。", x + 47, y + 579, 17, h.DIM, h.TEXT, -1)
	h.button("learn0", "停用流派", Rect2(x + 918, y + 555, 172, 48), false, "", 17)


func awaken(h, g, a, x, y):
	h.words("身上仙品    ·    觉醒后激活当前流派的词条效果，每件额外提升流派伤害 12%", x + 47, y + 143, 19, h.WHITE, h.BRUSH, -1)
	h.words("灵砂    " + str(g.dust), x + 1084, y + 143, 18, h.GOLD, h.HEAVY, 1)
	for i in 4:
		var mid = y + 222 + i * 100
		var f = g.families[i]
		var rank = g.rarity[i]
		var stamp = a.insignia[A.worn(g, i)]
		var active = stamp & A.AWAKE
		h.slot(
			Rect2(x + 47, mid - 45, 1040, 89), Color("#112f38"), Color(h.GOLD, .47 if active else .18), 7
		)
		h.item_seal(Vector2(x + 100, mid), 33, i, rank, 1. if g.gear[i] else .29, f)
		h.words(
			g.tag(i, rank, f) if g.gear[i] else g.EQUIPMENT[i] + "   未装备",
			x + 159,
			mid - 14,
			20,
			h.GRADES[rank] if g.gear[i] else h.DIM,
			h.BRUSH,
			-1
		)
		h.words("评分 " + str(g.gear[i]) if g.gear[i] else "等待掉落", x + 159, mid + 16, 16, h.DIM, h.TEXT, -1)
		h.words(
			traits(stamp) if stamp else "尚无流派词条", x + 343, mid, 17, h.JADE if stamp else h.DIM, h.TEXT, -1
		)
		h.words(
			g.Treasures.SCHOOLS[f] + "印记  " + str(g.seals[f]) if g.gear[i] else "",
			x + 848,
			mid,
			17,
			h.DIM,
			h.TEXT,
			1
		)
		if rank == 4 and not active and g.gear[i]:
			h.button(
				"forge" + str(i),
				"觉醒",
				Rect2(x + 886, mid - 23, 172, 46),
				g.seals[f] >= 2 and g.dust >= 4,
				"",
				18
			)
		else:
			h.words("已觉醒" if active else "需仙品", x + 972, mid, 17, h.JADE if active else h.DIM, h.HEAVY)
	h.words("每件消耗同系印记 2 枚和灵砂 4 份    ·    当前已觉醒 %d 件" % a.red(g), x + 47, y + 593, 17, h.GOLD, h.TEXT, -1)


func order(h, g, a, x, y):
	h.words("按顺序点选招式，再点一次移除。未选中的招式不主动施放。", x + 47, y + 146, 18, h.WHITE, h.TEXT, -1)
	for i in 12:
		var j = A.SLOTS[i]
		var idx = a.order.find(j)
		var xx = x + 46 + i % 6 * 175
		var yy = y + 185 + i / 6 * 126
		var rect = Rect2(xx, yy, 165, 114)
		var hot = h.zone("cast" + str(j), rect)
		var on = idx >= 0
		var can = g.unlocked(j)
		h.slot(rect, Color(h.JADE, .132 if on else .042), Color(h.JADE, .91 if hot or on else .238), 7.)
		h.skill_icon(Vector2(xx + 82, yy + 40), 29, j)
		h.keycap(A.HOTKEYS[j], xx + 23, yy + 22, on)
		if on:
			h.words(str(idx + 1), xx + 142, yy + 24, 19, h.GOLD, h.HEAVY)
		h.words(
			g.Cultivation.NAMES[g.arts.paths[j]][j] if can else "尚未解锁",
			xx + 82,
			yy + 91,
			18,
			h.WHITE if can else h.DIM,
			h.BRUSH
		)
	h.words("当前顺序", x + 49, y + 473, 19, h.GOLD, h.HEAVY, -1)
	h.words(
		sequence(a.order) if a.order else "智能出招   ·   " + g.arts.STYLES[g.arts.style],
		x + 173,
		y + 473,
		20,
		h.JADE,
		h.HEAVY,
		-1
	)
	h.button("recommend", "流派推荐", Rect2(x + 46, y + 533, 205, 54), true)
	h.button("clearorder", "恢复智能", Rect2(x + 268, y + 533, 205, 54))
	h.words("按 Tab 到配装页，把这套顺序存入方案。", x + 1086, y + 561, 17, h.DIM, h.TEXT, 1)


func plans(h, g, a, x, y):
	h.words(
		"当前    " + A.NAMES[a.style] + "    ·    " + sequence(a.order),
		x + 48,
		y + 141,
		19,
		h.GOLD,
		h.BRUSH,
		-1
	)
	for n in 4:
		var row = a.builds[n]
		var mid = y + 209 + n * 94
		h.slot(Rect2(x + 46, mid - 40, 1043, 82), Color("#102c36"), Color(h.GOLD, .3), 9.)
		h.words(A.TITLES[n], x + 76, mid, 23, h.GOLD, h.BRUSH)
		if row:
			crest(h, row.style, Vector2(x + 126, mid), 57)
			h.words(
				(
					A.NAMES[row.style]
					+ "   ·   "
					+ (g.Fashion.NAMES[row.fashion] if row.fashion >= 0 else "装备外观")
				),
				x + 171,
				mid - 13,
				17,
				A.TONES[row.style],
				h.BRUSH,
				-1
			)
			h.words(sequence(row.order).replace("  ", " "), x + 171, mid + 16, 15, h.DIM, h.TEXT, -1)
			for part in 4:
				var p = row.keys[part]
				h.item_seal(Vector2(x + 426 + 41 * part, mid - 6), 18, part, p % 5, 1., p / 20)
		else:
			h.words("尚未保存", x + 168, mid, 18, h.DIM, h.TEXT, -1)
		for k in 2:
			h.button(
				("field" if not k else "boss") + str(n),
				"清怪" if not k else "首领",
				Rect2(x + 607 + k * 92, mid - 20, 84, 40),
				roles[k] == n,
				"",
				16
			)
		h.button(
			"store" + str(n),
			"确认替换" if confirm == n else "保存",
			Rect2(x + 807, mid - 20, 116, 40),
			confirm == n,
			"",
			16
		)
		h.button("wear" + str(n), "穿戴", Rect2(x + 937, mid - 20, 129, 40), false, str(n + 1), 16)
	h.words(
		"自动修行    ·    清怪用方案%s，遇首领换方案%s" % [A.TITLES[roles[0]], A.TITLES[roles[1]]],
		x + 48,
		y + 578,
		19,
		h.WHITE,
		h.BRUSH,
		-1
	)
	h.button(
		"switching", "关闭自动换装" if a.pair else "开启自动换装", Rect2(x + 852, y + 554, 231, 49), not a.pair, "", 18
	)
