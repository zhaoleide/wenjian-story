extends RefCounted
## One book for arrivals, active adventurers and veterans. Optional reading
## never pulls the player off a hunt or blocks an unlocked final challenge.
const Atlas = preload("res://scripts/atlas.gd")
const Book = preload("res://scripts/libretto.gd")
const Story = preload("res://scripts/story.gd")
const Sheet = preload("res://scripts/pages_ui.gd")
const TABS = ["人间卷", "终战", "结局", "指引"]
const PARTS = ["剑", "戒指", "衣袍", "腰佩"]
var tab = 0
var page = 0
var stage = 0
var advice = 0
var playing = false
var automatic = false
var line = 0
var timer = .0
var scene = []
var response = false
var toast = ""
var hold = .0
var keep = 0
var coda = -1


func pending(g) -> bool:
	if g.story.allowed(g, 0) and not g.story.victories[0]:
		return true
	for p in Story.PAGES:
		if not g.story.known(p) and g.story.access(g, p):
			return true
	return false


func open(g):
	coda = -1
	playing = false
	automatic = false
	response = false
	line = 0
	tab = 0
	hold = .0
	toast = ""
	advice = 0
	stage = mini(Story.RUNS - 1, g.story.highest())
	if g.rite.active() and g.result != 1:
		tab = 1
		stage = g.rite.stage
	keep = mini(Story.THRESHOLD, g.story.next_page(g))
	if (
		not g.rite.active()
		and g.mode < 0
		and g.journal.cleared()
		and g.story.highest() == 0
		and g.story.known(15)
	):
		tab = 1
	if not g.rite.active() and g.result == 1 and g.zone in Atlas.CAMPAIGN:
		var recent = Atlas.CAMPAIGN.find(g.zone) + 1
		if not g.story.known(recent) and g.story.access(g, recent):
			keep = recent
	if g.rite.active() and g.result == 1:
		tab = 2
	page = keep
	choose_tab(g, tab)


func choose_tab(g, id: int):
	coda = -1
	tab = id
	line = 0
	response = false
	page = keep
	if tab == 2:
		page = maxi(Story.ENDING, g.story.pending_ending(g))


func notify(txt: String):
	toast = txt
	hold = 3.433


func current() -> Array:
	return scene[line]


func choosing() -> bool:
	return playing and not response and Book.CHOICES.has(page) and line == scene.size() - 1


func select(p: int):
	coda = -1
	page = p
	if p <= 15:
		keep = p


func begin(app):
	var g = app.game
	if not g.story.access(g, page):
		notify(Sheet.lock(g, page))
		return
	playing = true
	automatic = false
	line = 0
	timer = .0
	response = false
	hold = .0
	scene = Book.lines(g, page)
	var n = g.story.decision(page)
	if n >= 0 and g.story.known(page):
		scene.append(Book.reply(page, g.story.vows[n]))
		response = true
	app.song.play("jade", .267, 1.162)


func award(app, wish = 0):
	var g = app.game
	if g.story.finish(g, page, wish):
		app.profile.write(g)
		app.song.play("jade", .372, 1.253)
		var gift = "初读「%s」  ·  心得 +2" % Book.TITLES[page]
		if page == 18:
			gift = "「星河长明」可领取  ·  按 9 查看时装"
		elif page >= 16 and g.story.endings() == 1:
			gift = "「灯市同游」可领取  ·  按 9 查看时装"
		notify(gift)


func leave(app, done: bool):
	playing = false
	app.hidden = false
	automatic = false
	response = false
	line = 0
	if not done:
		return
	var g = app.game
	award(app)
	if page == 15 and g.story.allowed(g, 0):
		choose_tab(g, 1)
	elif page < 15 and g.story.access(g, page + 1) and not g.story.known(page + 1):
		select(page + 1)
	elif page >= 16:
		coda = page
		app.song.play("gather", .361, .85)


func respond(app, wish: int):
	if not choosing() or wish not in [1, 2]:
		return
	award(app, wish)
	scene.append(Book.reply(page, wish))
	response = true
	line += 1
	timer = .0


func proceed(app):
	if choosing():
		return
	if line < scene.size() - 1:
		line += 1
		timer = .0
	else:
		leave(app, true)


func tick(app, dt):
	if playing:
		timer += dt
		if automatic and timer > duration() and not choosing() and not app.hidden and not app.offscreen:
			proceed(app)
	else:
		hold = maxf(.0, hold - dt)


func duration() -> float:
	return 1.938 + .128 * current()[1].length()


