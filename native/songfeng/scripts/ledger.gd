extends RefCounted
## A bounded session report. Count gross rewards from combat events, so
## equipping, rerolling and spending at the smith cannot distort the totals.
const Atlas = preload("res://scripts/atlas.gd")
const Items = preload("res://scripts/treasures.gd")
var seconds = .0
var kills = 0
var bosses = 0
var rare = 0
var elites = 0
var jade = 0
var xp = 0
var seals = 0
var dust = 0
var drops = 0
var equips = 0
var recycle = 0
var wins = 0
var grades = [0, 0, 0, 0, 0]
var recent = []
var top_item = {}
var runes = 0
var shattered = 0
var silk = 0
var damage = 0
var sources = Items.blanks(26)
var jackpots = []
var detail = false
var history = false


func dps() -> float:
	return damage / seconds if seconds > .0 else .0


func account(e: Dictionary, z: int):
	match e.kind:
		"hit":
			var dealt = e.get("dealt", e.value)
			damage += dealt
			var idx = e.slot if e.slot >= 0 else 13 - e.slot
			sources[idx] += dealt
		"kill":
			kills += 1
			xp += e.gain
			jade += e.jade
			bosses += int(e.species == 2)
			elites += int(e.species == 3)
			rare += int(e.species == 4)
		"gear":
			if e.id < 0:
				return
			grades[e.rank] += 1
			drops += 1
			if not e.stored:
				jade += e.rating
				recycle += 1
			if e.improved:
				equips += 1
			var item = e.duplicate()
			item.zone = z
			if (
				top_item.is_empty()
				or top_item.rating < item.rating
				or (top_item.rating == item.rating and top_item.rank < item.rank)
			):
				top_item = item
			if item.rank == 4 or item.get("imprint", 0):
				jackpots.push_front(item)
				if jackpots.size() > 12:
					jackpots.pop_back()
			recent.push_front(item)
			if recent.size() > 5:
				recent.pop_back()
		"rune":
			runes += 1
		"sunder":
			shattered += 1
		"lampvisit":
			silk += e.silk
			jade += e.jade
		"resource", "first", "cache", "wander", "stone", "summit", "sky_seal", "sky_repeat", "sky_camp", "sky_letter":
			silk += e.get("silk", 0)
			jade += e.get("jade", 0)
			seals += e.seals
			dust += e.dust
		"verdict":
			wins += int(e.won)
			jade += e.jade


