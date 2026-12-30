extends RefCounted
## Three letters on the outer walks of each domain. All locations are shared
## by the world marker, discovery trigger, minimap and accessible travel route.
const I = preload("res://scripts/firmament.gd")
const SITES = [0, 11, 17, 0, 9, 15, 0, 12, 16]
const HEADINGS = ["未寄的信", "旧门牌", "照水一笔", "那柄木剑", "一声锤响", "城门之钥", "雷声停处", "被擦去的人", "凡名"]
const SIGN = ["守门人", "卖灯婆婆", "小满", "小满", "铸剑师", "守门人", "更夫", "执笔官", "小满"]
const PAGE = [
	["云行舟亲启。今夜城门落了闩，", "门外的脚步声还在，一声接一声。", "我开了三回门，三回都只看见白鹤。", "第四回，它把你的旧门牌衔来了。"],
	["门牌还在，城名却不见了。", "我熬了半夜的糨糊，给它糊上灯纸，", "提到井边。水里映出来三个字，", "照水城。小满说，她认得你的笔迹。"],
	["我会写照字，底下有四点，", "一点是东街，一点是西街，", "一点是我家，末了那点我先空着，", "等你回来，自己添。"],
	["师父把练手的木剑送我了。", "我把信卷细了，塞在剑柄里。", "鹤驮不动铁剑，驮得动这一把。", "云姐姐，你可要接稳呀。"],
	["有个穿金衣的人来过铺子。", "他要我打把砍得断乡音的剑。", "我朝砧上敲了一锤，巷口孩子就喊，", "师父，该吃饭了。他空着手走了。"],
	["少了一枚门钉，城门却结实得很。", "铸剑师说，木头会胀会缩，", "要给它留一点余地。那枚门钉，", "就替我们去天上敲一回门罢。"],
	["雷响了九百年，我就打了九百年更。", "昨个儿漏敲一声，听见有人报家门。", "那些名字没散，都在雷声的缝里。", "你若走到风眼，替我听一听。"],
	["奉命勾去一城。每添一位仙人，", "须抹去一处来路，好教他无牵无挂。", "我试着勾去自己的名字。", "那一笔，怎么也落不下去。"],
	["他们说你往后有个很长的名字。", "可我在城南巷口叫一声云姐姐，", "井水就会晃一下。", "这回我不寄信了，等你敲门。"]
]
const ENDING = ["小满提着灯，踮脚看你补上最后一点。", "井里忽然亮了，接着是东街、西街。", "守门人一边卸闩，一边数着回来的脚步。", "天上灯火万千，城南的饭菜还热着。"]
static var places = {}


static func district(i: int) -> int:
	return 15 + i / 3


static func number(z: int, camp: int) -> int:
	if z in I.FIELDS:
		for j in 3:
			var i = 3 * (z - 15) + j
			if SITES[i] == camp:
				return i
	return -1


static func at(i: int) -> Vector2:
	if not places.has(i):
		var z = district(i)
		var c = SITES[i]
		var center = I.site(z, c)
		var radius = I.radius(z, c) - 3.585
		# Place the marker away from bridges. Walking to another camp must
		# never silently collect a letter.
		var best = -1.
		for j in 32:
			var p = center + Vector2.from_angle((i * 3 + j) * TAU / 32.) * radius
			var gap = 99.
			for link in I.links(z):
				gap = minf(gap, p.distance_to(I.deck(z, link, p)))
			if gap > best:
				places[i] = p
				best = gap
	return places[i]