func challenge(app, auto_run: bool):
	if not app.game.story.allowed(app.game, stage):
		notify(Sheet.gate(app.game, stage))
		return
	app.resume_game()
	app.start(auto_run, 14, Vector2.INF, false, stage)


func guide(app):
	var g = app.game
	var task = Sheet.guidance(g, advice)[3]
	match task:
		"trial":
			choose_tab(g, 1)
		"ending":
			choose_tab(g, 2)
		"wish":
			choose_tab(g, 0)
			select(g.story.unfinished_wish())
		"route", "explore":
			var area = Atlas.next_stop(g)
			if task == "explore":
				area = Atlas.port(1)
				for z in Atlas.FIELDS:
					if not g.wild.choices[z] and Atlas.can_enter(z, g):
						area = Atlas.port(z)
						break
			app.resume_game()
			if (
				task == "explore"
				and app.mode == "play"
				and g.zone in Atlas.FIELDS
				and (advice != 0 or g.zone == Atlas.DISTRICTS[area])
			):
				app.tap("visit")
			else:
				app.chart(area)
		_:
			app.resume_game()
			app.tap(task)


func receive(app, id: String):
	var g = app.game
	if id == "close" or id == "back":
		if playing and id != "close":
			leave(app, false)
		else:
			app.resume_game()
		return
	if playing:
		match id:
			"advance":
				proceed(app)
			"rewind":
				line = maxi(0, line - 1)
				timer = .0
			"auto_text":
				automatic = not automatic
				timer = .0
			"vow1", "vow2":
				respond(app, int(id.right(1)))
		return
	hold = .0
	if id.begins_with("book"):
		choose_tab(g, int(id.right(1)))
	elif id.begins_with("turn"):
		select(int(id.substr(4)))
	elif id.begins_with("grade"):
		stage = int(id.right(1))
	elif id.begins_with("advice"):
		advice = int(id.right(1))
	else:
		match id:
			"recite":
				begin(app)
			"next_read":
				var p = g.story.next_page(g)
				choose_tab(g, 0 if p < 16 else 2)
				select(p)
				begin(app)
			"previous", "other":
				g.story.prize = posmod(
					g.story.prize + (1 if id == "other" else -1), g.Treasures.SCHOOLS.size()
				)
				app.profile.write(g)
			"face", "continue":
				challenge(app, id == "continue")
			"follow":
				guide(app)
			"travel":
				app.resume_game()
				if g.ready():
					app.tap("realm")
				else:
					app.chart()
			"gift":
				app.resume_game()
				app.tap("fashion")
				if coda >= 0:
					app.tap("look7" if coda == 18 else "look6")
			"challenge_tab":
				choose_tab(g, 1)
			"oath":
				choose_tab(g, 0)
				select(15)
				begin(app)


func key(app, k):
	if app.hidden:
		if k in [KEY_ESCAPE, KEY_H]:
			app.hidden = false
		return
	if k == KEY_H and (playing or coda >= 0):
		app.hidden = true
	elif k in [KEY_SLASH, KEY_F1]:
		app.tap("close")
	elif k == KEY_ESCAPE:
		app.tap("back")
	elif playing:
		match k:
			KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT:
				app.tap("advance")
			KEY_LEFT:
				app.tap("rewind")
			KEY_SPACE:
				app.tap("auto_text")
			KEY_1, KEY_2:
				app.tap("vow" + str(k - KEY_1 + 1))
	elif coda >= 0:
		match k:
			KEY_ENTER, KEY_KP_ENTER:
				app.tap("book2")
			KEY_TAB:
				app.tap("challenge_tab")
			KEY_9:
				app.tap("gift")
	elif k == KEY_TAB:
		app.tap("book" + str((tab + 1) % 4))
	elif k in [KEY_ENTER, KEY_KP_ENTER]:
		app.tap(["recite", "face", "recite", "follow"][tab])
	elif k == KEY_9:
		app.tap("gift")
	elif k == KEY_U and tab == 1:
		app.tap("continue")
	elif k in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		var delta = 1 if k in [KEY_RIGHT, KEY_DOWN] else -1
		match tab:
			0:
				select(posmod(page + delta * (4 if k in [KEY_DOWN, KEY_UP] else 1), 16))
			1:
				if k in [KEY_LEFT, KEY_RIGHT]:
					stage = posmod(stage + delta, 7)
				else:
					app.tap("other" if delta > 0 else "previous")
			2:
				select(16 + posmod(page - 16 + delta, 3))
			3:
				advice = posmod(advice + delta, Sheet.TOPICS.size())


func draw(h):
	if playing:
		Sheet.stage(h, self)
	elif coda >= 0:
		Sheet.credits(h, self)
	else:
		Sheet.menu(h, self)