func draw(h):
	var g = h.g
	var x = h.cx - 529.
	var y = h.cy - 351.
	var panel = Rect2(x, y, 1058, 702)
	h.draw_rect(Rect2(0, 0, h.width, h.height), Color("#040d12b9"))
	h.zone("block", panel)
	h.slot(panel, Color("#07191ff9"), Color(h.GOLD, .9), 19.)
	h.slot(panel.grow(-8.), Color.TRANSPARENT, Color(h.GOLD, .371), 15.)
	h.gradient(Rect2(x + 17, y + 17, 1024, 237), Color("#214744a8"), Color(h.VOID, .0), true)
	h.words("历 练 战 报", h.cx, y + 67, 33, h.GOLD, h.BRUSH)
	h.studs(h.cx, y + 66, 224, 118)
	var secs = int(seconds)
	var clock = "%02d:%02d:%02d" % [secs / 3600, secs / 60 % 60, secs % 60]
	h.words("战斗时长  " + clock, x + 50, y + 66, 17, h.JADE, h.HEAVY, -1)
	h.stroke(x + 50, y + 114, x + 1008, y + 114, Color(h.GOLD, .44))
	var rate = "%.1f" % (kills * 60. / maxf(1., seconds))
	var summaries = [
		["斩妖", kills], ["首领", bosses], ["秘境通关", wins], ["每分钟斩妖", rate], ["阅历", xp], ["灵玉", jade]
	]
	for i in summaries.size():
		var mid = x + 128. + i * 160.
		if i:
			h.stroke(mid - 80, y + 139, mid - 80, y + 194, Color(h.GOLD, .247))
		h.words(summaries[i][0], mid, y + 144, 17, h.DIM, h.TEXT)
		h.words(str(summaries[i][1]), mid, y + 182, 25, h.WHITE, h.HEAVY)
	h.stroke(x + 50, y + 216, x + 1008, y + 216, Color(h.GOLD, .44))
	for i in 3:
		var active = i == (1 if detail else 2 if history else 0)
		h.button(
			["summary", "tally", "prizes"][i],
			["收获", "伤害", "珍品"][i],
			Rect2(x + 736 + 93 * i, y + 45, 85, 41),
			active,
			"",
			16
		)
	if detail or history:
		if detail:
			draw_damage(h, x, y)
		else:
			draw_history(h, x, y)
		bottom(h, x, y)
		return
	h.words("装备掉落    %d 件" % drops, x + 52, y + 256, 21, h.GOLD, h.BRUSH, -1)
	for r in 5:
		var top = y + 293 + r * 42
		var shade = h.GRADES[r]
		h.words(Items.QUALITIES[r], x + 51, top, 17, shade, h.HEAVY, -1)
		h.draw_rect(Rect2(x + 116, top - 4, 174, 8), Color(h.DIM, .109))
		if grades[r]:
			var w = 174. * grades[r] / maxi(1, grades.max())
			h.gradient(Rect2(x + 116, top - 4, w, 8), Color(shade, .359), shade)
			h.diamond(x + 116 + w, top, 3.6, shade)
		h.words(str(grades[r]), x + 362, top, 18, h.WHITE, h.HEAVY, 1)
	h.words("自动换装 %d     化玉 %d" % [equips, recycle], x + 51, y + 509, 17, h.DIM, h.TEXT, -1)
	h.words("精英 %d     稀有 %d" % [elites, rare], x + 51, y + 545, 17, h.DIM, h.TEXT, -1)
	h.words("印记 +%d    灵砂 +%d    锦缎 +%d" % [seals, dust, silk], x + 51, y + 581, 17, h.JADE, h.TEXT, -1)
	h.stroke(x + 402, y + 248, x + 402, y + 588, Color(h.GOLD, .338))
	var edge = x + 439.
	h.words("最近拾取", edge, y + 256, 21, h.GOLD, h.BRUSH, -1)
	h.words("破防 %d 次    雷纹 +%d" % [shattered, runes], x + 1006, y + 256, 17, h.CHARGE, h.TEXT, 1)
	if recent.is_empty():
		h.words("按 U 自动修行，拾取后在此查看", edge + 285, y + 403, 18, h.DIM, h.TEXT)
	for j in recent.size():
		var e = recent[j]
		var mid = y + 307 + j * 52.
		var tone = h.GRADES[e.rank]
		h.slot(Rect2(edge, mid - 23, 570, 46), Color(h.FILL, .735), Color(tone, .439), 5.)
		h.item_seal(Vector2(edge + 26, mid), 17., e.slot, e.rank, 1., e.family)
		h.words(g.tag(e.slot, e.rank, e.family), edge + 59, mid, 18, tone, h.BRUSH, -1)
		h.words("评分 %d" % e.rating, edge + 165, mid, 16, h.WHITE, h.TEXT, -1)
		h.words(Atlas.name_of(e.zone), edge + 285, mid, 16, h.DIM, h.TEXT, -1)
		var label = "换装 +%d" % e.delta if e.improved else "入藏" if e.stored else "化玉 +%d" % e.rating
		h.words(label, edge + 550, mid, 16, h.JADE if e.improved else h.DIM, h.HEAVY, 1)
	if not top_item.is_empty():
		var e = top_item
		h.words(
			"最高评分   " + g.tag(e.slot, e.rank, e.family) + "  ·  " + str(e.rating),
			edge,
			y + 576,
			18,
			h.GRADES[e.rank],
			h.BRUSH,
			-1
		)
		h.words(Items.mark_text(e.mark), x + 1007, y + 576, 16, h.WHITE, h.TEXT, 1)
	bottom(h, x, y)


