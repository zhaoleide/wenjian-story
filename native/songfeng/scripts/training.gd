extends RefCounted
## All transactions go through the same rules used by gameplay and save migration.
const Atlas = preload("res://scripts/atlas.gd")
const Arts = preload("res://scripts/cultivation.gd")
const TOPICS = ["剑诀", "灵宠与法宝", "丹房", "雷诀"]
const ORDER = [0, 3, 1, 2]
var section = 0
var sword = 1
var lightning = 9
var art: int:
	get:
		return lightning if section == 3 else sword
	set(value):
		if section == 3:
			lightning = value
		else:
			sword = value


func receive(b, id: String) -> bool:
	var g = b.g
	var a = g.arts
	var n = int(id.right(1))
	var changed = false
	var note = ""
	if id.begins_with("cult"):
		section = n
		b.hold = 0.
		return true
	match section:
		0, 3:
			if id.begins_with("art"):
				art = int(id.trim_prefix("art"))
				b.hold = .0
				return true
			if section == 3 and id == "style":
				a.style = (a.style + 1) % Arts.STYLES.size()
				changed = true
				note = "自动修行    ·    " + Arts.STYLES[a.style]
			elif id.begins_with("path"):
				changed = g.switch_art(art, n)
				note = "已换为" + g.skill_name(art) if changed else gate(g, n)
			elif id == "study":
				changed = g.study(art)
				note = "精研至 " + str(a.training[art]) + " 阶" if changed else "心得不足或尚未习得"
			elif id == "master":
				b.h.app.chart(Atlas.port(Arts.TUTORS[art]))
				return true
			else:
				return false
			if not changed and (g.mode == art or g.thunder.holding(art)):
				note = "这招正在施展，收招后再调整"
		1:
			if id.begins_with("pet"):
				changed = g.choose_partner(n)
				note = (
					"已收回灵宠"
					if n == 0
					else "携带" + Arts.PETS[n] if changed else "先平定" + Atlas.name_of(Arts.KEYS[n])
				)
			elif id.begins_with("focus"):
				changed = g.choose_focus(n)
				note = (
					"已收起法宝"
					if n == 0
					else "祭起" + Arts.RELICS[n] if changed else "先平定" + Atlas.name_of(Arts.SANCTUMS[n])
				)
			elif id == "enhance":
				changed = g.enhance_focus()
				note = "炼器完成" if changed else "妖丹不足或已满阶"
			else:
				return false
		2:
			if id.begins_with("brew"):
				changed = g.brew(n)
				note = "炼成" + Arts.RECIPES[n] if changed else "灵草不足"
			elif id.begins_with("drink"):
				changed = g.take(n)
				note = "服下" + Arts.RECIPES[n] if changed else "没有余丹或药效尚在"
			else:
				return false
	if changed:
		b.h.app.profile.write(g)
		b.h.app.song.play("jade", .246)
	if note:
		b.flash(note)
	return true


func gate(g, path: int) -> String:
	if not g.unlocked(art):
		return g.REALMS[Arts.GATES[art]] + "习得"
	if path == 1 and g.level < Arts.DEGREES[art]:
		return "%d 级习得" % Arts.DEGREES[art]
	if path == 2 and not g.journal.wins[Arts.TUTORS[art]]:
		return "平定" + Atlas.name_of(Arts.TUTORS[art])
	return ""


func draw(b):
	var h = b.h
	for col in ORDER.size():
		var i = ORDER[col]
		h.button(
			"cult" + str(i),
			TOPICS[i],
			Rect2(b.left + 158 * col, b.top + 178, 146, 39),
			section == i,
			"",
			17
		)
	match section:
		0, 3:
			manual(b)
		1:
			partners(b)
		2:
			pills(b)


