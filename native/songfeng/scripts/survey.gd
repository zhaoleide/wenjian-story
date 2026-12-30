extends RefCounted
## Local survey. The silhouette, distances, player, route and 3D props all
## use the same metre coordinates. The player does not move in this panel.
const Atlas = preload("res://scripts/atlas.gd")
const C = Atlas.Country
const SIZE = 4.23
const TINT = [
	Color("84d9cb"),
	Color("6bd5a3"),
	Color("f59677"),
	Color("a4ceff"),
	Color("ffdf82"),
	Color("ff795d"),
	Color("edc891"),
	Color("edc891"),
	Color("edc891")
]
# Opening / two finds / choice / two answers / two personal conclusions.
const LETTERS = {
	1:
	[
		"山涧边留着一盏走失的纸灯。",
		"竹叶背面写着一条晚归的小路。",
		"鞋印很小，在断桥边打了个转。",
		"桥下传来童声，问你家在何处。",
		"牵他渡水",
		"借他一盏灯",
		"孩子上岸了，竹筏上多了一束花。",
		"灯火一亮，桥那头有人喊他乳名。"
	],
	2:
	[
		"浪里浮着一封没有落款的信。",
		"潮水洗掉了收信人的名字。",
		"信里只写着一句，粥还温着。",
		"一条旧船靠岸，船夫正在等你。",
		"请他捎信",
		"留下温粥",
		"潮退时，远处有人挥着回信。",
		"船夫拿出了另一只碗，笑出了声。"
	],
	5:
	[
		"寨前的烽烟已熄，远处还有狼嗥。",
		"枯松下有一枚褪色的平安结。",
		"狼爪划开积叶，露出半块路牌。",
		"去镇上的路标该朝向哪一方？",
		"指向驿站",
		"标明捷径",
		"天亮时，一队行人平安抵达。",
		"月下多了一行人足，伴着狼迹。"
	],
	6:
	[
		"断桨边睡着一只纸做的小船。",
		"船底的朱砂印是镇上的桃花。",
		"未开的花苞里藏着一枚铜钱。",
		"花落满江，纸船却迟迟不肯走。",
		"送花作帆",
		"付清船钱",
		"一片桃花带着春风，渡过了河。",
		"江上响起旧歌，船家说来年再见。"
	],
	7:
	[
		"鼓声停后，还有雷在石缝中跳动。",
		"一缕金线从指间钻进了泥土。",
		"枯草底下，竟藏着一只湿透的雷鸢。",
		"雷鸢跃上掌心，啄了啄那缕金线。",
		"替它解缚",
		"借雷起风",
		"金线化雨，它在雷云间绕了三圈。",
		"风托起双翼，远处的雷鼓响了。"
	],
	8:
	[
		"积雪上留着一串倒着走的脚印。",
		"树后挂着没来得及收的药篓。",
		"篓底有一枝冻住的梅花。",
		"寻药人走得太远，夜里认不清路。",
		"燃火作引",
		"踏雪留痕",
		"两双冻红的手，在篝火旁暖起来。",
		"脚印交汇的地方，梅花开了。"
	],
	9:
	[
		"熔炉旁有一柄凉透的小铁锤。",
		"铁锤的木柄上刻着沈照夜三字。",
		"一粒余火从炉缝中飘了出来。",
		"有人托你把最后一粒火种送回家。",
		"温一壶茶",
		"续一盏灯",
		"茶烟升起，师姐的座位仍空着。",
		"那夜，照水镇又多亮了一扇窗。"
	]
}
var chart = preload("res://scripts/stormchart.gd").new()
var pick = 0
var route = PackedVector2Array()
var length0 = .0


func line(g) -> String:
	var z = g.zone
	var stage = g.wild.steps[z]
	var choice = g.wild.choices[z]
	return LETTERS[z][stage if not choice else 5 + choice]


func open(g):
	var w = g.wild
	var selected = w.target if w.walking() else maxi(w.camp, 0)
	if w.steps[g.zone] and w.available(g, C.TALE) and not w.walking() and w.camp < 0:
		selected = C.TALE
	select(g, selected)


func select(g, i: int):
	pick = posmod(i, Atlas.Storm.EYE + 1 if g.zone == Atlas.Storm.ZONE else C.LABELS.size())
	if g.zone == Atlas.Storm.ZONE:
		chart.locate(pick)
	route.clear()
	length0 = .0
	if g.wild.available(g, pick):
		route = g.wild.path.plan(g.zone, g.pos, g.wild.location(g.zone, pick))
		var p = g.pos
		for v in route:
			length0 += v.distance_to(p)
			p = v


