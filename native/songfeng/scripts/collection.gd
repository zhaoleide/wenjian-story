extends RefCounted
## The fitting room changes meshes only. Inventory, levels and rewards only
## change in Progress. This panel can be opened while a spell is in flight.
const PAGES = ["gear", "shelf", "realm"]
const TABS = ["随身", "图鉴", "境界"]
const SHORTCUTS = ["B", "I", "K"]
const HINTS = ["剑身与剑光", "护腕与指戒", "肩甲与外裳", "腰佩与流苏"]
const NAMES = ["青玉簪与白绫长裙", "孔雀翎冠与碧羽披风", "丹凤金冠与朱羽长翎", "霜紫长发与月轮霞帔", "银发日冕与金乌羽翼"]
const BENEFITS = ["攻击", "气血与减伤", "气血与减伤", "攻击与会心"]
var page = "gear"
var part = 0
var grade = 0
var look = 0
var set_preview = false
var message = ""
var hold = .0
var ritual
var shine = .0
var h
var g
var left
var top
var mid
var right
const WIDTH = 620.
const RITE_TIME = 2.728
const RITES = ["Idle", "Rites/Lotus", "Rites/Phoenix", "Rites/Moon", "Rites/Sun"]


func open(hud, tab):
	h = hud
	g = h.g
	part = 0
	grade = g.rarity[0]
	look = g.robe()
	select(tab)


func select(tab):
	page = tab
	if tab == "realm":
		look = g.robe()
	set_preview = false
	hold = .0
	clear_ritual()
	preview()


func close():
	clear_ritual()
	h.app.update_attire()


func clear_ritual():
	shine = .0
	if is_instance_valid(ritual):
		ritual.queue_free()
		ritual = null


func preview():
	h.app.update_attire()
	if page == "shelf":
		var tiers = h.app.wardrobe.worn.duplicate()
		if set_preview:
			tiers.fill(grade)
		else:
			tiers[part] = grade
		h.app.wardrobe.fit(g.robe(), tiers)
	elif page == "realm":
		h.app.wardrobe.fit(look, h.app.wardrobe.worn)


func flash(label: String):
	message = label
	hold = 2.27


func tick(dt: float):
	hold = maxf(.0, hold - dt)
	if shine <= 0.:
		return
	shine -= dt
	if shine <= 0.:
		clear_ritual()
	else:
		ritual.advance(dt, h.app.camera)


func celebrate():
	clear_ritual()
	var app = h.app
	ritual = preload("res://scripts/swordplay.gd").new()
	app.add_child(ritual)
	ritual.position = app.hero.position + Vector3.UP * .04
	ritual.simple = app.profile.options.quality == 0
	ritual.awakening(look, app.camera.yaw)
	shine = RITE_TIME
	app.song.play("jade", .412, .832)
	app.song.play(["gust", "gust", "quills", "rime", "verdict"][look], .217, .81)


