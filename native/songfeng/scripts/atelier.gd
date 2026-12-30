extends RefCounted
## Drafts survive a switch between designs, but stay out of the save until
## the player explicitly confirms. Only the first fitting spends silk.
const F = preload("res://scripts/fashion.gd")
const Atlas = preload("res://scripts/atlas.gd")
const TILES = preload("res://art/Silk/Silk.png")
const CLIPS = ["Idle", "Run", "Sweep"]
const ANIMATIONS = ["静立", "疾行", "舞剑"]
var index = 0
var drafts = []
var fabric = 0
var pose = 0
var plain = false


func open(b):
	pose = 0
	fabric = 0
	plain = false
	index = maxi(b.g.fashion.current, 0)
	drafts = b.g.fashion.dyes.duplicate(true)


func preview(b):
	if plain:
		return
	var w = b.h.app.wardrobe
	w.fit(b.g.robe(), w.worn, b.g.families)
	w.costume(b.g.fashion, index, drafts[index])


func receive(b, id: String) -> bool:
	var app = b.h.app
	var g = b.g
	var f = g.fashion
	var d = drafts[index]
	if id == "portrait":
		app.studio.enter(app, true)
		return true
	if id.begins_with("look"):
		index = int(id.substr(4))
	elif id == "earlier" or id == "later":
		index = posmod(index + (1 if id == "later" else -1), F.NAMES.size())
	elif id.begins_with("hue"):
		d[fabric] = int(id.substr(3))
	elif id.begins_with("fabric"):
		fabric = int(id.right(1))
	elif id.begins_with("metal"):
		d[2] = int(id.right(1))
	elif id.begins_with("pose"):
		pose = int(id.right(1))
		return true
	elif id == "origin":
		drafts[index] = F.FRESH.duplicate()
	elif id == "comb":
		d[3] = 1 - d[3]
	elif id == "undress":
		if f.current >= 0:
			f.remove()
			app.profile.write(g)
		plain = true
		b.preview()
		b.flash("已恢复境界与装备外观")
		return true
	elif id == "tailor":
		if plain:
			plain = false
			b.preview()
			return true
		if not f.wear(g, index, d):
			b.flash("需" + F.NEED[index] if not f.unlocked(g, index) else "锦缎不足，前往野外寻踪")
			return true
		app.profile.write(g)
		app.song.play("jade", .296)
		b.preview()
		b.flash("已穿上「%s」    染色已保存" % F.NAMES[index])
		return true
	elif id == "gather":
		if index >= 8:
			app.sky_chart(index + 7 if index < 11 else 20)
		elif app.return_mode == "play" and g.zone in Atlas.FIELDS:
			app.resume_game()
			app.tap("visit")
		else:
			app.chart(Atlas.port(1))
		return true
	else:
		return false
	plain = false
	b.hold = .0
	b.preview()
	return true


func tile(b, i: int):
	var f = b.g.fashion
	var h = b.h
	var x = b.left + (i % 4) * 157.
	var y = b.top + 217 + (i / 4) * 58.
	var r = Rect2(x, y, 149, 53)
	var pick = i == index and not plain
	var hot = h.zone("look" + str(i), r)
	var color = Color(F.BASE[i][0])
	var fill = h.FILL.lerp(color, .338 if pick else .114)
	h.slot(r, fill.lightened(.093) if hot else fill, h.GOLD if pick else Color(h.DIM, .432), 6.)
	if pick:
		h.slot(r.grow(-3), Color.TRANSPARENT, Color(h.GOLD, .643), 4.)
	h.draw_texture_rect_region(TILES, Rect2(x + 1, y + 2, 49, 49), Rect2(i * 192, 0, 192, 192))
	h.words(F.NAMES[i], x + 54, y + 16, 17, h.GOLD if pick else h.WHITE, h.BRUSH, -1)
	var status = (
		"已穿戴"
		if f.current == i
		else (
			"已收藏"
			if f.owns(i)
			else (
				"锦缎 × %d" % F.COSTS[i]
				if F.COSTS[i]
				else "可领取" if f.available(b.g, i) else "仙界赠礼" if i >= 8 else "归灯赠礼"
			)
		)
	)
	h.words(status, x + 54, y + 38, 14, h.JADE if f.available(b.g, i) else h.DIM, h.TEXT, -1)
	if pick:
		h.diamond(x + 139, y + 10, 3.5, h.GOLD)


