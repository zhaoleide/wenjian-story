extends Control
## The whole overlay uses the same logical canvas as pointer hit testing.
const TEXT = preload("res://fonts/Mist.otf")
const HEAVY = preload("res://fonts/Bronze.otf")
const BRUSH = preload("res://fonts/Pine.otf")
const FACE = preload("res://art/jianxian.webp")
const ARTS = preload("res://art/arts.webp")
const LOOT = preload("res://art/relics.webp")
const LOGO = preload("res://art/logo.webp")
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
const GRADES = [Color("#78e7ad"), Color("#82cfff"), Color("#dca4ff"), Color("#ffca64")]
const SLOT_ICON = [0, 2, 1, 3]
const KEY_NAMES = ["J", "Q", "E", "R", "Space"]
const ACTIONS = ["strike", "lance", "spin", "sky", "dodge"]
const POSES = ["静候", "疾行", "引剑", "横扫", "破空", "守势", "御风"]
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
var loot_lines = []
var pointer = false
var current_zone = ""
var total_start = 0
var equip_new = false
var metrics = false
var performance_clock = 0
var frame_count = 0
var frame_fps = .0
var frame_time = .0
var forge_tip = ""
var forge_time = 0.


func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	forge_time = maxf(0., forge_time - dt)
	if app.mode == "play":
		alert_age = maxf(0., alert_age - dt)
		banner_age = maxf(0., banner_age - dt)
		damage = maxf(0., damage - dt * 2.99)
		if banner_age <= 0. and not pending.is_empty():
			var next = pending.pop_front()
			announce(next[0], next[1], next[2])
		for list in [glyphs, loot_lines]:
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


func reset():
	alert_age = 0.
	banner_age = 0.
	pending.clear()
	glyphs.clear()
	loot_lines.clear()
	zones.clear()
	damage = 0.
	equip_new = false


func notice(title: String, duration = 2.):
	alert = title
	alert_age = duration
	alert_len = duration


func announce(label: String, extra: String, span: float, urgent = false):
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
			"world": Vector3(p.x, y, p.y),
			"label": label,
			"tone": color,
			"size": font_size,
			"span": life,
			"offset": offset
		}
	)


