extends "controls.gd"
const Game = preload("res://scripts/trial.gd")
const Ledger = preload("res://scripts/ledger.gd")


func try_all(rank):
	var g = Game.new(37113)
	g.realm = rank
	g.level = 96
	g.start(false)
	g.foes.clear()
	g.returns.clear()
	g.spawn(-1)
	var b = g.boss
	b.pos = g.pos + Vector2.UP * 2.
	b.maximum = 5000000
	b.hp = b.maximum
	b.delay = 10.
	b.guard = 1.
	g.hp -= 700
	var old = g.hp
	g.events.clear()
	check(g.press(4), "evade")
	g.hit(b, 1., 11, 0, true)
	for i in 5:
		g.hit(b, .6, 11, 0, true)
	check(g.lineage.pending.size() <= 9, "bounded bursts")
	g.advance(1.24)
	var sources = [0, 0, 0, 0]
	var log = Ledger.new()
	for e in g.events:
		log.account(e, g.zone)
		if e.kind == "hit" and e.slot <= -8:
			sources[-8 - e.slot] += 1
	for i in 4:
		check(
			sources[i] == ([2, 1, 3, 3][i] if i + 5 <= rank else 0),
			"skill %d tier %d %s" % [i, rank, sources]
		)
		check((log.sources[21 + i] > 0) == (rank >= 5 + i), "DPS source")
	check((g.hp > old) == (rank >= 6) and g.hp <= g.max_health(), "red lotus heals once")
	check(log.damage == b.maximum - b.hp and g.lineage.pending.is_empty(), "actual damage, no recursion")
	if rank == 8:
		g.start(true)
		g.events.clear()
		g.hit(g.foes[0], .3, -7, 0, true)
		check(g.lineage.pending.is_empty(), "no proc from another proc")
		g.hit(g.foes[0], .3, 13, 0, true)
		check(g.lineage.pending.size() == 4, "discharge")
		g.immune = .0
		g.hurt(100000)
		check(g.lineage.pending.is_empty(), "down cancels follow-up")
		g.start(true)
		check(g.lineage.recovery.max() <= .0, "travel resets cooldown")
		g.advance(.15)
		check(g.wear_robe(0), "appearance change")
		g.hit(g.foes[0], .3, 10, 0, true)
		check(g.lineage.pending.size() >= 3, "past robe keeps powers")
		g.start(false, 4)
		g.press(4)
		check(g.lineage.pending.is_empty(), "town has no hostile follow-up")


func run():
	if Game.new(1).get("lineage") == null:
		check(false, "four innate arts")
		quit(1)
		return
	for rank in range(4, 9):
		try_all(rank)
	print("LINEAGE ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)
