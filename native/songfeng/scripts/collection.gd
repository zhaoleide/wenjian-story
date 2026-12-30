extends RefCounted
## The fitting room changes meshes only. Inventory, levels and rewards only
## change in Progress. This panel can be opened while a spell is in flight.
const Atlas = preload("res://scripts/atlas.gd")
const Items = preload("res://scripts/treasures.gd")
const PAGES = ["gear", "shelf", "realm", "arts", "journal", "fashion"]
const TABS = ["随身", "图鉴", "境界", "修行", "妖录", "时装"]
const SHORTCUTS = ["B", "I", "K", "N", "O", "9"]
const HINTS = ["剑身与剑光", "护腕与指戒", "肩甲与外裳", "腰佩与流苏"]
const NAMES = ["青玉簪与白绫长裙", "孔雀翎冠与碧羽披风", "丹凤金冠与朱羽长翎", "霜紫长发与月轮霞帔", "银发日冕与金乌羽翼"]
const BENEFITS = ["攻击", "气血与减伤", "气血与减伤", "攻击与会心"]
var training = preload("res://scripts/training.gd").new()
var atelier = preload("res://scripts/atelier.gd").new()
var journal = preload("res://scripts/bestiary.gd").new()
var page = "gear"
var part = 0
var grade = 0
var family = 0
var tuning = false
var inscribing = false
var order = []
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
	family = g.families[0]
	if tab == "shelf" and h.app.smith() and not order.is_empty():
		family = order[0]
		part = order[1]
		grade = order[2]
		order.clear()
	look = g.robe()
	select(tab)


func select(tab):
	if page == "journal":
		journal.close(h.app)
	page = tab
	tuning = false
	inscribing = false
	if tab == "fashion":
		atelier.open(self)
	if tab == "journal":
		journal.open(h.app)
	if tab == "realm":
		look = g.robe()
	set_preview = false
	hold = .0
	clear_ritual()
	preview()


func close():
	if page == "journal":
		journal.close(h.app)
	clear_ritual()
	h.app.update_attire()


func clear_ritual():
	shine = .0
	if is_instance_valid(ritual):
		ritual.queue_free()
		ritual = null


func preview():
	h.app.update_attire()
	if page == "fashion":
		atelier.preview(self)
	elif page == "shelf":
		var tiers = h.app.wardrobe.worn.duplicate()
		var styles = g.families.duplicate()
		if set_preview:
			tiers.fill(grade)
			styles.fill(family)
		else:
			tiers[part] = grade
			styles[part] = family
		h.app.wardrobe.fit(g.robe(), tiers, styles)
		h.app.wardrobe.engrave(g, tiers, styles)
	elif page == "realm":
		h.app.wardrobe.fit(look, h.app.wardrobe.worn, g.families)
		h.app.wardrobe.engrave(g, h.app.wardrobe.worn, g.families)


func flash(label: String):
	message = label
	hold = 2.27