func handle(e: Dictionary):
	match e.kind:
		"hit":
			damage_text(
				e.at,
				e.size * 1.701,
				str(e.value),
				GOLD if e.critical else WHITE,
				45 if e.critical else 29,
				.631,
				((e.id * 29 + g.marks * 19) % 92) - 46.
			)
		"wound":
			damage = .656
			damage_text(e.at, 1.925, "-" + str(e.value), ROSE, 31, .57, -32.)
		"evade":
			damage_text(e.at, 1.91, "闪避", JADE, 26, .526, 19.)
		"kill":
			damage_text(e.at, 1.016, "阅历 +" + str(e.gain), JADE, 17, .807, 31.)
		"spawn":
			if e.species == 2:
				announce("霜华现身", "留意脚下的赤色法阵", 1.681, true)
		"level":
			last_crest = g.level
			if not g.boss and not g.boss_ready and g.next_gate <= 0.:
				announce("境界提升", "云行舟   " + str(e.value) + " 级", 1.214)
		"round":
			notice("松风台  ·  第 " + str(g.stage) + " 层", 1.57)
		"break":
			announce("破阵", "霜华已退   ·   第 " + str(e.stage) + " 层即将开启", 1.96, true)
		"gear":
			if e.improved:
				equip_new = true
			var txt = g.tag(e.slot, e.rank)
			var info = "已装备  +" + str(e.delta) if e.improved else "化为灵玉  +" + str(e.rating)
			loot_lines.push_front(
				{"name": txt, "detail": info, "t": 0., "span": 3.67, "slot": e.slot, "rank": e.rank}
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
	return box.has_point(cursor) and (not circular or box.get_center().distance_to(cursor) < box.size.x * .54)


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


func medallion(p: Vector2, r: float, tex: Texture2D, tile: int = -1, fade = 1., angle = 0.):
	var pt = PackedVector2Array()
	var uv = PackedVector2Array()
	var offset = Vector2(.5, .5) if tile < 0 else Vector2(tile % 4 + .5, floori(tile / 4.) + .5) * .25
	for j in 48:
		var d = Vector2.from_angle(j * TAU / 48)
		pt.append(p + r * d)
		uv.append(offset + d.rotated(angle) * (.492 if tile < 0 else .122))
	draw_polygon(pt, PackedColorArray([Color(1., 1., 1., fade)]), uv, tex)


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
	var offset = (11 if key.length() <= 2 else 18) if key else 0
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
	if app.hidden:
		return
	match app.mode:
		"home":
			home()
		"play":
			combat()
		"gear":
			equipment()
		"photo":
			photo()
		"flight":
			flight()
		"pause":
			pause()
	if metrics:
		var actual = DisplayServer.window_get_size()
		var backend = RenderingServer.get_current_rendering_driver_name()
		var dims = str(actual.x) + " × " + str(actual.y) + "   " + backend.capitalize()
		var stats = ("%.1f FPS    %.1f ms" % [frame_fps, frame_time]) if frame_time > 0. else "正在测量"
		var y = 173. if app.mode == "play" else 132.
		slot(Rect2(33, y - 13, 221, 69), Color("#061a21ee"), Color(GOLD, .538), 5.)
		words(stats, 49, y + 6, 17, JADE, HEAVY, -1)
		words(dims, 49, y + 34, 15, DIM, TEXT, -1)
	if app.profile.failed:
		words("本机存档写入失败", cx, height - 29, 17, ROSE, HEAVY)


func home():
	var center = width * .228
	gradient(Rect2(0, 0, width * .606, height), Color("#03171bee"), Color("#07192000"))
	gradient(Rect2(0, 0, width * .465, height), Color("#00101598"), Color("#030c1200"))
	gradient(Rect2(0, height * .79, width, height * .21), Color("#0e171a00"), Color("#05151ab3"), true)
	var middle = height * .467
	if app.profile.recovered:
		words("已从本机备份恢复进度", center, middle + 334, 17, JADE, TEXT)
	logo.size = Vector2(473., 158.)
	logo.position = Vector2(roundf(center - 236.5), roundf(middle - 223))
	studs(center, middle - 24, 155, 74)
	words("松 风 台", center, middle - 25, 30, GOLD, BRUSH)
	var status = (
		"第 " + str(g.stage) + " 层    ·    云行舟 " + str(g.level) + " 级" if g.kills > 0 else "云行舟    ·    枫下试剑"
	)
	words(status, center, middle + 32, 19, DIM, BRUSH)
	button("enter", "入 境 试 剑", Rect2(center - 161, middle + 99, 322, 65), true, "Enter", 25)
	button("farm", "自动修行", Rect2(center - 161, middle + 187, 155, 51), false, "U", 19)
	button("photo", "角色赏鉴", Rect2(center + 6, middle + 187, 155, 51), false, "T", 19)
	button("flight", "御 剑 巡 游", Rect2(center - 161, middle + 257, 322, 49), false, "F", 19)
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
		"阅历   " + str(g.xp) + " / " + str(g.next_level()) if g.level < 99 else "境界圆满",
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
	for s in g.foes:
		var p = c + ((s.pos - g.pos).rotated(yaw) * 3.443).limit_length(55.32)
		if s.species == 2:
			diamond(p.x, p.y, 8., GOLD)
			diamond(p.x, p.y, 4., Color("#e24539"))
		else:
			draw_circle(p, 3.3, ROSE)
	var ahead = g.face.rotated(yaw)
	var side = ahead.orthogonal()
	draw_colored_polygon(
		PackedVector2Array(
			[c + ahead * 11., c - ahead * 7. + side * 7., c - ahead * 4., c - ahead * 7. - side * 7.]
		),
		JADE
	)
	var x = width - 204.
	words("松风台", x, 47, 26, WHITE, BRUSH, 1)
	words("第 " + str(g.stage) + " 层", x, 81, 18, GOLD, BRUSH, 1)
	var goal = "肃清妖灵   " + str(g.count) + " / " + str(g.threshold())
	if g.boss:
		goal = "击败五尾灵君"
	elif g.boss_ready:
		goal = "灵君将至"
	elif g.next_gate > 0.:
		goal = "阵法重启中"
	words(goal, x, 112, 17, WHITE, TEXT, 1)
	words("本次斩妖  " + str(g.sessions), x, 141, 15, DIM, TEXT, 1)


func target_bar():
	var s = g.boss
	if not s:
		return
	gradient(Rect2(cx - 296, 0, 592, 122), Color("#0a1923b9"), Color("#04151b00"), true)
	words(TRIAL.NAMES[2], cx, 45, 26, WHITE, BRUSH)
	studs(cx, 44, 215, 146, GOLD)
	gauge(cx - 223, 72, 446, 10, float(s.hp) / s.maximum, Color("#aa4433"), Color("#ff9769"))
	diamond(cx - 231, 77, 6, GOLD)
	diamond(cx + 231, 77, 6, GOLD)
	words(str(s.hp) + " / " + str(s.maximum), cx, 96, 15, WHITE, HEAVY)


func icons():
	var centers = [
		Vector2(width - 98., height - 102.),
		Vector2(width - 385., height - 89.),
		Vector2(width - 293., height - 89.),
		Vector2(width - 199., height - 97.),
		Vector2(width - 92., height - 218.)
	]
	for i in 5:
		var c = centers[i]
		var r = [49., 34., 34., 39., 31.][i]
		var hot = zone(ACTIONS[i], Rect2(c - Vector2.ONE * (r + 11.), Vector2.ONE * 2. * (r + 11.)), true)
		var lock = g.cooldowns[i] > .012
		var need = i == 3 and g.power < 100.
		var ready = i == 3 and not lock and not need
		var color0 = GOLD if i == 0 or i == 3 else Color("#b7e7dc")
		draw_circle(c, r + 6., Color(VOID, .905))
		draw_arc(c, r + 6, 0, TAU, 64, Color(color0, .637), 1.22, true)
		medallion(c, r, ARTS, TRIAL.ICONS[i])
		draw_arc(c, r + 1, .0, TAU, 64, color0, 1.52, true)
		if ready or hot:
			draw_arc(c, r + 4, .0, TAU, 72, Color(WHITE, .781 + .216 * sin(time * 4.23)), 2.11, true)
		if lock:
			var remain = g.cooldowns[i] / maxf(.001, TRIAL.DELAY[i])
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
		keycap(KEY_NAMES[i], c.x, c.y + r + 5., hot)
		var title = TRIAL.SKILLS[i]
		if hot:
			slot(Rect2(c.x - 67, c.y - r - 68, 134, 47), Color(VOID, .933), Color(GOLD, .466), 7)
			words(title, c.x, c.y - r - 45, 19, WHITE, BRUSH)
		if ready:
			diamond(c.x, c.y - r - 6., 5. + 1.46 * sin(time * 5.), GOLD)
	var y = height - 61.
	var toggle = Rect2(cx - 107, y - 26, 214, 52)
	var lit = zone("auto", toggle)
	var active = g.auto_hunt
	slot(toggle, Color("#135252ea") if active else Color("#061b24d9"), JADE if active else GOLD, 7.)
	var sigil = cx - 78
	draw_arc(Vector2(sigil, y), 10., time, TAU - .832 + time, 36, JADE if active else GOLD, 1.72, true)
	diamond(sigil, y, 4.628, JADE if active else GOLD)
	words("自动修行中" if active else "自动修行", cx - 2, y, 20, JADE if active else WHITE, BRUSH)
	keycap("U", cx + 80, y, lit)
	if lit:
		words("再次按 U 或移动即可停止" if active else "自动追击、施法并拾取装备", cx, y - 51, 16, WHITE, TEXT)
	shortcut("gear", "装备", "B", 36, y, 112)
	shortcut("photo", "赏鉴", "T", 158, y, 112)
	shortcut("pause", "设置", "Esc", 280, y, 137)
	shortcut("flight", "御剑", "F", 427, y, 112)
	if equip_new:
		draw_circle(Vector2(141, y - 16), 4.6, ROSE)


func world_labels():
	var camera = app.camera
	var aim = Vector2(cx, cy)
	for s in g.foes:
		if s.age < .329 or s.species == 2:
			continue
		var center = Vector3(s.pos.x, 2.32 if s.species == 1 else 1.753, s.pos.y)
		if camera.is_position_behind(center):
			continue
		var p = camera.unproject_position(center)
		if p.x < 39 or p.y < 55 or p.x > width - 39 or p.y > height - 69:
			continue
		if (
			(p.x < 396 and p.y < 144)
			or (p.x > width - 385 and p.y < 169)
			or (absf(p.x - cx) < 254 and p.y < 111 and g.boss)
		):
			continue
		if p.distance_to(aim + Vector2(0., 52.)) < 73.:
			continue
		var focused = s == g.selected
		var w = 91 if focused else 73
		if focused or not g.auto_hunt or s.hp == s.maximum:
			words(TRIAL.NAMES[s.species], p.x, p.y - 20, 16, GOLD if focused else WHITE, HEAVY)
		gauge(
			p.x - w / 2., p.y - 4, w, 4.33, float(s.hp) / s.maximum, Color("#b73122"), Color("#fa7452"), false
		)
		if focused:
			diamond(p.x - w / 2. - 7, p.y - 2, 3.913, GOLD)
			diamond(p.x + w / 2. + 7, p.y - 2, 3.913, GOLD)
	if app.profile.options.numbers:
		for n in glyphs:
			if camera.is_position_behind(n.world):
				continue
			var t = n.t / n.span
			var p = camera.unproject_position(n.world)
			var x = p.x + n.offset * (.71 + t)
			var y = p.y - (1. - pow(1. - t, 3.)) * 72. + 17.
			if x < 24 or x > width - 24 or y < 87 or y > height - 82:
				continue
			var alpha = 1. - smoothstep(.44, 1., t)
			var pt = roundi(n.size * (.963 + .141 * sin(PI * minf(1., t * 2.))))
			words(n.label, x, y, pt, Color(n.tone, alpha), HEAVY)


func receipts():
	for j in loot_lines.size():
		var line = loot_lines[j]
		var alpha = 1. - smoothstep(line.span - .42, line.span, line.t)
		var x = 35 - (1. - smoothstep(.0, .221, line.t)) * 34.
		var y = height - 201. - j * 62.
		var col = GRADES[line.rank]
		gradient(Rect2(x - 12, y - 26, 268, 52), Color(VOID, .833 * alpha), Color(VOID, .0))
		medallion(Vector2(x + 17, y), 20, LOOT, 4 * line.rank + SLOT_ICON[line.slot], alpha)
		draw_arc(Vector2(x + 17, y), 20., 0, TAU, 36, Color(col, alpha), 1.1, true)
		words(line.name, x + 52, y - 11, 18, Color(col, alpha), BRUSH, -1)
		words(line.detail, x + 52, y + 11, 15, Color(WHITE, alpha), TEXT, -1)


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
	identity()
	compass()
	target_bar()
	icons()
	receipts()
	if g.clock < 10.66 and opt.hints:
		var c = Color(WHITE, 1. - smoothstep(8.6, 10.66, g.clock))
		words("WASD 移动    拖动转向    滚轮缩放    H 隐藏界面", 37, height - 117, 16, c, TEXT, -1)
	if g.revive > 0.:
		gradient(Rect2(0, cy - 115, width, 234), Color(VOID, .654), Color(VOID, .234), true)
		words("凝神回气", cx, cy - 18, 39, GOLD, BRUSH)
		words("%.1f 秒后重返松风台" % g.revive, cx, cy + 38, 20, WHITE, TEXT)
	elif banner_age > 0.:
		var alpha = minf(smoothstep(.0, .223, banner_age), smoothstep(.0, .139, banner_span - banner_age))
		var y = height * .192
		gradient(Rect2(cx - 226, y - 33, 226, 86), Color(VOID, .0), Color(VOID, alpha * .69))
		gradient(Rect2(cx, y - 33, 226, 86), Color(VOID, alpha * .69), Color(VOID, .0))
		studs(cx, y - 4, 198, 103, Color(GOLD, alpha))
		words(announcement, cx, y - 5, 34, Color(GOLD, alpha), BRUSH)
		words(subheading, cx, y + 31, 17, Color(WHITE, alpha), TEXT)
	if alert_age > 0.:
		var opacity = smoothstep(.0, .22, alert_age)
		var y = height - 149
		gradient(Rect2(cx - 188, y - 19, 188, 39), Color(VOID, 0.), Color(VOID, .812 * opacity))
		gradient(Rect2(cx, y - 19, 188, 39), Color(VOID, .812 * opacity), Color(VOID, .0))
		words(alert, cx, y, 17, Color(WHITE, opacity), TEXT)


func photo():
	gradient(Rect2(0, 0, width, 139), Color("#02161b99"), Color("#00151a00"), true)
	gradient(Rect2(0, height - 168, width, 168), Color("#01111300"), Color("#05151cef"), true)
	shortcut("back", "返回", "Esc", 42, 53, 134.)
	shortcut("night", "清晨" if app.profile.options.night else "月夜", "L", 191, 53, 111.)
	words("云行舟", width - 42, 51, 29, WHITE, BRUSH, 1)
	var y = height - 58.
	shortcut("closeup", "近景", "1", 42, y, 111.)
	shortcut("fullshot", "全身", "2", 166, y, 111.)
	button("prev", "←", Rect2(cx - 179, y - 23, 58, 46), false, "", 28)
	button("next", "→", Rect2(cx + 121, y - 23, 58, 46), false, "", 28)
	studs(cx, y, 97., 56.)
	words(POSES[app.art_pick], cx, y - 1, 25, GOLD, BRUSH)
	words("拖动环视    滚轮缩放    H 隐藏界面", width - 45, y, 17, WHITE, TEXT, 1)


func equipment():
	var left = width * .52
	var span = minf(630., width * .445)
	var right = left + span
	var mid = left + .5 * span
	var top = cy - 373
	gradient(Rect2(width * .318, 0, left - width * .318, height), Color("#04131a00"), Color("#061922f7"))
	gradient(Rect2(left, 0, width - left, height), Color("#061922f7"), Color("#06191dfc"))
	gradient(Rect2(0, height - 147, left, 147), Color("#08161e00"), Color("#061822e6"), true)
	shortcut("back", "返回", "Esc", 43, 53, 133.)
	words("拖动环视    滚轮缩放", 44, height - 56, 17, WHITE, TEXT, -1)
	words("云行舟", left, top + 18, 38, WHITE, BRUSH, -1)
	words(str(g.level) + " 级", left + 157, top + 23, 21, GOLD, HEAVY, -1)
	words("灵玉   " + str(g.funds), right - 3, top + 20, 22, JADE, BRUSH, 1)
	diamond(right - 14. - TEXT.get_string_size("灵玉   " + str(g.funds), 0, -1, 22).x, top + 20, 6., JADE, 1.54)
	gauge(
		left + 2,
		top + 61,
		span - 4,
		5,
		1. if g.level == 99 else float(g.xp) / g.next_level(),
		FAWN,
		GOLD,
		false
	)
	words(
		"阅历   " + str(g.xp) + " / " + str(g.next_level()) if g.level < 99 else "境界圆满",
		left,
		top + 89,
		16,
		DIM,
		TEXT,
		-1
	)
	words("累计斩妖   " + str(g.kills), right, top + 89, 16, DIM, TEXT, 1)
	var labels = ["攻击", "气血", "减伤", "会心"]
	var stats = [
		str(g.attack()), str(g.max_health()), "%.1f%%" % (g.defense() * 100.), "%.1f%%" % (g.lucky() * 100.)
	]
	for i in 4:
		var x = left + (i + .5) * span / 4.
		words(labels[i], x, top + 139, 16, DIM, TEXT)
		words(stats[i], x, top + 172, 25, WHITE, HEAVY)
		if i > 0:
			stroke(x - span / 8., top + 131, x - span / 8., top + 185, Color(GOLD, .334))
	studs(mid, top + 223, .5 * span, 79., Color(GOLD, .751))
	words("随 身 装 备", mid, top + 223, 21, GOLD, BRUSH)
	var benefits = ["攻击", "气血与减伤", "气血与减伤", "攻击与会心"]
	for i in 4:
		var y = top + 302 + 99 * i
		var score = g.gear[i]
		var grade = g.rarity[i]
		var tone = GRADES[grade] if score else DIM
		var rect = Rect2(left, y - 44, span, 88)
		zone("block", rect)
		slot(rect, Color("#0d272e"), Color(tone, .281))
		gradient(
			Rect2(left + 7, y - 43, span * .7, 86), Color(tone, .082 if score else .021), Color(VOID, .0)
		)
		var center = Vector2(left + 53, y)
		if score:
			medallion(center, 31., LOOT, 4 * grade + SLOT_ICON[i])
			draw_arc(center, 32., 0., TAU, 54, tone, 1.366, true)
			slot(Rect2(left + 105, y - 25, 38, 26), Color(tone, .057), Color(tone, .691), 4)
			words(TRIAL.RANKS[grade], left + 124, y - 13, 16, tone, BRUSH)
			words(g.tag(i, grade), left + 155, y - 14, 23, tone, BRUSH, -1)
			words(benefits[i] + "    ·    评分 " + str(score), left + 105, y + 18, 16, WHITE, TEXT, -1)
			var cost = g.forge_cost(i)
			if score < 550:
				button("forge" + str(i), "淬炼", Rect2(right - 131, y - 33, 111, 39), g.funds >= cost, "", 18)
				words("灵玉 " + str(cost), right - 76, y + 21, 15, JADE if g.funds >= cost else DIM)
			else:
				words("已圆满", right - 76, y, 17, GOLD, BRUSH)
		else:
			draw_arc(center, 31., 0., TAU, 54, Color(GOLD, .379), 1.2, true)
			words(TRIAL.EQUIPMENT[i], center.x, y, 24, GOLD, BRUSH)
			words("尚未获得", left + 107, y - 13, 20, DIM, BRUSH, -1)
			words(benefits[i], left + 107, y + 16, 15, DIM, TEXT, -1)
	if forge_time > 0.:
		words(forge_tip, mid, top + 702, 19, JADE, HEAVY)
	else:
		words("拾取后自动穿戴高分装备，其余化为灵玉", mid, top + 702, 17, WHITE, TEXT)
	words("每次淬炼可增加 1 点装备评分，进度自动保存在本机", mid, top + 739, 15, DIM, TEXT)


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
		["鼠标拖动", "转动视角，滚轮缩放"],
		["左键 / J", "出剑，长按连击"],
		["点选妖灵", "追击目标，Tab 切换锁定"],
		["Q / E", "穿林飞剑 / 回雪横扫"],
		["R", "剑意满时施放剑落天门"],
		["空格", "踏风闪避，躲开红色预警"],
		["U / B", "自动修行 / 随身装备"],
		["T / H", "角色赏鉴 / 隐藏界面"],
		["F / C", "御剑巡游 / 重置巡游视角"]
	]
	for i in book.size():
		var row = y + 36. + i * 35.2
		words(book[i][0], x, row, 17, GOLD, HEAVY, -1)
		words(book[i][1], x + 117, row, 17, WHITE, TEXT, -1)
	var fullscreen = app.get_window().mode == Window.MODE_FULLSCREEN
	var entries = [
		["quality", "画面品质", QUALITY[p.quality]],
		["window", "显示模式    F11", "全屏" if fullscreen else "窗口"],
		["music", "背景音乐", p.music],
		["sound", "环境与战斗音效", p.sound],
		["shake", "镜头震动", p.shake],
		["numbers", "伤害数字", p.numbers],
		["hints", "入场操作提示", p.hints],
		["night", "光照    L", "月夜" if p.night else "清晨"]
	]
	var col = cx + 51.
	words("偏  好", col, y - 10, 22, WHITE, BRUSH, -1)
	for i in entries.size():
		var entry = entries[i]
		var center = y + 36. + i * 45.8
		var state = entry[2]
		var label = state if state is String else ("开" if state else "关")
		words(entry[1], col, center, 17, WHITE, TEXT, -1)
		button(entry[0], label, Rect2(cx + 268, center - 19, 130, 38), false, "", 18)
		if i >= 2 and i < 7:
			diamond(cx + 285, center, 4., JADE if state else Color(DIM, .355))
	var x0 = cx - 400.
	stroke(x0, cy + 181, cx + 400, cy + 181, Color(GOLD, .373))
	words("已暂停，回到标题会保留等级、装备和已到达的层数" if play else "进度自动保存在本机", cx, cy + 216, 17, DIM, TEXT)
	shortcut("stats", "帧率", "F3", cx - 401, cy + 283, 133.)
	button("back", "继续试剑" if play else "返回", Rect2(cx - 204, cy + 256, 217, 54), true, "Esc", 21)
	button(
		"home" if play else "quit",
		"回到标题" if play else "退出游戏",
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
