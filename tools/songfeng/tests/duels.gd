extends "controls.gd"
const Game = preload("res://scripts/trial.gd")


func advanced(i: int):
	var g = Game.new(577 + i)
	g.realm = 4 + i
	g.level = g.LEVELS[5 + i]
	for zone in g.journal.Atlas.CAMPAIGN:
		g.journal.victory(zone, 203)
	for k in 6:
		if g.level >= g.hunts.LEVELS[k]:
			g.hunts.score(g, k, 347)
	for k in i:
		g.ascent.score(g, k, 150)
	if i == 3:
		g.story.score(0, 206)
	for k in 4:
		g.equip({"slot": k, "rank": 4, "id": 1000 + k, "rating": g.level * 3 + 37})
	return g


func run():
	if Game.new(1).get("duel") == null:
		check(false, "mirror simulation")
		quit(1)
		return
	for i in 4:
		var g = advanced(i)
		var z = g.ascent.SITES[i]
		var path = g.ascent
		g.start(false)
		var before = g.snapshot()
		check(not g.start(false, 0, Vector2.INF, false, -1, -1, i), "reject wrong site")
		check(not g.start(false, z, Vector2.ZERO, false, -1, -1, i), "reject custom spawn")
		check(not g.start(false, z, Vector2.INF, false, -1, 2, i), "reject combined contracts")
		check(not g.start(false, z, Vector2.INF, false, -1, -1, i + 1), "locked or invalid")
		check(g.snapshot() == before and g.zone == 0, "leave old run untouched")
		check(g.start(false, z, Vector2.INF, false, -1, -1, i), "enter " + str(i))
		var b = g.boss
		check(
			(
				g.foes == [b]
				and g.dungeon()
				and b.mirror == i
				and b.rig() == "mirror"
				and g.title(g.QUEEN) == path.TITLES[i]
			),
			"exactly one mirror"
		)
		check(
			not g.incursion.active() and not g.rite.active() and g.time_left == path.LIMITS[i],
			"exclusive instance"
		)
		g.advance(1.51)
		check(not g.hazards.is_empty() and b.warning > 0., "warning before hit")
		check(g.hp == g.max_health(), "telegraph safe")
		g.advance(1.47)
		check(g.hp < g.max_health(), "missed dodge hurts")
		g.hit(b, 1000000., 0)
		check(not g.can_hit(b) and b.hp > 0, "guard second act")
		g.advance(.02)
		check(b.phase_two and b.veiled and g.hazards.is_empty(), "transition purges old attacks")
		g.advance(2.04)
		check(g.can_hit(b), "second phase opens")
		g.time_left = .014
		g.advance(.025)
		check(
			g.result == -1 and g.ascent.wins[i] == 0 and not g.ready() and not g.promote(),
			"defeat never promotes"
		)
		check(
			g.events.filter(func(evt): return evt.kind == "mirror_turn").size() == 1,
			"one transition in the failed run"
		)
		g.events.clear()
		g.retry()
		check(
			(
				g.attempt == 2
				and not g.boss.phase_two
				and g.foes.size() == 1
				and g.time_left == path.LIMITS[i]
			),
			"retry whole fight"
		)
		g.set_auto(true)
		var blows = 0
		var acts = 0
		var drops = []
		for j in 2900:
			g.advance(.04)
			for e in g.events:
				if e.kind == "mirror_cast":
					blows += 1
				if e.kind == "mirror_turn":
					acts += 1
				if e.kind == "drop":
					drops.append(e)
			g.events.clear()
			if g.result != 0:
				break
		print(i, " clear ", g.result, " in ", path.best[i] * .1, "s downs ", g.downs, " attacks ", blows)
		check(
			g.result == 1 and g.ready() and g.ascent.wins[i] == 1 and not g.auto_hunt,
			"victory pauses for K"
		)
		check(drops.size() == 1 and drops[0].rank == 4, "first red guaranteed")
		check(acts == 1 and blows >= 2, "both phases played")
		g.advance(5.4)
		check(
			(
				g.result == 1
				and g.attempt == 2
				and g.hunts.clock == before.hunts.clock
				and g.hunts.wins == before.hunts.wins
			),
			"no world or automatic replay"
		)
		check(
			g.journal.snapshot() == before.journal and g.dungeon_wins == before.dungeon_wins,
			"no stamps for practice"
		)
		check(Game.new(345).restore(g.snapshot()), "duel save is accepted")
		check(
			(
				g.promote()
				and g.start(true, z)
				and not g.duel.active()
				and not g.dungeon()
				and g.foes.size() > 1
			),
			"return to world"
		)
	print("DUELS ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)
