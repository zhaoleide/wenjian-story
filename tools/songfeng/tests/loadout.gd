extends "controls.gd"
const Trial = preload("res://scripts/trial.gd")
const Ledger = preload("res://scripts/ledger.gd")


func outfit(g, f, s):
	for i in 4:
		g.equip({"slot": i, "id": i + 1, "rating": 142 + f, "family": f, "rank": 4, "imprint": s})
	check(g.wear_set(f, 4), "fitted " + str(f))
	check(g.awakening.activate(g, s), "chosen")


func configs(g):
	var a = g.awakening
	check(not a.save_build(g, 1) and not a.dual(g, 0, 1), "empty equipment")
	g.realm = 4
	g.level = 51
	outfit(g, 3, 1)
	g.fashion.wear(g, 0, g.Fashion.FRESH)
	check(a.priority(g, [12, 13, 11, 9, 10]), "new priority")
	check(not a.priority(g, [12, 12, 9]) and not a.priority(g, [-1]), "no duplicates or injected attacks")
	g.arts.paths[9] = 1
	check(a.save_build(g, 0), "save field plan")
	outfit(g, 7, 2)
	g.fashion.remove()
	a.priority(g, [9, 10, 13, 7, 2])
	g.arts.paths[9] = 0
	check(a.save_build(g, 1), "save boss plan")
	check(not a.dual(g, 1, 1) and a.dual(g, 0, 1), "switch plan pair")
	g.start(true, 7)
	g.hp = roundi(g.max_health() * .6)
	var life = float(g.hp) / g.max_health()
	g.advance(.05)
	check(float(g.hp) / g.max_health() <= life + .001, "opening switch cannot heal")
	check(g.fashion.current == 0, "switch costume")
	check(g.complete(3) and a.style == 1 and g.arts.paths[9] == 1, "field automatically")
	check(g.mode == 12 or g.cooldowns[12] > 0., "custom opening")
	g.spawn(-1)
	g.boss.pos = g.pos + Vector2(2., 0.)
	g.advance(.14)
	check(a.style == 1 and g.mode == 12, "finish casting before changing clothes")
	for i in 90:
		life = float(g.hp) / g.max_health()
		g.advance(.035)
		if a.style == 2:
			break
	check(
		g.complete(7) and a.style == 2 and g.arts.paths[9] == 0 and a.order.front() == 9,
		"boss automatically"
	)
	check(g.fashion.current == -1, "restore uncovered armor")
	check(g.cooldowns[12] > .0 and float(g.hp) / g.max_health() <= life + .001, "no free heal or cooldown")
	g.boss = null
	g.foes.clear()
	for i in 90:
		g.advance(.035)
		if a.style == 1:
			break
	check(g.complete(3), "back to mob build")
	var state = g.snapshot()
	var next = Trial.new()
	check(
		next.restore(JSON.parse_string(JSON.stringify(state))) and next.snapshot() == state,
		"save and restore four plans"
	)
	for patch in [{"keys": [4, 4, 4, 4]}, {"order": [9, 9]}, {"style": 9}, {"fashion": 4}, {"paths": [1]}]:
		var bad = state.duplicate(true)
		bad.awakening.builds[0].merge(patch, true)
		check(not next.restore(bad) and next.snapshot() == state, "reject " + str(patch))
	check(next.awakening.load_build(next, 1) and next.complete(7), "manual load")
	check(not next.awakening.load_build(next, 2), "empty")


func campaigns():
	# Use actual drops, cooldowns, AI, changing gear and unsaved pickups for
	# several respawns with each formation. Also round-trip a live build.
	for i in 5:
		var g = Trial.new(1837)
		g.realm = 4
		g.level = 48
		g.relics = 7
		g.wild.finds[g.Atlas.FOREST] |= 1 << g.Atlas.Country.KING
		g.wild.silk = g.Fashion.COSTS[3]
		g.fashion.wear(g, 3, g.Fashion.FRESH)
		preload("res://scripts/schools.gd").visitor(g, 7)
		var a = g.awakening
		a.load_build(g, i % 4)
		if i == 4:
			a.dual(g, 0, 1)
		var r = Ledger.new()
		var changes = []
		g.start(true, 7)
		for t in 95:
			g.advance(1.)
			for e in g.events:
				if e.kind == "build":
					changes.append(e.build)
				r.account(e, 7)
			g.events.clear()
			if t % 30 == 0:
				var next = Trial.new(1661)
				var state = JSON.parse_string(JSON.stringify(g.snapshot()))
				check(
					next.restore(state) and state == JSON.parse_string(JSON.stringify(next.snapshot())),
					"loop save"
				)
		check(r.kills > 20 and r.bosses > 0 and r.sources[16 + i % 4] > 0, "sustained hunt " + str(i))
		if i == 4:
			check(changes.size() > 2 and changes.slice(0, 3) == [0, 1, 0], "alternating")


func reports():
	var r = Ledger.new()
	var g = Trial.new(6)
	g.start(false)
	var t = g.foes.front()
	t.hp = 4
	g.hit(t, 10., 2)
	for e in g.events:
		r.account(e, g.zone)
	r.seconds = 12.
	check(r.damage == 4 and r.sources[2] == 4, "ignore overkill")
	check(is_equal_approx(r.dps(), 4. / 12.), "DPS per active second")
	for i in 80:
		r.account(
			{
				"kind": "gear",
				"id": i,
				"slot": 0,
				"rank": 4,
				"family": 0,
				"rating": 88,
				"mark": 0,
				"improved": false,
				"stored": false,
				"imprint": 1
			},
			7
		)
	check(r.jackpots.size() == 12 and r.jackpots.front().id == 79, "rare receipts bounded newest first")


func run():
	var g = Trial.new(19)
	check(g.get("awakening") != null and Ledger.new().get("sources") != null, "setup & statistics")
	if failures.is_empty():
		configs(g)
		reports()
	campaigns()
	print("LOADOUT ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
