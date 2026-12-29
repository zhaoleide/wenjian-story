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


func account(e: Dictionary, z: int):
	match e.kind:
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
			recent.push_front(item)
			if recent.size() > 5:
				recent.pop_back()
		"rune":
			runes += 1
		"sunder":
			shattered += 1
		"resource", "first", "cache", "wander":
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
	h.words("本次启动累计    ·    跨地图保留", x + 1006, y + 66, 16, h.DIM, h.TEXT, 1)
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
	h.stroke(x + 50, y + 612, x + 1008, y + 612, Color(h.GOLD, .362))
	h.button("recount", "重新统计", Rect2(x + 49, y + 628, 142, 47), false, "", 17)
	h.words("仅重置本页数字，保留战利品", x + 216, y + 651, 16, h.DIM, h.TEXT, -1)
	h.button("library", "装备图鉴", Rect2(x + 602, y + 628, 188, 47), false, "I", 17)
	h.button("back", "返回", Rect2(x + 811, y + 628, 198, 47), true, "C", 18)
