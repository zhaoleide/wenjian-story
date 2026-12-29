extends SceneTree
## Fixed-step trailer. No user saves, no imported footage. Use either --write-movie
## or CAPTURE_FRAMES="0 100 200" plus CAPTURE_DIR for isolated full-quality frames.
const FPS = 24
const DT = 1. / FPS
const Atlas = preload("res://scripts/atlas.gd")
var app
var g
var camera
var slate
var frame = 0
var dry = false
var frames = OS.get_environment("CAPTURE_FRAMES").split(" ", false)
var directory = OS.get_environment("CAPTURE_DIR")


class Slate:
	extends Control
	const Pen = preload("res://fonts/Pine.otf")
	const Sans = preload("res://fonts/Mist.otf")
	var title = ""
	var detail = ""

	func write(first = "", second = ""):
		title = first
		detail = second
		queue_redraw()

	func _draw():
		if title.is_empty():
			return
		var y = size.y - 103
		var ink = Color("#041724bf")
		var glint = Color("#f7d394")
		var shadow = Color("#061723dd")
		var cut = Color(ink, .0)
		draw_polygon(
			PackedVector2Array(
				[Vector2(0, y - 88), Vector2(592, y - 88), Vector2(592, y + 83), Vector2(0, y + 83)]
			),
			PackedColorArray([ink, cut, cut, ink])
		)
		var x = 71.
		draw_line(Vector2(x, y + 9.), Vector2(x + 232., y + 9.), Color(glint, .734), 1.17, true)
		draw_colored_polygon(
			PackedVector2Array(
				[Vector2(x - 19, y + 9), Vector2(x - 13, y), Vector2(x - 7, y + 9), Vector2(x - 13, y + 18)]
			),
			glint
		)
		for pass0 in 2:
			var n = Vector2(pass0 - 1, 2 - 2 * pass0)
			draw_string(
				Pen,
				n + Vector2(x, y - 11),
				title,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				39,
				Color("#fff2db") if pass0 else shadow
			)
			draw_string(
				Sans,
				n + Vector2(x, y + 48),
				detail,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				23,
				glint if pass0 else shadow
			)


func _initialize():
	call_deferred("run")


func shot(n, walk = Vector2.ZERO):
	for i in n:
		app.simulate(DT, walk)
		if dry:
			if frame % 25 == 0:
				await process_frame
		elif frames.is_empty():
			await process_frame
		elif str(frame) in frames:
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(directory.path_join("take-%04d.png" % frame))
		elif frame % 18 == 0:
			# Force queued deletions without changing the scene clock.
			await process_frame
		if frame % 24 == 0:
			print(
				"Frame ",
				frame,
				" ",
				app.mode,
				" zone ",
				g.zone,
				" rank ",
				g.realm,
				" slot ",
				g.mode,
				" life ",
				g.hp,
				" opponents ",
				g.foes.size(),
				" marks ",
				g.hazards.size(),
				" ",
				Time.get_ticks_msec(),
				" ms"
			)
		frame += 1


func skip(n):
	for i in n:
		app.simulate(DT)
	# Edits are cuts through time. Never play all the skipped sounds at once.
	for player in app.song.players:
		player.stop()


func robe(r):
	# Set a demonstration loadout. This script is always run with rehearsal enabled.
	g.realm = r
	g.level = g.LEVELS[r]
	app.update_attire()


func costume(r):
	for i in 4:
		g.equip({"id": 410 + 4 * r + i, "slot": i, "rank": r, "rating": 21 + r * 11})
		g.wear(i, r)
	app.update_attire()


func portrait():
	app.tap("photo")
	app.hidden = true
	camera.yaw = .249
	camera.pitch = .018
	camera.radius = 1.911
	camera.desired = 1.911
	slate.write(
		"问剑山海 · 松风台", "云行舟    /    " + str(ProjectSettings.get_setting("application/config/version"))
	)
	for i in 46:
		camera.yaw = lerpf(.281, -.192, smoothstep(.0, 1., i / 46.))
		camera.desired = 1.911 + .351 * pow(i / 46., 2.)
		await shot(1)
	app.tap("back")
	app.tap("realm")
	app.camera_mode = "photo"
	app.hidden = true
	camera.pitch = .042
	camera.radius = 6.119
	camera.desired = camera.radius
	camera.v_offset = .115
	for r in 5:
		robe(r)
		app.tap("form" + str(r))
		if r == 3:
			app.tap("night")
		if r:
			app.tap("replay")
		var label = g.SKILLS[r + 4] if r else "松风初试"
		slate.write(g.REALMS[r] + "    " + g.ROBES[r], str(g.LEVELS[r]) + " 级     /     " + label)
		var duration = 72 if r else 32
		for j in duration:
			var phase = float(j) / duration
			var room = sin(PI * phase) if r else 0.
			camera.yaw = -.086 + .275 * sin((frame - 57) * .026)
			camera.desired = 6.119 + room * (1.416 if r == 4 else .475)
			camera.v_offset = .115 + room * (.401 if r == 4 else .154)
			await shot(1)
	camera.v_offset = 0.
	app.tap("back")
	app.tap("night")
	app.lighting(.0)
	robe(0)
	slate.write()