func swatch(b, j: int):
	var h = b.h
	var center = Vector2(b.left + 22 + j * 48., b.top + 501)
	var rect = Rect2(center - Vector2.ONE * 22, Vector2.ONE * 44)
	var hot = h.zone("hue" + str(j), rect, true)
	var color = Color(F.BASE[index][fabric] if j == 0 else F.DYES[j])
	var selected = j == drafts[index][fabric]
	h.draw_circle(center, 15., color, true, -1., true)
	h.draw_circle(center, 15., Color(h.WHITE, .558), false, 1., true)
	if hot or selected:
		h.draw_circle(center, 19., h.GOLD if selected else h.WHITE, false, 2.3, true)
	if j == 0:
		h.diamond(center.x, center.y, 5., h.VOID if color.get_luminance() > .54 else h.WHITE)


func draw(b):
	var g = b.g
	var f = g.fashion
	var h = b.h
	var x = b.left
	var y = b.top
	var d = drafts[index]
	var owned = f.owns(index)
	h.words("霓裳衣橱    %d / %d" % [f.collected(), F.NAMES.size()], x, y + 188, 25, h.GOLD, h.BRUSH, -1)
	h.words("仅改变外观", b.mid, y + 188, 17, h.DIM, h.TEXT)
	h.words("锦缎   %d" % g.wild.silk, b.right, y + 188, 22, h.JADE, h.BRUSH, 1)
	for i in F.NAMES.size():
		tile(b, i)
	var label = "装备原貌" if plain else "穿戴中" if f.current == index and d == f.dyes[index] else "试穿中"
	h.words(label, x, y + 407, 18, h.JADE, h.HEAVY, -1)
	h.words("左右方向键切换" if plain else F.NOTES[index], x + 99, y + 407, 18, h.WHITE, h.BRUSH, -1)
	h.words(
		"免费染色" if owned else F.NEED[index],
		b.right,
		y + 407,
		16,
		h.JADE if owned or f.unlocked(g, index) else h.ROSE,
		h.TEXT,
		1
	)
	for i in 2:
		h.button(
			"fabric" + str(i),
			("主色" if i == 0 else "辅色") + "    " + F.LABELS[d[i]],
			Rect2(x + 159 * i, y + 433, 149, 40),
			i == fabric,
			"",
			17
		)
	h.button("comb", "头饰    " + ("开" if d[3] else "关"), Rect2(x + 318, y + 433, 141, 40), false, "", 17)
	h.button("origin", "还原配色", Rect2(x + 469, y + 433, 151, 40), false, "", 17)
	for j in F.DYES.size():
		swatch(b, j)
	h.words("绣线", x + 1, y + 556, 18, h.DIM, h.TEXT, -1)
	for j in 4:
		h.button("metal" + str(j), F.METAL[j], Rect2(x + 59 + 143 * j, y + 534, 132, 44), j == d[2], "", 18)
	var tip = "在野外按 Y 寻踪，完成奇遇、开启宝匣或挑战首领可得锦缎。"
	var more = "解锁后永久保留。试穿不消耗锦缎，离开时放弃未穿戴的配色。"
	if index >= 8:
		if index < 11:
			tip = (
				"%s    ·    猎岛 %d / 12    ·    按 P 自动巡天"
				% [Atlas.name_of(index + 7), g.immortal.count(index + 7)]
			)
		else:
			tip = "集齐三枚仙印，闯过剑阁与雷狱，再去封仙台寻回凡名。"
		more = "仙界赠礼不消耗锦缎。领取后可在各界穿戴，随时染色。"
		if g.immortal.guest:
			more = "独立试玩可直接试穿和染色，离开后不会保存。"
	h.words(tip, x, y + 612, 17, h.DIM, h.TEXT, -1)
	h.words(more, x, y + 642, 17, h.DIM, h.TEXT, -1)
	h.button("gather", "仙界图" if index >= 8 else "去寻踪", Rect2(x, y + 681, 133, 57), false, "", 19)
	h.button("undress", "恢复装备外观", Rect2(x + 145, y + 681, 162, 57), false, "", 18)
	var action = (
		"试穿"
		if plain
		else (
			"穿上并保存"
			if owned
			else (
				"解锁并穿  ·  锦缎 × %d" % F.COSTS[index]
				if F.COSTS[index]
				else "领取并穿上" if f.available(g, index) else "尚未解锁"
			)
		)
	)
	h.button(
		"tailor", action, Rect2(x + 319, y + 681, 301, 57), plain or f.available(g, index), "Enter", 18
	)
	h.words("←  →    切换时装", b.mid, y + 768, 16, h.DIM, h.TEXT)
	h.button("portrait", "全屏试衣", Rect2(388, 93, 150, 39), false, "T", 17)
	for j in CLIPS.size():
		h.button(
			"pose" + str(j), ANIMATIONS[j], Rect2(43 + 115 * j, 93, 105, 39), pose == j, str(j + 1), 17
		)
