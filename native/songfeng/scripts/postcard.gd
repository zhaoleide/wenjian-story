extends RefCounted
## A field journal. Opening the book never claims a letter or spends combat time.
const A = preload("res://scripts/atlas.gd")
const I = A.Isles
const N = preload("res://scripts/cloud_letters.gd")
const COPPER = Color("#edca86")
const BRIGHT = Color("#fff2c7")
const CARMINE = Color("#bd553b")
const NUMBERS = ["壹", "贰", "叁", "肆", "伍", "陆", "柒", "捌", "玖", "终"]
var index = 0
var last = -1
var alert = ""


func begin(g):
	alert = ""
	if g.immortal.afterword(g):
		index = 9
	elif last >= 0 and g.immortal.found(last):
		index = last
	else:
		var start = 3 * (g.zone - 15) if g.zone in I.FIELDS else 0
		index = start
		for j in 9:
			var k = (j + start) % 9
			if not g.immortal.found(k):
				index = k
				break


func key(app, k):
	match k:
		KEY_ESCAPE, KEY_SLASH, KEY_F1:
			app.tap("back")
		KEY_M, KEY_F6:
			app.tap("heaven")
		KEY_UP, KEY_LEFT:
			app.tap("letter" + str(posmod(index - 1, 10)))
		KEY_DOWN, KEY_RIGHT, KEY_TAB:
			app.tap("letter" + str(posmod(index + 1, 10)))
		KEY_0:
			app.tap("letter9")
		KEY_ENTER, KEY_KP_ENTER:
			app.tap("trace")
		_:
			if k >= KEY_1 and k <= KEY_9:
				app.tap("letter" + str(k - KEY_1))


func trace(chart, app, i: int):
	var g = app.game
	if i < 0 or i >= 9 or g.immortal.found(i):
		return
	var z = N.district(i)
	if not A.can_enter(z, g) or g.revive > .0:
		alert = "待气血恢复后再启程" if g.revive > .0 else A.gate(z, g)
		return
	if g.zone != z or chart.back != "play":
		app.navigate_sky(z, false)
	else:
		chart.close(app)
	if g.cloud.seek_letter(g, i):
		app.hud.notice("循鹤寻笺   ·   " + N.HEADINGS[i] + "    U 停止", 2.7)


func tap(chart, app, id):
	alert = ""
	if id == "back":
		chart.close(app)
	elif id == "heaven":
		chart.open(app, 20 if index == 9 else N.district(index), false)
	elif id.begins_with("letter") and id.substr(6).is_valid_int():
		index = clampi(int(id.substr(6)), 0, 9)
	elif id == "trace":
		if index == 9:
			if app.game.immortal.pages() == 9:
				chart.open(app, 20, false)
			else:
				for i in 9:
					if not app.game.immortal.found(i):
						index = i
						break
		elif app.game.immortal.found(index):
			index += 1
		else:
			trace(chart, app, index)


func fold(h, at, mag):
	var pts = [
		Vector2(-62, -8),
		Vector2(-17, 5),
		Vector2(4, 4),
		Vector2(-11, -47),
		Vector2(17, -2),
		Vector2(46, -28),
		Vector2(65, -21),
		Vector2(47, -19),
		Vector2(19, 13),
		Vector2(3, 21),
		Vector2(-27, 2),
		Vector2(39, -39)
	]
	for k in pts.size():
		pts[k] = at + pts[k] * mag
	for f in [
		[4, 2, 11, COPPER],
		[0, 1, 9, COPPER],
		[3, 9, 2, BRIGHT],
		[3, 4, 2, Color("#ffb655")],
		[2, 9, 8, Color("#ed734d")],
		[4, 2, 8, COPPER],
		[5, 4, 8, BRIGHT],
		[5, 7, 8, Color("#ffd576")],
		[5, 6, 7, CARMINE]
	]:
		h.draw_colored_polygon(PackedVector2Array([pts[f[0]], pts[f[1]], pts[f[2]]]), f[3])


func landscape(h, at: Vector2, finale: bool):
	var crest = Color("#6d4452") if finale else Color("#18525a")
	h.gradient(Rect2(at, Vector2(848, 608)), Color("#132234"), crest, true)
	var moon = at + Vector2(675, 168)
	h.draw_circle(moon, 91., Color("#e5c995"))
	for r in [100., 118., 156.]:
		h.draw_arc(moon, r, 0., TAU, 90, Color(COPPER, .227), 1.15, true)
	for layer in 5:
		var pts = PackedVector2Array()
		var yp = 495. + layer * 22.
		for i in 107:
			var u = float(i) / 106.
			var p = i * .153 + 2.64 * layer
			var rise = (
				.34 + .27 * sin(p) + .101 * cos(p * 2.481) + .057 * sin(p * 4.64) + .021 * sin(p * 12.)
			)
			var far = 1. - layer * .176
			var y = yp - rise * far * (136. + 361. * smoothstep(.54, 1., u))
			pts.append(at + Vector2(i * 8., y))
		h.draw_polyline(pts, Color(COPPER, .451), 2., true)
		pts.append(at + Vector2(848, 608))
		pts.append(at + Vector2(0, 608))
		h.draw_colored_polygon(pts, crest.lerp(Color("#061321"), .201 + .197 * layer))
	for i in 42:
		var phase = fposmod(i * .7612 + h.time * .026, 1.)
		var p = (
			at
			+ Vector2(508 + 311. * fposmod(i * .4361, 1.) + 7. * cos(i + phase * PI), 542. - 501. * phase)
		)
		var a = sin(PI * phase)
		if finale and i % 2 == 0:
			h.draw_circle(p, 8. + i % 5, Color(COPPER, .158 * a))
			h.diamond(p.x, p.y, 6. + i % 3, Color(Color("#ffc06b"), a), 1.38)
		else:
			h.diamond(p.x, p.y, 2.34, Color(COPPER, .73 * a))
	fold(h, at + Vector2(627. + 9. * sin(h.time * .51), 242. + 5. * cos(h.time * .83)), 1.29)
	fold(h, at + Vector2(740. + 9. * sin(h.time * .62), 282. + 6. * cos(h.time + .2)), .55)
	h.gradient(Rect2(at, Vector2(660, 608)), Color("#071728e1"), Color("#07182700"))
	h.draw_rect(Rect2(at, Vector2(848, 608)), Color(COPPER, .71), false, 1.4, true)