func receive(id: String) -> bool:
	var app = h.app
	if id in PAGES:
		select(id)
	elif page == "gear" and id.begins_with("forge"):
		var i = int(id.right(1))
		if g.refine(i):
			app.song.play("jade", .32)
			app.profile.write(g)
			flash("淬炼完成    " + g.tag(i, g.rarity[i]) + "  +1")
		elif g.gear[i] >= g.MAX_SCORE or g.temper[i] >= 50:
			flash("已达淬炼上限")
		else:
			flash("灵玉不足，击败妖灵可获得灵玉")
	elif page == "gear" and id.begins_with("inspect"):
		part = int(id.right(1))
		grade = g.rarity[part]
		select("shelf")
	elif page == "shelf" and id.begins_with("relic"):
		var i = int(id.substr(5))
		part = i / 5
		grade = i % 5
		hold = .0
		set_preview = false
		preview()
	elif page == "shelf" and id == "make" and app.smith():
		if g.craft(part, grade):
			h.app.sync(.0)
			set_preview = false
			preview()
			app.profile.write(g)
			app.song.play("jade", .36)
			flash("铸造完成    " + g.tag(part, grade))
		else:
			flash("灵玉不足，击败妖灵可获得灵玉")
	elif page == "shelf" and id == "outfit":
		set_preview = not set_preview
		preview()
	elif page == "shelf" and id in ["wear", "best"]:
		if g.wear(part, -1 if id == "best" else grade):
			app.song.play("jade", .277)
			grade = g.rarity[part]
			set_preview = false
			preview()
			app.profile.write(g)
			flash("锁定穿戴   " + g.tag(part, grade) if g.pins[part] else "已改为自动穿戴最高分的" + g.EQUIPMENT[part])
	elif page == "realm" and id.begins_with("form"):
		look = int(id.right(1))
		clear_ritual()
		hold = .0
		preview()
	elif page == "realm" and id == "replay":
		if look > 0 and look == g.robe() and shine <= 0.:
			celebrate()
			flash(g.REALMS[look] + "    ·    " + g.ROBES[look] + "    ·    " + g.SKILLS[4 + look])
	elif page == "realm" and id == "dress":
		if look != g.robe() and g.wear_robe(look):
			app.profile.write(g)
			preview()
			app.song.play("jade", .277)
			flash("已换上    " + g.ROBES[look] + "    ·    境界与剑诀不变")
	elif page == "realm" and id == "ascend":
		if g.promote():
			h.promoted()
			look = g.robe()
			app.profile.write(g)
			preview()
			celebrate()
			flash(
				(
					"突破"
					+ g.REALMS[look]
					+ "    ·    习得"
					+ g.SKILLS[4 + look]
					+ "    ·    灵玉 +"
					+ str(g.REWARDS[look - 1])
				)
			)
	else:
		return false
	return true


func draw():
	left = h.width * .76 - WIDTH * .5
	right = left + WIDTH
	mid = left + WIDTH * .5
	top = h.cy - 394
	h.gradient(Rect2(left - 296, 0, 296, h.height), Color("#04131a00"), Color("#061922f7"))
	h.gradient(Rect2(left, 0, h.width - left, h.height), Color("#061922f7"), Color("#06191dfc"))
	h.gradient(Rect2(0, h.height - 147, left, 147), Color("#08161e00"), Color("#061822e6"), true)
	h.shortcut("back", "返回", "Esc", 43, 53, 133.)
	h.shortcut("night", "清晨" if h.app.profile.options.night else "月夜", "L", 191, 53, 111.)
	h.words("拖动环视    滚轮缩放", 44, h.height - 56, 17, h.WHITE, h.TEXT, -1)
	var ghost = (
		page == "realm" and look != g.robe()
		or page == "shelf" and (set_preview or not g.gear[part] or g.rarity[part] != grade)
	)
	if ghost:
		var label = (
			g.ROBES[look]
			if page == "realm"
			else (g.RANKS[grade] + "品套装" if set_preview else g.tag(part, grade))
		)
		h.words("试穿中    ·    " + label, left - 55, h.height - 56, 20, h.GOLD, h.BRUSH, 1)
	h.zone("block", Rect2(left - 12, 0, h.width - left + 12, h.height))
	h.words("云行舟", left, top + 15, 35, h.WHITE, h.BRUSH, -1)
	h.words(g.REALMS[g.realm] + "    " + str(g.level) + " 级", left + 133, top + 19, 21, h.GOLD, h.HEAVY, -1)
	h.words("灵玉    " + str(g.funds), right - 3, top + 18, 22, h.JADE, h.BRUSH, 1)
	h.diamond(
		right - 21. - h.BRUSH.get_string_size("灵玉    " + str(g.funds), 0, -1, 22).x,
		top + 19,
		6.,
		h.JADE,
		1.54
	)
	h.gauge(
		left + 2,
		top + 54,
		WIDTH - 4,
		5,
		1. if g.level == 99 else float(g.xp) / g.next_level(),
		h.FAWN,
		h.GOLD,
		false
	)
	h.words(
		"阅历   " + str(g.xp) + " / " + str(g.next_level()) if g.level < 99 else "等级已满",
		left,
		top + 80,
		16,
		h.DIM,
		h.TEXT,
		-1
	)
	h.words("累计斩妖   " + str(g.kills), right, top + 80, 16, h.DIM, h.TEXT, 1)
	for i in 3:
		var r = Rect2(left + i * 211, top + 110, 198, 45)
		h.button(PAGES[i], TABS[i], r, page == PAGES[i], SHORTCUTS[i], 20)
		if i == 2 and g.ready():
			h.draw_circle(r.end - Vector2(8., 39.), 5.2, h.ROSE)
	match page:
		"gear":
			gear()
		"shelf":
			shelf()
		"realm":
			realm()
	if hold > 0.:
		var opacity = smoothstep(.0, .224, hold)
		var c = h.width * .265
		var y = h.height * .87
		h.gradient(Rect2(c - 283, y - 28, 283, 56), Color(h.VOID, .0), Color(h.VOID, .968 * opacity))
		h.gradient(Rect2(c, y - 28, 283, 56), Color(h.VOID, .968 * opacity), Color(h.VOID, .0))
		h.words(message, c, y, 21, Color(h.GOLD, opacity), h.BRUSH)


