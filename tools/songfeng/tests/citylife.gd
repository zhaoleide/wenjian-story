extends "controls.gd"
const A = preload("res://scripts/atlas.gd")
const W = A.District.Wards


func clear_routes(g):
	var posts = app.land.regions.posts
	check(g.wild.guide(g, 14), "start a cross-country walk")
	app.simulate(.04)
	check(posts.trails[1].visible, "walking trail in the first area")
	key(KEY_F)
	check(app.mode == "soar" and not posts.trails[1].visible, "suspend walking trail in flight")
	key(KEY_ESCAPE)
	app.simulate(.04)
	check(posts.trails[1].visible and g.wild.walking(), "resume route after cancelling flight")
	key(KEY_RIGHT)
	check(g.zone == 5 and not posts.trails[1].visible, "no abandoned walking trail")
	key(KEY_LEFT)
	key(KEY_F)
	check(app.mode == "soar" and not posts.trails[5].visible, "fly over the departed area")
	key(KEY_ESCAPE)


func covered_launch(g):
	for row in A.District.at(A.TOWN).props:
		if row[0] not in ["RiverGate", "LanternArch"]:
			continue
		app.start(false, A.TOWN, row[1])
		key(KEY_F)
		check(app.mode == "play" and "空地" in app.hud.alert, "no takeoff under " + str(row[1]))
		if app.mode == "soar":
			key(KEY_ESCAPE)
		key(KEY_TAB)
		app.hud.survey.select(g, g.wild.town.START)
		await refresh()
		var buttons_here = app.hud.zones.filter(func(b): return b.mode == "explore")
		check(buttons_here.any(func(b): return b.id == "recall"), "lantern recall stays available")
		check(not buttons_here.any(func(b): return b.id == "overland"), "hide blocked flight")
		key(KEY_F)
		check(app.mode == "explore", "no city map departure under " + str(row[1]))
		if app.mode != "play":
			key(KEY_ESCAPE)
	app.start(false, A.TOWN, W.STOPS[0])
	key(KEY_F)
	check(app.mode == "soar", "launch in open plaza")
	key(KEY_ESCAPE)


