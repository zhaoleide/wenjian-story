extends RefCounted
## Local survey. The silhouette, distances, player, route and 3D props all
## use the same metre coordinates. The player does not move in this panel.
const Atlas = preload("res://scripts/atlas.gd")
const C = Atlas.Country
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
		"那夜，照水城又多亮了一扇窗。"
	]
}
var chart = preload("res://scripts/stormchart.gd").new()
var streets = preload("res://scripts/town_chart.gd").new()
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
	if g.zone == Atlas.TOWN:
		select(g, w.target if w.walking() else w.town.START + maxi(0, w.town.near(g)))
		return
	var selected = w.target if w.walking() else maxi(w.camp, 0)
	if w.steps[g.zone] and w.available(g, C.TALE) and not w.walking() and w.camp < 0:
		selected = C.TALE
	select(g, selected)


func select(g, i: int):
	if g.zone == Atlas.TOWN:
		var t = g.wild.town
		pick = t.START + posmod(i - t.START, t.W.STOPS.size())
	else:
		pick = posmod(i, Atlas.Storm.EYE + 1)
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
	if g.zone == Atlas.TOWN:
		return streets.receive(app, self, id)
	if chart.receive(app, self, id):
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
	if g.zone == Atlas.TOWN:
		streets.compass(h, c, yaw)
	else:
		field_markers(h, c, yaw)
	if w.walking():
		var direction = (w.route[0] - g.pos).rotated(yaw).normalized()
		var p = c + direction * 49.
		for j in 3:
			h.diamond(p.x, p.y, 6. - j, h.JADE, 1.1)
			p -= direction * 9.


func field_markers(h, c, yaw):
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
	chart.compass(h, c, yaw)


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


func draw(h):
	if h.g.zone == Atlas.TOWN:
		streets.draw(h, self)
	else:
		chart.draw(h, self)