func gear():
	var labels = ["攻击", "气血", "减伤", "会心"]
	var values = [
		str(g.attack()), str(g.max_health()), "%.1f%%" % (g.defense() * 100.), "%.1f%%" % (g.lucky() * 100.)
	]
	for i in 4:
		var x = left + (i + .5) * WIDTH / 4.
		h.words(labels[i], x, top + 194, 16, h.DIM)
		h.words(values[i], x, top + 225, 24, h.WHITE, h.HEAVY)
		if i > 0:
			h.stroke(x - WIDTH / 8., top + 186, x - WIDTH / 8., top + 234, Color(h.GOLD, .334))
	for i in 4:
		var y = top + 305 + 100 * i
		var score = g.gear[i]
		var tier = g.rarity[i]
		var tone = h.GRADES[tier] if score else h.DIM
		var rect = Rect2(left, y - 44, WIDTH, 88)
		var hot = h.zone("inspect" + str(i), Rect2(left, y - 44, WIDTH - 159, 88))
		h.slot(rect, Color("#0d272e"), Color(tone, .68 if hot else .281))
		h.gradient(
			Rect2(left + 7, y - 43, WIDTH * .7, 86), Color(tone, .124 if hot else .058), Color(h.VOID, .0)
		)
		var c = Vector2(left + 54, y)
		if score:
			h.item_seal(c, 31., i, tier)
			h.slot(Rect2(left + 105, y - 25, 38, 26), Color(tone, .057), Color(tone, .691), 4)
			h.words(g.RANKS[tier], left + 124, y - 13, 16, tone, h.BRUSH)
			h.words(g.tag(i, tier), left + 155, y - 14, 23, tone, h.BRUSH, -1)
			var status = "锁定" if g.pins[i] else "自动"
			h.words(status + "    ·    淬炼 +" + str(g.temper[i]), left + 284, y - 13, 15, h.DIM, h.TEXT, -1)
			h.words(BENEFITS[i] + "    ·    评分 " + str(score), left + 105, y + 18, 16, h.WHITE, h.TEXT, -1)
			var cost = g.forge_cost(i)
			if score < g.MAX_SCORE and g.temper[i] < 50:
				h.button(
					"forge" + str(i), "淬炼", Rect2(right - 131, y - 33, 111, 39), g.funds >= cost, "", 18
				)
				h.words("灵玉 " + str(cost), right - 76, y + 21, 15, h.JADE if g.funds >= cost else h.DIM)
			else:
				h.words("已圆满", right - 76, y, 17, h.GOLD, h.BRUSH)
		else:
			h.draw_arc(c, 31., 0., TAU, 54, Color(h.GOLD, .379), 1.2, true)
			h.words(g.EQUIPMENT[i], c.x, y, 24, h.GOLD, h.BRUSH)
			h.words("尚未获得", left + 107, y - 13, 20, h.DIM, h.BRUSH, -1)
			h.words(BENEFITS[i], left + 107, y + 16, 15, h.DIM, h.TEXT, -1)
			h.words("查看图鉴", right - 76, y, 17, h.GOLD, h.BRUSH)
	h.studs(mid, top + 690, WIDTH * .5, 75.)
	h.words("同 品 共 鸣", mid, top + 690, 20, h.GOLD, h.BRUSH)
	var matches = g.attuned()
	h.words("两件    攻击 +5.4%", mid - 129, top + 729, 17, h.JADE if matches >= 2 else h.DIM)
	h.words("四件    会心 +7.2%", mid + 129, top + 729, 17, h.JADE if matches >= 4 else h.DIM)
	h.words("点击装备试穿或锁定。每次淬炼增加 1 分，换装保留淬炼。", mid, top + 774, 16, h.DIM)


