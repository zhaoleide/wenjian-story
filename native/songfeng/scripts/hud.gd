extends Control
## The whole overlay uses the same logical canvas as pointer hit testing.
const TEXT = preload("res://fonts/Mist.otf")
const HEAVY = preload("res://fonts/Bronze.otf")
const BRUSH = preload("res://fonts/Pine.otf")
const FACE = preload("res://art/jianxian.webp")
const ARTS = preload("res://art/arts.webp")
const LINEAGE = preload("res://art/Lineage.png")
const STORM_ARTS = preload("res://art/StormArts.png")
const CHARGE = Color("#8fdefe")
const LOOT = preload("res://art/Portraits.webp")
const LOGO = preload("res://art/logo.webp")
const Atlas = preload("res://scripts/atlas.gd")
var starboard = preload("res://scripts/starboard.gd").new()
var schools = preload("res://scripts/schools.gd").new()
var folio = preload("res://scripts/folio.gd").new()
var survey = preload("res://scripts/survey.gd").new()
var voyage = preload("res://scripts/sky_chart.gd").new()
var travel = preload("res://scripts/travel_ui.gd").new()
const TRIAL = preload("res://scripts/trial.gd")
const WHITE = Color("#fff8e7")
const DIM = Color("#c8d4ce")
const GOLD = Color("#f4cc87")
const FAWN = Color("#b78a51")
const JADE = Color("#8df3db")
const MINT = Color("#1dc5af")
const ROSE = Color("#ff9472")
const STROKE = Color("#06171c")
const VOID = Color("#07161c")
const FILL = Color("#09272d")
const GRADES = [Color("#78e7ad"), Color("#82cfff"), Color("#dca4ff"), Color("#ffca64"), Color("#ff696a")]
const KEY_NAMES = ["J", "Q", "E", "R", "Space", "Z", "X", "V", "G", "4", "5", "6", "7", "8"]
const ACTIONS = [
	"strike",
	"lance",
	"spin",
	"sky",
	"dodge",
	"lotus",
	"phoenix",
	"frost",
	"celestial",
	"bolt",
	"relay",
	"flash",
	"prison",
	"judgment"
]
const POSES = [
	"静候",
	"疾行",
	"引剑",
	"横扫",
	"破空",
	"守势",
	"御风",
	"流云·起",
	"流云·承",
	"流云·落",
	"踏风",
	"丹凤燎原",
	"霜月凝",
	"万剑归宗",
	"引雷诀",
	"奔雷链",
	"掣电闪",
	"八方雷狱",
	"九霄天罚"
]
const QUALITY = ["流畅", "均衡", "精细"]
var app
var g
var logo: TextureRect
var cursor = Vector2.ZERO
var width = 1440.
var height = 900.
var cx = 720.
var cy = 450.
var zones = []
var dt_acc = 0.
var time = 0.
var zoom_age = .0
var can_rise = false
var alert = ""
var alert_age = 0.
var alert_len = 0.
var announcement = ""
var subheading = ""
var banner_age = 0.
var banner_span = 0.
var last_crest = 0.
var damage = 0.
var pending = []
var glyphs = []
var scores = preload("res://scripts/scores.gd").new()
const LINK_TIME = 1.93
var streak = 0
var last_contact = -10.
var thunder_combo = false
var loot_lines = []
var awards = []
var milestone = false
var pointer = false
var current_zone = ""
var total_start = 0
var equip_new = false
var metrics = false
var performance_clock = 0
var frame_count = 0
var frame_fps = .0
var frame_time = .0
var book = preload("res://scripts/collection.gd").new()


func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	g = app.game
	logo = TextureRect.new()
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var gold_brush = ShaderMaterial.new()
	gold_brush.shader = preload("res://shaders/lettering.gdshader")
	logo.material = gold_brush
	add_child(logo)
	queue_redraw()


func tick(dt: float):
	time += dt
	zoom_age = maxf(0., zoom_age - dt)
	if metrics:
		# Physics clamps large steps. Use wall time for an honest frame average.
		var now = Time.get_ticks_usec()
		if performance_clock == 0:
			performance_clock = now
		else:
			frame_count += 1
			if now - performance_clock >= 570000:
				frame_time = (now - performance_clock) * .001 / frame_count
				frame_fps = 1000. / maxf(.001, frame_time)
				frame_count = 0
				performance_clock = now
	else:
		frame_count = 0
		performance_clock = 0
		frame_time = 0.
	if app.mode == "gear":
		book.tick(dt)
	if app.mode == "play":
		if g.clock - last_contact > LINK_TIME or g.revive > .0 or g.result:
			streak = 0
		var ready_now = g.ready()
		if ready_now and not can_rise:
			announce(
				g.REALMS[g.realm + 1] + "可突破",
				"按 K 习得" + g.learned(g.realm + 1) + "，换上「" + g.ROBES[g.realm + 1] + "」",
				3.281
			)
			app.song.play("jade", .338, 1.312)
		can_rise = ready_now
		alert_age = maxf(0., alert_age - dt)
		banner_age = maxf(0., banner_age - dt)
		if banner_age <= .0:
			milestone = false
		damage = maxf(0., damage - dt * 2.99)
		if banner_age <= 0. and not pending.is_empty():
			var next = pending.pop_front()
			announce(next[0], next[1], next[2])
		for list in [glyphs, loot_lines, awards]:
			for i in range(list.size() - 1, -1, -1):
				var record = list[i]
				record.t += dt
				if record.t > record.span:
					list.remove_at(i)
	var active = action_at(cursor)
	if app.hidden:
		active = ""
	if current_zone != active:
		current_zone = active
		Input.set_default_cursor_shape(
			Input.CURSOR_POINTING_HAND if active and active != "block" else Input.CURSOR_ARROW
		)
	queue_redraw()


func begin():
	reset()
	total_start = g.kills
	if g.auto_hunt:
		notice("自动修行已开启", 1.693)
	if g.duel.active():
		notice("问心试剑   ·   击破架势可打断蓄力", 2.06)
	elif g.incursion.active():
		notice("星灾挑战    ·    按 F5 更换关卡", 1.83)
	elif g.rite.active():
		announce(g.rite.title(), "破除两道灯阵，在两分钟内击败夺灯人", 2.615, true)
	elif g.zone == 12:
		announce(
			"沉雷地宫  ·  " + g.vault.TITLES[0], "限时 %d 秒    ·    引爆三枚雷印可令雷龙反击" % g.time_limit(), 2.83, true
		)
	elif g.dungeon():
		announce(
			Atlas.name_of(g.zone),
			"%d 秒内击退两波妖灵与%s" % [g.time_limit(), g.title(2).get_slice(" ", 2)],
			2.6,
			true
		)


func reset():
	streak = 0
	last_contact = -10.
	zoom_age = .0
	alert_age = 0.
	banner_age = 0.
	pending.clear()
	glyphs.clear()
	loot_lines.clear()
	awards.clear()
	milestone = false
	zones.clear()
	damage = 0.
	equip_new = false


func promoted():
	# The fight (including banner time) was paused while the ceremony played.
	can_rise = false
	var label = g.REALMS[g.realm] + "可突破"
	if announcement == label:
		banner_age = .0
	pending = pending.filter(func(item): return item[0] != label)


func notice(title: String, duration = 2.):
	alert = title
	alert_age = duration
	alert_len = duration


func announce(label: String, extra: String, span: float, urgent = false):
	if milestone and banner_age > .25 and urgent:
		return
	if banner_age > .25 and not urgent:
		if pending.size() < 2:
			pending.append([label, extra, span])
		return
	if urgent:
		pending.clear()
	announcement = label
	subheading = extra
	banner_age = span
	banner_span = span


func damage_text(
	p: Vector2, y: float, label: String, color: Color, font_size: int, life: float, offset: float
):
	if glyphs.size() > 22:
		glyphs.pop_front()
	glyphs.append(
		{
			"t": 0.,
			"world": Atlas.world(g.zone, p, y + g.cloud.lift),
			"label": label,
			"tone": color,
			"size": font_size,
			"span": life,
			"offset": offset
		}
	)


func prize(label: String, tone: Color = JADE):
	awards.push_front({"label": label, "tone": tone, "t": .0, "span": 3.93})
	if awards.size() > 3:
		awards.pop_back()


func first_clear(e):
	var family = g.Treasures.SCHOOLS[Atlas.LOOT[e.zone]]
	prize("首通  %s印记 +%d   灵砂 +%d   灵玉 +%d" % [family, e.seals, e.dust, e.jade], GOLD)
	if Atlas.celestial(e.zone):
		voyage.news(self, e)
		return
	var name0 = Atlas.name_of(e.zone)
	var title = name0 + "首胜"
	var note = "人间印   %d / 14    ·    按 O 查看妖录" % g.journal.total(false)
	if e.ordeal:
		title = "天劫初胜"
		note = "%s    ·    天劫印  %d / 14" % [name0, g.journal.total(true)]
		if g.journal.total(true) == 14:
			title = "天劫圆满"
			note = "十四印齐聚，万家灯火尽归人间"
	elif e.zone == 14:
		title = "人间已平"
		note = "按回车进入归灯终战  ·  85 级可在地图开启天劫"
		prize("法宝   镇海珠    ·    真传   神霄一剑", JADE)
	else:
		var unlocks = PackedStringArray()
		var pet = g.Cultivation.KEYS.find(e.zone)
		var focus = g.Cultivation.SANCTUMS.find(e.zone)
		if pet > 0:
			unlocks.append("灵宠 " + g.Cultivation.PETS[pet])
		if focus > 0:
			unlocks.append("法宝 " + g.Cultivation.RELICS[focus])
		var volumes = PackedStringArray()
		for i in g.Cultivation.TUTORS.size():
			if g.Cultivation.TUTORS[i] == e.zone:
				volumes.append(g.Cultivation.NAMES[2][i])
		if volumes.size():
			unlocks.append("真传 " + "、".join(volumes))
		if unlocks.size():
			note = "按 N 修行    ·    " + "    ".join(unlocks)
	if not e.ordeal and e.zone != 14:
		note += "    ·    回车读新章"
	milestone = false
	announce(title, note, 4.6 if e.zone == 14 or g.journal.total(e.ordeal) == 14 else 3.89, true)
	milestone = true


