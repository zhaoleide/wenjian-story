extends RefCounted
## Points and routes use the exact same transform as field maps. The three
## old-town stalls have very little separation, so connect labels to pins.
const Atlas = preload("res://scripts/atlas.gd")
const W = Atlas.District.Wards
const LABELS = [
	Vector2(0, 53),
	Vector2(-61, -30),
	Vector2(62, -25),
	Vector2(-214, -31),
	Vector2(-206, -170),
	Vector2(-82, -105),
	Vector2(205, -170),
	Vector2(0, -219),
	Vector2(202, -32),
	Vector2(-134, 105),
	Vector2(146, 172),
	Vector2(238, 59),
	Vector2(-226, 197),
	Vector2(0, 222),
	Vector2(85, -105),
	Vector2(-105, 69)
]
const NOTES = [
	"归城落脚处。未点亮也能传回此处。",
	"靠近参悟古碑，查看突破所需的条件。",
	"老街的铁匠仍在此候客。按 Y 定制装备。",
	"沿河长街，整理背包与身上的装备。",
	"试穿衣裳，消耗锦缎解锁新时装。",
	"付 100 灵玉买 5 份灵草，可用于炼丹。",
	"试招 30 秒。只计伤害，不消耗木人气血。",
	"到山门查看流派、换装与配招。",
	"找东城铁匠定制装备，也可按 Y。",
	"从西市渡头起飞，游遍人间山水。",
	"在水上切换晨昏，赏两岸灯影。",
	"免费饮茶，凝神至少保留 10 斩。",
	"到桃花树下留影，欣赏当前装束。",
	"城南驿道，打开人间行图选择下一站。",
	"翻阅功法，研习招式与雷诀。",
	"点亮夜色，再访可切换回清晨。"
]


func receive(app, survey, id: String) -> bool:
	var g = app.game
	var t = g.wild.town
	if id.begins_with("address") or id.begins_with("ward"):
		survey.select(g, t.START + int(id.trim_prefix("address").trim_prefix("ward")))
	elif id in ["forward", "previous"]:
		survey.select(g, survey.pick + (1 if id == "forward" else -1))
	elif id == "go":
		if g.wild.guide(g, survey.pick):
			app.resume_game()
			app.hud.notice("前往" + W.NAMES[survey.pick - t.START] + "    ·    U 停止寻路", 1.76)
	elif id == "atlas":
		app.resume_game()
		app.chart()
	elif id in ["recall", "overland"]:
		return survey.chart.receive(app, survey, id)
	else:
		return false
	return true


func compass(h, c: Vector2, yaw: float):
	var t = h.g.wild.town
	for i in W.STOPS.size():
		var v = W.STOPS[i] - h.g.pos
		if v.length_squared() > 23. * 23.:
			continue
		var p = c + (v.rotated(yaw) * 3.443).limit_length(55.)
		h.diamond(p.x, p.y, 6., h.VOID, 1.3)
		h.diamond(p.x, p.y, 4.7, h.JADE if t.done(i) else h.GOLD, 1.3)


func draw(h, survey):
	var x = h.cx - 602.
	var y = h.cy - 385.
	var g = h.g
	var t = g.wild.town
	var picked = survey.pick - t.START
	var c = Vector2(x + 370, y + 374)
	var chart = survey.chart
	chart.frame(h, x, y)
	chart.ground(h, c)
	if survey.length0 > .4:
		chart.trail(h, c, survey.route)
	for i in W.STOPS.size():
		var a = c + W.STOPS[i] * chart.SCALE
		var b = c + LABELS[i]
		var box = Rect2(b.x - 44., b.y - 15., 88., 30.)
		var hot = h.zone("ward" + str(i), box)
		var on = hot or picked == i
		var ink = h.JADE if t.done(i) else h.GOLD
		h.draw_line(a, b, h.VOID, 3., true)
		h.draw_line(a, b, ink, 1.6, true)
		h.diamond(a.x, a.y, 7.5 if on else 4.1, ink, 1.5)
		h.slot(box, h.GOLD if on else Color("082127ee"), h.WHITE if on else Color(ink, .74), 4.)
		h.words(W.NAMES[i], b.x, b.y, 16, h.VOID if on else ink, h.HEAVY)
	chart.compass_actor(h, c)
	var n = t.total()
	var goal = (
		"十六处灯火已齐"
		if n == 16
		else "再点亮 %d 处   ·   锦缎 +%d   灵玉 +%d" % [4 - n % 4, 6 if n >= 12 else 2, (n + 4 - n % 4) * 12]
	)
	h.words(goal, x + 40, y + 682, 19, h.GOLD, h.HEAVY, -1)
	h.diamond(x + 499, y + 682, 5.7, h.JADE, 1.3)
	h.words("已点亮", x + 513, y + 682, 16, h.JADE, h.TEXT, -1)
	h.diamond(x + 605, y + 682, 5.7, h.GOLD, 1.3)
	h.words("未到访", x + 619, y + 682, 16, h.GOLD, h.TEXT, -1)
	h.words(
		"走近自动点灯    ·    点亮后可传送    ·    按 E 互动    ·    按 Tab 随时开关坊市图", x + 40, y + 730, 16, h.DIM, h.TEXT, -1
	)
	x += 754
	for i in W.STOPS.size():
		var m = Vector2(x + (i % 2) * 208, y + 110 + floori(i * .5) * 48)
		var box = Rect2(m, Vector2(200., 42.))
		var hot = h.zone("address" + str(i), box)
		var ink = h.JADE if t.done(i) else h.GOLD
		var on = picked == i
		h.slot(
			box,
			Color("245455") if on else Color("143844") if hot else Color("0b202a"),
			h.GOLD if on or hot else Color(h.DIM, .22),
			5.
		)
		h.diamond(m.x + 18., m.y + 21., 5., ink, 1.3)
		h.words(W.NAMES[i], m.x + 34, m.y + 21, 18, h.WHITE, h.HEAVY, -1)
		h.words("已点亮" if t.done(i) else "未到访", m.x + 188, m.y + 21, 15, ink, h.TEXT, 1)
	h.stroke(x, y + 505, x + 408, y + 505, Color(h.GOLD, .41))
	h.words(W.NAMES[picked], x + 4, y + 538, 24, h.GOLD, h.BRUSH, -1)
	var here = g.pos.distance_to(W.STOPS[picked]) < .5
	var note = "已抵达" if here else "步行 %d 米   约 %d 秒" % [ceili(survey.length0), ceili(survey.length0 / 7.83)]
	h.words(note, x + 406, y + 537, 17, h.JADE, h.HEAVY, 1)
	h.words(NOTES[picked], x + 4, y + 581, 17, h.WHITE, h.TEXT, -1)
	if here:
		h.button(
			"back",
			"返回街市    ·    E " + t.label(picked, h.app.profile.options.night),
			Rect2(x, y + 651, 408, 50),
			true,
			"",
			18
		)
		return
	if not survey.route.is_empty():
		h.button("go", "步行前往", Rect2(x, y + 625, 408, 49), true, "Enter", 19)
	var fly = chart.can_fly(g, survey)
	var recall = picked == 0 or t.done(picked)
	if fly:
		h.button("overland", "御剑前往", Rect2(x, y + 689, 200 if recall else 408, 46), false, "F", 18)
	if recall:
		h.button(
			"recall",
			"灯火传送",
			Rect2(x + (208 if fly else 0), y + 689, 200 if fly else 408, 46),
			false,
			"R",
			18
		)