func tick(dt: float):
	if page == "journal":
		journal.tick(h.app, dt)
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
	elif page == "fashion":
		return atelier.receive(self, id)
	elif page == "arts":
		return training.receive(self, id)
	elif page == "journal":
		return journal.receive(self, id)
	elif page == "gear" and id == "runes":
		inscribing = true
		hold = .0
	elif page == "gear" and inscribing:
		if id == "done":
			inscribing = false
			hold = .0
		elif id.begins_with("unseal"):
			var i = int(id.right(1))
			if not g.runes.toggle(i):
				flash("击败精英、稀有妖灵或首领可获得雷纹")
			else:
				app.profile.write(g)
				app.song.play("prize", .197)
				flash("四纹齐聚    ·    雷神降临" if g.runes.full(g) else "雷纹随部位保留，换装无需重置")
		else:
			return false
	elif page == "gear" and id.begins_with("inlay"):
		part = int(id.right(1))
		tuning = g.gear[part] > 0
		hold = .0
	elif page == "gear" and tuning:
		if id == "done":
			tuning = false
		elif id.begins_with("gem") or id.begins_with("mark"):
			var n = int(id.right(1))
			var gem = id.begins_with("gem")
			var paid = g.socket(part, n) if gem else g.inscribe(part, n)
			if paid:
				app.song.play("jade", .297)
				app.profile.write(g)
				flash(Items.gem_text(g.gems[part], g.gem_levels[part]) if gem else "铭刻完成，已锁定此装备")
			else:
				flash("灵砂不足或已满级" if gem else "同系印记不足或已铭刻")
		else:
			return false
	elif page == "gear" and id.begins_with("forge"):
		var i = int(id.right(1))
		if g.refine(i):
			app.song.play("jade", .32)
			app.profile.write(g)
			app.update_attire()
			flash("淬炼完成    " + g.tag(i, g.rarity[i], g.families[i]) + "  +" + str(g.temper[i]))
		elif g.gear[i] >= g.MAX_SCORE or g.temper[i] >= 50:
			flash("已达淬炼上限")
		else:
			flash("灵玉不足，击败妖灵可获得灵玉")
	elif page == "gear" and id.begins_with("inspect"):
		part = int(id.right(1))
		grade = g.rarity[part]
		family = g.families[part]
		select("shelf")
	elif page == "shelf" and id.begins_with("school"):
		family = int(id.right(1))
		set_preview = false
		hold = .0
		preview()
	elif page == "shelf" and id == "track":
		if g.journal.track(family, part):
			app.profile.write(g)
			app.song.play("jade", .272)
			flash("同一地图每第三次胜利必出" + g.EQUIPMENT[part] + "，品质随机" if g.journal.wish >= 0 else "已取消定向寻宝")
	elif page == "shelf" and id in ["suit", "unpin"] and set_preview:
		var pin = id == "suit"
		if g.wear_set(family if pin else -1, grade):
			set_preview = false
			family = g.families[part]
			grade = g.rarity[part]
			app.update_attire()
			app.profile.write(g)
			app.song.play("jade", .316)
			flash("已锁定整套   " + Items.SCHOOLS[family] if pin else "已恢复全身自动穿戴")
		else:
			flash("需集齐同品四件" if family == 0 else "尚未集齐这一套的四个部位")
	elif page == "shelf" and id == "source":
		app.chart(Atlas.port(destination()))
	elif page == "shelf" and id == "workshop":
		order = [family, part, grade]
		app.chart(8)
	elif page == "shelf" and id.begins_with("relic"):
		var i = int(id.substr(5))
		part = i / 5
		grade = i % 5
		hold = .0
		set_preview = false
		preview()
	elif page == "shelf" and id == "make" and app.smith():
		if g.craft(part, grade, family):
			h.app.sync(.0)
			set_preview = false
			preview()
			app.profile.write(g)
			app.song.play("jade", .36)
			flash("铸造完成    " + g.tag(part, grade, family))
		else:
			flash("需要足够的灵玉与同系印记")
	elif page == "shelf" and id == "outfit":
		set_preview = not set_preview
		preview()
	elif page == "shelf" and id in ["wear", "best"]:
		if g.wear(part, -1 if id == "best" else grade, family):
			app.song.play("jade", .277)
			grade = g.rarity[part]
			family = g.families[part]
			set_preview = false
			preview()
			app.profile.write(g)
			flash(
				(
					"锁定穿戴   " + g.tag(part, grade, family)
					if g.pins[part]
					else "已改为自动穿戴最高分的" + g.EQUIPMENT[part]
				)
			)
	elif page == "realm" and id.begins_with("form"):
		look = int(id.right(1))
		clear_ritual()
		hold = .0
		preview()
	elif page == "realm" and id == "replay":
		if look > 0 and look == g.robe() and shine <= 0.:
			celebrate()
			flash(g.REALMS[look] + "    ·    " + g.ROBES[look] + "    ·    " + g.learned(look))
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
					+ g.learned(look)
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
	if g.fashion.current >= 0 and page in ["shelf", "realm", "gear"]:
		var title = g.fashion.NAMES[g.fashion.current]
		h.words("已穿时装「" + title + "」    按 9 可脱下", 320, 53, 16, h.JADE, h.TEXT, -1)
	var ghost = (
		page == "realm" and look != g.robe()
		or (
			page == "shelf"
			and (set_preview or not g.gear[part] or g.rarity[part] != grade or g.families[part] != family)
		)
	)
	if ghost:
		var label = (
			g.ROBES[look]
			if page == "realm"
			else (
				Items.SCHOOLS[family] + " · " + g.RANKS[grade] + "品套装"
				if set_preview
				else g.tag(part, grade, family)
			)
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
	for i in PAGES.size():
		var r = Rect2(left + i * 105, top + 110, 95, 45)
		h.button(PAGES[i], TABS[i], r, page == PAGES[i], SHORTCUTS[i], 18)
		if i == 2 and g.ready():
			h.draw_circle(r.end - Vector2(8., 39.), 5.2, h.ROSE)
	match page:
		"gear":
			gear()
		"shelf":
			shelf()
		"realm":
			realm()
		"arts":
			training.draw(self)
		"journal":
			journal.draw(self)
		"fashion":
			atelier.draw(self)
	if hold > 0.:
		var opacity = smoothstep(.0, .224, hold)
		var c = h.width * .265
		var y = h.height * .87
		h.gradient(Rect2(c - 283, y - 28, 283, 56), Color(h.VOID, .0), Color(h.VOID, .968 * opacity))
		h.gradient(Rect2(c, y - 28, 283, 56), Color(h.VOID, .968 * opacity), Color(h.VOID, .0))
		h.words(message, c, y, 21, Color(h.GOLD, opacity), h.BRUSH)


func gear():
	if inscribing:
		inscriptions()
		return
	if tuning:
		inlay()
		return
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
		var hot = h.zone("inspect" + str(i), Rect2(left, y - 44, WIDTH - 219, 88))
		h.slot(rect, Color("#0d272e"), Color(tone, .68 if hot else .281))
		h.gradient(
			Rect2(left + 7, y - 43, WIDTH * .7, 86), Color(tone, .124 if hot else .058), Color(h.VOID, .0)
		)
		var c = Vector2(left + 54, y)
		if score:
			h.item_seal(c, 31., i, tier, 1., g.families[i])
			h.slot(Rect2(left + 105, y - 25, 38, 26), Color(tone, .057), Color(tone, .691), 4)
			h.words(g.RANKS[tier], left + 124, y - 13, 16, tone, h.BRUSH)
			h.words(g.tag(i, tier, g.families[i]), left + 155, y - 14, 23, tone, h.BRUSH, -1)
			var status = "锁" if g.pins[i] else "自动"
			h.words(
				Items.SCHOOLS[g.families[i]] + " · " + status, left + 252, y - 13, 15, h.DIM, h.TEXT, -1
			)
			h.words("+" + str(g.temper[i]), left + 354, y - 13, 17, h.GOLD, h.HEAVY, -1)
			var mark = Items.MARKS[Items.kind(g.worn_mark(i))] if g.worn_mark(i) else "无词条"
			var gem = Items.STONES[g.gems[i]] + " " + str(g.gem_levels[i]) if g.gems[i] else "空孔"
			h.words(
				"评分 %d    ·    %s    ·    %s" % [score, mark, gem],
				left + 105,
				y + 18,
				16,
				h.WHITE,
				h.TEXT,
				-1
			)
			h.button("inlay" + str(i), "镶刻", Rect2(right - 217, y - 22, 78, 44), false, "", 17)
			var cost = g.forge_cost(i)
			if score < g.MAX_SCORE and g.temper[i] < 50:
				h.button(
					"forge" + str(i), "淬炼", Rect2(right - 126, y - 33, 108, 39), g.funds >= cost, "", 18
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
	var f = -1
	var matches = g.attuned()
	for i in 4:
		if g.gear[i] and g.set_count(g.families[i], g.rarity[i]) == matches:
			f = g.families[i]
			break
	h.studs(mid, top + 686, WIDTH * .5, 105.)
	var label = "套装共鸣" if f < 0 else Items.SCHOOLS[f] + "套   " + str(matches) + " / 4"
	h.words(label, mid, top + 686, 21, h.GOLD, h.BRUSH)
	h.words("两件    攻击 +5.4%", mid - 136, top + 723, 17, h.JADE if matches >= 2 else h.DIM)
	h.words(
		"四件    " + (Items.BONUS[f] if f >= 0 else "依套系而定"),
		mid + 126,
		top + 723,
		17,
		h.JADE if matches >= 4 else h.DIM
	)
	h.words("点装备可试穿或锁定。淬炼、宝石和雷纹随部位保留。", left, top + 775, 16, h.DIM, h.TEXT, -1)
	h.button(
		"runes",
		"雷纹   %d / 4" % g.runes.active_count(g),
		Rect2(right - 171, top + 751, 171, 45),
		g.runes.lit > 0,
		"",
		18
	)


func inscriptions():
	var runes = g.runes
	var count = runes.active_count(g)
	var full = count == 4
	var cap = runes.ranks.min() == 3
	var tone = h.CHARGE if full else h.GOLD
	h.words("雷纹    %d / 4" % count, left, top + 193, 23, tone, h.BRUSH, -1)
	h.button("done", "回到随身", Rect2(right - 132, top + 173, 132, 40), false, "", 17)
	h.stroke(left, top + 226, right, top + 226, Color(h.GOLD, .42))
	for i in 4:
		var y = top + 286 + i * 92
		var rank = runes.ranks[i]
		var unlocked = rank > 0
		var lit = (runes.lit & (1 << i)) != 0
		var equipped = runes.active(g, i)
		var color = h.CHARGE if equipped else h.GOLD if unlocked else h.DIM
		var icon = Vector2(left + 44, y)
		h.slot(Rect2(left, y - 41, WIDTH, 82), Color("#0c2834"), Color(color, .408 if lit else .177))
		h.medallion(icon, 28, h.STORM_ARTS, i, 1. if equipped else .514)
		h.draw_arc(icon, 29., .0, TAU, 48, Color(color, .78), 1.4, true)
		h.words(runes.NAMES[i] + "  ·  " + g.EQUIPMENT[i], left + 91, y - 15, 21, color, h.BRUSH, -1)
		for k in 3:
			h.diamond(left + 205 + k * 17, y - 14, 4.9, h.GOLD if k < rank else Color(h.DIM, .216), 1.331)
		var detail = [
			"普攻有 %d%% 概率引雷，范围附印" % (22 + maxi(rank, 1) * 8),
			"奔雷链再弹三次" + ("，伤害 +%d%%" % ((rank - 1) * 8) if rank > 1 else ""),
			"受伤时唤环形雷暴，间隔 %.1f 秒" % (7.5 - maxi(rank, 1)),
			"引爆回气血 4.5%%、剑意 12，间隔 %.1f 秒" % (4. - maxi(rank, 1) * .5)
		][i]
		h.words(detail, left + 91, y + 17, 16, h.WHITE if unlocked else h.DIM, h.TEXT, -1)
		if lit and not equipped:
			h.words("待装备", right - 156, y - 14, 16, h.GOLD, h.TEXT, 1)
		h.button(
			"unseal" + str(i),
			"停用" if lit else "启用" if unlocked else "未寻得",
			Rect2(right - 117, y - 21, 101, 42),
			lit,
			"",
			17
		)
	h.studs(mid, top + 622, WIDTH * .5, 118.)
	h.words("雷神降临" if full else "四纹共鸣  ·  雷神降临", mid, top + 622, 22, tone, h.BRUSH)
	h.words("四个部位同时生效时，战斗中每 2.67 秒震击周围的妖灵。", mid, top + 658, 17, h.WHITE)
	h.words("精英、稀有妖灵与首领可掉落。先集齐四纹，再逐阶强化。", mid, top + 700, 16, h.DIM)
	var hint = "四纹均已圆满" if cap else "再击败 %d 位此类妖灵，必获雷纹" % (runes.LIMIT - runes.dry)
	h.words(hint, mid, top + 752, 19, h.JADE, h.HEAVY)


func inlay():
	var f = g.families[part]
	var rank = g.rarity[part]
	var item = g.tag(part, rank, f)
	h.words(Items.SCHOOLS[f] + "  ·  " + item, left, top + 193, 22, h.GRADES[rank], h.BRUSH, -1)
	h.button("done", "回到随身", Rect2(right - 132, top + 173, 132, 40), false, "", 17)
	h.stroke(left, top + 225, right, top + 225, Color(h.GOLD, .42))
	h.words(
		"宝石    " + Items.gem_text(g.gems[part], g.gem_levels[part]),
		left,
		top + 253,
		20,
		h.WHITE,
		h.BRUSH,
		-1
	)
	h.words("灵砂  %d" % g.dust, right, top + 253, 17, h.JADE, h.HEAVY, 1)
	for i in range(1, 5):
		var x = left + (i - 1) * 157
		var same = g.gems[part] == i
		var cost = g.gem_cost(part, i)
		var verb = "升级" if same else "换石" if g.gems[part] else "镶嵌"
		h.words(
			Items.STONES[i] + "  ·  " + Items.STAT[i],
			x + 74,
			top + 301,
			17,
			h.GOLD if same else h.WHITE,
			h.BRUSH
		)
		if cost:
			h.button(
				"gem" + str(i),
				verb + "  " + str(cost) + " 砂",
				Rect2(x, top + 325, 148, 43),
				same and g.dust >= cost,
				"",
				16
			)
		else:
			h.words("已满五阶", x + 74, top + 346, 17, h.JADE)
	h.words("换石消耗 1 灵砂，保留阶数。击败首领、稀有妖灵或开启宝匣可获灵砂。", left, top + 402, 16, h.DIM, h.TEXT, -1)
	h.stroke(left, top + 432, right, top + 432, Color(h.GOLD, .42))
	h.words("铭刻    " + Items.mark_text(g.worn_mark(part)), left, top + 466, 20, h.WHITE, h.BRUSH, -1)
	h.words("%s印记  %d" % [Items.SCHOOLS[f], g.seals[f]], right, top + 466, 17, h.JADE, h.HEAVY, 1)
	for i in range(1, 6):
		var x = left + (i - 1) * 126
		var same = Items.kind(g.worn_mark(part)) == i
		var mark = (maxi(rank + 1, Items.strength(g.worn_mark(part))) - 1) * 5 + i
		h.words(Items.mark_text(mark).get_slice("  ", 1), x + 58, top + 519, 16, h.JADE if same else h.DIM)
		if not same:
			h.button("mark" + str(i), Items.MARKS[i], Rect2(x, top + 544, 116, 45), false, "", 18)
		else:
			h.words("已铭刻", x + 58, top + 566, 17, h.GOLD, h.HEAVY)
	h.words("选择新词条消耗 2 枚同系印记，替换旧词条并锁定装备。", left, top + 627, 17, h.WHITE, h.TEXT, -1)
	h.words("同款高分掉落可继承锁定的铭刻。各地首领与稀有妖灵会掉落印记。", left, top + 665, 16, h.DIM, h.TEXT, -1)
	h.words("印记来源    " + Items.SOURCES[f], left, top + 748, 17, h.JADE, h.TEXT, -1)


func destination():
	var z = Atlas.LOOT.find(family)
	for k in Atlas.CAMPAIGN:
		if Atlas.LOOT[k] == family and Atlas.can_enter(k, g) and Atlas.LEVEL[k] <= g.level:
			z = k
	return z


func forge_offer():
	var cost = g.price(grade, family)
	var seals = g.seal_price(grade, family)
	var minimum = maxi(grade, Items.REALMS[family])
	var raw = g.make_score(grade, family)
	var price = "%d 灵玉" % cost + ("  ·  %d 印记" % seals if seals else "")
	if not h.app.smith():
		h.words("铸造  " + price, left, top + 761, 16, h.DIM, h.TEXT, -1)
		h.button("workshop", "前往铸剑坊", Rect2(right - 163, top + 741, 163, 41), false, "", 17)
	elif g.level < Items.LEVELS[family] or g.realm < minimum:
		h.words(
			"铸造需 %d 级 · %s境" % [Items.LEVELS[family], g.REALMS[minimum]],
			left,
			top + 761,
			17,
			h.GOLD,
			h.TEXT,
			-1
		)
	elif g.locker[Items.key(part, grade, family)] >= raw:
		h.words("已收藏同款，当前铸造无法提升评分", left, top + 761, 17, h.DIM, h.TEXT, -1)
	else:
		h.words(
			"评分 %d    ·    %s" % [mini(g.MAX_SCORE, raw + g.temper[part]), price],
			left,
			top + 761,
			16,
			h.GOLD,
			h.TEXT,
			-1
		)
		h.button(
			"make",
			"铸造",
			Rect2(right - 133, top + 741, 133, 41),
			g.funds >= cost and g.seals[family] >= seals,
			"",
			18
		)


func shelf():
	h.words("图鉴   %d / %d" % [g.pieces(), g.ITEM_COUNT], left, top + 182, 17, h.JADE, h.HEAVY, -1)
	var tracking = g.journal.wish == family * 4 + part
	h.button(
		"track",
		"取消定向" if tracking else "定向寻" + g.EQUIPMENT[part],
		Rect2(left + 189, top + 165, 135, 34),
		tracking,
		"",
		16
	)
	h.words("四件  " + Items.BONUS[family], right, top + 182, 16, h.GOLD, h.TEXT, 1)
	for f in 10:
		var x = left + 126 * (f % 5)
		var y = top + 205 + int(f / 5) * 38
		var box = Rect2(x, y, 116, 33)
		var hot = h.zone("school" + str(f), box)
		var count = 20 - g.locker.slice(f * 20, f * 20 + 20).count(0)
		h.slot(
			box,
			Color("#215358") if f == family or hot else Color("#0b292f"),
			Color(h.GOLD, .92 if family == f else .28),
			5.
		)
		h.words(Items.SCHOOLS[f], x + 18, y + 16, 17, h.GOLD if family == f else h.WHITE, h.BRUSH, -1)
		h.words(str(count), x + 99, y + 17, 15, h.JADE if count else h.DIM, h.HEAVY, 1)
	h.words("掉落  " + Items.SOURCES[family], left, top + 302, 16, h.WHITE, h.TEXT, -1)
	h.words("印记 " + str(g.seals[family]), right - 136, top + 302, 16, h.JADE, h.HEAVY, 1)
	h.button("source", "查看地图", Rect2(right - 116, top + 284, 116, 36), false, "", 16)
	var tone = h.GRADES[grade]
	for i in 4:
		for r in 5:
			var index = i * 5 + r
			var x = left + 58 + r * 126
			var y = top + 364 + i * 65
			var owned = g.locker[Items.key(i, r, family)] > 0
			var col = h.GRADES[r]
			var current = g.families[i] == family and g.rarity[i] == r and g.gear[i] > 0
			var focus = i == part and grade == r
			var box = Rect2(x - 58, y - 29, 116, 58)
			var hot = h.zone("relic" + str(index), box)
			h.slot(
				box,
				Color(col, .148 if focus else .077 if owned else .019),
				Color(col, 1. if focus or hot else .49 if owned else .23),
				5.
			)
			if focus:
				h.slot(box.grow(-3.), Color.TRANSPARENT, Color(col, .56), 4.)
			h.item_seal(Vector2(x - 34, y), 16.6, i, r, 1. if owned or focus else .43, family)
			h.words(g.tag(i, r, family), x + 16, y - 9, 16, col if owned or focus else h.DIM, h.BRUSH)
			if current:
				h.diamond(x + 45, y + 12, 4.3, h.JADE)
			h.words(
				str(g.capacity(i, r, family)) if owned else g.RANKS[r] + "品",
				x + 15,
				y + 12,
				14,
				h.WHITE if owned else Color(col, .86),
				h.HEAVY
			)
	var score = g.capacity(part, grade, family)
	var change = score - g.gear[part]
	h.words(
		Items.QUALITIES[grade] + "  " + g.tag(part, grade, family), left, top + 617, 21, tone, h.BRUSH, -1
	)
	h.words(HINTS[part], left + 169, top + 619, 15, h.DIM, h.TEXT, -1)
	if score:
		var diff = (
			" (%+d)" % change
			if change
			else "  ·  已穿戴" if g.rarity[part] == grade and g.families[part] == family else ""
		)
		h.words(
			"评分 %d%s" % [score, diff], right, top + 617, 18, h.ROSE if change < 0 else h.JADE, h.HEAVY, 1
		)
	else:
		h.words("尚未获得  ·  可试穿", right, top + 617, 16, h.DIM, h.TEXT, 1)
	var note = Items.mark_text(g.marks[Items.key(part, grade, family)]) if score else "同款保留最高评分"
	var imprint = h.schools.traits(g.awakening.insignia[Items.key(part, grade, family)])
	if imprint:
		note += "   " + imprint
	h.words(note, left, top + 650, 16, h.JADE if score else h.DIM, h.TEXT, -1)
	var tip = "松风套需同品共鸣" if not family else "同系可混搭不同品质"
	if tracking:
		tip = "每图每第三胜必出" + g.EQUIPMENT[part] + "，品质随机"
	h.words(tip, right, top + 650, 16, h.JADE if tracking else h.DIM, h.TEXT, 1)
	h.button("outfit", "单件试穿" if set_preview else "整套试穿", Rect2(left, top + 679, 166, 44), false, "", 17)
	if set_preview:
		h.button("unpin", "全身恢复自动", Rect2(left + 179, top + 679, 191, 44), false, "", 17)
		h.button(
			"suit",
			"锁定同系最高分套装" if family else "锁定所选同品套装",
			Rect2(right - 238, top + 679, 238, 44),
			true,
			"",
			17
		)
		forge_offer()
		return
	if g.gear[part]:
		h.button(
			"best",
			"恢复自动穿戴" if g.pins[part] else "已自动穿戴",
			Rect2(left + 179, top + 679, 219, 44),
			false,
			"",
			17
		)
	if score:
		var current = g.pins[part] and g.families[part] == family and g.rarity[part] == grade
		h.button(
			"wear", "已锁定" if current else "穿戴并锁定", Rect2(right - 209, top + 679, 209, 44), true, "", 17
		)
	forge_offer()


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
	var skill = 4 + look if look else 9
	h.medallion(Vector2(left + 281, y), 30., h.ARTS, g.ICONS[skill])
	h.draw_arc(Vector2(left + 281, y), 31., 0., TAU, 48, h.GOLD, 1.32, true)
	h.words(g.learned(look) if look else "引雷诀、奔雷链", left + 332, y - 24, 21, h.WHITE, h.BRUSH, -1)
	var keys = ["4 / 5", "Z / 6", "X / 7", "V", "G / 8"]
	h.keycap(keys[look], right - 42, y - 23)
	var detail = ["引雷挂印，雷链追敌并引爆", "莲华护体，化电突进斩击沿途敌人", "丹凤燎原，雷狱三震聚敌", "凝结寒月，冻结目标周围的妖灵", "剑阵合围，天罚三击引爆雷印"]
	h.words(detail[look], left + 332, y + 19, 15, h.DIM, h.TEXT, -1)
	if g.realm == 4:
		h.studs(mid, top + 522, WIDTH * .5, 84.)
		h.words("化 神 圆 满", mid, top + 522, 25, h.GOLD, h.BRUSH)
		var progress = "等级已满" if g.level == 99 else "仍可提升至 99 级"
		h.words("十四式已开    ·    三卷四十二招    ·    " + progress, mid, top + 575, 18, h.WHITE)
		h.words(
			"秘境通关   %d 次     ·     人间印   %d / 14" % [g.dungeon_wins, g.journal.total(false)],
			mid,
			top + 622,
			18,
			h.JADE
		)
		var note = "集齐十三印，78 级进入龙渊禁地"
		if g.journal.cleared():
			note = (
				"人间已平    ·    天劫印 %d / 14" % g.journal.total(true)
				if g.level >= 85
				else "人间已平    ·    85 级开启天劫"
			)
		h.words(note, mid, top + 672, 18, h.GOLD)
		h.button("journal", "人间妖录", Rect2(left + 42, top + 724, 245, 45), false, "O", 18)
		h.button("map", "历练引路", Rect2(right - 287, top + 724, 245, 45), true, "M", 18)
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