func handle(e: Dictionary):
	match e.kind:
		"sky_letter", "sky_lock", "sky_miss", "sky_repel", "sky_camp", "sky_seal", "sky_repeat":
			voyage.news(self, e)
		"lampvisit":
			if e.silk:
				announce("照水巡灯   ·   %d / 16" % e.count, "锦缎 +%d    灵玉 +%d" % [e.silk, e.jade], 2.9, true)
			else:
				prize(g.wild.town.W.NAMES[e.place] + "   ·   灯火已点亮", JADE)
		"practiceend":
			announce(
				"演武场    ·    试剑结束",
				"%.1f 秒    伤害 %d    每秒 %d" % [e.seconds, e.damage, roundi(e.damage / maxf(.25, e.seconds))],
				3.43,
				true
			)
		"mirror_turn":
			prize("剑影变招   ·   " + g.duel.FORMS[e.index][1], g.Ascent.TONES[e.index])
		"innate":
			if e.restored > 0:
				damage_text(e.origin, 1.54, "红莲 +" + str(e.restored), JADE, 21, .619, -37.)
		"hit":
			if e.get("slot", 0) == g.mandate.SOURCE:
				damage_text(
					e.at,
					e.height + .954,
					"追雷 " + str(e.value),
					Color("#d5baff"),
					23,
					.642,
					-31. + e.beat * 28.
				)
				return
			if e.get("slot", 0) <= -8:
				var skill = -8 - e.slot
				damage_text(
					e.at,
					e.height + .937,
					str(e.value),
					g.Ascent.TONES[skill],
					25,
					.618,
					-31. + 22. * e.beat
				)
				return
			var school = -2 - e.get("slot", 0)
			if school >= 1 and school <= 4:
				damage_text(e.at, e.height + .77, str(e.value), g.Awakening.TONES[school], 26, .548, 28.)
				return
			var explode = e.get("discharge", false)
			if e.get("slot", -1) >= 0 and e.get("beat", 0) >= 0:
				streak = streak + 1 if g.clock - last_contact <= LINK_TIME else 1
				last_contact = g.clock
				thunder_combo = e.slot >= 9
			var electric = e.get("slot", -1) >= 9
			var lead = electric and e.get("principal", true) and e.get("beat", 0) >= 0
			var burst = explode and lead
			damage_text(
				e.at,
				e.height + .626,
				("雷爆 " if burst else "") + str(e.value),
				GOLD if e.critical else CHARGE if electric else WHITE,
				(
					(26 if explode or e.critical else 23)
					if electric and not lead
					else 42 if e.critical else 34 if burst else 29
				),
				.631,
				((e.id * 29 + g.hit_count * 19) % 92) - 46.
			)
			var n = glyphs.back()
			n.electric = electric
			n.lead = lead
			n.burst = burst
		"wound":
			damage = .656
			damage_text(e.at, 1.925, "-" + str(e.value), ROSE, 31, .57, -32.)
		"first":
			first_clear(e)
		"cache":
			var name0 = g.Treasures.SCHOOLS[Atlas.LOOT[e.zone]]
			announce(
				"寻得宝匣",
				"%s印记 +%d    ·    灵砂 +%d    ·    灵玉 +%d" % [name0, e.seals, e.dust, e.jade],
				3.1,
				true
			)
		"resource":
			var msg = g.Treasures.SCHOOLS[e.family] + "印记 +" + str(e.seals) if e.seals else ""
			if e.dust:
				msg += ("    " if msg else "") + "灵砂 +" + str(e.dust)
			prize(msg)
		"remedy":
			damage_text(e.at, 2.33, "回春丹 +" + str(e.restored), JADE, 23, 1.12, -48.)
		"partner":
			if e.restored:
				damage_text(e.at, 2.23, "衔枝 +" + str(e.restored), JADE, 22, .937, -41.)
		"reaction":
			damage_text(e.at, 1.82, "雷公印", GRADES[2], 19, .617, 43.)
		"rune":
			var name0 = g.Runes.NAMES[e.rune] + " · " + g.EQUIPMENT[e.rune]
			prize("雷纹   %s   %d 阶    B 随身" % [name0, e.grade], CHARGE)
			if e.grade == 1:
				notice(
					(
						"四纹共鸣    ·    雷神降临"
						if g.runes.lit == 15 and g.gear.min() > 0
						else "寻得雷纹    " + name0 + "    ·    B 查看"
					),
					2.73
				)
		"arrival":
			var title = g.wild.label(g.zone, e.place)
			notice(title + "    ·    " + ("肃清守卫" if e.place == 3 else "妖灵 %d 级" % g.tier()), 2.16)
		"light":
			var title = Atlas.Country.name_of(g.zone, 4)
			var tip = "按 Y 作答" if e.step == 3 else "按 Y 追踪下一盏灯"
			announce(title + "    %d / 3" % e.step, survey.line(g) + "    ·    " + tip, 3.86, true)
		"stone":
			var n = g.wild.book(g.zone).total()
			var more = "按 Y 可传送至此"
			if n == 3:
				more = Atlas.Country.name_of(g.zone, Atlas.Storm.TEMPLE) + "已开启"
			elif n == 6 and g.wild.book(g.zone).wins[0]:
				more = Atlas.Country.name_of(g.zone, Atlas.Storm.ALTAR) + "已开启"
			elif n == 12:
				more = "十二路石已齐"
			announce(
				Atlas.Country.name_of(g.zone, e.place) + "  ·  路石 %d / 12" % n,
				more + "   锦缎 +%d" % e.silk,
				3.13,
				true
			)
		"summit":
			var name0 = Atlas.Country.name_of(g.zone, e.place)
			var more = "锦缎 +%d   印记 +%d   灵玉 +%d" % [e.silk, e.seals, e.jade]
			if e.place == Atlas.Storm.TEMPLE and e.first and g.wild.book(g.zone).total() >= 6:
				more = Atlas.Country.name_of(g.zone, Atlas.Storm.ALTAR) + "已开启    ·    锦缎 +%d" % e.silk
			announce(name0 + ("  ·  首胜仙品" if e.first else "  ·  告捷"), more, 3.32, true)
		"tempest":
			var creature = Atlas.P.GUARDIANS[g.zone][2] if g.zone in Atlas.P.WILD else "噬雷蛟"
			notice(
				Atlas.Country.name_of(g.zone, Atlas.Storm.EYE) + "    ·    " + creature + "现身    按 Y 追踪",
				3.53
			)
		"wander":
			var bonus = "锦缎 +%d    印记 +%d    灵玉 +%d" % [e.silk, e.seals, e.jade]
			var name0 = Atlas.Country.name_of(g.zone, e.place)
			if e.place == 4:
				prize(bonus, GOLD)
				announce(name0, survey.line(g), 4.363, true)
			else:
				announce(name0 + ("已平" if e.place in [3, 5] else "开启"), bonus, 2.81, true)
		"bell":
			notice("钟声响起    ·    " + Atlas.Country.name_of(g.zone, 5) + "现身    按 Y 追踪", 3.48)
		"sunder", "interrupt":
			var blow = e.kind == "sunder"
			damage_text(
				e.at,
				e.height + 1.144,
				"破防" if blow else "打断",
				GOLD if blow else CHARGE,
				36 if blow else 26,
				.951,
				-38.
			)
		"sealwave":
			announce("封灯   ·   %d / 2" % e.phase, "打碎 %d 盏灯锁    ·    7 聚怪    5 引爆" % e.total, 2.67, true)
		"relight":
			announce("灯锁已解", "破防 2.55 秒    ·    按 8 追击", 1.774, true)
		"fury":
			notice(g.title(2).get_slice(" ", 0) + "震怒    留意地面预警", 2.04)
		"ward":
			damage_text(e.at, 2.173, "+" + str(e.restored), JADE, 29, .95, 0.)
		"absorb":
			damage_text(e.at, 2.191, "吸收 " + str(e.value), JADE, 20, .643, -26.)
		"evade":
			damage_text(e.at, 1.91, "闪避", JADE, 26, .526, 19.)
		"kill":
			if e.gain > 0:
				damage_text(e.at, 1.016, "阅历 +" + str(e.gain), JADE, 17, .807, 31.)
			else:
				damage_text(e.at, 1.016, "灵玉 +" + str(e.jade), GOLD, 17, .807, 31.)
		"spawn":
			if e.species == 4:
				notice("稀有妖灵现身    ·    " + g.title(4), 2.41)
			if e.species == 2 and not g.rite.active() and not g.isolated():
				announce(g.title(2).get_slice(" ", 0) + "现身", "留意脚下的赤色法阵", 1.681, true)
		"level":
			last_crest = g.level
			if not g.boss and not g.boss_ready and g.next_gate <= 0.:
				announce("等级提升", "云行舟   " + str(e.value) + " 级", 1.214)
			for index in g.Cultivation.DEGREES.size():
				if g.Cultivation.DEGREES[index] == e.value and g.unlocked(index):
					prize("新招   " + g.Cultivation.NAMES[1][index] + "    按 N 换招", GOLD)
			if e.value == 85 and g.journal.cleared():
				notice("天劫开启    按 M 选择难度", 3.397)
		"rotation":
			prize("野外星灾转移    ·    F5 查看", CHARGE)
		"sigil":
			var text = "%s星珏 ×%d" % [g.Hunts.SIGILS[e.index], e.amount]
			prize(text + "    %d 阶   ·   F5" % g.hunts.rank(e.index), g.Hunts.TONES[e.index])
		"descent":
			announce(g.Hunts.TITLES[e.index], g.incursion.CLUES[e.index], 1.746, true)
		"veil":
			notice("守阵    ·    " + g.incursion.SEALS[e.index], 1.832)
		"unseal":
			notice("阵破    ·    趁势追击", 1.28)
		"aura":
			if e.value > 0:
				damage_text(
					e.at,
					2.16,
					("潮盾" if e.index == 0 else "丹烬") + " +" + str(e.value),
					g.Hunts.TONES[e.index],
					24,
					1.17,
					-68.
				)
		"round":
			if g.zone == 0:
				notice("松风台  ·  第 " + str(g.stage) + " 层", 1.57)
			elif g.dungeon():
				notice(Atlas.name_of(g.zone) + "  ·  第 " + str(g.attempt) + " 次挑战", 1.57)
			else:
				notice(Atlas.name_of(g.zone) + "  ·  妖灵再现", 1.57)
		"break":
			if g.zone == 0:
				announce("破阵", "霜华已退   ·   第 " + str(e.stage) + " 层即将开启", 1.96, true)
			elif not g.dungeon() and not Atlas.celestial(g.zone):
				announce("平定" + Atlas.name_of(g.zone), "首领已退   ·   妖灵即将重生", 1.94, true)
		"discover":
			announce(
				"参悟问道碑" if e.index == 0 else "拾得" + Atlas.ROUTES[5 + e.index],
				"历练已记录    ·    灵玉 +35",
				2.5,
				true
			)
		"reinforce":
			if g.zone in Atlas.Isles.HALLS:
				announce(g.mandate.ROOMS[g.zone - 18][1], "第二关   ·   准备迎战", 1.978, true)
			elif g.zone == 12:
				announce(g.vault.TITLES[1], "4 或 7 挂印    ·    5、6 或 8 引爆", 2.31, true)
			else:
				announce("援军将至", "第二波妖灵来袭", 1.6, true)
		"resonate":
			if e.level == g.vault.FULL:
				notice("雷印已满    ·    雷龙将反击雷将", 1.871)
		"breath":
			notice("龙息将至    ·    移出红圈或按空格闪避", 1.884)
		"reversal":
			announce("引雷反击", "雷将破甲    ·    抓紧出招", 1.573, true)
		"verdict":
			if Atlas.celestial(g.zone):
				voyage.news(self, e)
				return
			var detail = "用时 %.1f 秒    ·    额外灵玉 +%d" % [e.used * .1, e.jade]
			if g.duel.active():
				if e.won:
					var award = "  ·  K 突破" + g.REALMS[g.realm + 1] if g.ready() else "  ·  K 选择剑影"
					announce("问心试剑   ·   胜", "%.1f 秒    灵玉 +%d" % [e.used * .1, e.jade] + award, 3.73, true)
				else:
					announce("试剑超时", "Y 重新挑战    ·    K 返回境界", 2.99, true)
				return
			if g.incursion.active():
				var idx = g.incursion.index
				var k = mini(idx, 3)
				if e.won:
					var medal = "首通" if g.incursion.first else "新纪录" if g.incursion.personal else "胜"
					var reward = (
						"%.1f 秒   ·   %s星珏 ×%d   ·   F5 佩戴"
						% [e.used * .1, g.Hunts.SIGILS[k], maxi(1, idx - 2)]
					)
					announce(g.Hunts.NAMES[idx] + "   ·   " + medal, reward, 4.27, true)
				else:
					announce("星灾未平", "按 F5 更换挑战，按 F4 调整流派", 3.64, true)
				return
			if g.rite.active():
				if e.won:
					var bonus = (
						"用时 %.1f 秒    锦缎 +%d    按回车看结局"
						% [e.used * .1, 6 + g.rite.stage if g.rite.first else 1 + g.rite.stage / 3]
					)
					announce(g.rite.title() + "    ·    胜", bonus, 4.7, true)
				else:
					announce("更漏已尽", "可在归灯卷选择更低一层重试", 3.869, true)
				return
			if e.won and g.zone == 12 and g.vault.reversed:
				detail += "    ·    反击奖励  震泽印记 +1"
			if milestone and e.won:
				notice(detail, 3.67)
			announce("秘境通关" if e.won else "挑战超时", detail if e.won else "提升装备后再来试剑", 3.91, true)
		"build":
			prize(
				"配装" + g.Awakening.TITLES[e.build] + "   ·   " + g.Awakening.NAMES[e.school],
				g.Awakening.TONES[e.school]
			)
		"gear":
			var imprint = e.get("imprint", 0)
			if imprint:
				prize(
					"「" + g.Awakening.TRAITS[imprint] + "」   ·   " + g.Awakening.NAMES[imprint] + "   F4",
					g.Awakening.TONES[imprint]
				)
			if e.stored:
				equip_new = true
			var txt = g.tag(e.slot, e.rank, e.family)
			var info = (
				"已装备  +" + str(e.delta)
				if e.improved
				else ("已入藏" if e.stored else "化为灵玉  +" + str(e.rating))
			)
			if e.stored and e.get("mark", 0) > 0:
				info += "    ·    " + g.Treasures.MARKS[g.Treasures.kind(e.mark)]
			loot_lines.push_front(
				{
					"name": txt,
					"detail": info,
					"t": 0.,
					"span": 3.67,
					"slot": e.slot,
					"rank": e.rank,
					"family": e.family
				}
			)
			if loot_lines.size() > 3:
				loot_lines.pop_back()