func manual(b):
	var h = b.h
	var g = b.g
	var a = g.arts
	var storm = section == 3
	for j in 5 if storm else 9:
		var i = 9 + j if storm else j
		var x = b.left + (j % 3) * 211
		var y = b.top + 255 + int(j / 3) * 58
		var box = Rect2(x, y - 25, 198, 50)
		var hot = h.zone("art" + str(i), box)
		var c = h.GOLD if i == art else h.JADE if g.unlocked(i) else h.DIM
		h.slot(
			box,
			Color("#1c434b") if i == art or hot else Color("#0e2932"),
			Color(c, .87 if i == art else .321)
		)
		h.skill_icon(Vector2(x + 28, y), 18, i)
		h.words(g.skill_name(i), x + 56, y, 17, h.WHITE if g.unlocked(i) else h.DIM, h.BRUSH, -1)
		if g.unlocked(i):
			h.keycap(h.KEY_NAMES[i], x + 160, y)
		else:
			h.words(g.REALMS[Arts.GATES[i]], x + 169, y, 15, h.DIM, h.TEXT)
	if storm:
		h.button(
			"style",
			"挂机  ·  " + Arts.STYLES[a.style],
			Rect2(b.left + 422, b.top + 288, 198, 50),
			false,
			"",
			17
		)
		h.words("4 / 7 施加雷印，持续 6 秒。5 / 6 可引爆，8 会自行结印并引爆。", b.left, b.top + 361, 16, h.JADE, h.TEXT, -1)
		h.words("点击挂机策略切换偏好。闪避和危急时的护体始终优先。", b.left, b.top + 387, 15, h.DIM, h.TEXT, -1)
	for j in 3:
		var y = b.top + 439 + j * 67
		var box = Rect2(b.left, y - 29, b.WIDTH, 58)
		var hot = h.zone("path" + str(j), box)
		var status = gate(g, j)
		var active = a.paths[art] == j and not status
		var c = h.GOLD if active else h.DIM if status else h.JADE
		h.slot(
			box, Color("#1a4043") if active or hot else Color("#0b242d"), Color(c, .793 if active else .216)
		)
		h.words(Arts.VOLUMES[j], b.left + 38, y, 16, c, h.HEAVY)
		h.stroke(b.left + 76, y - 19, b.left + 76, y + 19, Color(c, .416))
		h.words(Arts.NAMES[j][art], b.left + 96, y - 12, 18, c, h.BRUSH, -1)
		h.words(Arts.DESCRIPTIONS[j][art], b.left + 96, y + 13, 15, h.DIM, h.TEXT, -1)
		h.words(status if status else "已用" if active else "换招", b.right - 16, y, 16, c, h.HEAVY, 1)
	var cost = a.study_cost(art)
	h.words(
		"精研 %d / 5    ·    心得 %d" % [a.training[art], a.insight],
		b.left,
		b.top + 641,
		19,
		h.WHITE,
		h.BRUSH,
		-1
	)
	if cost and g.unlocked(art):
		h.button(
			"study",
			"精研  ·  %d 心得" % cost,
			Rect2(b.right - 195, b.top + 618, 195, 41),
			a.insight >= cost,
			"",
			17
		)
	h.words(
		"每阶调息缩短 3.7%" if art == 4 else "每阶伤害 +5.7%" if not art else "每阶伤害 +5.7%  ·  调息缩短 1.3%",
		b.left,
		b.top + 683,
		16,
		h.DIM,
		h.TEXT,
		-1
	)
	h.words(
		"切换招式保留精研。挂机也会使用已选招式。" if not storm or a.style != 2 else "当前挂机只用剑诀，雷诀仍可手动施放。",
		b.left,
		b.top + 722,
		16,
		h.JADE,
		h.TEXT,
		-1
	)
	h.words("斩妖和挑战首领可获心得", b.left, b.top + 764, 16, h.DIM, h.TEXT, -1)
	h.button(
		"master",
		"真传  ·  " + Atlas.name_of(Arts.TUTORS[art]),
		Rect2(b.right - 215, b.top + 741, 215, 43),
		false,
		"",
		17
	)


