extends RefCounted
## The portrait gallery can borrow a fitting-room draft. The original
## encounter, camera save and wardrobe transaction stay on the same stack.
const F = preload("res://scripts/fashion.gd")
const FACES = ["自然", "微笑", "凝神", "闭目"]
const KEYS = {
	KEY_SPACE: "still",
	KEY_UP: "later_frame",
	KEY_DOWN: "earlier_frame",
	KEY_Z: "previous_dress",
	KEY_X: "next_dress",
	KEY_Q: "blade",
	KEY_E: "expression",
	KEY_P: "shutter"
}
var fitting = false
var frozen = false
var expression = 0
var armed = true
var fixed_time = .0
var folder = "user://Photos"
var taking = false
var message = ""
var until = .0
var framing = []


func enter(app, draft: bool):
	fitting = draft
	frozen = false
	armed = true
	expression = 0
	until = .0
	if not draft:
		return
	var lens = app.camera
	framing = [lens.yaw, lens.pitch, lens.desired, lens.radius]
	app.mode = "photo"
	app.camera_mode = "photo"
	app.hidden = false
	app.pressed = 0
	lens.view("photo", app.start_yaw)
	var a = app.hud.book.atelier
	var clip = a.CLIPS[a.pose]
	app.art_pick = app.photo_clips.find(clip)
	app.show_animation(clip, .613, true)
	lens.gallery(clip, true)
	lens.radius = lens.desired
	app.hud.queue_redraw()


func leave(app) -> bool:
	app.wardrobe.weapon().show()
	frozen = false
	if not fitting:
		return false
	fitting = false
	app.mode = "gear"
	app.camera_mode = "gear"
	app.hidden = false
	app.pressed = 0
	var lens = app.camera
	lens.view("gear", app.start_yaw)
	lens.yaw = framing[0]
	lens.pitch = framing[1]
	lens.desired = framing[2]
	lens.radius = framing[3]
	app.hud.queue_redraw()
	return true


func freeze(app):
	if not frozen:
		frozen = true
		fixed_time = app.age


func receive(app, id: String) -> bool:
	match id:
		"still":
			if frozen:
				frozen = false
			else:
				freeze(app)
		"previous_dress", "next_dress":
			if fitting:
				var book = app.hud.book
				book.atelier.receive(book, "later" if id == "next_dress" else "earlier")
				app.wardrobe.weapon().visible = armed
		"earlier_frame", "later_frame":
			freeze(app)
			var player = app.anim
			if not player.is_playing():
				app.show_animation(app.photo_clips[app.art_pick], .616, true)
			var length = player.current_animation_length
			var t = player.current_animation_position + (1. if id == "later_frame" else -1.) / 30.
			if length > .0:
				player.seek(fposmod(t, length), true)
		"blade":
			armed = not armed
			app.wardrobe.weapon().visible = armed
		"expression":
			expression = (expression + 1) % FACES.size()
		"shutter":
			capture(app)
		"album":
			if not app.rehearsal:
				var path = ProjectSettings.globalize_path(folder)
				if (
					DirAccess.make_dir_recursive_absolute(path) != OK
					or OS.shell_show_in_file_manager(path, true) != OK
				):
					notify(app, "无法打开相册，请查看存档目录的 Photos 文件夹")
		_:
			return false
	return true


func notify(app, text: String):
	message = text
	until = app.elapsed + 2.397
	app.hud.queue_redraw()


func store_image(pic: Image, stamp: String) -> String:
	if pic == null or pic.is_empty() or DirAccess.make_dir_recursive_absolute(folder) != OK:
		return ""
	var name0 = folder.path_join("Songfeng-" + stamp)
	var path = name0 + ".png"
	var n = 1
	while FileAccess.file_exists(path):
		path = name0 + "-%02d.png" % n
		n += 1
	return path if pic.save_png(path) == OK else ""


func capture(app):
	# Render only the game viewport. Remove the interface for this frame
	# without touching the user's manual HUD visibility or pause setting.
	if taking or DisplayServer.get_name() == "headless" or (app.rehearsal and folder == "user://Photos"):
		return
	taking = true
	app.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	taking = false
	if not is_instance_valid(app) or app.mode != "photo" or app.closing:
		return
	var stamp = Time.get_datetime_string_from_system().replace(":", "-")
	var path = store_image(app.get_viewport().get_texture().get_image(), stamp)
	if path.is_empty():
		notify(app, "留影失败，请检查磁盘空间")
	else:
		notify(app, "已存入本机相册   ·   " + path.get_file())
		app.song.play("jade", .184, 1.29)


func draw(h):
	var app = h.app
	var x = h.cx
	var y = h.height - 59.
	h.gradient(Rect2(0, 0, h.width, 157), Color("02111ce5"), Color("07131c00"), true)
	h.gradient(Rect2(0, h.height - 203, h.width, 203), Color("02111c00"), Color("01141df3"), true)
	h.shortcut("back", "衣橱" if fitting else "返回", "Esc", 42, 53, 137.)
	h.shortcut("night", "清晨" if app.profile.options.night else "月夜", "L", 191, 53, 111.)
	h.shortcut("blade", "收剑" if armed else "亮剑", "Q", 314, 53, 111.)
	h.shortcut("expression", FACES[expression], "E", 437, 53, 113.)
	var index = app.wardrobe.fitted
	var title = (
		app.game.ROBES[app.wardrobe.cloak]
		if index >= app.wardrobe.BEYOND
		else F.NAMES[index] if index >= 0 else "云行舟"
	)
	h.words(title, x, 53, 27, h.GOLD, h.BRUSH)
	if fitting:
		h.shortcut("previous_dress", "上款", "Z", h.width - 575, 53, 113.)
		h.shortcut("next_dress", "下款", "X", h.width - 449, 53, 113.)
	h.shortcut("album", "本机相册", "", h.width - 307, 53, 105.)
	h.button("shutter", "留影", Rect2(h.width - 188, 31, 145, 44), true, "P", 19)
	h.shortcut("closeup", "近景", "1", 42, y, 111.)
	h.shortcut("fullshot", "全身", "2", 166, y, 111.)
	h.shortcut("still", "继续" if frozen else "定格", "Space", 290, y, 155.)
	h.button("prev", "←", Rect2(x - 179, y - 23, 58, 46), false, "", 28)
	h.button("next", "→", Rect2(x + 121, y - 23, 58, 46), false, "", 28)
	h.studs(x, y, 97., 56.)
	h.words(h.POSES[app.art_pick], x, y - 1, 25, h.GOLD, h.BRUSH)
	h.shortcut("earlier_frame", "前一帧", "↓", h.width - 434, y, 126.)
	h.shortcut("later_frame", "后一帧", "↑", h.width - 296, y, 126.)
	h.words("H  隐藏界面", h.width - 43, y, 16, h.WHITE, h.TEXT, 1)
	var line = "拖动环视   ·   滚轮缩放   ·   留影会自动隐藏界面"
	if fitting:
		line = "试穿不消耗锦缎    ·    Z / X 切换款式    ·    返回衣橱可穿上"
	if frozen:
		line = (
			"已定格     %.2f / %.2f 秒     ↑ ↓ 逐帧调整"
			% [app.anim.current_animation_position, app.anim.current_animation_length]
		)
	if until > app.elapsed:
		h.slot(Rect2(x - 248, y - 87, 496, 40), Color("03161ee0"), Color(h.JADE, .46), 7.)
	h.words(
		message if until > app.elapsed else line,
		x,
		y - 67,
		17,
		h.JADE if until > app.elapsed else h.WHITE,
		h.TEXT
	)
