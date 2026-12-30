extends RefCounted
const Book = preload("res://scripts/libretto.gd")
const Atlas = preload("res://scripts/atlas.gd")
const Story = preload("res://scripts/story.gd")
const TOPICS = ["下一步", "雷诀与战斗", "时装与染色", "野外寻踪", "装备搭配", "通关以后"]
const PAGES = ["序", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十", "十一", "十二", "十三", "十四", "终"]
const GIFTS = ["灯火如昨", "隔水新家", "人间照夜"]
const UMBER = Color("321b29")
const CHERRY = Color("ea6d53")


static func gate(g, n: int) -> String:
	if not g.journal.cleared():
		return "集齐十四枚人间印    已得 %d / 14" % g.journal.total(false)
	if g.realm < 4 or g.level < 78:
		return "达到化神境界和 78 级"
	if g.story.highest() < n:
		return "先通过第 %d 层「%s」" % [n, Story.RANKS[n - 1]]
	return ""


static func lock(g, p: int) -> String:
	if g.story.access(g, p):
		return ""
	if p < 15:
		return "击败%s的首领后开启" % Atlas.name_of(Book.place(p))
	if p == 15:
		return "集齐十四枚人间印后开启"
	if g.story.victories[0] == 0:
		return "先通过归灯试炼第一层"
	return "完成七处野外奇遇，在第三、八、十二章写下心愿"


static func homeward(g) -> Array:
	var s = g.story
	if not s.victories[0]:
		return ["龙门已开，取回花灯", "进入归灯试炼，首胜后可以选择两条归路。", "选好想刷的套装，再决定手动试剑或挂机。", "trial", "前往终战"]
	var next = s.pending_ending(g)
	if next >= 0:
		return [
			"归途    ·    " + Book.TITLES[next], Book.BLURBS[next], "读完可领时装。三种结局都可以在同一卷内收集。", "ending", "选择结局"
		]
	var p = s.unfinished_wish()
	if p >= 0:
		return [
			"未写的心愿    ·    " + Book.TITLES[p],
			"重回第" + PAGES[p] + "章，选一个回答交给旧河。",
			"任一答案都计入隐藏篇。选好后回看时可以重温。",
			"wish",
			"去写心愿"
		]
	if not s.known(18):
		for z in Atlas.FIELDS:
			if g.wild.choices[z] == 0:
				return [
					"旧友来信    ·    " + Atlas.name_of(z),
					"前往" + Atlas.name_of(z) + "，按 Y 寻找「" + Atlas.Country.name_of(z, 4) + "」。",
					"追完三次灯火后，按 Y 选择回答。集齐七处开启隐藏篇。",
					"explore",
					"去寻旧友"
				]
	if s.highest() < Story.RUNS:
		return [
			"归灯试炼    ·    " + Story.RANKS[s.highest()],
			"下一层建议 " + str(Story.RECOMMENDED[s.highest()]) + " 级。可以先回低层收集红装。",
			"图鉴许愿部位，试炼选择相同套系，就能定向补齐。",
			"trial",
			"继续挑战"
		]
	if g.fashion.collected() < g.fashion.NAMES.size():
		return [
			"人间卷终    ·    霓裳", "归途与归灯七试均已完成。记得去衣橱领取时装。", "按 T 全屏试穿，空格定格，Z 与 X 比较同一姿势。", "fashion", "打开衣橱"
		]
	return ["人间卷终    ·    山海长游", "去收集各地的装备，或再刷七试，挑战通关纪录。", "85 级后，地图还可以切换天劫，挑战另一套十四印。", "trial", "挑战纪录"]


static func guidance(g, i: int) -> Array:
	var route = Atlas.next_stop(g)
	var name0 = Atlas.ROUTES[route]
	match i:
		0:
			if g.journal.cleared() and g.realm >= 4:
				return homeward(g)
			if g.ready():
				return [
					"境界已满，前往突破",
					"已完成「" + g.DUTIES[g.realm] + "」，打开境界页确认突破。",
					"突破可换上新衣、学新招。时装可随时脱下。",
					"realm",
					"查看突破"
				]
			if g.realm >= 4 and g.realm < 8 and g.ascent.allowed(g, g.realm - 4):
				return [
					"问心试剑    ·    " + g.REALMS[g.realm + 1],
					"历练已完成，可在境界页挑战对应剑影。",
					"亲自试剑或按 U 自动试剑，首胜必得仙品。",
					"realm",
					"前往试剑"
				]
			if g.realm < 4:
				var r = g.realm
				var level = g.LEVELS[r + 1]
				var note = "升至 %d 级，击败%s首领。" % [level, Atlas.name_of(r)]
				if r in [1, 2]:
					note = "斩妖 %d / %d，击败首领，升至 %d 级。" % [g.quest_count, g.TARGETS[r], level]
				if route in [5, 6, 7]:
					note = "传送至标记附近，靠近后自动记录历练。"
				return [
					g.DUTIES[r] + "   ·   " + name0, note, "按 U 可自动追击、放招、收装备。按 K 看任务。", "route", "打开推荐地图"
				]
			return [
				"人间印   %d / 14   ·   %s" % [g.journal.total(false), name0],
				"每个战区的首领首次被击败，都会留下一枚印。",
				"先在已开放的地图升级，再挑战推荐战区。",
				"route",
				"打开推荐地图"
			]
		1:
			return ["引雷，再引爆", "按 4 在目标身上叠雷印，按 5 引爆并连锁。", "空格闪避红圈。首领破防后打 8，长按 J 连击。", "arts", "查看修行"]
		2:
			return ["云裳八式   ·   不影响战力", "按 9 试衣，先选主色、辅色、绣线和发饰。", "回车穿上。已拥有的衣服可反复染色。", "fashion", "去试衣"]
		3:
			return ["七处野外   ·   探洞与奇遇", "先去翠竹谷，按 Y 选定营地、洞窟或首领。", "找齐线索后别忘了选答，点亮奇遇才能收信。", "explore", "去寻踪"]
		4:
			return ["凑齐同系，选定掉落", "按 I 选择套系和部位许愿，按 B 试穿或锁定装备。", "雷纹能改变雷诀。装备会随挂机自动择优。", "shelf", "查看图鉴"]
	return ["归灯七层   ·   天劫十四印", "归灯每层首胜及累计每三胜，必得一件红装。", "到 85 级，集齐十四印，按 M 可单独切换天劫。", "trial", "选层与奖励"]


static func card(h, id: String, r: Rect2, active: bool, available = true) -> Color:
	var hot = h.zone(id, r)
	var fill = Color("1f5055") if active else Color("17333b") if available else Color("14272d")
	h.slot(
		r,
		fill.lightened(.082 if hot else .0),
		h.GOLD if active or hot else Color(h.JADE, .211 if available else .093),
		6.
	)
	if active:
		h.slot(r.grow(-3.7), Color.TRANSPARENT, Color(h.GOLD, .41), 3.)
	return h.GOLD if active else h.WHITE if available else Color("9aa9ae")


static func menu(h, f):
	var g = h.g
	var x = h.width - 696.
	var y = h.cy - 404.
	var c = x + 310.
	h.gradient(Rect2(x - 318, 0, h.width - x + 318, h.height), Color("03151900"), Color("030f16ef"))
	h.gradient(Rect2(0, h.height - 248, x, 248), Color("080b1500"), Color("060e16cb"), true)
	h.slot(Rect2(x - 29, y - 9, 678, 822), Color("061b22f4"), Color(h.GOLD, .674), 13.)
	h.slot(Rect2(x - 23, y - 3, 666, 810), Color.TRANSPARENT, Color(h.GOLD, .219), 9.)
	h.words("人 间 归 灯", x + 4, y + 45, 33, h.GOLD, h.BRUSH, -1)
	h.words("照水镇纪事  ·  十四印", x + 214, y + 51, 17, h.DIM, h.TEXT, -1)
	h.shortcut("back", "返回", "Esc", x + 493, y + 45, 127)
	for i in 4:
		h.button("book" + str(i), f.TABS[i], Rect2(x + 158 * i, y + 89, 146, 49), f.tab == i, "", 21)
	h.studs(c, y + 161, 309, 38)
	h.diamond(c, y + 161, 5.2, h.GOLD)
	match f.tab:
		0:
			contents(h, f, x, y)
		1:
			trial(h, f, x, y)
		2:
			epilogue(h, f, x, y)
		3:
			guide(h, f, x, y)
	if f.hold > .0:
		h.slot(Rect2(x, y + 747, 620, 43), Color("143238"), Color(h.JADE, .381), 7.)
		h.words(f.toast, c, y + 768, 17, h.JADE, h.HEAVY)
	else:
		h.words(
			[
				"方向键选章     Tab 切页     首读每章得 2 心得",
				"左右选层     上下换套装     Tab 切页",
				"三个结局都可回看     选择不会覆盖旧结局",
				"Tab 切页     按 / 关闭     Esc 返回"
			][f.tab],
			c,
			y + 768,
			16,
			h.DIM,
			h.TEXT
		)
	var mid = x * .5
	var title = ["上元灯市", "夺灯人  ·  无名", "两盏归灯", "云行舟"][f.tab]
	var label = ["云行舟    ·    照水镇", "龙渊禁地    ·    归灯试炼", "照水镇    ·    归路", "离线单人    ·    人间界"][f.tab]
	h.studs(mid, h.height - 117, 215, 128)
	h.words(title, mid, h.height - 117, 30, h.GOLD, h.BRUSH)
	h.words(label, mid, h.height - 74, 17, h.WHITE, h.TEXT)


static func contents(h, f, x, y):
	var g = h.g
	var s = g.story
	var completed = 0
	var total = 0
	for p in 16:
		var available = s.access(g, p)
		var read = s.known(p)
		total += int(available)
		completed += int(read)
		var dx = x + 158 * (p % 4)
		var dy = y + 223 + 86 * (p / 4)
		var tint = card(h, "turn" + str(p), Rect2(dx, dy, 146, 76), f.page == p, available)
		h.words(
			PAGES[p] + "  ·  " + ("已读" if read else "未读" if available else "未至"),
			dx + 73,
			dy + 20,
			14,
			h.JADE if available else h.DIM,
			h.TEXT
		)
		h.words(Book.TITLES[p], dx + 73, dy + 50, 20, tint, h.BRUSH)
		if available and not read:
			h.diamond(dx + 132, dy + 13, 3.1, h.ROSE)
		if read and s.decision(p) >= 0:
			h.diamond(dx + 132, dy + 13, 3.7, h.JADE)
	h.words("阅卷   %d / %d" % ([completed, total]), x + 2, y + 193, 18, h.WHITE, h.HEAVY, -1)
	h.words("人间印   %d / 14" % g.journal.total(false), x + 619, y + 193, 18, h.GOLD, h.HEAVY, 1)
	var p = f.page
	var ok = s.access(g, p)
	var label = Atlas.name_of(Book.place(p))
	var tag = lock(g, p)
	if ok:
		tag = "初读可得 2 心得" if not s.known(p) else "已读  ·  可回看"
		if s.decision(p) >= 0:
			tag = "写下心愿" if not s.known(p) else "心愿  ·  " + Book.CHOICES[p][s.vows[s.decision(p)] - 1]
	h.words(label, x, y + 590, 24, h.GOLD, h.BRUSH, -1)
	h.words(tag, x + 619, y + 590, 17, h.JADE if ok else h.ROSE, h.TEXT, 1)
	h.words(Book.BLURBS[p], x, y + 632, 19, h.WHITE, h.TEXT, -1)
	h.button("travel", "去突破" if g.ready() else "推荐地图", Rect2(x, y + 670, 149, 59), false, "", 19)
	h.button("next_read", "接着读", Rect2(x + 161, y + 670, 161, 59), false, "", 19)
	h.button(
		"recite",
		("回看" if s.known(p) else "阅读") + "本章" if ok else "尚未开启",
		Rect2(x + 334, y + 670, 286, 59),
		ok,
		"Enter",
		20
	)


static func trial(h, f, x, y):
	var g = h.g
	var s = g.story
	var stage = f.stage
	var family = s.prize
	var wins = s.victories[stage]
	var allow = s.allowed(g, stage)
	h.words("归灯七试", x, y + 199, 23, h.GOLD, h.BRUSH, -1)
	h.words("已通  %d / 7 层" % s.highest(), x + 619, y + 199, 18, h.DIM, h.TEXT, 1)
	for i in Story.RUNS:
		var dx = x + 90 * i
		var tint = card(h, "grade" + str(i), Rect2(dx, y + 229, 80, 88), i == stage, s.allowed(g, i))
		h.words(str(i + 1) + " 层", dx + 40, y + 254, 15, h.JADE if s.best[i] else h.DIM, h.TEXT)
		h.words(Story.RANKS[i], dx + 40, y + 289, 21, tint, h.BRUSH)
		if s.best[i]:
			h.diamond(dx + 68, y + 242, 3.7, h.JADE)
	var course = "建议 %d 级    ·    限时 120 秒" % Story.RECOMMENDED[stage]
	h.words(course, x + 2, y + 348, 18, h.WHITE, h.HEAVY, -1)
	h.words(
		"最快 %.1f 秒     %d 胜" % [s.best[stage] * .1, wins] if wins else "尚未通关",
		x + 618,
		y + 348,
		18,
		h.JADE,
		h.TEXT,
		1
	)
	h.stroke(x, y + 377, x + 620, y + 377, Color(h.GOLD, .361))
	h.words("出现灯锁时先破锁。首领破防后，按 8 引雷追击。", x + 1, y + 408, 19, h.WHITE, h.TEXT, -1)
	h.words("定向奖励", x + 2, y + 466, 20, h.GOLD, h.BRUSH, -1)
	h.button("previous", "←", Rect2(x + 114, y + 445, 51, 43), false, "", 21)
	h.words(g.Treasures.SCHOOLS[family] + "套", x + 250, y + 466, 24, h.GOLD, h.BRUSH)
	h.button("other", "→", Rect2(x + 335, y + 445, 51, 43), false, "", 21)
	var part = g.journal.wish
	h.words(
		"已许愿  ·  " + f.PARTS[part % 4] if part >= 0 and part / 4 == family else "随机部位",
		x + 617,
		y + 466,
		17,
		h.JADE,
		h.HEAVY,
		1
	)
	var prize = "必出红装" if not wins or wins % 3 == 2 else "橙装或红装"
	var silk = 6 + stage if wins == 0 else 1 + stage / 3
	h.words(
		(
			"下一胜  "
			+ prize
			+ "   ·   锦缎 +%d   ·   印记、灵砂各 +%d" % [silk, 3 + stage]
			+ ("   ·   基础经验 +%d" % g.rite.base_experience(g, stage) if g.level < 99 else "")
		),
		x + 1,
		y + 522,
		19,
		h.GRADES[4] if wins % 3 == 2 or not wins else h.GOLD,
		h.TEXT,
		-1
	)
	h.words("首胜双倍经验。首胜和每三胜保底红装。按 I 许愿同系部位。", x + 1, y + 561, 17, h.DIM, h.TEXT, -1)
	h.words(
		"首层开启结局，第七层解锁「星河长明」" if allow else gate(g, stage),
		x + 1,
		y + 614,
		18,
		h.JADE if allow else h.ROSE,
		h.HEAVY,
		-1
	)
	h.button("oath", "战前剧情", Rect2(x, y + 670, 154, 59), false, "", 18)
	h.button("continue", "自动连战", Rect2(x + 166, y + 670, 197, 59), false, "U", 19)
	h.button("face", "亲自挑战" if allow else "未开启", Rect2(x + 375, y + 670, 245, 59), allow, "Enter", 20)


static func epilogue(h, f, x, y):
	var g = h.g
	var s = g.story
	h.words("归途三卷", x, y + 199, 23, h.GOLD, h.BRUSH, -1)
	h.words("已读  %d / 3" % s.endings(), x + 618, y + 199, 18, h.DIM, h.TEXT, 1)
	for i in 3:
		var p = 16 + i
		var dy = y + 228 + i * 109
		var ready = s.access(g, p)
		var tint = card(h, "turn" + str(p), Rect2(x, dy, 620, 98), f.page == p, ready)
		h.diamond(x + 26, dy + 29, 5., h.ROSE if not s.known(p) and ready else tint)
		h.words(Book.TITLES[p], x + 45, dy + 29, 22, tint, h.BRUSH, -1)
		h.words(
			"已读" if s.known(p) else "可选" if ready else "隐藏结局" if i == 2 else "未解锁",
			x + 594,
			dy + 28,
			17,
			h.JADE if ready else h.DIM,
			h.HEAVY,
			1
		)
		h.words(Book.BLURBS[p], x + 23, dy + 68, 18, h.WHITE if ready else h.DIM, h.TEXT, -1)
	var wishes = 3 - s.vows.count(0)
	h.words(
		"野外奇遇   %d / 7      心愿   %d / 3" % [g.wild.total(Atlas.Country.TALE), wishes],
		x,
		y + 578,
		18,
		h.GOLD,
		h.HEAVY,
		-1
	)
	h.words("任一结局可领「灯市同游」", x + 620, y + 578, 17, h.DIM, h.TEXT, 1)
	var ok = s.access(g, f.page)
	h.words(
		("隐藏结局可领「星河长明」" if f.page == 18 else "读完后可另选归途，保留所有奖励") if ok else lock(g, f.page),
		x,
		y + 624,
		18,
		h.JADE if ok else h.ROSE,
		h.TEXT,
		-1
	)
	h.button("gift", "时装", Rect2(x, y + 670, 136, 59), false, "9", 18)
	h.button("challenge_tab", "去试炼", Rect2(x + 148, y + 670, 163, 59), false, "", 19)
	h.button(
		"recite",
		("回看" if s.known(f.page) else "选择") + "结局" if ok else "尚未开启",
		Rect2(x + 323, y + 670, 297, 59),
		ok,
		"Enter",
		20
	)


static func guide(h, f, x, y):
	var g = h.g
	var info = guidance(g, f.advice)
	for i in TOPICS.size():
		var a = x + 211 * (i % 3)
		var b = y + 192 + 63 * (i / 3)
		var tint = card(h, "advice" + str(i), Rect2(a, b, 198, 52), i == f.advice)
		h.words(TOPICS[i], a + 99, b + 26, 19, tint, h.BRUSH)
	h.words(info[0], x + 1, y + 352, 25, h.GOLD, h.BRUSH, -1)
	h.words(info[1], x + 1, y + 401, 19, h.WHITE, h.TEXT, -1)
	h.words(info[2], x + 1, y + 440, 19, h.WHITE, h.TEXT, -1)
	h.stroke(x, y + 476, x + 620, y + 476, Color(h.GOLD, .371))
	var hints = [
		"WASD 移动     拖动转向     滚轮或 - 拉远     0 复位",
		"U 挂机     J 普攻     4 引雷     5 雷链     空格闪避",
		"M 地图     Y 寻踪     B 装备     K 境界     N 修行     T 赏鉴"
	]
	for j in 3:
		h.words(hints[j], x + 1, y + 517 + 39 * j, 18, h.DIM, h.TEXT, -1)
	h.button("travel", "任务与地图", Rect2(x, y + 670, 205, 59), false, "", 20)
	h.button("follow", info[4], Rect2(x + 217, y + 670, 403, 59), true, "Enter", 20)


static func credits(h, f):
	var g = h.g
	var y = h.height - 192.
	var x = h.cx
	h.gradient(Rect2(0, 0, h.width, 145), Color("04101bc4"), Color("04101b00"), true)
	h.gradient(Rect2(0, y - 126, h.width, 318), Color("050f1800"), Color("03111aff"), true)
	h.words("H 隐藏界面", h.width - 43, 53, 16, h.WHITE, h.TEXT, 1)
	h.words("问 剑    ·    人 间 卷    终", x, 59, 25, h.GOLD, h.BRUSH)
	h.studs(x, 59, 247, 157)
	h.words(Book.TITLES[f.coda], x, y, 41, h.GOLD, h.BRUSH)
	h.studs(x, y, 246, 116)
	var tally = "%s   %d 级       斩妖   %d       人间印   %d / 14       奇遇   %d / 7       归途   %d / 3"
	h.words(
		(
			tally
			% [
				g.REALMS[g.realm],
				g.level,
				g.kills,
				g.journal.total(false),
				g.wild.total(Atlas.Country.TALE),
				g.story.endings()
			]
		),
		x,
		y + 57,
		19,
		h.WHITE,
		h.HEAVY
	)
	var gift = "星河长明" if f.coda == 18 else "灯市同游"
	h.button("back", "返回", Rect2(x - 423, y + 99, 145, 55), false, "Esc", 18)
	h.button("challenge_tab", "终战七重", Rect2(x - 262, y + 99, 176, 55), false, "Tab", 18)
	h.button("book2", "回看归途", Rect2(x - 70, y + 99, 199, 55), false, "Enter", 18)
	h.button("gift", "试穿「" + gift + "」", Rect2(x + 145, y + 99, 278, 55), true, "9", 19)


static func stage(h, f):
	var r = f.current()
	var cy = h.height - 149.
	var end = f.line == f.scene.size() - 1
	h.gradient(Rect2(0, 0, h.width, 151), Color("020b16eb"), Color("071b2000"), true)
	h.gradient(Rect2(0, h.height - 271, h.width, 271), Color("02121b00"), Color("020c13fa"), true)
	h.draw_rect(Rect2(0, 0, h.width, 23), Color("03080d"))
	h.draw_rect(Rect2(0, h.height - 22, h.width, 22), Color("03080d"))
	h.shortcut("back", "书卷", "Esc", 42, 61, 133)
	h.words(Book.TITLES[f.page], 204, 61, 22, h.GOLD, h.BRUSH, -1)
	var at = r[3] if r.size() > 3 else Book.place(f.page)
	h.words(Atlas.name_of(at), h.cx, 58, 24, h.WHITE, h.BRUSH)
	h.studs(h.cx, 58, 167, 79)
	h.words("H 隐藏界面", h.width - 43, 60, 16, h.DIM, h.TEXT, 1)
	h.words("%02d  /  %02d" % [f.line + 1, f.scene.size()], h.width - 190, 60, 17, h.WHITE, h.HEAVY, 1)
	var who = Book.NAMES[r[0]]
	h.studs(h.cx, cy - 35, 218, who.length() * 14 + 29)
	h.words(who, h.cx, cy - 35, 24, h.GOLD, h.BRUSH)
	h.words(r[1], h.cx, cy + 13, 26, h.WHITE, h.TEXT)
	if f.choosing():
		for j in 2:
			h.button(
				"vow" + str(j + 1),
				Book.CHOICES[f.page][j],
				Rect2(h.cx - 313 + 324 * j, cy + 61, 302, 48),
				false,
				str(j + 1),
				20
			)
		h.words("选择会保留在本机存档", h.cx + 340, cy + 84, 15, h.DIM, h.TEXT, -1)
	else:
		h.button("rewind", "上一句", Rect2(42, cy + 62, 144, 45), false, "←", 17)
		h.button(
			"auto_text", "停止连读" if f.automatic else "自动连读", Rect2(200, cy + 62, 201, 45), false, "Space", 17
		)
		h.button(
			"advance", "读完" if end else "下一句", Rect2(h.width - 265, cy + 59, 224, 50), true, "Enter", 19
		)
		if f.automatic:
			var t = clampf(f.timer / f.duration(), .0, 1.)
			h.stroke(h.cx - 103, cy + 86, h.cx + 103, cy + 86, Color(h.GOLD, .281), 2.)
			h.stroke(h.cx - 103, cy + 86, h.cx - 103 + 206 * t, cy + 86, h.JADE, 2.)
