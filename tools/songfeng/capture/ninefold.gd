extends SceneTree
## Title shortcut 5, in-game intros and combat, with a tracking shot for
## each of the four ceremonies. See README for the fixed frame-rate export.
var app
var g
var dst = OS.get_environment("CAPTURE_DIR")
var count = 0


func _initialize():
	if not OS.get_cmdline_user_args().has("--probe"):
		printerr("Run with -- --probe to isolate the player save.")
		quit(1)
		return
	if proof:
		if dst.is_empty() or DirAccess.make_dir_recursive_absolute(dst) != OK:
			printerr("Set CAPTURE_DIR to a writable folder for the storyboard.")
			quit(1)
			return
	call_deferred("run")


func key(code):
	var e = InputEventKey.new()
	e.pressed = true
	e.physical_keycode = code
	app._input(e)
	e.pressed = false
	app._input(e)


func step(n, dt = 1. / 60., move = Vector2.ZERO, hold = false):
	for i in n:
		app.simulate(dt, move, hold)


func shot(label):
	app.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var pic = root.get_texture().get_image()
	assert(pic.save_png(dst + "/" + label + ".png") == OK)
	count += 1
	print(
		"SNAP ",
		label,
		" ",
		app.mode,
		" ",
		app.game.zone,
		" ",
		app.game.level,
		" ",
		app.game.foes.size(),
		" hits ",
		app.game.hit_count
	)


func setup():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	g = app.game
	Engine.max_fps = 0


func done():
	await app.song.release_audio()
	app.queue_free()
	for i in 3:
		await process_frame
	print("DONE ", count)
	quit()


const FPS = 30.
const DT = 1. / FPS
const STRIP = [68, 72, 84]
var proof = OS.get_environment("STORYBOARD") == "1"
var idx = -1
var screen = -1
var t = 0.
var c
var slate = Control.new()
var cards = [[6, 30, 64], [6, 30, 55], [4, 23, 42, 68, 82]]


func lettering():
	if screen != 2:
		return
	var frame = slate.get_viewport_rect().size
	var k = frame.x / 1440.
	slate.draw_set_transform(Vector2.ZERO, 0., Vector2.ONE * k)
	var h = app.hud
	var tone = g.Ascent.TONES[idx]
	var a = smoothstep(.0, .17, t)
	var x = 123. + (1. - a) * 32.
	var y = frame.y / k * .487
	slate.draw_polygon(
		PackedVector2Array([Vector2(0, -1), Vector2(810, -1), Vector2(810, y * 2.2), Vector2(0, y * 2.2)]),
		PackedColorArray([Color("#051826dd"), Color("#06111b00"), Color("#06111b00"), Color("#051826dd")])
	)
	slate.draw_rect(Rect2(0, 0, 1440, 46), Color("#041420ef"))
	slate.draw_rect(Rect2(0, frame.y / k - 46, 1440, 46), Color("#041420ef"))
	var text0 = "松 风 台     /     九 境 问 心     1.5"
	for line in [
		[text0, -122., 20, h.HEAVY, h.GOLD],
		[g.REALMS[5 + idx], -23., 76, h.BRUSH, h.WHITE],
		[g.ROBES[5 + idx], 32., 34, h.BRUSH, tone],
		[g.Ascent.ARTS[idx], 116., 26, h.BRUSH, h.WHITE],
		[g.Ascent.DETAILS[idx], 168., 20, h.TEXT, h.WHITE]
	]:
		var col = Color(line[4], a)
		var at = Vector2(x + (78 if line[1] == 116. else 0), y + line[1])
		slate.draw_string(
			line[3], at + Vector2(1, 2), line[0], 0, -1, line[2], Color(.0, .013, .034, a * .8)
		)
		slate.draw_string(line[3], at, line[0], 0, -1, line[2], col)
	slate.draw_line(Vector2(x, y + 59), Vector2(x + 341, y + 59), Color(h.GOLD, a * .71), 1.3, true)
	var u = Vector2(x + 28, y + 106)
	var pt = PackedVector2Array()
	var uv = PackedVector2Array()
	for j in 64:
		var v = Vector2.from_angle(TAU * j / 64.)
		pt.append(u + v * 28)
		uv.append((Vector2(idx % 2, idx / 2) + .5 * Vector2.ONE) * .5 + v * .239)
	slate.draw_polygon(pt, PackedColorArray([Color(Color.WHITE, a)]), uv, h.LINEAGE)
	slate.draw_arc(u, 28.7, 0., TAU, 72, Color(tone, a), 1.5, true)


