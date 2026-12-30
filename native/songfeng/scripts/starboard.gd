extends RefCounted
## The preview runs inside its own small world. It uses the same animated
## skeleton as combat, never an enemy from the suspended encounter.
const Atlas = preload("res://scripts/atlas.gd")
const Hunts = preload("res://scripts/hunts.gd")
const Incursion = preload("res://scripts/incursion.gd")
const Puppet = preload("res://scripts/spirits.gd")
const Trial = preload("res://scripts/trial.gd")
const ICONS = ["潮", "雷", "火", "星"]
const TRAITS = ["气血降至 42% 时获得护盾，持续 3.6 秒", "雷法命中四次，落雷给周围敌人挂印", "亲手斩妖时回血，余烬在原地炸开", "招式命中六次，引星坠落轰击附近敌人"]
var index = 0
var inspect = 0
var stage
var camera
var actor
var display
var hint = ""
var angle = .0


func open(app, preferred = -1):
	var fight = app.game.incursion
	index = preferred if preferred >= 0 else fight.index if fight.active() else 0
	hint = ""
	stage = SubViewport.new()
	stage.size = Vector2i(576, 408)
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.msaa_3d = Viewport.MSAA_2X if app.profile.options.quality else Viewport.MSAA_DISABLED
	app.add_child(stage)
	camera = Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45., -38., 0.)
	light.light_energy = .96
	stage.add_child(light)
	choose(app, index)


func close():
	if stage:
		stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
		stage.queue_free()
	stage = null
	actor = null
	camera = null
	display = null


func choose(app, i):
	if i < 0 or i >= Hunts.NAMES.size():
		return
	index = i
	hint = ""
	inspect = mini(index, 3)
	preview(app, inspect)


func preview(app, k):
	if actor:
		actor.free()
	display = Trial.Spirit.new()
	display.species = 2
	display.guardian = k
	display.district = [2, 7, 9, 13][k]
	display.maximum = 100
	display.hp = 100
	display.age = 3.17
	display.id = k
	display.face = Vector2.DOWN
	actor = Puppet.new()
	stage.add_child(actor)
	actor.setup(display, app.land, app.blades)
	actor.scale = Vector3.ONE / display.size()
	actor.shadow.hide()
	actor.mantle.hide()
	camera.size = [5.36, 5.12, 8.32, 5.84][k]
	angle = .47
	for j in 14:
		advance(.032)


func advance(dt: float):
	if not actor:
		return
	display.age += dt
	actor.advance(dt, display)
	var at = Vector3(.0, [1.843, 1.88, 2.39, 2.16][display.guardian], .0)
	angle += dt * .415
	var rot = .38 + .496 * sin(angle)
	camera.position = at + Vector3(sin(rot) * 8., 1.422, cos(rot) * 8.)
	camera.look_at(at)


func key(app, code):
	match code:
		KEY_F5, KEY_ESCAPE:
			app.tap("back")
		KEY_UP, KEY_DOWN:
			app.tap("hunt" + str(posmod(index + (-1 if code == KEY_UP else 1), 6)))
		KEY_TAB, KEY_RIGHT, KEY_LEFT:
			app.tap("portrait_next")
		KEY_ENTER, KEY_KP_ENTER:
			app.tap("solo")
		KEY_U:
			app.tap("repeat")
		_:
			if code >= KEY_1 and code <= KEY_6:
				app.tap("hunt" + str(code - KEY_1))


func tap(app, id: String):
	var g = app.game
	var h = g.hunts
	if id == "portrait_next":
		var list = Hunts.LINEUP[index]
		preview(app, list[(list.find(display.guardian) + 1) % list.size()])
	elif id.begins_with("hunt"):
		choose(app, int(id.substr(4)))
	elif id.begins_with("jade"):
		var k = int(id.substr(4))
		if k < 0 or k >= 4:
			return
		inspect = k
		if not h.rank(k):
			hint = "通关「" + Hunts.NAMES[k] + "」可得"
		elif h.equip(-1 if h.equipped == k else k):
			hint = ("已摘下" if h.equipped < 0 else "已佩戴") + Hunts.SIGILS[k] + "星珏"
			app.profile.write(g)
			app.song.play("jade", .39)
	elif id == "withdraw" and g.incursion.active():
		var zone = g.zone
		app.resume_game()
		app.start(false, zone)
	elif id == "solo" or id == "repeat":
		if not h.allowed(g, index):
			hint = h.gate(g, index)
			return
		app.resume_game()
		app.start(id == "repeat", h.site(index), Vector2.INF, false, -1, index)