func draw_damage(h, x, y):
	var rows = []
	var extra = ["灵宠", "雷纹", "万雷流", "雷龙流", "御剑流", "冰雷流", "星珏"] + h.g.Ascent.ARTS + [h.g.mandate.ART]
	for i in sources.size():
		if sources[i]:
			rows.append([i, sources[i]])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	var hours = maxf(1., seconds) / 3600.
	var totals = [
		["每秒有效伤害", "%.1f" % dps()],
		["总伤害", damage],
		["每小时灵玉", int(jade / hours)],
		["每小时阅历", int(xp / hours)]
	]
	for j in 4:
		var col = x + 154 + 248 * j
		h.words(totals[j][0], col, y + 258, 17, h.DIM, h.TEXT)
		h.words(str(totals[j][1]), col, y + 292, 24, h.JADE, h.HEAVY)
	if rows.is_empty():
		h.words("造成伤害后，在这里查看各招式的占比", x + 529, y + 444, 19, h.DIM, h.BRUSH)
	for j in rows.size():
		var id = rows[j][0]
		var xx = x + 51 + (j / 13) * 492
		var mid = y + 329 + j % 13 * 22
		var label = h.g.SKILLS[id] if id < 14 else extra[id - 14]
		var c = (
			Color("#cea5ff")
			if id == 25
			else (
				h.g.Ascent.TONES[id - 21]
				if id >= 21
				else (
					h.GOLD
					if id == 20
					else h.g.Awakening.TONES[id - 15] if id >= 16 else h.CHARGE if id >= 9 else h.GOLD
				)
			)
		)
		var fraction = rows[j][1] / float(damage)
		h.words(label, xx, mid, 16, c, h.HEAVY, -1)
		h.draw_rect(Rect2(xx + 97, mid - 4, 162, 8), Color(h.WHITE, .1))
		h.gradient(Rect2(xx + 97, mid - 4, 162 * fraction, 8), Color(c, .43), c)
		h.words("%.1f%%" % (100. * fraction), xx + 332, mid, 16, h.WHITE, h.TEXT, 1)
		h.words(str(rows[j][1]), xx + 456, mid, 16, h.DIM, h.TEXT, 1)


func draw_history(h, x, y):
	h.words("最近十二件仙品与流派词条    ·    包括同款化玉", x + 52, y + 253, 19, h.GOLD, h.BRUSH, -1)
	if jackpots.is_empty():
		h.words("击败惊雷原的独角雷兽可得「连霆」装备", x + 529, y + 432, 18, h.DIM, h.TEXT)
	for i in jackpots.size():
		var e = jackpots[i]
		var xx = x + 52 + i / 6 * 493
		var yy = y + 304 + i % 6 * 52
		h.item_seal(Vector2(xx + 18, yy), 17., e.slot, e.rank, 1., e.family)
		h.words(h.g.tag(e.slot, e.rank, e.family), xx + 45, yy, 17, h.GRADES[e.rank], h.BRUSH, -1)
		var name0 = h.g.Awakening.TRAITS[e.imprint] if e.get("imprint", 0) else "仙品"
		h.words(name0, xx + 189, yy, 16, h.JADE, h.HEAVY)
		h.words(Atlas.name_of(e.zone), xx + 310, yy, 16, h.DIM)
		h.words("评分 " + str(e.rating), xx + 458, yy, 16, h.WHITE, h.TEXT, 1)


func bottom(h, x, y):
	h.stroke(x + 50, y + 612, x + 1008, y + 612, Color(h.GOLD, .362))
	h.button("recount", "重新统计", Rect2(x + 49, y + 628, 142, 47), false, "", 17)
	h.words("重置本次战报，保留战利品", x + 216, y + 651, 16, h.DIM, h.TEXT, -1)
	h.button("library", "装备图鉴", Rect2(x + 602, y + 628, 188, 47), false, "I", 17)
	h.button("back", "返回", Rect2(x + 811, y + 628, 198, 47), true, "C", 18)