func story():
	g.random.seed = 195
	app.tap("farm")
	for j in 600:
		if g.ready():
			break
		skip(1)
	skip(58)
	print("First breakthrough at ", frame, " eligible ", g.ready())
	await shot(22)
	app.tap("realm")
	await shot(30)
	app.tap("ascend")
	await shot(47)
	app.tap("shelf")
	for tier in [1, 2, 3, 4]:
		app.tap("relic" + str(tier))
		app.tap("outfit")
		await shot(25)
	app.tap("back")
	app.tap("mission")
	await shot(28)
	app.tap("engage")
	skip(42)
	app.tap("night")
	await shot(80)
	app.hidden = true
	await shot(30)
	while app.mode == "soar" and app.sky.clock < 12.:
		skip(1)
	app.lift(8)
	skip(122)
	print("Visiting smith at ", frame, " ", app.mode, " ", app.smith())
	app.hidden = true
	slate.write("照水镇", "铸剑坊    /    定制装备")
	camera.desired = 5.656
	await shot(43)
	slate.write()
	app.home()
	app.tap("night")
	app.lighting(.0)
	robe(2)
	costume(1)
	app.lift(1)
	skip(61)
	app.hidden = true
	slate.write("御剑", "松风台    /    翠竹谷")
	await shot(73)
	app.tap("back")
	slate.write()


func arrange(k, angle):
	# Place the combatants within the lens, then let the live simulation run.
	robe(k + 1)
	costume(k + 1)
	app.start(false, k, Vector2(.0, 3.))
	for s in g.foes:
		g.events.append({"kind": "retire", "id": s.id, "at": s.pos})
	g.foes.clear()
	g.spawn(-1)
	g.boss.pos = Vector2(.0, -2.139)
	g.boss.delay = 3.713 if k == 3 else 1.713
	g.boss.hp = roundi(g.boss.maximum * (.498 if k == 3 else .98))
	g.focus(g.boss, false)
	camera.yaw = angle
	camera.pitch = .239
	camera.lockout = 9.
	app.hidden = true
	skip(79 if k == 3 else 31)


func battle():
	arrange(1, .453)
	slate.write("翠竹谷", "青崖    /    衔枝鹿君")
	await shot(24)
	slate.write("丹凤燎原", "金丹    /    X")
	app.tap("phoenix")
	await shot(23)
	app.tap("dodge")
	await shot(10)
	app.tap("spin")
	slate.write("回雪", "近身横扫    /    E")
	await shot(29)
	app.tap("night")
	app.lighting(1.)
	arrange(2, -.347)
	slate.write("流霞泽", "烬羽    /    丹霞鸾主")
	await shot(26)
	slate.write("霜月凝", "元婴    /    V")
	app.tap("frost")
	await shot(25)
	g.power = 100.
	app.tap("sky")
	slate.write("剑落天门", "剑意    /    R")
	await shot(36)
	slate.write()
	app.tap("night")
	app.lighting(.0)
	arrange(3, .021)
	app.hidden = false
	await shot(43)
	app.hidden = true
	g.cooldowns[4] = 0.
	g.press(4, Vector2(-.877, -.53))
	await shot(9)
	camera.yaw = .473
	slate.write("万剑归宗", "化神    /    G")
	app.tap("celestial")
	await shot(39)
	app.tap("lance")
	await shot(19)
	app.hidden = false
	slate.write()
	app.tap("auto")
	await shot(66)
	app.home()
	app.tap("realm")
	await shot(22)
	app.tap("form2")
	await shot(28)
	app.tap("dress")
	await shot(33)
	app.tap("form4")
	app.tap("dress")
	app.tap("back")
	await shot(46)


func run():
	dry = DisplayServer.get_name() == "headless"
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.song.rng.seed = 203
	g = app.game
	camera = app.camera
	slate = Slate.new()
	root.add_child(slate)
	slate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await portrait()
	print("Rites complete at ", frame)
	if not OS.get_cmdline_user_args().has("--robes-only"):
		await story()
		await battle()
	print("Finish ", frame, " at ", g.level, " result ", g.result)
	await app.song.release_audio()
	app.queue_free()
	slate.queue_free()
	for i in 4:
		await process_frame
	quit()