## Orbit the skinned character with the same terrain and particles as in play.
func ceremony():
	var yaw = (
		app.hero.rotation.y + lerpf(-.682, .287, smoothstep(.0, 1., t)) * (1. if idx % 2 == 0 else -1.)
	)
	var dist = lerpf(5.58, 3.93, smoothstep(.547, 1., t))
	var az = Vector3.BACK.rotated(Vector3.UP, yaw)
	var side = Vector3.RIGHT.rotated(Vector3.UP, yaw)
	var up = 1.376 + .168 * smoothstep(.618, .988, t)
	var focus = app.hero.global_position + Vector3.UP * up - side * .159 * dist
	c.fov = 37.
	c.global_position = focus + az * dist + Vector3.UP * (.246 - .38 * t)
	c.look_at(focus)
	app.land.eye(c.global_position, app.hero.global_position)


## The movie driver writes one frame per yield. Storyboards use a sparse subset.
func shoot(seq, i):
	screen = seq
	slate.queue_redraw()
	app.hud.queue_redraw()
	if not proof:
		if i % 30 == 0:
			print(
				"FRAME ",
				count,
				" / 896 @ ",
				.001 * Time.get_ticks_msec(),
				" ",
				g.mode,
				" hits ",
				g.hit_count
			)
		await process_frame
		count += 1
		return
	if i not in cards[seq]:
		count += 1
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var pic = root.get_texture().get_image()
	var name = "take%d-%d-%02d" % [idx, screen, i]
	assert(pic.save_png(dst + "/" + name + ".png") == OK)
	print(
		"FRAME ",
		count,
		" ",
		name,
		" mode ",
		app.mode,
		" ",
		g.mode,
		" hits ",
		g.hit_count,
		" t ",
		Time.get_ticks_msec() / 1000.
	)
	count += 1


func run():
	setup()
	app.profile.options.music = false
	app.profile.options.quality = 2
	app.profile.options.hints = false
	app.profile.options.night = false
	app.apply_display()
	app.song.music = false
	AudioServer.add_bus()
	var bus = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, "NoMusic")
	AudioServer.set_bus_mute(bus, true)
	app.song.day.bus = "NoMusic"
	app.song.battle.bus = "NoMusic"
	app.song.day.stop()
	app.song.battle.stop()
	AudioServer.set_bus_volume_db(0, -3.5)
	app.song.rng.seed = 9248
	c = app.camera
	root.add_child(slate)
	slate.draw.connect(lettering)
	slate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	key(KEY_5)
	g = app.game
	g.random.seed = 1283
	for k in 4:
		idx = k
		if k > 0:
			app.tap("duel_auto")
		app.hidden = false
		step(7, DT)
		assert(app.introduction.active())
		for i in STRIP[0]:
			t = float(i) / (STRIP[0] - 1)
			app.simulate(DT)
			await shoot(0, i)
		app.tap("skip")
		app.hidden = k != 0
		if k in [1, 3]:
			app.song.sounds = false
			for n in 1500:
				if g.boss and g.boss.phase_two and g.boss.warning > .0:
					break
				app.simulate(.061)
			app.song.sounds = true
		if k in [1, 2, 3]:
			c.desired = 6.41 if k == 3 else 7.41
		for i in STRIP[1]:
			t = float(i) / (STRIP[1] - 1)
			app.simulate(DT)
			await shoot(1, i)
		app.song.sounds = false
		# Play through the remainder of the encounter without recording it.
		for n in 1520:
			if g.result:
				break
			app.simulate(.061)
		assert(g.result == 1)
		app.hidden = false
		app.tap("claim")
		step(4, DT)
		app.song.sounds = true
		app.tap("ascend")
		assert(g.realm == 5 + k)
		app.hidden = true
		for i in STRIP[2]:
			t = float(i) / (STRIP[2] - 1)
			app.simulate(DT)
			ceremony()
			await shoot(2, i)
		app.hidden = false
	slate.queue_free()
	step(12, DT)
	if proof:
		await shot("complete")
	app.home()
	await done()