func forge_range(g):
	var town = g.wild.town
	for i in [2, 8]:
		for distance in [.0, 4., 4.24, 4.26]:
			var p = W.STOPS[i] + Vector2.DOWN * distance
			g.pos = g.border(p)
			var inside = distance < 4.25
			var label = W.NAMES[i] + " at " + str(distance)
			check(g.pos.distance_to(p) < .001, "free approach to " + label)
			check((town.near(g) == i) == inside and app.smith() == inside, "forge prompt " + label)
			if not inside:
				continue
			for code in [KEY_E, KEY_Y]:
				key(code)
				await refresh()
				check(app.mode == "gear" and app.hud.book.page == "shelf", "crafting panel " + label)
				check(
					not app.hud.zones.any(func(b): return b.mode == "gear" and b.id == "workshop"),
					"do not ask to travel to " + label
				)
				key(KEY_ESCAPE)
				await refresh()
	# The old Y shortcut also worked in the small overlap with the shrine.
	g.pos = Vector2(2.57, 2.68)
	check(town.near(g) == 1 and app.smith(), "retain old forge access beside the shrine")


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var hero = app.game
	var old = hero.snapshot()
	var save = app.profile
	await refresh()
	key(KEY_7)
	var welcome = app.hud.alert
	await refresh()
	var g = app.game
	check(g != hero and not app.profile.allow and g.zone == 4, "new visitor enters the river city")
	if app.mode == "play" and g.zone == 4:
		var w = g.wild
		var town = w.town
		check(town.label(0, false) in welcome and "Tab" in welcome, "same chart and key on arrival")
		check(not g.auto_hunt and g.foes.is_empty(), "neutral main district")
		check(
			app.people.guests.any(
				func(n): return n != app.people.flyer and A.xz(n.position).distance_to(g.pos) < 18.
			),
			"even the eastern bridge has pedestrians"
		)
		key(KEY_Y)
		await refresh()
		for i in W.STOPS.size():
			click("ward" + str(i))
			check(app.hud.survey.pick == 30 + i, "street labels track exact address")
			click("address" + str(i))
			check(app.hud.survey.pick == 30 + i and A.suitable(4, W.STOPS[i]), "safe landing at " + str(i))
		key(KEY_R)
		check(app.mode == "explore", "cannot warp before discovery")
		var clock0 = g.clock
		await refresh()
		check(app.mode == "explore" and g.clock == clock0, "pause for street map")
		click("address6")
		await refresh()
		key(KEY_ENTER)
		app.simulate(.13)
		check(w.walking() and not g.auto_hunt, "walk to training")
		key(KEY_U)
		check(not w.walking(), "cancel by U")
		key(KEY_Y)
		await refresh()
		click("address6")
		key(KEY_F)
		check(app.mode == "soar", "fly to precinct")
		for j in 430:
			app.simulate(.085)
			if app.mode != "soar":
				break
		check(app.mode == "play" and town.near(g) == 6 and not g.auto_hunt, "arrive peacefully at the yard")
		var kills = g.kills
		var initial = g.snapshot()
		var report = app.ledger.damage
		key(KEY_E)
		check(town.drill > 0 and g.foes.size() == 1, "start practice with a target")
		var yard_lamp = app.land.regions.outlands.floating[town.YARD]
		check(not yard_lamp.visible, "hide the lantern while aiming")
		check(g.face.dot(g.pos.direction_to(g.foes[0].pos)) > .98, "face the post from off-axis arrivals")
		g.press(9)
		for j in 35:
			app.simulate(.046)
		check(town.damage > 0 and g.kills == kills, "sparring without farm progress")
		key(KEY_E)
		check(
			town.drill == 0. and g.foes.is_empty() and yard_lamp.visible, "retire dummy and restore lantern"
		)
		key(KEY_E)
		for slot in [9, 10, 13, 12, 6, 2, 8, 11, 7, 1, 0]:
			g.press(slot)
			for step in 34:
				app.simulate(.05)
		for j in 240:
			app.simulate(.056)
		check(
			town.drill == 0. and g.foes.is_empty() and app.living.is_empty(),
			"practice times out without a target"
		)
		check(
			app.ledger.damage == report and g.snapshot() == initial,
			"no practice rewards or inflated damage report"
		)
		var before_lamps = w.silk
		for i in W.NAMES.size():
			check(w.guide(g, 30 + i), "street route " + str(i))
			for j in 6100:
				g.tick(1. / 60., Vector2.ZERO, false)
				if not w.walking():
					break
			app.sync(.0)
			check(not w.walking() and town.near(g) == i and not g.auto_hunt, "walk ends at " + str(i))
			check(g.foes.is_empty() and town.done(i), "light a lamp " + str(i))
			if i == 2:
				check(app.smith(), "old market reachable")
				key(KEY_Y)
				check(app.mode == "gear" and app.hud.book.page == "shelf", "legacy forge shortcut")
				key(KEY_ESCAPE)
		check(town.total() == 16 and w.silk - before_lamps == 12, "whole town explored and rewarded once")
		for i in [5, 11, 8, 6]:
			check(w.warp(g, 30 + i), "return to a lit address")
			if i == 5:
				g.funds = 99
				var herbs = g.arts.herbs
				key(KEY_E)
				check(g.funds == 99 and g.arts.herbs == herbs, "shop leaves a small purse intact")
				g.funds += 1
				key(KEY_E)
				check(g.funds == 0 and g.arts.herbs == herbs + 5, "paid once and received herbs")
			elif i == 11:
				key(KEY_E)
				check(g.arts.meals[1] >= 10, "tea at the inn")
				g.arts.meals[1] = 42
				key(KEY_E)
				check(g.arts.meals[1] == 42, "tea preserves longer potion")
			elif i == 8:
				check(app.smith(), "remote forge")
			else:
				key(KEY_E)
				check(town.drill > .0 and w.guide(g, 31) and town.drill == .0, "travel stops practice")
				check(w.warp(g, 45) and not w.walking(), "recall stops walking")
		app.sync(.0)
		var lamps = app.land.regions.outlands.floating
		check(lamps.size() == 16 and lamps.all(func(n): return n.visible), "sixteen lit lanterns visible")
		var before = w.silk
		key(KEY_TAB)
		await refresh()
		click("address0")
		key(KEY_R)
		await refresh()
		check(town.near(g) == 0 and w.silk == before and app.mode == "play", "return to the centre once")
		var saved = g.snapshot()
		var copy = app.Trial.new(41)
		check(copy.restore(saved) and copy.wild.town.total() == 16, "persist city visits")
		saved.wild.lanterns = 65536
		check(not copy.restore(saved), "reject unknown addresses")
		await forge_range(g)
		await covered_launch(g)
		check(w.warp(g, town.START + town.YARD), "return to the yard")
		key(KEY_E)
		check(town.drill > .0 and not lamps[town.YARD].visible, "lamp hides during practice")
		key(KEY_RIGHT)
		check(town.drill == .0 and lamps[town.YARD].visible, "restore the yard lamp on departure")
		check("Y" in app.hud.alert and "Tab" in app.hud.alert, "teach both chart and tab keys")
		await refresh()
		check(g.zone == 1, "fast preview of all hunting fields")
		key(KEY_Y)
		await refresh()
		key(KEY_TAB)
		await refresh()
		check(app.mode == "explore" and app.hud.survey.pick == 18, "first challenge with Y and Tab")
		key(KEY_Y)
		await refresh()
		clear_routes(g)
		key(KEY_ESCAPE)
		await refresh()
		click("home")
		await refresh()
		check(
			app.game == hero and app.profile == save and hero.snapshot() == old,
			"end rehearsal without saving"
		)
		key(KEY_F)
		app.simulate(.04)
		check(app.mode == "soar" and lamps.all(func(n): return not n.visible), "clear trial lanterns")
		var r = app.land.regions
		for zone in A.FIELDS:
			var signals = r.plain.posts if zone == 7 else r.outlands.beacons[zone]
			check(signals.values().all(func(n): return not n.visible), "clear guest stones " + str(zone))
		key(KEY_ESCAPE)
	print("CITYLIFE ", failures.size(), " failures")
	await app.song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
