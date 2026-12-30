extends "practice.gd"


## A separate challenge after the stamp campaign. The base dungeon, clock,
## rewards and targeted loot counters must remain playable and independent.
func enter(g, grade = 0, auto = true):
	return g.start(auto, 14, Vector2.INF, false, grade)


func outfit(g, rating = 315):
	for i in 4:
		g.equip({"id": -1, "slot": i, "rank": 4, "family": 7, "rating": rating, "mark": 21 + i})
	g.runes.ranks.fill(2)
	g.runes.lit = 15
	g.arts.focus = 2
	g.arts.pet = 1
	g.arts.training.fill(3)


func forced():
	var g = Trial.new()
	check(not enter(g), "gated")
	g = veteran()
	outfit(g)
	var book = g.journal.snapshot()
	var calendar = g.hunts.snapshot()
	var count = g.dungeon_wins
	check(not enter(g, 1), "no skipping")
	check(enter(g, 0, false) and g.rite.active() and g.foes == [g.boss], "single encounter")
	check(g.boss.keeper and g.boss.rig() == "keeper", "keeper art")
	var b = g.boss
	for phase in 2:
		g.hit(b, 25000., 8)
		g.advance(.02)
		check(
			b.hp > 0 and b.veiled and g.rite.phase == phase + 1 and g.foes.size() == phase + 3,
			"barrier " + str(phase)
		)
		var hp = b.hp
		g.hit(b, 36000., 0)
		check(b.hp == hp and g.nearest() != b, "veil blocks bypass")
		g.focus(b, true)
		check(g.selected != b, "no focus on locked boss")
		g.pos = g.foes.back().pos
		g.focus(g.foes.back(), false)
		g.lock_next()
		check(g.selected == g.foes[1], "Tab wraps to first open seal, even beside last")
		g.foes[1].hp = 0
		g.focus(g.foes.back(), false)
		g.lock_next()
		check(g.selected == g.foes[2], "skip already defeated seal")
		g.foes[1].hp = g.foes[1].maximum
		for s in g.foes:
			if s != b:
				check(s.vessel and s.rig() == "wisp", "fetter")
				g.hit(s, 22000., 9)
		g.advance(.05)
		check(not b.veiled and b.broken > 0 and g.foes == [b], "opens damage window")
		check(g.kills == 0 and g.pickups.is_empty(), "no farming seals")
	g.hit(b, 18000., 0)
	g.advance(.13)
	check(g.story.victories[0] == 1 and g.result == 1 and g.rite.active(), "real victory")
	check(book == g.journal.snapshot() and count == g.dungeon_wins, "no dragon credit")
	check(not g.last_items.is_empty() and g.last_items[0].rank == 4, "guaranteed first red")
	check(g.wild.silk > 0, "prize silk")
	var snapshot = g.snapshot()
	var h = Trial.new()
	check(
		h.restore(snapshot) and h.snapshot() == snapshot and not h.rite.active(), "restore separate results"
	)
	g.retry()
	check(g.foes.size() == 1 and not g.boss.veiled and g.rite.phase == 0, "reset fight")
	g.time_left = .02
	g.advance(.12)
	check(g.result == -1 and g.snapshot() == snapshot, "timeout no new reward")
	check(g.hunts.snapshot() == calendar, "final duel suspends the event clock")
	g.start(false, 14)
	check(not g.rite.active() and g.foes.size() == 4, "regular dungeon")
	check(g.story.victories[0] == 1 and g.dungeon_wins == count, "counters stable after leaving")


func counter():
	var g = veteran()
	outfit(g)
	enter(g, 0, false)
	g.pos = g.boss.pos + Vector2.DOWN * 2.2
	g.boss.guard = 1.
	g.immune = .0
	g.hazard(g.pos + Vector2(.0, 1.73), 2.3, .01)
	g.hazard(g.pos + Vector2(1.73, .0), 2.3, .01)
	g.hazard(g.pos, 2.3, .01)
	g.resolve_hazards(.12)
	check(g.boss.broken > .0 and g.hazards.is_empty(), "counter cancels other hazards immediately")
	check(
		g.events.filter(func(e): return e.kind == "wound").size() == 1, "one wound for a cancelled volley"
	)


func marathon():
	var g = veteran()
	g.level = 99
	outfit(g, 458)
	g.arts.training.fill(5)
	g.arts.paths = [2, 1, 2, 1, 2, 2, 1, 1, 2, 2, 1, 2, 1, 2]
	g.story.prize = 4
	var book = g.journal.snapshot()
	for tier in g.Story.RUNS:
		check(enter(g, tier), "grade " + str(tier))
		var gates = 0
		var pulses = 0
		for i in 1210:
			g.advance(.1)
			for e in g.events:
				if e.kind == "sealwave":
					gates += 1
				if e.kind == "rupture":
					pulses += 1
			g.events.clear()
			if g.result:
				break
		print(
			g.Story.RANKS[tier],
			" ",
			g.result,
			" ",
			snappedf(120. - g.time_left, .1),
			"s · ",
			g.downs,
			" downs · ",
			pulses,
			" impacts · ",
			gates,
			" veils"
		)
		check(g.result == 1 and gates == 2, "full auto " + str(tier))
		check(g.journal.snapshot() == book and g.story.victories[tier] == 1, "records " + str(tier))
		if g.result != 1:
			break
		check(g.last_items[0].rank == 4 and g.last_items[0].family == 4, "target school")
		g.story.prize = (tier + 5) % 10
		check(g.rite.school == 4, "prize changes only on the next fight")
		g.advance(5.3)
		check(g.rite.school == g.story.prize, "next run honors a change of school")
		g.story.prize = 4
		check(g.result == 0 and g.attempt == 2 and g.boss and g.rite.stage == tier, "auto replay")
	check(g.story.highest() == 7, "all seven")


func progression():
	for region in [false, true]:
		var g = veteran()
		check(g.set_ordeal(region), "can select previous book")
		var first = 0
		for tier in g.Story.RUNS:
			check(enter(g, tier), "allowed trial")
			var payout = g.Spoils.experience(g, g.QUEEN)
			check(payout >= 7200 and payout > first, "first reward scales up at each tier")
			first = payout
			for attempt in range(1, 7):
				var slot = (tier + attempt) % 4
				var family = (tier + attempt) % 10
				g.story.prize = family
				g.journal.track(family, slot)
				check(enter(g, tier), "retry")
				check(
					g.Spoils.experience(g, g.QUEEN) == (payout if attempt == 1 else payout / 2),
					"double first reward"
				)
				g.rite.award(g, g.boss)
				var drop = g.rite.reward
				check(drop.slot == slot and drop.family == family, "both filters honored")
				check(
					drop.rank == 4 if attempt == 1 or attempt % 3 == 0 else drop.rank in [3, 4], "red pity"
				)
				g.story.score(tier, 361)
				g.pickups.clear()
		g.level = 98
		g.xp = g.next_level() - 3
		check(g.Spoils.experience(g, g.QUEEN) == 3, "last level")
		g.level = 99
		check(g.Spoils.experience(g, g.QUEEN) == 0, "level cap")


func _initialize():
	progression()
	forced()
	counter()
	marathon()
	print("FINALE ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