func shelf():
	h.words("已收集  " + str(g.pieces()) + " / 20", left, top + 194, 18, h.JADE, h.HEAVY, -1)
	if h.app.smith():
		if grade > g.realm:
			h.words(
				"铸造" + g.RANKS[grade] + "品需达到" + g.REALMS[grade], right, top + 194, 17, h.GOLD, h.TEXT, 1
			)
		elif g.locker[part * 5 + grade] >= g.make_score(grade):
			h.words("已收藏同款，当前铸造无法提升评分", right, top + 194, 16, h.DIM, h.TEXT, 1)
		else:
			h.words(
				"铸造评分 " + str(mini(g.MAX_SCORE, g.make_score(grade) + g.temper[part])),
				right - 212,
				top + 194,
				17,
				h.GOLD,
				h.TEXT,
				1
			)
			h.button(
				"make",
				"铸造  " + str(g.price(grade)) + " 灵玉",
				Rect2(right - 194, top + 174, 194, 40),
				g.funds >= g.price(grade),
				"",
				17
			)
	else:
		h.words("同款只留最高分", right - 191, top + 194, 16, h.DIM, h.TEXT, 1)
		h.button("workshop", "前往铸剑坊", Rect2(right - 167, top + 174, 167, 39), false, "", 17)
	var tone = h.GRADES[grade]
	for i in 4:
		for r in 5:
			var index = i * 5 + r
			var x = left + 58 + r * 126
			var y = top + 271 + i * 99
			var owned = g.locker[index] > 0
			var col = h.GRADES[r]
			var current = g.rarity[i] == r and g.gear[i] > 0
			var focus = i == part and grade == r
			var box = Rect2(x - 58, y - 45, 116, 90)
			var hot = h.zone("relic" + str(index), box)
			h.slot(
				box,
				Color(col, .146 if focus else (.081 if owned else .018)),
				Color(col, 1. if focus or hot else (.491 if owned else .196))
			)
			if focus:
				h.slot(box.grow(-4), Color.TRANSPARENT, Color(col, .737), 4)
			h.item_seal(Vector2(x, y - 10), 24., i, r, 1. if owned or focus else .424)
			h.words(g.tag(i, r), x, y + 25, 16, col if owned or focus else h.DIM, h.BRUSH)
			if current:
				h.diamond(x + 39, y - 25, 6.3, h.JADE)
			if owned:
				h.words(str(g.capacity(i, r)), x - 48, y - 27, 13, h.WHITE, h.HEAVY, -1)
	var score = g.capacity(part, grade)
	var change = score - g.gear[part]
	h.words(g.RANKS[grade] + "品   " + g.tag(part, grade), left, top + 655, 23, tone, h.BRUSH, -1)
	h.words(HINTS[part], left + 187, top + 658, 16, h.DIM, h.TEXT, -1)
	if score:
		var diff = (
			"    (+" + str(change) + ")"
			if change > 0
			else (
				"    (" + str(change) + ")" if change < 0 else "  ·  已穿戴" if g.rarity[part] == grade else ""
			)
		)
		h.words(
			"评分 " + str(score) + diff, right, top + 656, 18, h.ROSE if change < 0 else h.JADE, h.HEAVY, 1
		)
	else:
		h.words("尚未获得    ·    可试穿", right, top + 656, 17, h.DIM, h.TEXT, 1)
	h.button("outfit", "单件试穿" if set_preview else "整套试穿", Rect2(left, top + 698, 162, 46), false, "", 18)
	if g.gear[part] > 0:
		h.button(
			"best",
			"恢复自动穿戴" if g.pins[part] else "已自动穿戴",
			Rect2(left + 177, top + 698, 221, 46),
			false,
			"",
			18
		)
	if score:
		h.button(
			"wear",
			"已锁定" if g.pins[part] and g.rarity[part] == grade else "穿戴并锁定",
			Rect2(right - 207, top + 698, 207, 46),
			true,
			"",
			18
		)
	h.words("菱形标记为当前装备。锁定后只自动替换同款的高分装备。", mid, top + 777, 16, h.DIM)