func can_answer(g) -> bool:
	return (
		pick == C.TALE
		and g.wild.available(g, pick)
		and g.wild.steps[g.zone] == 3
		and g.pos.distance_to(g.wild.location(g.zone, pick)) <= 3.
	)


func receive(app, id: String) -> bool:
	var g = app.game
	if g.zone == Atlas.Storm.ZONE and chart.receive(app, self, id):
		return true
	if id.begins_with("site") or id.begins_with("local"):
		select(g, int(id.trim_prefix("site").trim_prefix("local")))
	elif id in ["forward", "previous"]:
		select(g, pick + (1 if id == "forward" else -1))
	elif id.begins_with("radius"):
		if g.wild.set_radius(int(id.right(1))):
			if g.auto_hunt and not g.wild.walking() and not g.patrol.active():
				g.wild.resume(g)
			app.profile.write(g)
	elif id.begins_with("answer"):
		if can_answer(g) and g.wild.answer(g, int(id.right(1))):
			app.resume_game()
			app.sync(.0)
			app.profile.write(g)
	elif id == "go":
		if not can_answer(g) and g.wild.guide(g, pick):
			app.resume_game()
			app.hud.notice("前往" + C.name_of(g.zone, pick) + "    ·    U 停止寻路", 1.64)
	elif id == "atlas":
		app.resume_game()
		app.chart()
	else:
		return false
	return true


func compass(h, c: Vector2, yaw: float):
	var g = h.g
	var w = g.wild
	for i in [C.TALE, C.KING, C.VAULT, C.CACHE, C.HIDDEN]:
		if not w.available(g, i) or i == w.camp:
			continue
		var v = w.location(g.zone, i) - g.pos
		if v.length() > 24. and i not in [C.TALE, C.KING]:
			continue
		var p = c + (v.rotated(yaw) * 3.443).limit_length(55.)
		h.diamond(p.x, p.y, 5.6, h.VOID, 1.21)
		h.diamond(p.x, p.y, 3.7, TINT[i], 1.21)
	if g.zone == Atlas.Storm.ZONE:
		chart.compass(h, c, yaw)
	if w.walking():
		var direction = (w.route[0] - g.pos).rotated(yaw).normalized()
		var p = c + direction * 49.
		for j in 3:
			h.diamond(p.x, p.y, 6. - j, h.JADE, 1.1)
			p -= direction * 9.


func note(g, i: int) -> String:
	var w = g.wild
	var z = g.zone
	match i:
		0, 1, 2:
			return "妖灵  %d 级" % (g.field_tier + C.UPLIFT[i])
		C.VAULT:
			return "再探" if w.claimed(z, i) else "未探索"
		C.KING:
			return "已现身" if w.ready(z) else "%d 秒" % ceili(w.waits[z])
		C.TALE:
			return "已结缘" if w.claimed(z, i) else "引灯  %d / 3" % w.steps[z]
	return "已开" if (bool(g.journal.secrets & (1 << z)) if i == C.SECRET else w.claimed(z, i)) else "未开"


func hint(g) -> Array:
	var w = g.wild
	var z = g.zone
	match pick:
		0:
			return ["中央驻地    ·    适合初次历练", "击退首领后，妖灵会陆续再生。"]
		1, 2:
			return ["妖灵提高 %d 级    ·    装备与阅历提升" % C.UPLIFT[pick], "抵达自动修行，移动即可接管。"]
		C.VAULT:
			return ["穿过石门，击退四名守卫。", "重访锦缎 +1" if w.claimed(z, pick) else "首次锦缎 +4    ·    可再次挑战"]
		C.TALE:
			return [
				line(g),
				"选毕可得锦缎 ×5" if can_answer(g) else "此缘已了" if w.claimed(z, pick) else "追随灯火    ·    锦缎 +5"
			]
		C.KING:
			if not w.ready(z):
				return ["本地游历时，古钟才会转动。", "返回野外，%d 秒后听钟寻踪。" % ceili(w.waits[z])]
			return ["游荡首领    ·    必掉绝品或仙品装备", "锦缎 +3    ·    首胜再得三匹"]
	return [
		"循光靠近，自动收取匣中宝物。", "印记 +3    灵砂 +5    灵玉 +125" if pick == C.SECRET else "锦缎 +2    印记 +2    灵砂 +4"
	]