func action_at(p: Vector2) -> String:
	for i in range(zones.size() - 1, -1, -1):
		var z = zones[i]
		if z.rect.has_point(p) and z.mode == app.mode:
			if z.round and p.distance_to(z.rect.get_center()) > z.rect.size.x * .54:
				continue
			return z.id
	return ""


func zone(id: String, box: Rect2, circular = false) -> bool:
	zones.append({"id": id, "rect": box, "mode": app.mode, "round": circular})
	return (
		box.has_point(cursor) and (not circular or box.get_center().distance_to(cursor) < box.size.x * .54)
	)


func words(
	txt: String,
	x: float,
	y: float,
	pt: int = 18,
	c: Color = WHITE,
	font: Font = TEXT,
	align = 0,
	shadow = true
):
	var w = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
	var left = x - w * (.5 if align == 0 else (1. if align > 0 else 0.))
	var line = Vector2(roundf(left), roundf(y + (font.get_ascent(pt) - font.get_descent(pt)) * .5))
	if shadow:
		draw_string(
			font,
			line + Vector2(0., 2.),
			txt,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			pt,
			Color(.016, .028, .041, .842 * c.a)
		)
	draw_string(font, line, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, c)


func stroke(x, y, x2, y2, c, w = 1.):
	draw_line(Vector2(x, y), Vector2(x2, y2), c, w, true)


func diamond(x, y, r, c, ratio = 1.):
	draw_colored_polygon(
		PackedVector2Array(
			[Vector2(x - r, y), Vector2(x, y - r * ratio), Vector2(x + r, y), Vector2(x, y + r * ratio)]
		),
		c
	)