func realm():
	if look <= g.realm and look != g.robe():
		h.words("只更换外观，保留境界、属性与剑诀。", left, top + 193, 17, h.DIM, h.TEXT, -1)
		h.button("dress", "换上" + g.ROBES[look], Rect2(right - 193, top + 170, 193, 44), true, "", 19)
	else:
		var hint = "选择任意境界试穿，完成历练后可突破。"
		if look > g.realm:
			hint = "试穿中，突破至" + g.REALMS[look] + "后可穿戴。"
		elif g.realm > 0:
			hint = "已穿戴 " + g.ROBES[look] + "    ·    可换回已解锁的衣装"
		h.words(hint, left, top + 193, 17, h.DIM, h.TEXT, -1)
		if look > 0 and look == g.robe() and shine <= 0.:
			h.button("replay", "重温突破", Rect2(right - 168, top + 170, 168, 44), false, "", 18)
		else:
			h.words("已突破    " + str(g.realm) + " / 4", right, top + 193, 17, h.JADE, h.HEAVY, 1)
	for i in 5:
		var c = Vector2(left + 57 + i * 126.5, top + 267)
		var hot = h.zone("form" + str(i), Rect2(c - Vector2(57, 48), Vector2(114, 115)))
		var tone = h.JADE if i <= g.realm else h.GOLD if i == g.realm + 1 else h.DIM
		if i < 4:
			h.stroke(c.x + 39, c.y, c.x + 87, c.y, Color(tone, .53), 1.2)
			h.diamond(c.x + 63, c.y, 4., tone)
		h.draw_circle(c, 35., Color("#17464b") if look == i else h.VOID)
		h.draw_arc(c, 35, 0, TAU, 72, Color(tone, .85), 1.51, true)
		if hot or i == look:
			h.draw_arc(c, 39, 0, TAU, 72, h.GOLD, 1.43, true)
			h.diamond(c.x, c.y - 39, 5., h.GOLD)
		h.words(g.REALMS[i], c.x, c.y, 21, h.WHITE if i == look else tone, h.BRUSH)
		h.words(
			(
				"当前境界"
				if g.realm == i
				else "穿戴中" if g.robe() == i else "已达成" if g.realm > i else str(g.LEVELS[i]) + " 级"
			),
			c.x,
			c.y + 57,
			16,
			tone
		)
	var y = top + 410
	h.slot(Rect2(left, y - 59, WIDTH, 118), Color("#102d33"), Color(h.GOLD, .421))
	h.gradient(Rect2(left + 2, y - 54, WIDTH * .68, 108), Color(h.GOLD, .058), Color(h.VOID, .0))
	h.words(g.ROBES[look], left + 21, y - 23, 26, h.GOLD, h.BRUSH, -1)
	h.words(NAMES[look], left + 21, y + 20, 16, h.DIM, h.TEXT, -1)
	var skill = 4 + look if look else 3
	h.medallion(Vector2(left + 281, y), 30., h.ARTS, g.ICONS[skill])
	h.draw_arc(Vector2(left + 281, y), 31., 0., TAU, 48, h.GOLD, 1.32, true)
	h.words(g.SKILLS[skill], left + 332, y - 24, 22, h.WHITE, h.BRUSH, -1)
	h.keycap(h.KEY_NAMES[skill], right - 37, y - 23)
	h.words(g.SKILL_TEXT[skill], left + 332, y + 19, 15, h.DIM, h.TEXT, -1)
	if g.realm == 4:
		h.studs(mid, top + 522, WIDTH * .5, 84.)
		h.words("化 神 圆 满", mid, top + 522, 25, h.GOLD, h.BRUSH)
		var progress = "等级已满" if g.level == 99 else "仍可提升至 99 级"
		h.words("已习得全部九式    ·    " + progress, mid, top + 590, 18, h.WHITE)
		h.words("凌霄阙通关   " + str(g.dungeon_wins) + " 次", mid, top + 641, 18, h.JADE)
		if g.record > 0:
			h.words("最快纪录    %.1f 秒" % (g.record * .1), mid, top + 685, 18, h.GOLD)
		return
	var r = g.realm
	h.words("历练    ·    " + g.DUTIES[r], left, top + 511, 22, h.GOLD, h.BRUSH, -1)
	h.words("下一境    " + g.REALMS[r + 1], right, top + 511, 19, h.WHITE, h.BRUSH, 1)
	h.stroke(left, top + 538, right, top + 538, Color(h.GOLD, .36))
	var minimum = g.LEVELS[r + 1]
	var tasks = [["角色达到 " + str(minimum) + " 级", g.level >= minimum]]
	if r == 1:
		tasks.append(["前往照水镇，拜访问道碑", (g.relics & 1) != 0])
	if r == 2:
		var n = int((g.relics & 2) != 0) + int((g.relics & 4) != 0)
		tasks.append(["收集流霞泽两枚潮印    " + str(n) + " / 2", n == 2])
	if g.TARGETS[r]:
		tasks.append(
			[
				["", "翠竹谷", "流霞泽"][r] + "斩妖    " + str(g.quest_count) + " / " + str(g.TARGETS[r]),
				g.quest_count >= g.TARGETS[r]
			]
		)
	tasks.append([["击败松风台首领", "击败翠竹谷首领", "击败流霞泽首领", "限时通关副本「凌霄阙」"][r], g.quest_boss])
	for i in tasks.size():
		var text = tasks[i][0]
		var done = tasks[i][1]
		var line = top + 570 + i * 34
		h.diamond(left + 9, line, 5., h.JADE if done else h.FAWN)
		h.words(text, left + 28, line, 17, h.WHITE, h.TEXT, -1)
		h.words("已完成" if done else "进行中", right, line, 16, h.JADE if done else h.GOLD, h.TEXT, 1)
	h.words("突破奖励    新衣装与剑诀    ·    灵玉 " + str(g.REWARDS[r]), left, top + 752, 17, h.DIM, h.TEXT, -1)
	if g.ready():
		h.button("ascend", "突破" + g.REALMS[r + 1], Rect2(right - 201, top + 725, 201, 54), true, "", 21)
	else:
		h.button("map", "历练引路", Rect2(right - 201, top + 725, 201, 54), false, "M", 20)
