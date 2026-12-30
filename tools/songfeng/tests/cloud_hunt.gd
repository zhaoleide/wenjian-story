extends "practice.gd"
## Run the real navigator, respawns, sweeps and three sky seals with no injected kills.
const A = Trial.Atlas
const I = A.Isles


func visitor():
	var g = veteran()
	g.immortal.guest = true
	g.level = 95
	g.seals[12] = 99
	for i in 4:
		g.craft(i, 4, 12)
	g.arts.training.fill(4)
	return g


func pilot():
	var g = visitor()
	for z in I.FIELDS:
		check(g.start(false, z) and g.wild.camp == 0 and not g.cloud.flying, "walk on arrival")
		check(g.cloud.toggle(g), "draw sword")
		check(g.press(9), "cast from the sword")
		g.advance(1.25)
		check(
			(
				g.cloud.lift > 3.
				and g.mode == -1
				and g.events.any(func(e): return e.kind == "hit" and e.slot == 9)
			),
			"aerial strike"
		)
		g.set_auto(true)
		g.advance(2.)
		check(g.kills > 0 and g.cloud.flying, "flying idle hunt")
		g.set_auto(false)
		var flow = I.winds(z)[0]
		var a = I.site(z, flow.x)
		var b = I.site(z, flow.y)
		g.pos = a.lerp(b, .5)
		var p = g.pos
		g.mode = -1
		g.advance(.31, a.direction_to(b))
		check(g.pos.distance_to(p) > 10. and g.cloud.wind, "surf a wind lane")
		g.pos = Vector2(239, 84)
		check(not g.cloud.toggle(g) and g.cloud.flying, "cannot drop through cloud")
		g.advance(1., Vector2.RIGHT)
		check(g.pos.x == 250. and g.wild.camp == -1, "flight never falls through the edge")
		check(g.cloud.guide(g, 2, true), "select island while aloft")
		g.advance(11.)
		check(
			g.wild.camp == 2 and g.auto_hunt and g.cloud.flying and g.immortal.lit(z, 2),
			"arrival automatically hunts"
		)
		check(g.cloud.toggle(g), "land on arrival")
		check(g.wild.warp(g, 0), "return to lit camp")
		check(not g.wild.warp(g, 15), "no free island skip")
		g.set_auto(false)
		check(g.cloud.guide(g, 14, false), "take bridges")
		g.advance(3.)
		check(g.wild.walking(), "step out")
		g.advance(.1, Vector2.DOWN)
		check(not g.wild.walking(), "movement cancels")
		check(g.cloud.guide(g, 14, false), "re-plan the path")
		g.advance(85.)
		check(
			not g.wild.walking() and g.wild.camp == 14 and g.auto_hunt and A.can_land(z, g.pos),
			"arrive by bridge and attack"
		)
		g.events.clear()
	check(
		g.start(false, 4) and not g.cloud.toggle(g) and not g.cloud.flying and g.cloud.lift == 0.,
		"mortal travel resets flight"
	)


func campaign():
	var g = visitor()
	g.immortal.guest = false
	g.journal.wins.fill(0)
	var flags = g.realm_mask
	for z in I.FIELDS:
		check(g.start(true, z) and not g.wild.available(g, I.LORD), "locked lord")
		check(g.cloud.sweep(g), "start automatic roaming")
		var elapsed = 0.
		var trophies = 0
		var last = -1
		var start = g.kills
		while not g.immortal.won(z, I.LORD) and elapsed < 260.:
			g.advance(.25)
			elapsed += .25
			for e in g.events:
				if e.kind == "drop":
					check(e.family == A.LOOT[z], "new equipment drops in the right school")
					if e.trophy:
						trophies += 1
			if last != g.wild.camp and g.wild.camp != -1:
				last = g.wild.camp
				check(g.immortal.lit(z, last) or last == I.LORD, "marked on arrival")
			g.events.clear()
		print(
			A.name_of(z),
			" ",
			elapsed,
			"s • ",
			g.kills - start,
			" kills • ",
			trophies,
			" trophies • ",
			g.downs,
			" falls"
		)
		check(
			g.immortal.won(z, I.LORD) and trophies >= 4 and g.immortal.count(z) >= 3,
			"full automatic guardian hunt " + str(z)
		)
		check(
			g.journal.wins[z] >= 3 and g.realm_mask == flags and g.journal.total(false) == 0,
			"no mortal marks"
		)
		if not g.immortal.won(z, I.LORD):
			return
		g.advance(4.)
		check(g.cloud.cruising and g.wild.walking(), "sweep continues to new island")
		g.advance(.2, Vector2.UP)
		check(not g.cloud.cruising and not g.wild.walking(), "take over")
		g.settle()
		var h = Trial.new()
		check(
			(
				h.restore(JSON.parse_string(JSON.stringify(g.snapshot())))
				and h.immortal.lords == g.immortal.lords
			),
			"automatic progress persists"
		)
	check(g.immortal.arts() and g.immortal.seals() == 3, "ascend")
	check(g.start(true, 17), "farm")
	g.advance(98.)
	check(g.wave >= 3 and g.foes.size() <= 14, "field packs respawn indefinitely")


func _initialize():
	if not Trial.new().get("cloud"):
		print("FAIL sky combat missing")
		quit(1)
		return
	pilot()
	campaign()
	print("CLOUD_HUNT ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