func icon(h, k, center, r, lit):
	var c = Hunts.TONES[k] if lit else h.DIM
	h.draw_circle(center, r + 1., Color("#05141d"))
	h.draw_arc(center, r, 0., TAU, 52, Color(c, .68), 1., true)
	for j in 4:
		var a = j * PI * .5 + .066
		h.draw_arc(center, r * .88, a, a + 1.48, 18, Color(c, .69), 2., true)
		var v = center + Vector2.RIGHT.rotated(a - .066) * r * .88
		h.diamond(v.x, v.y, 2.5, c)
	h.draw_circle(center, r * .753, Color(c, .212 if lit else .076))
	h.words(ICONS[k], center.x, center.y, int(r * .958), c, h.BRUSH)


func draw(h):
	var g = h.g
	var b = g.hunts
	var x = h.cx - 613.
	var y = h.cy - 372.
	var rect = Rect2(x, y, 1226, 744)
	var k = display.guardian
	var tone = Hunts.TONES[k]
	h.draw_rect(Rect2(0, 0, h.width, h.height), Color("#02131bbd"))
	h.zone("block", rect)
	h.slot(rect, Color("#06191ffb"), Color(h.GOLD, .89), 20)
	h.slot(rect.grow(-8), Color.TRANSPARENT, Color(h.GOLD, .32), 16)
	h.gradient(Rect2(x + 16, y + 16, 1194, 255), Color("#203d52aa"), Color(h.VOID, .0), true)
	h.shortcut("back", "返回", "Esc", x + 37, y + 54, 137.)
	h.words("星 灾 天 关", h.cx, y + 54, 34, h.GOLD, h.BRUSH)
	h.studs(h.cx, y + 54, 191, 107)
	h.words(
		"独立试玩  ·  不写存档" if not h.app.campaign.is_empty() else "三境同时开启   ·   战斗中轮换",
		x + 1185,
		y + 51,
		17,
		h.WHITE,
		h.TEXT,
		1
	)
	h.stroke(x + 34, y + 95, x + 1192, y + 95, Color(h.GOLD, .51))
	h.stroke(x + 405, y + 105, x + 405, y + 704, Color(h.GOLD, .41))
	h.words("野外星灾", x + 44, y + 126, 22, h.GOLD, h.BRUSH, -1)
	h.words(
		"%02d:%02d 后迁移" % [b.remaining() / 60, b.remaining() % 60], x + 381, y + 126, 17, h.JADE, h.HEAVY, 1
	)
	h.words("天关连战", x + 44, y + 419, 22, h.GOLD, h.BRUSH, -1)
	h.words("三灾各平一次后开启", x + 381, y + 419, 16, h.DIM, h.TEXT, 1)
	for i in 6:
		var yy = y + 187 + i * 81 + (51 if i >= 3 else 0)
		var box = Rect2(x + 37, yy - 35, 348, 70)
		var hot = h.zone("hunt" + str(i), box)
		var selected = index == i
		var allow = b.allowed(g, i)
		var tint = Hunts.TONES[mini(3, i)]
		h.slot(
			box,
			Color(tint, .14 if selected else .073) if selected or hot else Color("#0f282f"),
			Color(tint, .927 if selected or hot else .229),
			7.
		)
		if selected:
			h.diamond(x + 38, yy, 5.6, tint)
		h.keycap(str(i + 1), x + 68, yy, selected)
		h.words(Hunts.NAMES[i], x + 101, yy - 11, 21, tint if selected or allow else h.DIM, h.BRUSH, -1)
		h.words(
			"%s   ·   %d级" % ([Atlas.name_of(b.site(i)), b.required(i)]),
			x + 101,
			yy + 15,
			15,
			h.DIM,
			h.TEXT,
			-1
		)
		var count = b.wins[i]
		var flag = "已平 %d" % count if count else "可挑战"
		h.words(flag if allow else b.gate(g, i), x + 370, yy, 15, h.JADE if allow else h.FAWN, h.HEAVY, 1)
	h.words("数字 1 – 6 选战    ·    开战后地点固定", x + 209, y + 702, 16, h.DIM, h.TEXT)
	var left = x + 425
	var center = Vector2(left + 183, y + 269)
	for j in 5:
		h.draw_circle(center, 142. - j * 16, Color(tone, .026))
	h.draw_arc(center, 137., .0, TAU, 112, Color(tone, .41), 1.16, true)
	h.draw_arc(center, 128., .0, TAU, 112, Color(h.GOLD, .19), 1.11, true)
	for j in 32:
		var a = h.time * .096 + j * TAU / 32.
		var v = center + Vector2.RIGHT.rotated(a) * 137.
		h.diamond(v.x, v.y, 3.6 if j % 4 == 0 else 1.532, Color(tone, .84 if j % 4 == 0 else .461))
		if j % 4 == 0:
			h.draw_line(v, center + Vector2.RIGHT.rotated(a + PI * .75) * 137., Color(tone, .163), 1., true)
	var portrait = Rect2(center.x - 187, center.y - 133, 374, 265)
	h.draw_texture_rect(stage.get_texture(), portrait, false)
	if index >= 3:
		var hit = h.zone("portrait_next", Rect2(left, y + 122, 369, 311))
		h.words("点按切换首领   ·   Tab", center.x, y + 422, 16, tone if hit else h.DIM, h.TEXT)
	else:
		h.words(Incursion.TITLES[k], center.x, y + 422, 18, tone, h.BRUSH)
	var desc = x + 806
	h.words(Hunts.NAMES[index], desc, y + 139, 30, h.WHITE, h.BRUSH, -1)
	h.words(
		"%d秒  ·  %d战" % [Hunts.LIMITS[index], Hunts.LINEUP[index].size()],
		x + 1182,
		y + 139,
		18,
		h.GOLD,
		h.HEAVY,
		1
	)
	h.words(Hunts.TITLES[k], desc, y + 190, 23, tone, h.BRUSH, -1)
	h.words(Incursion.CLUES[k], desc, y + 227, 16, h.WHITE, h.TEXT, -1)
	h.words("半血护阵   ·   " + Incursion.SEALS[k], desc, y + 256, 16, h.WHITE, h.TEXT, -1)
	h.words("二重起留意延迟追击，破甲可打断" if index >= 4 else "看到红圈时移出或按空格闪避", desc, y + 285, 16, h.DIM, h.TEXT, -1)
	h.stroke(desc, y + 310, x + 1184, y + 310, Color(h.GOLD, .33))
	var win = b.best[index]
	h.words("最快   %.1f 秒" % (win * .1) if win else "最快   待首通", desc, y + 338, 18, h.GOLD, h.BRUSH, -1)
	h.words(("首通" if index < 3 else "末战") + "必掉仙品", x + 1182, y + 338, 17, h.GRADES[4], h.HEAVY, 1)
	if b.allowed(g, index):
		h.button("solo", "手动挑战", Rect2(desc, y + 365, 183, 55), false, "Enter", 18)
		h.button("repeat", "挂机连战", Rect2(desc + 194, y + 365, 184, 55), true, "U", 19)
	else:
		h.slot(Rect2(desc, y + 365, 378, 55), Color("#1e292c"), Color(h.GOLD, .431))
		h.words("解锁条件    ·    " + b.gate(g, index), desc + 189, y + 392, 19, h.GOLD, h.BRUSH)
	h.stroke(left, y + 453, x + 1184, y + 453, Color(h.GOLD, .42))
	h.words("星 珏", left + 9, y + 484, 23, h.GOLD, h.BRUSH, -1)
	h.words("点击佩戴或摘下   ·   同款自动升阶", left + 104, y + 484, 16, h.DIM, h.TEXT, -1)
	h.words(
		"通关必得   %s星珏 ×%d" % [Hunts.SIGILS[mini(index, 3)], maxi(1, index - 2)],
		x + 1182,
		y + 484,
		17,
		Hunts.TONES[mini(3, index)],
		h.HEAVY,
		1
	)
	var chosen = inspect
	for j in 4:
		var xx = left + 193 * j
		var r = b.rank(j)
		var box = Rect2(xx, y + 511, 180, 77)
		var hot = h.zone("jade" + str(j), box)
		if hot:
			chosen = j
		var color = Hunts.TONES[j]
		var on = b.equipped == j
		h.slot(box, Color(color, .18 if on else .061), Color(color, 1. if on or hot else .36))
		icon(h, j, Vector2(xx + 37, y + 550), 25., bool(r))
		h.words(Hunts.SIGILS[j] + ("  ·  戴" if on else ""), xx + 74, y + 535, 19, color, h.BRUSH, -1)
		h.words(
			"%d阶  ·  %d枚" % [r, b.copies(j)] if r else "未获得",
			xx + 74,
			y + 565,
			15,
			h.JADE if on else h.DIM,
			h.TEXT,
			-1
		)
	var rank = b.rank(chosen)
	h.words(
		Hunts.SIGILS[chosen] + "    " + TRAITS[chosen],
		left + 8,
		y + 621,
		17,
		Hunts.TONES[chosen],
		h.HEAVY,
		-1
	)
	h.words(
		"升阶还需 %d 枚" % (Hunts.COST[rank] - b.copies(chosen)) if rank < 5 else "已满五阶",
		x + 1183,
		y + 621,
		16,
		h.DIM,
		h.TEXT,
		1
	)
	h.stroke(left, y + 652, x + 1184, y + 652, Color(h.GOLD, .36))
	var note = (
		hint
		if hint
		else (
			"正在挑战  ·  " + Hunts.NAMES[g.incursion.index]
			if g.incursion.active()
			else "战斗中按 U 切换自动修行，按 F5 更换挑战"
		)
	)
	h.words(note, left + 8, y + 688, 17, h.JADE, h.TEXT, -1)
	if g.incursion.active():
		h.button("withdraw", "退出本场", Rect2(x + 1027, y + 666, 156, 44), false, "", 18)
