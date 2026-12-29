extends "controls.gd"
## A story is an isolated live stage. It must always return to the identical
## active encounter and never accrue extra loot or auto-farm in the background.


func checks():
	var g = app.game
	var h = app.hud
	var f = h.folio
	var old = app.hero.transform
	var cam = app.camera.transform
	click("story")
	await refresh()
	check(app.mode == "story" and f.tab == 0 and f.page == 0 and not f.playing, "opens book from title")
	check(app.stagecraft and not app.hero.visible and app.stagecraft.visible, "isolated stage")
	check(app.stagecraft.cast.size() == 2, "two leads")
	click("turn1")
	await refresh()
	check(not f.playing and f.page == 1 and not g.story.access(g, f.page), "locked selection")
	key(KEY_ENTER)
	check(not f.playing and not g.story.known(1), "cannot read locked")
	click("turn0")
	await refresh()
	var before = g.arts.insight
	click("recite")
	await refresh()
	check(f.playing and f.line == 0, "prologue shot")
	key(KEY_H)
	await refresh()
	check(app.hidden and h.zones.is_empty(), "clean screenshot")
	key(KEY_ESCAPE)
	check(not app.hidden and f.playing, "escape restores film controls")
	key(KEY_ENTER)
	check(f.line == 1, "next")
	key(KEY_LEFT)
	check(f.line == 0, "previous")
	key(KEY_SPACE)
	for i in 250:
		if not f.playing:
			break
		app.simulate(.31)
	check(not f.playing and g.story.known(0) and g.arts.insight == before + 2, "auto prologue completion")
	key(KEY_ESCAPE)
	check(app.mode == "home" and app.stagecraft == null and app.hero.visible, "dismiss")
	check(app.hero.transform == old and app.camera.transform == cam, "home framing restored")
	await refresh()
	app.start(true, 0)
	for i in 36:
		app.simulate(.02)
	var elapsed = g.clock
	var place = g.pos
	old = app.hero.transform
	var clip = app.anim.current_animation
	var rng = g.random.state
	var life = g.hp
	key(KEY_SLASH)
	await refresh()
	check(app.mode == "story" and not app.actors.visible and not app.blades.visible, "cinema suspends play")
	click("book3")
	await refresh()
	check(f.tab == 3, "new player guide")
	for i in 18:
		app.simulate(.11)
	key(KEY_SLASH)
	check(g.clock == elapsed and g.pos == place and g.hp == life and g.random.state == rng, "combat frozen")
	check(
		(
			app.anim.current_animation == clip
			and app.hero.transform == old
			and app.actors.visible
			and app.blades.visible
		),
		"resume pose"
	)
	check(app.mode == "play" and g.auto_hunt, "return to auto")
	app.home()
	g.journal.wins.fill(1)
	g.realm = 4
	g.level = 92
	app.start(true, 14)
	await refresh()
	click("mission")
	await refresh()
	check(app.mode == "story" and f.tab == 1, "14th stamp points to final combat")
	key(KEY_ESCAPE)
	app.home()
	key(KEY_SLASH)
	await refresh()
	click("book0")
	await refresh()
	click("turn3")
	key(KEY_ENTER)
	for i in 12:
		key(KEY_ENTER)
	await refresh()
	check(f.choosing() and not g.story.known(3), "sticky choice")
	key(KEY_ESCAPE)
	check(not f.playing and not g.story.known(3), "can leave before writing")
	key(KEY_ENTER)
	for i in 12:
		key(KEY_ENTER)
	await refresh()
	click("vow2")
	check(f.playing and g.story.known(3) and g.story.vows[0] == 2, "choice memory")
	key(KEY_ENTER)
	check(not f.playing, "reply returns")
	app.tap("turn3")
	key(KEY_ENTER)
	for i in 6:
		key(KEY_ENTER)
	check(not f.playing and g.story.vows[0] == 2, "reread without rewriting choice")
	app.tap("book1")
	await refresh()
	var school = g.story.prize
	click("other")
	check(g.story.prize == posmod(school + 1, g.Treasures.SCHOOLS.size()), "farming choice")
	click("grade1")
	await refresh()
	key(KEY_U)
	check(app.mode == "story" and f.stage == 1, "higher stage gated")
	click("grade0")
	await refresh()
	click("continue")
	check(app.mode == "play" and g.rite.active() and g.auto_hunt and g.rite.stage == 0, "automatic rite")
	check(app.hero.visible and app.stagecraft == null and app.actors.visible, "clean before entry")
	g.story.score(0, 730)
	g.result = 1
	g.again = 4.
	key(KEY_ENTER)
	await refresh()
	check(f.tab == 2 and g.again == 4. and app.mode == "story", "epilogue waits for player")
	click("turn16")
	key(KEY_ENTER)
	for j in 9:
		if not f.playing:
			break
		key(KEY_ENTER)
	check(g.story.endings() == 1 and g.fashion.available(g, 6), "outfit gift")
	await refresh()
	check("coda" in f and f.coda == 16 and not f.playing, "final tableau after the last line")
	if "coda" in f:
		check(app.stagecraft.bank.visible and app.stagecraft.bank.supper.visible, "noodle stall")
		key(KEY_H)
		await refresh()
		check(app.hidden and h.zones.is_empty(), "can photograph ending")
		key(KEY_H)
		await refresh()
		click("book2")
		await refresh()
		check(f.coda < 0 and not app.stagecraft.bank.visible and f.page == 17, "return to alternate ending")
		click("recite")
		while f.playing:
			key(KEY_ENTER)
		await refresh()
		check(f.coda == 17 and not app.stagecraft.bank.visible, "different second ending")
		key(KEY_ENTER)
		check(f.tab == 2 and f.coda < 0, "return to ending shelf")
		app.tap("book3")
		app.tap("advice0")
		app.tap("follow")
		check(f.tab == 0 and f.page == 8, "guide to first unwritten wish")
		for z in g.Atlas.FIELDS:
			g.wild.steps[z] = 3
			g.wild.choices[z] = 2
			g.wild.finds[z] |= 1 << 4
		for p in [8, 12]:
			g.story.finish(g, p, 2)
		app.tap("book3")
		app.tap("advice0")
		app.tap("follow")
		check(f.tab == 2 and f.page == 18, "hidden ending suggested when ready")
		app.tap("book2")
		app.tap("turn18")
		key(KEY_ENTER)
		for j in 24:
			if not f.playing:
				break
			key(KEY_ENTER)
		await refresh()
		check(
			f.coda == 18 and g.story.endings() == 3 and app.stagecraft.bank.visible, "secret ending return"
		)
		var saved = g.fashion.current
		click("gift")
		await refresh()
		check(app.mode == "gear" and h.book.atelier.index == 7 and app.stagecraft == null, "try on gift")
		check(g.fashion.current == saved, "gift preview leaves current outfit alone")
	key(KEY_ESCAPE)
	app.simulate(.1)
	check(g.again < 4. and g.auto_hunt and app.mode == "play", "replay unfrozen")
	app.home()
	key(KEY_F1)
	await refresh()
	app.tap("book1")
	app.tap("grade1")
	key(KEY_ENTER)
	check(app.mode == "play" and g.rite.stage == 1 and not g.auto_hunt, "next grade manual")
	key(KEY_SLASH)
	app.tap("book3")
	await refresh()
	click("advice2")
	await refresh()
	click("follow")
	check(app.mode == "gear" and h.book.page == "fashion", "help directly opens wardrobe")
	key(KEY_ESCAPE)
	check(app.mode == "play" and app.stagecraft == null and app.hero.visible, "back from help route")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	await refresh()
	if "folio" in app.hud:
		await checks()
	else:
		check(false, "missing book")
	await app.song.release_audio()
	app.queue_free()
	for i in 5:
		await process_frame
	print("CURTAIN ", failures.size(), " failures, ", buttons, " clicks")
	quit(int(not failures.is_empty()))
