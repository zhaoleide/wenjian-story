extends SceneTree
## The six fights in order, at normal simulation speed with the renderer
## removed. Keep the same campaign across rotations and reload after each run.
const Trial = preload("res://scripts/trial.gd")
const Ledger = preload("res://scripts/ledger.gd")
var failures = 0


func check(ok, why):
	if not ok:
		print("FAIL ", why)
		failures += 1


func _initialize():
	var g = Trial.new(3107)
	g.level = 99
	g.realm = 4
	g.relics = 7
	for j in 4:
		g.equip({"id": -1, "slot": j, "rank": 4, "family": 7, "rating": 425, "imprint": 2})
	check(g.awakening.activate(g, 2), "thunder")
	var ledger = Ledger.new()
	var seconds = 0
	var drops = 0
	var procs = 0
	for i in 6:
		var site = g.hunts.site(i)
		if not g.start(true, site, Vector2.INF, false, -1, i):
			check(false, "contract locked " + str(i))
			break
		var checkpoint = g.hunts.best[i]
		var clears = 0
		var next = 0
		var red = 0
		for t in 270 if i < 3 else 430:
			g.advance(1.)
			seconds += 1
			for e in g.events:
				ledger.account(e, g.zone)
				if e.kind == "aurahit":
					procs += 1
				if e.kind == "gear" and e.rank == 4:
					red += 1
				if e.kind == "sigil":
					drops += 1
				if e.kind == "verdict" and e.won:
					clears += 1
					check(checkpoint == 0 or g.hunts.best[i] <= checkpoint, "personal best")
					check(red > 0 or (i < 3 and clears > 1), "red guaranteed at " + str(i))
					checkpoint = g.hunts.best[i]
					red = 0
					next = t
			g.events.clear()
			if g.zone != site or not g.returns.is_empty() or g.foes.size() > 4 or g.hazards.size() > 16:
				check(false, "encounter overflow " + str(i))
				break
			if t > next + g.time_limit() + 6.:
				check(false, "no victory for " + str(t - next) + "s")
				break
		check(clears >= 2 and clears == g.hunts.wins[i], "multi-clear " + str(i))
		check(g.hunts.equip(mini(3, i)), "collected")
		g.settle()
		var copy = Trial.new(9073 + i)
		check(copy.restore(JSON.parse_string(JSON.stringify(g.snapshot()))), "valid save " + str(i))
		check(copy.hunts.snapshot() == g.hunts.snapshot(), "identical contracts")
		g = copy
	check(g.hunts.rank(0) == 5 and g.hunts.rank(3) >= 4 and procs > 0, "upgraded")
	check(ledger.wins == drops and ledger.bosses >= drops + 9, "exactly one per completion")
	check(not g.journal.total(false) and not g.dungeon_wins, "separate campaign")
	print(
		"STARHUNT ",
		failures,
		" failures · ",
		seconds,
		" seconds ",
		g.hunts.wins,
		" wins · star hits ",
		procs
	)
	quit(int(failures > 0))