func terrain(h, c: Vector2):
	var g = h.g
	var z = g.zone
	var w = g.wild
	var base = (
		Color("25675f")
		if z < 7
		else Color("4c4570") if z == 7 else Color("37617c") if z == 8 else Color("763e36")
	)
	for j in range(-7, 8):
		h.stroke(c.x + j * 42, c.y - 215, c.x + j * 42, c.y + 308, Color(h.DIM, .058))
	for j in range(-5, 8):
		h.stroke(c.x - 330, c.y + j * 42, c.x + 330, c.y + j * 42, Color(h.DIM, .058))
	for n in 6:
		var a = PackedVector2Array()
		for j in 120:
			var direction = Vector2.UP.rotated(j * TAU / 120.)
			var d = Atlas.edge(z, direction)
			var wave = 1. + n * .0077 * sin(direction.angle() * 7. + n * .43)
			a.append(c + direction * d * SIZE * (1.0 - .118 * n) * wave)
		if n == 0:
			h.draw_colored_polygon(a, base.darkened(.427))
			h.draw_polyline(a, Color(h.JADE, .073), 9., true)
		else:
			h.draw_colored_polygon(a, Color(base, .109))
		a.append(a[0])
		h.draw_polyline(a, Color(h.GOLD, .728 if not n else .116), 1.33, true)
	for clump in Atlas.groves(z) + C.OUTER:
		var p = c + Vector2(clump.x, clump.y) * SIZE
		var r = clump.z * SIZE
		h.draw_circle(p, r, Color(h.VOID, .37))
		for j in range(-1, 2):
			var v = p + Vector2(j * r * .63, r * (.48 * absi(j) - .23))
			var points = PackedVector2Array([v + Vector2(-5, 3), v + Vector2(0, -6), v + Vector2(5, 3)])
			h.draw_polyline(points, Color(h.DIM, .478), 1.49, true)
	var cave = c + w.location(z, C.VAULT) * SIZE
	h.draw_arc(cave, 44., -1.198, 4.34, 48, Color(h.VOID, .554), 23., true)
	h.draw_arc(cave, 56., -1.198, 4.34, 48, Color(h.CHARGE, .49), 1.39, true)
	if pick <= 2:
		var center = c + w.location(z, pick) * SIZE
		var r = C.RANGES[w.radius] * SIZE
		h.draw_circle(center, r, Color(h.JADE, .057))
		h.draw_arc(center, r, 0., TAU, 76, Color(h.JADE, .822), 1.48, true)
	var here = c + g.pos * SIZE
	var p = here
	for point in route:
		var other = c + point * SIZE
		h.draw_line(p, other, Color(h.VOID, .542), 4., true)
		var d = p.distance_to(other)
		for j in ceili(d / 9.):
			h.draw_circle(p.move_toward(other, j * 9. + fmod(h.time * 14., 9.)), 1.91, h.JADE)
		p = other
	for i in C.LABELS.size():
		var place = c + w.location(z, i) * SIZE
		var box = Rect2(place - Vector2(19, 19), Vector2(38, 38))
		var hot = h.zone("local" + str(i), box)
		var tone = TINT[i] if w.available(g, i) else h.DIM.darkened(.33)
		if pick == i or hot:
			h.draw_arc(place, 23., 0., TAU, 48, tone, 1.737, true)
			h.draw_circle(place, 26., Color(tone, .14))
		h.draw_circle(place, 16., h.VOID)
		h.draw_arc(place, 15., 0., TAU, 48, tone, 1.2, true)
		h.words(["驻", "猎", "险", "洞", "缘", "王", "匣", "匣", "匣"][i], place.x, place.y - 1, 17, tone, h.BRUSH)
		if i <= 5:
			var name0 = C.name_of(z, i)
			var dx = place.x
			var dy = place.y + (35 if i != 0 else -35)
			h.slot(
				Rect2(dx - name0.length() * 9 - 5, dy - 13, name0.length() * 18 + 10, 26),
				Color(h.VOID, .795),
				Color(tone, .32),
				4.
			)
			h.words(name0, dx, dy, 16, tone, h.TEXT)
	h.draw_circle(here, 8.431, h.VOID)
	h.diamond(here.x, here.y, 5.266, h.JADE, 1.29)
	h.draw_arc(here, 11. + 1.72 * cos(h.time * 3.), 0., TAU, 30, h.JADE, 1.2, true)
	var rose = c + Vector2(288, -148)
	h.draw_arc(rose, 26., 0., TAU, 44, Color(h.GOLD, .4), 1., true)
	h.diamond(rose.x, rose.y, 6., h.GOLD, 3.44)
	h.words("北", rose.x, rose.y - 41, 16, h.GOLD, h.BRUSH)


