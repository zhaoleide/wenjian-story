extends RefCounted
## The first volume keeps the historic filename. Nothing copies the
## existing adventure into a new slot, even on an interrupted switch.
const Album = preload("res://scripts/save.gd")
const Trial = preload("res://scripts/trial.gd")
const Tiles = preload("res://art/Silk/Silk.png")
const NAMES = ["一", "二", "三"]
var base = "user://"
var current = 0
var cursor = 0
var list = []
var note = ""
var rescue = ""


func marker() -> String:
	return base + "terrace-active.txt"


func preferred() -> int:
	if not FileAccess.file_exists(marker()):
		return 0
	var value = FileAccess.get_file_as_string(marker()).strip_edges()
	return int(value) if value in ["0", "1", "2"] else 0


func open_slot(n: int):
	var save = Album.new()
	save.paths(base if n == 0 else base + "volume%d-" % (n + 1))
	return save


func boot(app):
	if not app.profile.allow:
		return
	rescue = ""
	current = preferred()
	app.profile = open_slot(current)
	app.profile.read(app.game)
	if not app.profile.blocked:
		return
	# A damaged volume must never become a blank writable character.
	for i in NAMES.size():
		var fallback = open_slot(i)
		if fallback.exists():
			continue
		rescue = "存档%s无法读取，已保留原文件并启用空位%s" % [NAMES[current], NAMES[i]]
		current = i
		if not remember(i):
			rescue = "存档选择无法保存，本次使用第%s卷" % NAMES[i]
		app.profile = fallback
		return
	rescue = "本卷无法读取，按 F2 选择其他存档"


func summary(g, save) -> Dictionary:
	return {
		"empty": false,
		"broken": save.blocked,
		"recovered": save.recovered,
		"stage": g.level,
		"realm": g.REALMS[g.realm],
		"kills": g.kills,
		"outfit": g.fashion.current,
		"costumes": g.fashion.collected(),
		"seals": g.journal.total(false),
		"endings": g.story.endings()
	}


func open(app):
	cursor = current
	list = []
	note = ""
	for i in NAMES.size():
		if current == i:
			list.append(summary(app.game, app.profile))
			continue
		var save = open_slot(i)
		if not app.profile.allow or not save.exists():
			list.append({"empty": true, "broken": false})
			continue
		var g = Trial.new()
		save.read(g)
		list.append(summary(g, save))


func remember(n: int) -> bool:
	var path = marker() + ".new"
	var fd = FileAccess.open(path, FileAccess.WRITE)
	if not fd:
		return false
	fd.store_string(str(n))
	fd.flush()
	var ok = fd.get_error() == OK
	fd.close()
	return ok and DirAccess.rename_absolute(path, marker()) == OK


func switch(app):
	if cursor == current:
		app.resume_game()
		return
	if list[cursor].broken:
		note = "未能读出此卷，原文件已保留"
		return
	var next = open_slot(cursor)
	var g = Trial.new()
	next.allow = app.profile.allow
	if next.allow and next.exists() == list[cursor].empty:
		note = "文件已变化，请关闭存档页后重试"
		return
	if next.allow and next.exists():
		next.read(g)
	else:
		next.options = app.profile.options.duplicate()
	if next.blocked:
		note = "文件已变化，请关闭存档页后重试"
		return
	if app.profile.allow:
		if not app.profile.blocked:
			app.profile.write(app.game)
			if app.profile.failed:
				note = "当前存档写入失败，保留当前进度"
				return
		if not next.primary_valid:
			next.write(g)
			if next.failed:
				note = "无法写入此卷，请检查磁盘空间"
				return
		if not remember(cursor):
			note = "无法记住选择，仍在当前存档"
			return
	current = cursor
	rescue = ""
	app.use_profile(g, next)


func tap(app, id: String):
	if id == "switch":
		switch(app)
	elif id.begins_with("volume"):
		cursor = int(id.right(1))
		note = ""
	elif id == "back":
		app.resume_game()