func partners(b):
	var h = b.h
	var g = b.g
	var a = g.arts
	for group in 2:
		var relic = group == 1
		var y = b.top + 254 + 227 * group
		var active = a.focus if relic else a.pet
		h.words("法宝  ·  祭炼" if relic else "灵宠  ·  随行", b.left, y, 21, h.GOLD, h.BRUSH, -1)
		h.button(
			"focus0" if relic else "pet0",
			"收起法宝" if relic else "收回灵宠",
			Rect2(b.right - 134, y - 18, 134, 36),
			false,
			"",
			16
		)
		for i in range(1, 4):
			var uid = ("focus" if relic else "pet") + str(i)
			var line = y + 55 + (i - 1) * 55
			var area = Arts.SANCTUMS[i] if relic else Arts.KEYS[i]
			var open = g.journal.wins[area] > 0
			var c = h.GOLD if active == i else h.JADE if open else h.DIM
			var box = Rect2(b.left, line - 23, b.WIDTH, 46)
			var hot = h.zone(uid, box)
			h.slot(
				box,
				Color("#1a4043") if hot or active == i else Color("#0b242d"),
				Color(c, .711 if active == i else .219)
			)
			h.diamond(b.left + 18, line, 4.1, c)
			h.words(
				Arts.RELICS[i] + " +" + str(a.mastery[i - 1]) if relic else Arts.PETS[i],
				b.left + 35,
				line,
				18,
				c,
				h.BRUSH,
				-1
			)
			h.words(
				Arts.EFFECTS[i] if relic else Arts.TALENTS[i], b.left + 168, line, 16, h.WHITE, h.TEXT, -1
			)
			var info = "平定" + Atlas.name_of(area) if not open else "已启用" if active == i else "启用"
			h.words(info, b.right - 15, line, 16, c, h.HEAVY, 1)
	var cost = a.focus_cost()
	h.words("妖丹   " + str(a.cores), b.left, b.top + 718, 19, h.JADE, h.HEAVY, -1)
	if cost:
		h.button(
			"enhance",
			"炼器   ·   %d 妖丹" % cost,
			Rect2(b.right - 213, b.top + 695, 213, 43),
			a.cores >= cost,
			"",
			17
		)
	elif a.focus:
		h.words("法宝已圆满", b.right, b.top + 718, 17, h.GOLD, h.BRUSH, 1)
	h.words("首领和稀有妖灵会掉落妖丹。可同时带一只灵宠、一件法宝。", b.left, b.top + 771, 16, h.DIM, h.TEXT, -1)


func pills(b):
	var h = b.h
	var a = b.g.arts
	h.words("灵草   " + str(a.herbs), b.left, b.top + 258, 19, h.JADE, h.HEAVY, -1)
	h.words("七地药材通用", b.right, b.top + 258, 16, h.DIM, h.TEXT, 1)
	for i in 3:
		var y = b.top + 354 + i * 144
		h.slot(Rect2(b.left, y - 62, b.WIDTH, 126), Color("#0c272f"), Color(h.GOLD, .41))
		h.medallion(Vector2(b.left + 50, y), 28, h.ARTS, [8, 3, 10][i])
		h.words(Arts.RECIPES[i], b.left + 99, y - 26, 21, h.GOLD, h.BRUSH, -1)
		h.words("持有 " + str(a.pills[i]), b.left + 223, y - 25, 16, h.JADE, h.HEAVY, -1)
		h.words(Arts.RECIPE_TEXT[i], b.left + 99, y + 13, 16, h.WHITE, h.TEXT, -1)
		h.button(
			"brew" + str(i),
			"炼制  ·  %d 灵草" % Arts.COSTS[i],
			Rect2(b.right - 181, y - 47, 161, 41),
			a.herbs >= Arts.COSTS[i],
			"",
			16
		)
		if i and a.pills[i] and not a.meals[i - 1]:
			h.button("drink" + str(i), "服用", Rect2(b.right - 181, y + 6, 161, 38), false, "", 16)
		else:
			var effect = "自动服用" if not i else "药效剩余 %d 斩" % a.meals[i - 1] if a.meals[i - 1] else "暂未炼制"
			h.words(effect, b.right - 101, y + 26, 16, h.JADE if not i or a.meals[i - 1] else h.DIM)
	h.words("野外每七斩可获灵草。精英和稀有妖灵也会掉落灵草。", b.left, b.top + 759, 16, h.DIM, h.TEXT, -1)