func draw(h):
	if h.g.zone == Atlas.Storm.ZONE:
		chart.draw(h, self)
		return
	var g = h.g
	var z = g.zone
	var w = g.wild
	var x = h.cx - 602.
	var y = h.cy - 385.
	var box = Rect2(x, y, 1204, 770)
	h.draw_rect(Rect2(0, 0, h.width, h.height), Color("031017ba"))
	h.zone("block", box)
	h.slot(box, Color("081c24fc"), Color(h.GOLD, .793), 16.)
	h.slot(box.grow(-8.), Color.TRANSPARENT, Color(h.GOLD, .251), 12.)
	h.gradient(Rect2(x + 11, y + 11, 1182, 227), Color("18444788"), Color(h.VOID, .0), true)
	h.words(Atlas.name_of(z) + "    ·    寻踪", x + 52, y + 52, 31, h.GOLD, h.BRUSH, -1)
	h.words("锦缎    %d" % w.silk, x + 701, y + 51, 18, h.JADE, h.HEAVY, 1)
	h.shortcut("atlas", "人间行图", "M", x + 848, y + 52, 158)
	h.shortcut("back", "返回", "Y", x + 1033, y + 52, 119)
	h.stroke(x + 40, y + 91, x + 1164, y + 91, Color(h.GOLD, .406))
	h.stroke(x + 738, y + 110, x + 738, y + 726, Color(h.GOLD, .338))
	terrain(h, Vector2(x + 378, y + 303))
	h.stroke(x + 43, y + 640, x + 705, y + 640, Color(h.GOLD, .291))
	h.words("自动修行范围", x + 49, y + 686, 20, h.GOLD, h.BRUSH, -1)
	for i in 3:
		h.button(
			"radius" + str(i),
			"%d 米" % C.RANGES[i],
			Rect2(x + 211 + 119 * i, y + 664, 103, 44),
			i == w.radius,
			"",
			18
		)
	h.diamond(x + 614, y + 687, 5.3, h.JADE, 1.29)
	h.words("当前", x + 634, y + 686, 17, h.JADE, h.TEXT, -1)
	h.words("点选地点查看路线    ·    出发后按 U 或移动即可停止", x + 49, y + 729, 16, h.DIM, h.TEXT, -1)
	var edge = x + 768
	for i in C.LABELS.size():
		var mid = y + 133 + i * 43
		var r = Rect2(edge, mid - 19, 399, 38)
		var hot = h.zone("site" + str(i), r)
		if pick == i or hot:
			h.slot(r, Color("#21635be1") if pick == i else Color("#152e32c8"), Color(TINT[i], .74), 5.)
		h.words(C.LABELS[i], edge + 16, mid, 15, TINT[i], h.TEXT, -1)
		h.words(C.name_of(z, i), edge + 118, mid, 19, h.WHITE, h.BRUSH, -1)
		h.words(note(g, i), edge + 382, mid, 16, h.JADE if i == C.KING and w.ready(z) else h.DIM, h.TEXT, 1)
	h.stroke(edge, y + 519, edge + 398, y + 519, Color(h.GOLD, .356))
	var text = hint(g)
	h.words(C.name_of(z, pick), edge + 8, y + 558, 23, TINT[pick], h.BRUSH, -1)
	if not route.is_empty():
		h.words("步行  %.0f 米" % length0, edge + 384, y + 557, 16, h.DIM, h.TEXT, 1)
	h.words(text[0], edge + 9, y + 602, 18, h.WHITE, h.TEXT, -1)
	h.words(text[1], edge + 9, y + 634, 17, h.JADE, h.TEXT, -1)
	if can_answer(g):
		for i in 2:
			h.button(
				"answer" + str(i),
				LETTERS[z][4 + i],
				Rect2(edge + 4 + 204 * i, y + 670, 184, 46),
				i == 0,
				str(i + 1),
				18
			)
			h.words(["灵草 +18", "妖丹 +3"][i], edge + 96 + 204 * i, y + 734, 15, h.DIM, h.TEXT)
	elif not route.is_empty():
		h.button(
			"go",
			"前往修行" if pick <= 2 else "前往挑战" if pick in [3, 5] else "追踪灯火" if pick == 4 else "前往取宝",
			Rect2(edge + 4, y + 676, 390, 53),
			true,
			"Enter",
			20
		)
	else:
		h.words(
			"回到野外后再寻" if pick == C.KING or g.revive > 0. else "已收录", edge + 198, y + 702, 19, h.DIM, h.TEXT
		)