func key(app, code):
	match code:
		KEY_LEFT, KEY_UP:
			app.tap("volume" + str(posmod(cursor - 1, 3)))
		KEY_RIGHT, KEY_DOWN:
			app.tap("volume" + str((cursor + 1) % 3))
		KEY_1, KEY_2, KEY_3:
			app.tap("volume" + str(code - KEY_1))
		KEY_ENTER, KEY_KP_ENTER:
			app.tap("switch")
		KEY_F2, KEY_ESCAPE:
			app.tap("back")


func draw(h):
	var x = h.cx - 459.
	var y = h.cy - 301.
	h.draw_rect(Rect2(0, 0, h.width, h.height), Color("041313aa"))
	h.slot(Rect2(x - 35, y - 7, 988, 620), Color("061922f5"), Color(h.GOLD, .762), 13.)
	h.slot(Rect2(x - 29, y - 1, 976, 608), Color.TRANSPARENT, Color(h.GOLD, .341), 10.)
	h.studs(h.cx, y + 58, 407, 146)
	h.words("人 间 行 卷", h.cx, y + 55, 34, h.GOLD, h.BRUSH)
	h.words("三份进度各自保存。第一卷沿用旧版存档。", h.cx, y + 111, 19, h.DIM, h.TEXT)
	for i in NAMES.size():
		var data = list[i]
		var r = Rect2(x + 310 * i, y + 161, 298, 279)
		var mid = r.get_center().x
		var selected = i == cursor
		var tint = h.GOLD if selected else h.DIM
		var hot = h.zone("volume" + str(i), r)
		h.slot(
			r,
			h.FILL.lightened(.144 if hot else .067 if selected else .0),
			Color(tint, 1. if selected else .291),
			9.
		)
		if selected:
			h.slot(r.grow(-4.5), Color.TRANSPARENT, Color(h.GOLD, .4), 5.)
		h.words(
			"第" + NAMES[i] + "卷" + ("    ·    当前" if i == current else ""),
			mid,
			r.position.y + 30,
			21,
			tint,
			h.BRUSH
		)
		if data.empty or data.broken:
			h.diamond(mid, r.position.y + 123, 27, h.FAWN if data.empty else h.ROSE, .77)
			h.diamond(mid, r.position.y + 123, 22, h.FILL, .77)
			h.words("+" if data.empty else "!", mid, r.position.y + 122, 22, h.GOLD)
			h.words(
				"空白行卷" if data.empty else "暂时无法读取",
				mid,
				r.position.y + 198,
				21,
				h.DIM if data.empty else h.ROSE,
				h.BRUSH
			)
			h.words("从上元夜开始" if data.empty else "保留文件，暂停写入", mid, r.position.y + 237, 16, h.DIM, h.TEXT)
		else:
			var cover = data.outfit
			if cover < 0:
				h.medallion(Vector2(mid, r.position.y + 95), 41, h.FACE)
			else:
				h.draw_texture_rect_region(
					Tiles, Rect2(mid - 44, r.position.y + 51, 88, 88), Rect2(192 * cover, 0, 192, 192)
				)
			h.words(
				"%s   %d 级  ·  斩妖 %d" % [data.realm, data.stage, data.kills],
				mid,
				r.position.y + 161,
				18,
				h.WHITE,
				h.HEAVY
			)
			h.words(
				"人间印 %d / 14    结局 %d / 3" % [data.seals, data.endings],
				mid,
				r.position.y + 200,
				17,
				h.DIM,
				h.TEXT
			)
			var look = "时装 %d / 8" % data.costumes if cover < 0 else h.g.fashion.NAMES[cover]
			h.words("备份恢复" if data.recovered else look, mid, r.position.y + 239, 17, h.JADE, h.TEXT)
	var txt = "左右方向键选卷，确认后启动时默认进入此卷"
	if list[cursor].empty:
		txt = "将新建独立存档，沿用当前画质、操作和声音偏好"
	h.words(note if note else txt, h.cx, y + 480, 17, h.ROSE if note else h.DIM, h.TEXT)
	h.button("back", "取消", Rect2(x + 181, y + 523, 226, 55), false, "Esc", 19)
	var button = "返回当前" if cursor == current else "新开一卷" if list[cursor].empty else "进入此卷"
	h.button(
		"switch",
		button if not list[cursor].broken else "无法进入",
		Rect2(x + 420, y + 523, 317, 55),
		not list[cursor].broken,
		"Enter",
		20
	)