func draw(h, x, y):
	var g = h.g
	var d = g.immortal
	var finale = d.afterword(g)
	h.shortcut("back", "返回", "Esc", x, y + 20, 130)
	h.studs(x + 462, y + 20, 218, 122)
	h.words("鹤 书 九 笺", x + 462, y + 19, 32, COPPER, h.BRUSH)
	h.words("已收  %d / 9" % d.pages(), x + 867, y + 20, 19, h.JADE, h.HEAVY)
	h.shortcut("heaven", "仙界图", "M", x + 1110, y + 20, 154)
	h.stroke(x, y + 58, x + 1270, y + 58, Color(h.GOLD, .43))
	for i in 10:
		var cy = y + 104 + 61 * i
		var box = Rect2(x, cy - 25, 378, 51)
		var hot = h.zone("letter" + str(i), box)
		var active = i == index
		var seen = finale if i == 9 else d.found(i)
		var tone = COPPER if hot or active else (h.JADE if seen else h.DIM)
		h.slot(
			box, Color("#24434a") if active else Color("#091b28"), Color(tone, .91 if active else .38), 7
		)
		h.words(NUMBERS[i], x + 29, cy, 18, tone, h.BRUSH)
		h.words(
			"灯火归人" if i == 9 else N.HEADINGS[i], x + 62, cy, 20, h.GOLD if active else h.WHITE, h.BRUSH, -1
		)
		var status = "已收" if seen else ("终章" if i == 9 else I.NAMES[i / 3])
		h.words(status, x + 353, cy, 16, tone, h.TEXT, 1)
	var corner = Vector2(x + 415, y + 79)
	landscape(h, corner, index == 9 and finale)
	var px = corner.x + 59.
	var py = corner.y
	var end = index == 9
	var unlocked = finale if end else d.found(index)
	var z = 20 if end else N.district(index)
	var place = "封仙台" if end else A.name_of(z) + "    ·    " + I.title(z, N.SITES[index])
	h.words(place, px, py + 58, 18, h.JADE, h.HEAVY, -1)
	h.words("灯火归人" if end else N.HEADINGS[index], px, py + 122, 42, BRIGHT, h.BRUSH, -1)
	h.stroke(px, py + 171, px + 391, py + 171, Color(COPPER, .527))
	var body = N.ENDING if end else N.PAGE[index]
	var action = "下一封" if unlocked else "循鹤寻笺"
	if end:
		action = "前往仙界图" if d.pages() == 9 else "寻找缺页"
		if not finale:
			body = ["有九封旧信，散落在三片天域。", "收齐信笺并通关封仙台，", "再来看这一页。", ""]
	elif not unlocked:
		body = ["这封信还在纸鹤脚下。", "在" + I.title(z, N.SITES[index]) + "的外沿，循金光可见。", "靠近即可收信，也可御剑前往。", ""]
	for j in 4:
		h.words(body[j], px, py + 226. + j * 48., 22, h.WHITE, h.BRUSH, -1)
	if unlocked:
		var cy = py + 423.
		h.words(
			"照水城    ·    尾声" if end else N.SIGN[index] + "      手书", px + 389., cy, 21, COPPER, h.BRUSH, 1
		)
		h.slot(Rect2(px + 414., cy - 16., 34, 34), CARMINE, Color("#ffc887"), 3.)
		h.words("印", px + 431., cy, 21, BRIGHT, h.BRUSH, 0, false)
	elif not end:
		h.words(
			g.Treasures.SCHOOLS[A.LOOT[z]] + "印记 +3     灵砂 +2     灵玉 +240",
			px,
			py + 420,
			18,
			h.GOLD,
			h.HEAVY,
			-1
		)
	if not end and not unlocked and not A.can_enter(z, g):
		h.button("heaven", "查看地图", Rect2(px, py + 508., 251., 58.), false, "M", 21)
		h.words(A.gate(z, g), px + 281., py + 536, 17, h.ROSE, h.HEAVY, -1)
	else:
		h.button("trace", action, Rect2(px, py + 508., 251., 58.), true, "Enter", 21)
		var tip = (
			"离开当前场景，前往" + A.name_of(z)
			if not end and not unlocked and g.zone != z
			else "↑ ↓  选择    ·    1 至 9 选笺    0 尾声"
		)
		h.words(alert if alert else tip, px + 281., py + 536, 17, h.ROSE if alert else h.DIM, h.TEXT, -1)
	h.words("照水来信    ·    可选支线", x + 628., y + 719, 16, h.DIM, h.TEXT)