func gradient(r: Rect2, a: Color, b: Color, vertical = false):
	draw_polygon(
		PackedVector2Array(
			[r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		),
		PackedColorArray([a, a if vertical else b, b, b if vertical else a])
	)


func studs(x: float, y: float, span: float, inner: float = 11., c: Color = GOLD):
	for side in [-1, 1]:
		var p = x + inner * side
		stroke(p, y, x + side * span, y, Color(c, c.a * .577))
		diamond(p, y, 3.63, c)
		diamond(p + side * 11, y, 1.805, c)
		diamond(x + side * span, y, 1.66, Color(c, c.a * .691))


func slot(box: Rect2, fill: Color, line: Color, bevel = 7.):
	var l = box.position.x
	var r = box.end.x
	var top = box.position.y
	var bottom = box.end.y
	var p = PackedVector2Array(
		[
			Vector2(l + bevel, top),
			Vector2(r - bevel, top),
			Vector2(r, top + bevel),
			Vector2(r, bottom - bevel),
			Vector2(r - bevel, bottom),
			Vector2(l + bevel, bottom),
			Vector2(l, bottom - bevel),
			Vector2(l, top + bevel)
		]
	)
	draw_colored_polygon(p, fill)
	if line.a > .0:
		p.append(p[0])
		draw_polyline(p, line, 1.27, true)


func skill_icon(p: Vector2, r: float, id: int):
	medallion(p, r, STORM_ARTS if id >= 10 else ARTS, TRIAL.ICONS[id])


func medallion(
	p: Vector2, r: float, tex: Texture2D, tile: int = -1, fade = 1., angle = 0., tint = Color.WHITE
):
	var pt = PackedVector2Array()
	var uv = PackedVector2Array()
	var tiles = 2 if tex in [STORM_ARTS, LINEAGE] else 4
	var offset = (
		Vector2(.5, .5)
		if tile < 0
		else Vector2(tile % tiles + .5, floori(float(tile) / tiles) + .5) / tiles
	)
	for j in 48:
		var d = Vector2.from_angle(j * TAU / 48)
		pt.append(p + r * d)
		uv.append(offset + d.rotated(angle) * (.492 if tile < 0 else .488 / tiles))
	draw_polygon(pt, PackedColorArray([Color(tint, fade)]), uv, tex)


func portrait_rect(i: int, grade: int, family: int) -> Rect2i:
	var side = floori(LOOT.get_width() * .05)
	return Rect2i((i * 5 + grade) * side, family * side, side, side)


func item_seal(c: Vector2, r: float, i: int, grade: int, fade = 1., family = 0):
	var tone = GRADES[grade]
	draw_circle(c, r, Color(VOID, fade), true, -1., true)
	for band in 4:
		draw_circle(c, r * (1. - .17 * band), Color(tone, .056 * fade), true, -1., true)
	draw_arc(c, r + .63, .0, TAU, 52, Color(tone, fade), 1.37, true)
	draw_arc(c, r - 1.8, .0, TAU, 48, Color(tone, .461 * fade), .82, true)
	var area = Rect2(c - Vector2.ONE * r, Vector2.ONE * 2. * r)
	draw_texture_rect_region(LOOT, area, Rect2(portrait_rect(i, grade, family)), Color(Color.WHITE, fade))
	if grade >= 3:
		for side in [-1, 1]:
			diamond(c.x + side * r, c.y, .111 * r, Color(GOLD, fade))


func keycap(key: String, x: float, y: float, light = false):
	var w = 32. if key.length() <= 2 else 65.
	var fill = Color("#0a232bee") if not light else Color("#fff5d9")
	slot(Rect2(x - w * .5, y - 12., w, 24.), fill, Color(FAWN, .792), 3.)
	words(key, x, y, 14, STROKE if light else WHITE, HEAVY, 0, false)


func button(id: String, label: String, r: Rect2, primary = false, key = "", font_size = 20):
	var hot = zone(id, r)
	var mid = r.get_center()
	var stroke0 = GOLD if primary or hot else Color("#cbb68abb")
	var face0 = (
		Color("#ffe4ae")
		if primary and hot
		else Color("#ebc685") if primary else Color("#15494df5") if hot else Color("#0a262ee0")
	)
	slot(r, face0, stroke0, 7.)
	if primary:
		slot(r.grow(-4.), Color(0, 0, 0, 0), Color("#9f743ead"), 5.)
	if primary or r.size.x >= 196:
		diamond(r.position.x + 13, mid.y, 2.829, FAWN if primary else GOLD)
		if key == "":
			diamond(r.end.x - 13, mid.y, 2.829, FAWN if primary else GOLD)
	var offset = (18 if key.length() <= 2 else 36) if key else 0
	words(label, mid.x - offset, mid.y, font_size, VOID if primary else WHITE, BRUSH, 0, not primary)
	if key:
		keycap(key, r.end.x - (28 if key.length() <= 2 else 46), mid.y, primary)


func shortcut(id, label, key, x, y, w = 137.):
	var box = Rect2(x, y - 19, w, 38)
	var hot = zone(id, box)
	slot(box, Color("#145259ea") if hot else Color("#071b21d4"), Color(GOLD, .854 if hot else .39), 5.)
	words(label, x + 15, y, 17, WHITE, TEXT, -1)
	if key:
		keycap(key, x + w - (24. if key.length() <= 2 else 40.), y)


func _draw():
	if not app or not logo:
		return
	var screen = get_viewport_rect().size
	width = screen.x
	height = screen.y
	cx = width * .5
	cy = height * .5
	zones.clear()
	logo.visible = app.mode == "home" and not app.hidden
	if app.hidden or (app.mode == "photo" and app.studio.taking):
		return
	if app.introduction.active():
		app.introduction.draw(self)
		return
	match app.mode:
		"home":
			home()
		"play":
			combat()
		"map":
			travel.chart(self)
		"heaven", "islands":
			voyage.draw(self)
		"soar":
			travel.air(self)
		"gear":
			book.draw()
		"photo":
			app.studio.draw(self)
		"flight":
			flight()
		"pause":
			pause()
		"explore":
			survey.draw(self)
		"archives":
			app.archives.draw(self)
		"story":
			folio.draw(self)
		"report":
			app.ledger.draw(self)
		"hunts":
			starboard.draw(self)
		"schools":
			schools.draw(self)
	if metrics:
		var actual = DisplayServer.window_get_size()
		var backend = RenderingServer.get_current_rendering_driver_name()
		var dims = str(actual.x) + " × " + str(actual.y) + "   " + backend.capitalize()
		var stats = ("%.1f FPS    %.1f ms" % [frame_fps, frame_time]) if frame_time > 0. else "正在测量"
		var target = Vector2i(Vector2(actual) * app.get_viewport().scaling_3d_scale)
		var resolution = "3D  %d × %d   %s" % [target.x, target.y, QUALITY[app.profile.options.quality]]
		var y = 392. if app.mode == "play" else 132.
		slot(Rect2(33, y - 13, 236, 94), Color("#061a21ee"), Color(GOLD, .538), 5.)
		words(stats, 49, y + 6, 17, JADE, HEAVY, -1)
		words(dims, 49, y + 34, 15, DIM, TEXT, -1)
		words(resolution, 49, y + 59, 15, DIM, TEXT, -1)
	if app.profile.failed:
		words("本机存档写入失败", cx, height - 29, 17, ROSE, HEAVY)


func home():
	var center = width * .228
	gradient(Rect2(0, 0, width * .606, height), Color("#03171bee"), Color("#07192000"))
	gradient(Rect2(0, 0, width * .465, height), Color("#00101598"), Color("#030c1200"))
	gradient(Rect2(0, height * .79, width, height * .21), Color("#0e171a00"), Color("#05151ab3"), true)
	var middle = height * .467 - 83.
	if app.archives.rescue != "":
		words(app.archives.rescue, center, middle - 253, 17, ROSE, HEAVY)
	elif app.profile.recovered:
		words("已从本机备份恢复进度", center, middle - 253, 17, JADE, TEXT)
	logo.size = Vector2(473., 158.)
	logo.position = Vector2(roundf(center - 236.5), roundf(middle - 223))
	studs(center, middle - 24, 155, 74)
	words("松 风 台", center, middle - 25, 30, GOLD, BRUSH)
	var status = (
		"第 " + str(g.stage) + " 层    ·    " + g.REALMS[g.realm] + " " + str(g.level) + " 级"
		if g.kills > 0
		else "云行舟    ·    枫下试剑"
	)
	words(status, center, middle + 32, 19, DIM, BRUSH)
	button("enter", "入 境 试 剑", Rect2(center - 161, middle + 68, 322, 65), true, "Enter", 25)
	button("farm", "自动修行", Rect2(center - 161, middle + 149, 155, 51), false, "U", 19)
	button("photo", "角色赏鉴", Rect2(center + 6, middle + 149, 155, 51), false, "T", 19)
	button("map", "山海地图", Rect2(center - 161, middle + 214, 155, 51), false, "M", 19)
	button("soar", "自由御剑", Rect2(center + 6, middle + 214, 155, 51), false, "F", 19)
	button(
		"story",
		"归灯卷  ·  剧情与指引" if not g.journal.cleared() else "归灯卷  ·  终战与结局",
		Rect2(center - 161, middle + 278, 322, 47),
		false,
		"/",
		19
	)
	if folio.pending(g):
		draw_circle(Vector2(center + 151, middle + 280), 5.1, ROSE)
	var y = middle + 406.
	slot(Rect2(center - 302, y - 54, 604, 109), Color("#071c2bda"), Color(CHARGE, .45), 11)
	words("1.8  九霄仙途", center - 282, y - 26, 20, CHARGE, BRUSH, -1)
	words("独立试玩   ·   不写存档", center + 282, y - 26, 16, WHITE, TEXT, 1)
	for n in 8:
		var x = center - 292 + n * 73.6
		var box = Rect2(x, y - 3, 69, 45)
		var hot = zone(
			["stormfield", "stormvault", "scenic", "disaster", "mirrors", "plain", "journey", "celestial"][n],
			box
		)
		slot(
			box,
			Color("#31587a") if hot else Color("#133b4a") if n == 7 else Color("#102841"),
			GOLD if hot or n == 7 else Color(CHARGE, .731)
		)
		words(
			["雷台", "地宫", "游历", "星灾", "问心", "雷原", "全境", "仙界"][n],
			x + 23,
			y + 19.5,
			17,
			GOLD if n == 7 else WHITE,
			BRUSH
		)
		keycap(str(n + 1), x + 54, y + 19.5, hot)
	shortcut("heaven", "仙界", "F6", width - 1032, 51, 112)
	shortcut("hunts", "星灾", "F5", width - 909, 51, 112)
	shortcut("volumes", "存档" + app.archives.NAMES[app.archives.current], "F2", 430, height - 49, 137)
	shortcut("flight", "巡游", "P", 302, height - 49, 113.)
	shortcut("schools", "流派", "F4", width - 786, 51, 112)
	shortcut("arts", "修行", "N", width - 417, 51, 112)
	shortcut("fashion", "时装", "9", width - 663, 51, 112)
	shortcut("journal", "妖录", "O", width - 540, 51, 112)
	shortcut("gear", "装备", "B", width - 294, 51, 112)
	shortcut("realm", "可突破" if g.ready() else "境界", "K", width - 169, 51, 123)
	shortcut("pause", "设置", "Esc", 44, height - 49, 137.)
	button("quit", "离开", Rect2(197, height - 68, 91, 38), false, "", 17)
	shortcut("night", "切换清晨" if app.profile.options.night else "切换月夜", "L", width - 202, height - 49, 156.)


func gauge(x, y, w, h, amount, shade0, highlight, trim = true):
	var pad = Rect2(x, y, w, h)
	draw_rect(pad.grow(2.), Color("#011217ed"))
	if trim:
		draw_rect(pad.grow(2.), Color("#c2a673c2"), false, 1.046, true)
	var end = clampf(amount, 0., 1.) * w
	gradient(Rect2(x, y, end, h), highlight, shade0, true)
	if end > .1:
		stroke(x, y + 1, x + end, y + 1, Color(WHITE, .31))
	if end > 4. and amount < .99:
		stroke(x + end - 1, y, x + end - 1, y + h, highlight, 2.)


func identity():
	var c = Vector2(83, 79)
	gradient(Rect2(0, 0, 527, 151), Color("#061c24a9"), Color("#061c2400"))
	slot(Rect2(71, 32, 325, 85), Color("#0a2026e0"), Color(GOLD, .335), 10.)
	gradient(Rect2(122, 34, 242, 79), Color("#21444392"), Color("#0c262900"))
	words("云行舟", 149, 52, 24, WHITE, BRUSH, -1)
	words(TRIAL.REALMS[g.realm], 269, 53, 17, JADE, BRUSH)
	words(str(g.level) + " 级", 375, 53, 16, GOLD, HEAVY, 1)
	gauge(133, 74, 241, 11, float(g.hp) / g.max_health(), Color("#198376"), Color("#51dbad"))
	gauge(
		133,
		94,
		241,
		6,
		g.power * .01,
		Color("#3278b4") if g.power < 100. else FAWN,
		Color("#80dbfc") if g.power < 100. else Color("#fff1a5"),
		false
	)
	if g.shield > 0:
		gauge(133, 106, 241, 5, g.shield / (g.max_health() * .23), Color("#2a888e"), JADE, false)
		words("护体  " + str(g.shield), 375, 134, 15, JADE, HEAVY, 1)
	words(str(g.hp) + " / " + str(g.max_health()), 255, 79, 13, WHITE, HEAVY)
	draw_circle(c, 55, VOID)
	draw_arc(c, 55, 0, TAU, 80, Color(GOLD, .71), 1.73, true)
	medallion(c, 49., FACE)
	draw_arc(c, 49.5, 0, TAU, 80, GOLD, 1.424, true)
	draw_arc(c, 53, -PI * .71, PI * .21, 54, JADE, 1.3, true)
	for t in [-1, 1]:
		diamond(c.x + t * 55, c.y, 5.56, GOLD)
		diamond(c.x + t * 55, c.y, 2.046, FILL)
	zone("gear", Rect2(c - Vector2.ONE * 54, Vector2.ONE * 108), true)
	words(
		"阅历   " + str(g.xp) + " / " + str(g.next_level()) if g.level < 99 else "等级已满",
		148,
		134,
		14,
		WHITE,
		TEXT,
		-1
	)
	gauge(0, height - 4, width, 4, 1. if g.level == 99 else float(g.xp) / g.next_level(), FAWN, GOLD, false)


func compass():
	var c = Vector2(width - 102, 102)
	var r = 66.
	draw_circle(c, r + 5, Color("#0a2029de"))
	draw_arc(c, r + 5, 0, TAU, 88, Color(GOLD, .909), 1.25, true)
	draw_arc(c, r, 0, TAU, 88, Color(GOLD, .568), .97, true)
	var yaw = app.camera.yaw
	for d in [23., 44., 62.]:
		draw_arc(c, d, 0., TAU, 44, Color(DIM, .211), .884, true)
	for i in 28:
		var v = Vector2.from_angle(i * TAU / 28. - PI / 2 + yaw)
		stroke(
			c.x + v.x * 68,
			c.y + v.y * 68,
			c.x + v.x * (60 if i % 7 == 0 else 64),
			c.y + v.y * (60 if i % 7 == 0 else 64),
			Color(GOLD, .619)
		)
	var north = c + Vector2.UP.rotated(yaw) * r
	draw_circle(north, 10., VOID)
	words("北", north.x, north.y, 13, GOLD, HEAVY)
	var scale0 = 3.443
	if g.zone in Atlas.Isles.FIELDS:
		scale0 = voyage.compass(self, c, yaw)
	for s in g.foes:
		var p = c + ((s.pos - g.pos).rotated(yaw) * scale0).limit_length(55.32)
		if s.species == 2:
			diamond(p.x, p.y, 8., GOLD)
			diamond(p.x, p.y, 4., Color("#e24539"))
		elif s.species in [3, 4]:
			diamond(p.x, p.y, 6.34, VOID)
			diamond(p.x, p.y, 4.75, GRADES[2] if s.species == 3 else GOLD)
		else:
			draw_circle(p, 3.3, ROSE)
	if g.zone in Atlas.FIELDS and not (g.journal.secrets & (1 << g.zone)):
		var mark = c + ((Atlas.SECRETS[g.zone] - g.pos).rotated(yaw) * 3.443).limit_length(55.)
		slot(Rect2(mark - Vector2(7., 5.), Vector2(14, 10)), VOID, JADE, 2.)
		stroke(mark.x - 6., mark.y - 1., mark.x + 6., mark.y - 1., JADE)
		diamond(mark.x, mark.y, 2.58, GOLD, 1.14)
	if Atlas.expanded(g.zone) and not Atlas.celestial(g.zone):
		survey.compass(self, c, yaw)
	var ahead = g.face.rotated(yaw)
	var side = ahead.orthogonal()
	draw_colored_polygon(
		PackedVector2Array(
			[c + ahead * 11., c - ahead * 7. + side * 7., c - ahead * 4., c - ahead * 7. - side * 7.]
		),
		JADE
	)
	var x = width - 204.
	gradient(Rect2(x - 182, 24, 199, 138), Color(VOID, 0.), Color(VOID, .59))
	if g.duel.active():
		var k = g.duel.index
		words("问心试剑", x, 47, 26, WHITE, BRUSH, 1)
		words(
			"试剑 %d 胜" % g.ascent.wins[k] if g.result else "剩余 %.1f 秒" % g.time_left,
			x,
			81,
			18,
			ROSE if not g.result and g.time_left < 15. else GOLD,
			BRUSH,
			1
		)
		words(g.REALMS[k + 5] + "   ·   " + g.Ascent.NAMES[k], x, 112, 17, WHITE, TEXT, 1)
		words(
			"最快 %.1f 秒" % (g.ascent.best[k] * .1) if g.ascent.wins[k] else "首胜必得仙品",
			x,
			141,
			15,
			JADE,
			TEXT,
			1
		)
		return
	words(g.rite.title() if g.rite.active() else Atlas.name_of(g.zone), x, 47, 26, WHITE, BRUSH, 1)
	if Atlas.celestial(g.zone):
		voyage.tracker(self, x, c, yaw)
		return
	if g.incursion.active():
		var f = g.incursion
		var best = g.hunts.best[f.index]
		var state = "通关 %d 次" % g.hunts.wins[f.index] if g.result else "剩余 %.1f 秒" % g.time_left
		words(state, x, 81, 18, ROSE if not g.result and g.time_left < 15. else GOLD, BRUSH, 1)
		words(
			g.Hunts.NAMES[f.index] + "   " + str(f.rounds) + " / " + str(f.total()),
			x,
			112,
			17,
			WHITE,
			TEXT,
			1
		)
		words("最快 %.1f 秒" % (best * .1) if best else "首次挑战", x, 141, 15, JADE, TEXT, 1)
		return
	if g.zone == Atlas.TOWN:
		var w = g.wild
		var t = w.town
		if t.drill > .0:
			words("试剑   %.1f 秒" % t.drill, x, 81, 18, GOLD, HEAVY, 1)
			words("伤害  %d" % t.damage, x, 112, 17, WHITE, TEXT, 1)
			words("每秒  %d" % roundi(t.damage / maxf(.25, t.SESSION - t.drill)), x, 141, 16, JADE, TEXT, 1)
			return
		var i = t.near(g)
		var at = t.W.NAMES[i] if i >= 0 else "休战区"
		var task = "按 E 互动" if i >= 0 else "按 Tab 查看街巷"
		if w.walking():
			at = w.label(g.zone, w.target)
			task = "寻路中   ·   直距 %d 米" % ceili(g.pos.distance_to(w.location(g.zone, w.target)))
		elif not g.relics & 1:
			task = "前往问道碑"
		words(at, x, 81, 19, GOLD, BRUSH, 1)
		words(task, x, 112, 16, WHITE, TEXT, 1)
		words("巡灯  %d / 16" % t.total(), x, 141, 16, JADE, TEXT, 1)
		return
	var status = "第 " + str(g.stage) + " 层" if g.zone == 0 else "第 " + str(g.wave) + " 轮"
	if g.dungeon():
		status = (
			"剩余 %.1f 秒" % g.time_left
			if not g.result
			else "通关 " + str((g.journal.ordeals if g.journal.ordeal else g.journal.wins)[g.zone]) + " 次"
		)
	if g.rite.active() and g.result:
		status = "通关 %d 次" % g.story.victories[g.rite.stage]
	if g.zone in Atlas.FIELDS:
		if g.wild.walking():
			status = "寻路中"
		elif g.wild.camp < 0:
			status = "漫游"
		elif g.wild.camp > 0:
			status = Atlas.Country.name_of(g.zone, g.wild.camp)
	words(status, x, 81, 18, ROSE if g.dungeon() and g.time_left < 15. else GOLD, BRUSH, 1)
	var goal = "肃清妖灵   " + str(g.count) + " / " + str(g.threshold())
	if g.boss:
		goal = "击败" + g.title(2).get_slice(" ", 0)
	elif g.boss_ready:
		goal = "首领将至"
	elif g.next_gate > .0:
		goal = "阵法重启中"
	elif g.result:
		var record = g.story.best[g.rite.stage] if g.rite.active() else g.journal.best_time(g.zone)
		goal = "最快 %.1f 秒" % (record * .1) if record else "暂无纪录"
	elif g.dungeon():
		goal = "妖灵   " + str(g.count) + " / " + str(g.threshold())
	if g.zone in Atlas.FIELDS:
		if g.wild.walking():
			goal = (
				Atlas.Country.name_of(g.zone, g.wild.target)
				+ "  %.0f 米" % g.pos.distance_to(g.wild.route[-1])
			)
		elif g.wild.cleared:
			goal = "已平定    Y 选址"
		elif g.wild.camp < 0:
			goal = "Y 查看本地地图"
	words(goal, x, 112, 17, WHITE, TEXT, 1)
	if g.rite.active():
		words(
			"剩余灯锁  %d" % g.rite.remaining if g.rite.remaining else "第 %d / 3 幕" % (g.rite.phase + 1),
			x,
			141,
			15,
			JADE,
			TEXT,
			1
		)
		return
	if g.zone == 12:
		var stage = "天劫  " if g.journal.ordeal else ""
		stage += g.vault.TITLES[g.vault.stage] if g.result >= 0 else "挑战超时"
		var state = "已反击" if g.vault.reversed else "引雷 %d / %d" % [g.vault.charge, g.vault.FULL]
		words(stage + "    ·    " + state, x, 141, 16, JADE if g.vault.reversed else CHARGE, HEAVY, 1)
		return
	var name0 = "天劫    " if g.journal.ordeal else ""
	words(name0 + "本次斩妖  " + str(g.sessions), x, 141, 15, DIM, TEXT, 1)


func target_bar():
	var s = g.boss
	if not s:
		return
	gradient(Rect2(cx - 296, 0, 592, 122), Color("#0a1923b9"), Color("#04151b00"), true)
	words(("怒  ·  " if s.phase_two else "") + g.title(2), cx, 45, 26, ROSE if s.phase_two else WHITE, BRUSH)
	studs(cx, 44, 215, 146, GOLD)
	gauge(cx - 223, 72, 446, 10, float(s.hp) / s.maximum, Color("#aa4433"), Color("#ff9769"))
	diamond(cx - 231, 77, 6, GOLD)
	diamond(cx + 231, 77, 6, GOLD)
	var open = s.broken > .0
	gauge(
		cx - 222,
		85,
		444,
		4.9,
		s.broken / g.Pressure.OPEN if open else s.guard / 100.,
		MINT if open else FAWN,
		JADE if open else GOLD,
		false
	)
	words(str(s.hp) + " / " + str(s.maximum), cx - 134, 105, 15, WHITE, HEAVY)
	if s.keeper:
		for f in [.69, .34]:
			diamond(cx - 223 + f * 446, 77, 4.673, GOLD, 1.376)
	if s.guardian >= 0 and not s.phase_two:
		diamond(cx - 223 + .52 * 446, 77, 4.74, GOLD, 1.39)
	if s.mirror >= 0 and not s.phase_two:
		diamond(cx - 223 + .51 * 446, 77, 4.74, g.Ascent.TONES[s.mirror], 1.39)
	if g.mandate.sealed(s):
		words("结界中    ·    进入金阵", cx + 105, 106, 16, GOLD, HEAVY)
	elif s.veiled and s.mirror >= 0:
		words("凝神变招    %.1f 秒" % g.duel.turn, cx + 107, 106, 16, JADE, HEAVY)
	elif s.veiled and s.guardian >= 0:
		words(
			"守阵   ·   " + g.incursion.MINIONS[s.guardian] + " ×%d" % (g.foes.size() - 1),
			cx + 105,
			106,
			16,
			JADE,
			HEAVY
		)
	elif s.veiled:
		words("护盾中   ·   先击破灯锁 ×%d" % g.rite.remaining, cx + 105, 106, 16, JADE, HEAVY)
	elif g.hazards.is_empty():
		var label = "破防  +44%%    %.1f 秒" % s.broken if open else ("护甲    %d  ·  连击可破" % ceili(s.guard))
		words(label, cx + 121, 105, 16, JADE if open else GOLD, HEAVY)
	else:
		var active = g.hazards[0]
		for h in g.hazards:
			if h.warning < active.warning:
				active = h
		slot(Rect2(cx + 24, 93, 194, 29), Color("#40171ee0"), ROSE, 6)
		words(
			(
				(
					g.INVOCATIONS[g.zone]
					if Atlas.celestial(g.zone)
					else (
						g.duel.FORMS[s.mirror][int(s.phase_two)]
						if s.mirror >= 0
						else (
							g.incursion.TITLES[s.guardian]
							if s.guardian >= 0
							else (
								g.rite.NAMES[g.rite.phase]
								if s.keeper
								else (
									Atlas.Storm.SPELLS[s.local_kind - 9]
									if s.local_kind >= 9
									else (
										Atlas.P.SKILLS[g.zone][g.wild.camp - 18]
										if s.area_boss
										else g.INVOCATIONS[s.skin()]
									)
								)
							)
						)
					)
				)
				+ "   %.1f 秒" % active.warning
			),
			cx + 121,
			107,
			17,
			WHITE,
			HEAVY
		)


func arts():
	var centers = [
		Vector2(width - 98., height - 102.),
		Vector2(width - 385., height - 89.),
		Vector2(width - 293., height - 89.),
		Vector2(width - 199., height - 97.),
		Vector2(width - 92., height - 218.),
		Vector2(width - 422., height - 201.),
		Vector2(width - 344., height - 201.),
		Vector2(width - 266., height - 201.),
		Vector2(width - 188., height - 213.)
	]
	for j in 5:
		centers.append(Vector2(width - 422. + j * 80., height - 302.))
	var primed = g.foes.any(func(s): return s.conductive > .0 and g.pos.distance_squared_to(s.pos) <= 225.)
	var hover = -1
	for i in centers.size():
		var c = centers[i]
		var r = [49., 34., 34., 39., 31.][i] if i < 5 else 27.
		var hot = zone(ACTIONS[i], Rect2(c - Vector2.ONE * (r + 11.), Vector2.ONE * 2. * (r + 11.)), true)
		var learned = g.unlocked(i)
		var lock = g.cooldowns[i] > .012
		var need = i == 3 and g.power < 100.
		var detonate = learned and not lock and i in [10, 11] and primed
		var ready = (i == 3 and not lock and not need) or detonate or g.pending == i
		var color0 = CHARGE if i >= 9 else GOLD if i == 0 or i == 3 else Color("#b7e7dc")
		if g.arts.paths[i]:
			color0 = JADE if g.arts.paths[i] == 1 else ROSE
		if not learned:
			color0 = Color("#849c9d")
		draw_circle(c, r + 6., Color(VOID, .905))
		draw_arc(c, r + 6, 0, TAU, 64, Color(color0, .637), 1.22, true)
		skill_icon(c, r, i)
		draw_arc(c, r + 1, .0, TAU, 64, color0, 1.52, true)
		if ready or hot:
			draw_arc(c, r + 4, .0, TAU, 72, Color(WHITE, .781 + .216 * sin(time * 4.23)), 2.11, true)
		if not learned:
			draw_circle(c, r, Color(VOID, .823))
			words(TRIAL.REALMS[TRIAL.Cultivation.GATES[i]], c.x, c.y - 1, 15, DIM, BRUSH)
		elif lock:
			var remain = minf(1., g.cooldowns[i] / maxf(.001, g.delay(i)))
			var points = PackedVector2Array([c])
			for k in 34:
				points.append(c + Vector2.UP.rotated(TAU * (1. - remain + remain * k / 33.)) * (r - .414))
			draw_colored_polygon(points, Color(VOID, .819))
			var txt = ("%.1f" % g.cooldowns[i]) if g.cooldowns[i] < 1. else str(ceili(g.cooldowns[i]))
			words(txt, c.x, c.y, 24, WHITE, HEAVY)
		elif need:
			draw_circle(c, r, Color(VOID, .639))
			draw_arc(c, r + 1, -PI * .5, -PI * .5 + TAU * g.power / 100., 44, GOLD, 3.197, true)
			words(str(floori(g.power)) + "%", c.x, c.y, 18, GOLD, HEAVY)
		keycap("2" if g.zone == Atlas.TOWN and i == 2 else KEY_NAMES[i], c.x, c.y + r + 5., hot)
		if hot:
			hover = i
		if ready:
			diamond(c.x, c.y - r - 6., 5. + 1.46 * sin(time * 5.), CHARGE if detonate else GOLD)
		if detonate:
			draw_arc(c, r + 7., time * 3., time * 3. + 2.8, 32, CHARGE, 2.18, true)
	if hover >= 0:
		var x = width - 439.
		var top = height - 460.
		slot(Rect2(x, top, 404, 97), Color(VOID, .948), Color(GOLD, .593), 7)
		words(g.skill_name(hover), x + 22, top + 28, 22, GOLD, BRUSH, -1)
		var tip = "冷却 %.1f 秒" % g.delay(hover) if hover > 0 else "连续点击或按住"
		if not g.unlocked(hover):
			tip = TRIAL.REALMS[TRIAL.Cultivation.GATES[hover]] + "习得    K 查看"
		elif hover >= 9:
			tip += "    N 修行"
		words(tip, x + 381, top + 28, 16, JADE, TEXT, 1)
		words(g.Cultivation.DESCRIPTIONS[g.arts.paths[hover]][hover], x + 22, top + 66, 18, WHITE, TEXT, -1)
	elif g.zone != Atlas.TOWN and (g.immortal.arts() or g.immortal.guest):
		voyage.charge(self)
	elif g.clock < 9.4 and app.profile.options.hints and not g.auto_hunt and not g.engaged:
		var fade = 1. - smoothstep(7.4, 9.4, g.clock)
		slot(
			Rect2(width - 425., height - 393., 323., 35.),
			Color(VOID, .67 * fade),
			Color(CHARGE, .41 * fade),
			9.
		)
		words("雷诀    4 引雷挂印    5 雷链引爆    N 换招", width - 264., height - 376., 16, Color(CHARGE, fade), HEAVY)


func lineage_bar() -> int:
	var tip = -1
	for i in range(g.realm - 4):
		var c = Vector2(267 + 54 * i, 318)
		var hot = zone("innate" + str(i), Rect2(c - Vector2.ONE * 23, Vector2.ONE * 46), true)
		var tone = g.Ascent.TONES[i]
		var wait = g.lineage.recovery[i]
		draw_circle(c, 22., Color(VOID, .93))
		medallion(c, 20.5, LINEAGE, i, .42 if wait > .0 else 1.)
		draw_arc(
			c,
			21.,
			-PI * .5,
			TAU * (.75 - wait / g.lineage.RECOVERY[i]),
			48,
			tone,
			2.8 if hot else 1.5,
			true
		)
		if wait > .0:
			words("%.1f" % wait, c.x, c.y, 16, WHITE, HEAVY)
		if hot:
			tip = i
	return tip


func icons():
	var y = height - 61.
	if g.zone == Atlas.TOWN:
		var t = g.wild.town
		var i = t.near(g)
		if t.drill > .0:
			arts()
			shortcut("street", "坊市图", "Tab", cx - 150, y, 165)
			shortcut("service", "结束试剑", "E", cx + 28, y, 158)
		else:
			var smith = app.smith()
			shortcut("street", "坊市图", "Tab", cx - 155, y, 165)
			if g.wild.walking():
				button("auto", "停止寻路", Rect2(cx + 26, y - 24, 252, 48), false, "U", 19)
			elif smith:
				button("visit", "定制装备", Rect2(cx + 26, y - 24, 252, 48), true, "Y", 19)
			elif i >= 0 and i != 0:
				button(
					"service",
					t.label(i, app.profile.options.night),
					Rect2(cx + 26, y - 24, 252, 48),
					true,
					"E",
					19
				)
			else:
				button("workshop", "前往铸剑坊", Rect2(cx + 26, y - 24, 252, 48), false, "", 19)
			shortcut("shelf", "图鉴", "I", width - 293, y, 112)
			shortcut("night", "清晨" if app.profile.options.night else "月夜", "L", width - 162, y, 121)
	else:
		arts()
		hunt_button(y)
		if g.result:
			if g.duel.active() and g.ready():
				button("claim", "前往突破", Rect2(cx - 108, height - 232, 216, 49), true, "K", 21)
			elif g.patrol.leaving():
				words(
					"%.1f 秒后前往%s    U 停止" % [g.patrol.delay, Atlas.name_of(g.patrol.following())],
					cx,
					height - 212,
					19,
					GOLD,
					HEAVY
				)
			elif g.auto_hunt:
				words("%.1f 秒后再次挑战    U 停止" % g.again, cx, height - 212, 19, GOLD, HEAVY)
			else:
				button("visit", "重新挑战", Rect2(cx - 107, height - 232, 214, 49), true, "Y", 19)
	var style = g.awakening.style
	shortcut("schools", g.Awakening.NAMES[style] if style else "流派觉醒", "F4", 36, 318, 149.)
	if style:
		schools.crest(self, style, Vector2(212, 318), 48)
	shortcut("gear", "装备", "B", 36, y, 112)
	shortcut("photo", "赏鉴", "T", 158, y, 112)
	shortcut("pause", "设置", "Esc", 280, y, 137)
	shortcut("soar", "落剑" if g.cloud.flying else "御剑", "F", 427, y, 112)
	shortcut("map", "地图", "M", 170, 182, 112)
	shortcut("arts", "修行", "N", 294, 182, 112)
	shortcut("report", "战报", "C", width - 402, 194, 112)
	shortcut("journal", "妖录", "O", width - 278, 194, 112)
	if g.zone in Atlas.Isles.HALLS:
		shortcut("heaven", "仙界", "F6", width - 154, 194, 112)
	else:
		shortcut("flight", "巡天" if g.zone in Atlas.Isles.FIELDS else "巡游", "P", width - 154, 194, 112)
	shortcut(
		"story",
		"鹤书" if Atlas.celestial(g.zone) else "结局" if g.rite.active() and g.result == 1 else "归灯",
		"/",
		width - 402,
		241,
		112
	)
	if not Atlas.celestial(g.zone) and folio.pending(g):
		draw_circle(Vector2(width - 303, 225), 4.7, ROSE)
	shortcut("fashion", "时装", "9", width - 278, 241, 112)
	shortcut(
		"hunts",
		"星灾",
		"F5",
		width - 154 if not Atlas.roaming(g.zone) or g.isolated() else width - 402,
		241 if not Atlas.roaming(g.zone) or g.isolated() else 288,
		112
	)
	if g.zone in Atlas.Isles.FIELDS:
		shortcut("visit", "岛图", "Y", width - 154, 241, 112)
	elif g.zone in Atlas.FIELDS and not g.isolated():
		shortcut("visit", "寻踪", "Y", width - 154, 241, 112)
		if g.wild.ready(g.zone):
			draw_circle(Vector2(width - 56, 225), 4.7, ROSE)
	var title = "可突破" if g.ready() else "境界"
	shortcut("realm", title, "K", 36, 182, 122)
	if g.ready():
		draw_circle(Vector2(151, 166), 5.1, ROSE)
	if equip_new:
		draw_circle(Vector2(141, y - 16), 4.6, ROSE)


func mission():
	if Atlas.celestial(g.zone):
		voyage.mission(self)
		return
	if g.duel.active():
		var i = g.duel.index
		var task = "问心试剑" if app.campaign.is_empty() else "独立试玩  ·  不存档"
		var line = g.Ascent.HINTS[i]
		if g.result:
			line = "打开境界    ·    确认突破" if g.ready() else "K 选择境界    ·    M 离开"
		var box = Rect2(37, 216, 383, 66)
		var hot = zone("mission", box)
		gradient(box, Color("#17384feb") if hot else Color("#072236ed"), Color("#06192200"))
		words(task + "   ·   " + g.Ascent.NAMES[i], 49, 232, 18, g.Ascent.TONES[i], HEAVY, -1)
		words(line, 49, 262, 16, WHITE, TEXT, -1)
		return
	if g.incursion.active():
		var f = g.incursion
		var k = f.current()
		var guard = g.boss and g.boss.veiled
		gradient(Rect2(37, 216, 382, 66), Color("#072236ed"), Color("#06192200"))
		var info = (
			"星灾试玩   ·   不存档" if not app.campaign.is_empty() else g.Hunts.NAMES[f.index] + "   ·   F5 换战"
		)
		words(info, 49, 232, 18, g.Hunts.TONES[k], HEAVY, -1)
		var clue = f.SEALS[k] if guard else f.CLUES[k]
		if f.index >= 4 and not guard and g.boss and (g.boss.phase_two or f.index == 5):
			clue = "首次闪避后继续移动，避开追击"
		words("F5 更换星珏或退出本场" if g.result else clue, 49, 262, 16, WHITE, TEXT, -1)
		return
	if not app.campaign.is_empty():
		if app.campaign.get("mirrors", false):
			shortcut("realm", "问心试剑  ·  不保存", "K", 36, 245, 239)
			return
		if app.campaign.get("disaster", false):
			words("独立试玩    ·    F5 进入星灾", 49, 232, 18, CHARGE, HEAVY, -1)
			return
		gradient(Rect2(37, 216, 323, 72), Color("#072236eb"), Color("#06192200"))
		if app.campaign.get("plain", false):
			words("惊雷原试玩   ·   进度不保存", 49, 232, 18, CHARGE, HEAVY, -1)
			if g.zone == 7 and not g.isolated():
				shortcut("visit", "全图  ·  路石 %d/12" % g.wild.plain.total(), "Y", 36, 268, 210)
			else:
				shortcut("map", "山海地图", "M", 36, 268, 158)
			return
		if app.campaign.get("journey", false):
			var i = Atlas.JOURNEY.find(g.zone)
			var step = "全境 %02d / 08" % (i + 1) if i >= 0 else "全境试玩"
			words(step + "   ·   进度不保存", 49, 232, 18, CHARGE, HEAVY, -1)
			shortcut("prevview", "上一站", "←", 36, 268, 128)
			shortcut("nextview", "下一站", "→", 174, 268, 143)
			return
		if app.campaign.get("scenic", false):
			words(
				"游历 %02d / 15   ·   进度不保存" % (Atlas.SCENIC.find(g.zone) + 1), 49, 232, 18, CHARGE, HEAVY, -1
			)
			shortcut("prevview", "上一站", "←", 36, 268, 128)
			shortcut("nextview", "下一站", "→", 174, 268, 143)
			return
		words("雷霆试剑    ·    进度不保存", 49, 232, 18, CHARGE, HEAVY, -1)
		shortcut("stormfield", "惊雷原", "←", 36, 268, 128)
		shortcut("stormvault", "沉雷地宫", "→", 174, 268, 143)
		return
	if not app.profile.options.hints and not g.ready():
		return
	if g.rite.active():
		var title = g.Treasures.SCHOOLS[g.rite.school] + "套   ·   归灯试炼"
		gradient(Rect2(37, 216, 307, 62), Color("#09212ae7"), Color("#06192200"))
		words(title, 52, 232, 18, GOLD, BRUSH, -1)
		words("灯锁出现时先破阵，赤圈内闪避", 52, 260, 16, WHITE, TEXT, -1)
		return
	var can = g.ready()
	var r = g.realm
	var port = Atlas.next_stop(g)
	var guide = (port != Atlas.port(g.zone) or r >= 4) and not can
	var box = Rect2(37, 216, 303, 63)
	var hot = zone("mission", box)
	var chapter = g.story.mission(g)
	var label = (
		g.DUTIES[r] + "    ·    " + g.REALMS[r + 1]
		if r < 4
		else ("天劫" if g.journal.ordeal else "人间") + "印   %d / 14" % g.journal.total(g.journal.ordeal)
	)
	var text = ""
	if can and r >= 4:
		label = g.DUTIES[r] + "   ·   " + g.REALMS[r + 1]
		text = "试剑已胜，前往突破"
		chapter = 0
	elif chapter > 0:
		label = ["", "十四印齐  ·  归灯", "归灯  ·  归途", "归灯  ·  旧友"][chapter]
		text = ["", "挑战夺灯人，取回花灯", "有新的结局可读", "还有一条归途，点此查看线索"][chapter]
	elif g.patrol.active():
		label = "巡猎   第 %d 轮    ·    %d/%d" % [g.patrol.laps + 1, g.patrol.index + 1, g.patrol.route.size()]
		text = (
			"胜场 %d / %d    ·    下站 %s"
			% [g.patrol.done, g.patrol.quota, Atlas.name_of(g.patrol.following())]
		)
	elif r >= 4 and r < 8 and g.ascent.allowed(g, r - 4):
		label = g.DUTIES[r] + "   ·   " + g.REALMS[r + 1]
		text = "K 问心试剑，挑战" + g.ascent.NAMES[r - 4]
		guide = false
	elif r >= 4:
		text = "前往" + Atlas.ROUTES[port] + " · 挑战首领"
		if g.journal.total(g.journal.ordeal) == 14:
			text = "人间已平，85 级解锁天劫" if g.level < 85 else "打开行图，选择历练之地"
		elif (g.journal.ordeals if g.journal.ordeal else g.journal.wins)[Atlas.DISTRICTS[port]]:
			text = Atlas.ROUTES[port] + " · 挂机修行升级"
	elif can:
		text = "历练完成，查看突破奖励"
	elif port >= 9:
		text = "推荐前往" + Atlas.ROUTES[port] + " · 修行"
	elif port >= 5:
		text = "前往" + Atlas.name_of(Atlas.DISTRICTS[port]) + " · " + Atlas.ROUTES[port]
	elif g.quest_count < g.TARGETS[r]:
		text = Atlas.ROUTES[r] + "斩妖    " + str(g.quest_count) + " / " + str(g.TARGETS[r])
	elif not g.quest_boss:
		text = Atlas.ROUTES[r] + " · 击败" + Atlas.OPPONENTS[r][2].get_slice(" ", 0)
	else:
		text = "继续修行至 " + str(g.LEVELS[r + 1]) + " 级"
	var tone = JADE if can else GOLD
	if hot and chapter > 0:
		text = "打开归灯卷  ·  " + folio.TABS[chapter]
	elif hot:
		text = "打开地图，御剑前往" if guide else "查看境界与突破奖励"
	gradient(box, Color("#09212ae7") if hot or can else Color("#0c1d28bf"), Color("#06192200"))
	stroke(37, 219, 37, 276, Color(tone, .616), 2.)
	diamond(37, 248, 5., tone, 1.5)
	words(label, 52, 232, 18, tone, BRUSH, -1)
	words(text, 52, 260, 16, WHITE, TEXT, -1)
	if chapter > 0:
		draw_circle(Vector2(269, 232), 4.2, ROSE)
	elif guide or can:
		keycap("K" if can else "M", 257, 231, hot or can)


func hunt_button(y: float):
	var toggle = Rect2(cx - 107, y - 26, 214, 52)
	var lit = zone("auto", toggle)
	var active = g.auto_hunt or g.wild.walking()
	slot(toggle, Color("#135252ea") if active else Color("#061b24d9"), JADE if active else GOLD, 7.)
	var sigil = cx - 78
	draw_arc(Vector2(sigil, y), 10., time, TAU - .832 + time, 36, JADE if active else GOLD, 1.72, true)
	diamond(sigil, y, 4.628, JADE if active else GOLD)
	words(
		(
			"巡天中"
			if g.cloud.cruising
			else (
				"停止寻路"
				if g.wild.walking()
				else "巡猎中" if g.patrol.active() else "自动修行中" if active else "自动修行"
			)
		),
		cx - 2,
		y,
		20,
		JADE if active else WHITE,
		BRUSH
	)
	keycap("U", cx + 80, y, lit)
	if lit:
		words("再次按 U 或移动即可停止" if active else "自动追击、施法并拾取装备", cx, y - 51, 16, WHITE, TEXT)


func trophies(camera, occupied: Array):
	for d in app.blades.drops.values():
		if not d.trophy and d.rank < 3:
			continue
		var center = d.node.global_position + Vector3.UP * .637
		if camera.is_position_behind(center):
			continue
		var p = camera.unproject_position(center)
		var a = smoothstep(.09, .239, d.elapsed) * (1. - smoothstep(.63, .85, d.elapsed / d.span))
		if a < .01 or p.y < 112 or p.y > height - 184 or p.x < 118 or p.x > width - 118:
			continue
		if (p.x < 445 or p.x > width - 492) and p.y < 310:
			continue
		if banner_age > .0 and absf(p.x - cx) < 307 and p.y < height * .192 + 91:
			continue
		var rect = Rect2(p.x - 92, p.y - 21, 184, 42)
		if occupied.any(func(old): return old.intersects(rect)):
			continue
		occupied.append(rect)
		var tone = GRADES[d.rank]
		slot(rect, Color(VOID, .874 * a), Color(tone, .83 * a), 9.)
		item_seal(p - Vector2(65, 0), 17., d.slot, d.rank, a, d.family)
		words(g.tag(d.slot, d.rank, d.family), p.x + 19, p.y, 18, Color(tone, a), HEAVY)
		diamond(p.x, p.y + 23, 4., Color(tone, a))


func resolve_glyphs(obstacles: Array) -> Array:
	return scores.layout(self, obstacles)


func world_labels():
	var camera = app.camera
	var aim = Vector2(cx, cy)
	var occupied = []
	if g.zone != 4 or g.wild.town.drill > .0:
		occupied.append(Rect2(width - 467., height - 349., 453., 334.))
		if streak >= 2 and app.profile.options.numbers:
			occupied.append(Rect2(width - 237., 259., 208., 85.))
	trophies(camera, occupied)
	var order = g.foes.duplicate()
	if g.selected and g.selected in order:
		order.erase(g.selected)
		order.push_front(g.selected)
	for s in order:
		if s.age < .329:
			continue
		var center = Atlas.world(g.zone, s.pos, s.label_height() + s.lift() + g.cloud.lift)
		if camera.is_position_behind(center):
			continue
		var p = camera.unproject_position(center)
		var actor = app.living.get(s.id)
		if actor and actor.seal.visible:
			var mark = camera.unproject_position(actor.seal.global_position)
			var r = clampf(height * .353 / maxf(1., camera.global_position.distance_to(center)), 12., 42.)
			occupied.append(Rect2(mark - Vector2.ONE * r, Vector2.ONE * 2. * r))
			p.y = mark.y - r - 11.
		if s.species == 2:
			continue
		if p.x < 39 or p.y < 55 or p.x > width - 39 or p.y > height - 69:
			continue
		if (
			(p.x < 396 and p.y < 144)
			or (p.x < 431 and p.y < 227)
			or (p.x > width - 480 and p.y < 248)
			or (absf(p.x - cx) < 254 and p.y < 111 and g.boss)
		):
			continue
		if (app.profile.options.hints or g.ready()) and p.x < 358 and p.y < 307:
			continue
		if absf(p.x - cx) < 232. and banner_age > .0 and absf(p.y - height * .192) < 85.:
			continue
		if p.distance_to(aim + Vector2(0., 43.)) < 117.:
			continue
		var focused = s == g.selected
		var special = s.species in [3, 4]
		var w = 175 if s.affix else 139 if special else 91 if focused else 73
		if p.x < w * .5 + 12 or p.x > width - w * .5 - 12:
			continue
		var rect = Rect2(p.x - w * .5 - 3, p.y - 34, w + 6, 39)
		if occupied.any(func(old): return old.intersects(rect)):
			continue
		occupied.append(rect)
		if focused or not g.auto_hunt or s.hp == s.maximum or special:
			var label = g.title(s.species)
			if special:
				label = g.Pressure.NAMES[s.affix] + ("精英 · " if s.species == 3 else "稀有 · ") + label
				slot(Rect2(p.x - w * .5 - 2, p.y - 34, w + 4, 26), Color(VOID, .761), Color(GOLD, .389), 4.)
			var tone = GRADES[2] if s.species == 3 else GOLD if focused or special else WHITE
			words(label, p.x, p.y - 20, 16, g.Pressure.TONES[s.affix] if s.affix else tone, HEAVY)
		gauge(
			p.x - w / 2.,
			p.y - 4,
			w,
			4.33,
			float(s.hp) / s.maximum,
			Color("#b73122"),
			Color("#fa7452"),
			false
		)
		if s.guard > 0.:
			stroke(p.x - w * .5, p.y + 7., p.x - w * .5 + w * s.guard / 32., p.y + 7., GOLD, 2.7)
		if s.conductive > .0:
			stroke(p.x - w * .5, p.y + 3., p.x - w * .5 + w * s.conductive / 6., p.y + 3., CHARGE, 2.7)
			diamond(p.x + w * .5 + 6, p.y - 15., 4.7, CHARGE)
		if focused:
			diamond(p.x - w / 2. - 7, p.y - 2, 3.913, GOLD)
			diamond(p.x + w / 2. + 7, p.y - 2, 3.913, GOLD)
	travel.labels(self, false, occupied)
	app.people.draw_labels(self, occupied)
	if app.profile.options.numbers:
		for row in resolve_glyphs(occupied):
			scores.draw(self, row)


func receipts():
	for j in awards.size():
		var prize0 = awards[j]
		var opacity = 1. - smoothstep(prize0.span - .51, prize0.span, prize0.t)
		var y = height - 379. - j * 29.
		var tone = Color(prize0.tone, opacity)
		gradient(Rect2(26, y - 14, 283, 28), Color(VOID, .77 * opacity), Color(VOID, .0))
		diamond(41, y, 3.697, tone)
		words(prize0.label, 55, y, 16, tone, TEXT, -1)
	for j in loot_lines.size():
		var line = loot_lines[j]
		var alpha = 1. - smoothstep(line.span - .42, line.span, line.t)
		var x = 35 - (1. - smoothstep(.0, .221, line.t)) * 34.
		var y = height - 201. - j * 62.
		var col = GRADES[line.rank]
		gradient(Rect2(x - 12, y - 26, 268, 52), Color(VOID, .833 * alpha), Color(VOID, .0))
		item_seal(Vector2(x + 17, y), 20, line.slot, line.rank, alpha, line.family)
		words(line.name, x + 52, y - 11, 18, Color(col, alpha), BRUSH, -1)
		words(line.detail, x + 52, y + 11, 15, Color(WHITE, alpha), TEXT, -1)


func combo():
	if streak < 2 or not app.profile.options.numbers:
		return
	var elapsed = g.clock - last_contact
	var a = 1. - smoothstep(1.44, LINK_TIME, elapsed)
	var c = Color(CHARGE if thunder_combo else GOLD, a)
	var x = width - 101.
	var y = 301.
	var beat = 1. - smoothstep(.0, .197, elapsed)
	var left = x - 122.
	gradient(Rect2(left - 39., y - 32., 208., 75.), Color(VOID, .0), Color(VOID, .677 * a))
	words(str(streak), x + 2., y - 2., roundi(44. + 11. * beat), c, BRUSH, 1)
	words("连击", x + 33., y + 5., 19, Color(WHITE, a), BRUSH)
	stroke(left + 19., y + 29., x + 53., y + 29., Color(VOID, .81 * a), 2.7)
	var pos = x + 53. - 156. * (1. - elapsed / LINK_TIME)
	stroke(pos, y + 29., x + 53., y + 29., c, 1.92)
	diamond(pos, y + 29., 3.69, c)


func combat():
	var opt = app.profile.options
	gradient(Rect2(0, 0, width, 174), Color("#051a2374"), Color("#05162000"), true)
	gradient(Rect2(0, height - 176, width, 176), Color("#00111900"), Color("#00141cb9"), true)
	if damage > 0.:
		for side in [-1, 1]:
			gradient(
				Rect2(0 if side < 0 else width, 0, -side * 198, height),
				Color(.743, .062, .036, damage * .606),
				Color(ROSE, 0.)
			)
	world_labels()
	if zoom_age > .0:
		var fade = smoothstep(0., .326, zoom_age)
		var y = cy + 116.
		slot(Rect2(cx - 94., y - 16., 188., 32.), Color(VOID, .79 * fade), Color(GOLD, .4 * fade), 16.)
		words("视距 %.1f 米    ·    0 复位" % app.camera.desired, cx, y, 16, Color(WHITE, fade), TEXT)
	identity()
	compass()
	target_bar()
	icons()
	var innate = lineage_bar() if g.realm > 4 and g.zone != 4 else -1
	mission()
	combo()
	receipts()
	var notes = PackedStringArray()
	if g.arts.pills[0]:
		notes.append("回春丹 ×%d" % g.arts.pills[0])
	if g.arts.meals[0]:
		notes.append("破军 %d斩" % g.arts.meals[0])
	if g.arts.meals[1]:
		notes.append("凝神 %d斩" % g.arts.meals[1])
	if innate >= 0:
		gradient(Rect2(35, 344, 462, 64), Color(VOID, .93), Color(VOID, .24))
		words(
			"%s   ·   冷却 %.1f 秒" % [g.Ascent.ARTS[innate], g.lineage.RECOVERY[innate]],
			49,
			360,
			17,
			g.Ascent.TONES[innate],
			HEAVY,
			-1
		)
		words(g.Ascent.DETAILS[innate], 49, 388, 16, WHITE, TEXT, -1)
	elif notes.size():
		gradient(Rect2(35, 343, 311, 33), Color(VOID, .72), Color(VOID, .0))
		words("    ".join(notes), 49, 359, 15, JADE, HEAVY, -1)
	var tracked = -1 if g.rite.active() or g.isolated() else g.journal.target(g.zone)
	if tracked >= 0 and innate < 0:
		var text = (
			"定向寻%s   ·   再胜 %d 次必得" % [g.EQUIPMENT[tracked], g.journal.remaining(g.zone, g.journal.ordeal)]
		)
		var y = 391 if notes.size() else 359
		gradient(Rect2(35, y - 15, 301, 31), Color(VOID, .742), Color(VOID, .0))
		words(text, 49, y, 16, GOLD, HEAVY, -1)
	if g.clock < 10.66 and opt.hints:
		var c = Color(WHITE, 1. - smoothstep(8.6, 10.66, g.clock))
		words("WASD 移动    拖动转向    滚轮缩放    0 复位    H 隐藏界面", 37, height - 117, 16, c, TEXT, -1)
	if g.revive > 0.:
		gradient(Rect2(0, cy - 115, width, 234), Color(VOID, .654), Color(VOID, .234), true)
		words("凝神回气", cx, cy - 18, 39, GOLD, BRUSH)
		words("%.1f 秒后重返" % g.revive + Atlas.name_of(g.zone), cx, cy + 38, 20, WHITE, TEXT)
	elif g.mandate.active():
		voyage.counter(self)
	elif banner_age > 0.:
		var alpha = minf(smoothstep(.0, .223, banner_age), smoothstep(.0, .139, banner_span - banner_age))
		var y = height * .192
		gradient(Rect2(cx - 226, y - 33, 226, 86), Color(VOID, .0), Color(VOID, alpha * .69))
		gradient(Rect2(cx, y - 33, 226, 86), Color(VOID, alpha * .69), Color(VOID, .0))
		var span = maxf(
			103., BRUSH.get_string_size(announcement, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x * .5 + 17.
		)
		studs(cx, y - 4, span + 70, span, Color(GOLD, alpha))
		words(announcement, cx, y - 5, 34, Color(GOLD, alpha), BRUSH)
		words(subheading, cx, y + 31, 17, Color(WHITE, alpha), TEXT)
	if alert_age > 0.:
		var opacity = smoothstep(.0, .22, alert_age)
		var y = height - 149
		gradient(Rect2(cx - 188, y - 19, 188, 39), Color(VOID, 0.), Color(VOID, .812 * opacity))
		gradient(Rect2(cx, y - 19, 188, 39), Color(VOID, .812 * opacity), Color(VOID, .0))
		words(alert, cx, y, 17, Color(WHITE, opacity), TEXT)


func pause():
	var p = app.profile.options
	var play = app.return_mode == "play"
	draw_rect(Rect2(0, 0, width, height), Color("#020912aa"))
	var rect = Rect2(cx - 464, cy - 362, 928, 724)
	zone("block", rect)
	slot(rect, Color("#071b22f7"), Color(GOLD, .844), 20.)
	slot(rect.grow(-8.), Color(VOID, 0.), Color(GOLD, .412), 16.)
	gradient(Rect2(cx - 443, cy - 337, 886, 209), Color("#2244475b"), Color(VOID, 0.), true)
	words("松 风 小 憩" if play else "游 戏 设 置", cx, cy - 289, 33, GOLD, BRUSH)
	studs(cx, cy - 288, 304, 113)
	stroke(cx, cy - 209, cx, cy + 157, Color(GOLD, .311))
	var x = cx - 402.
	var y = cy - 204.
	words("操  作", x, y - 10, 22, WHITE, BRUSH, -1)
	var book = [
		["W A S D", "移动，结束自动修行"],
		["拖动转向", "滚轮或 - / = 缩放，0 复位"],
		["左键 / J", "出剑，长按连击"],
		["点选妖灵", "追击目标，Tab 切换锁定"],
		["Q / E / R", "飞剑 / 环斩 / 满剑意绝技"],
		["Z X V G", "随突破依次解锁四式"],
		["4 至 8", "雷诀，先按 4 挂印再按 5 引爆"],
		["空格", "踏风闪避，躲开红色预警"],
		["U / K", "自动修行 / 境界突破"],
		["B / I / F4", "装备 / 图鉴 / 流派配装"],
		["N / O", "换招、灵宠、丹药 / 妖录"],
		["C / T / H", "战报 / 角色赏鉴 / 隐藏界面"],
		["M / F / P", "地图 / 御剑起落 / 巡游"]
	]
	for i in book.size():
		var row = y + 36. + i * 26.7
		words(book[i][0], x, row, 17, GOLD, HEAVY, -1)
		words(book[i][1], x + 117, row, 17, WHITE, TEXT, -1)
	var fullscreen = app.get_window().mode == Window.MODE_FULLSCREEN
	var entries = [
		["quality", "画面品质", QUALITY[p.quality]],
		["window", "显示模式    F11", "全屏" if fullscreen else "窗口"],
		["music", "背景音乐", p.music],
		["sound", "环境与战斗音效", p.sound],
		["shake", "战斗运镜", p.shake],
		["hitstop", "命中停顿", ["关", "轻快", "厚重"][p.hitstop]],
		["numbers", "伤害数字", p.numbers],
		["hints", "入场操作提示", p.hints],
		["night", "光照    L", "月夜" if p.night else "清晨"],
		["visitors", "江湖同道 · 单机模拟", p.visitors]
	]
	var col = cx + 51.
	words("偏  好", col, y - 10, 22, WHITE, BRUSH, -1)
	for i in entries.size():
		var entry = entries[i]
		var center = y + 32. + i * 36.
		var state = entry[2]
		var label = state if state is String else ("开" if state else "关")
		words(entry[1], col, center, 17, WHITE, TEXT, -1)
		button(entry[0], label, Rect2(cx + 268, center - 16, 130, 32), false, "", 18)
		if state is bool:
			diamond(cx + 285, center, 4., JADE if state else Color(DIM, .355))
	var x0 = cx - 400.
	stroke(x0, cy + 181, cx + 400, cy + 181, Color(GOLD, .373))
	var warning = "已暂停，等级、装备与各界进度自动保存在本机" if play else "进度自动保存在本机"
	if not app.campaign.is_empty():
		warning = "独立试玩不保存进度和设置，回到标题即可恢复原角色"
	words(warning, cx, cy + 216, 17, DIM, TEXT)
	shortcut("stats", "帧率", "F3", cx - 401, cy + 283, 133.)
	button("back", "继续试剑" if play else "返回", Rect2(cx - 204, cy + 256, 217, 54), true, "Esc", 21)
	button(
		"home" if play else "quit",
		"结束试玩" if not app.campaign.is_empty() else "回到标题" if play else "退出游戏",
		Rect2(cx + 31, cy + 256, 173, 54),
		false,
		"",
		20
	)


func flight():
	gradient(Rect2(0, 0, width, 140), Color("#03141e9c"), Color("#05152000"), true)
	gradient(Rect2(0, height - 158, width, 158), Color("#06151900"), Color("#02161df5"), true)
	shortcut("back", "返回", "Esc", 42, 53, 134.)
	shortcut("night", "清晨" if app.profile.options.night else "月夜", "L", 191, 53, 111.)
	var ride = app.ride
	var u = ride.progress()
	var info = "松风台"
	if u > .833:
		info = "归鹤门"
	elif u > .64:
		info = "凌云阁"
	elif u > .344:
		info = "丹枫屿"
	elif u > .065:
		info = "照水长桥"
	words(info, cx, 54, 27, WHITE, BRUSH)
	studs(cx, 53, 187, 83, Color(GOLD, .865))
	var y = height - 57.
	shortcut("hold", "继续巡游" if ride.halted else "悬停", "Space", 41, y, 181)
	shortcut("chase", "重置视角", "C", 236, y, 154)
	words("拖动环视    滚轮缩放    H 隐藏界面", width - 45, y, 17, WHITE, TEXT, 1)
	words("御 剑 巡 游", cx, y - 23, 21, GOLD, BRUSH)
	var r = 201.
	stroke(cx - r, y + 12, cx + r, y + 12, Color(GOLD, .429), 1.7)
	stroke(cx - r, y + 12, cx - r + 2. * r * u, y + 12, JADE, 2.14)
	for at in [.0, .065, .344, .64, .833, 1.]:
		diamond(cx - r + 2. * r * at, y + 12, 4., JADE if at < u else GOLD)
	diamond(cx - r + 2. * r * u, y + 12, 6., WHITE, 1.34)
