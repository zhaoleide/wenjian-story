extends SceneTree
const Trial = preload("res://scripts/trial.gd")
const Ledger = preload("res://scripts/ledger.gd")
var failures = 0


func check(ok, why):
	if not ok:
		print("FAIL ", why)
		failures += 1


func _initialize():
	var g = Trial.new(8332)
	var h = g.hunts
	if not h.has_method("pulse"):
		check(false, "jade powers connected")
		quit(1)
		return
	g.level = 98
	g.realm = 4
	g.start(false, 1)
	g.immune = 0.
	check(not h.equip(1), "unearned")
	h.score(g, 0, 505)
	check(h.equipped == 0 and h.rank(0) == 1, "first equip")
	g.hp = roundi(g.max_health() * .41)
	g.hurt(41)
	check(g.shield > 0 and g.protected_for > 0. and h.cooldown > 0., "tide barrier")
	var wait = h.cooldown
	h.equip(-1)
	h.equip(0)
	g.shield = 0
	g.hurt(1)
	check(g.shield == 0 and h.cooldown == wait, "no switch bypass")
	g.foes.clear()
	g.spawn(-1)
	g.boss.maximum = 3000000
	g.boss.hp = g.boss.maximum
	g.boss.pos = Vector2.ZERO
	g.pos = Vector2(0., 3.)
	for i in range(1, 4):
		h.score(g, i, 530)
		h.reset()
		check(h.equip(i), "equip " + str(i))
		var s = g.boss
		match i:
			1:
				g.hit(s, .1, 0)
				check(h.streak == 0, "needs lightning")
				for j in 4:
					g.hit(s, .1, 9)
			2:
				g.spawn(0)
				var enemy = g.foes.back()
				enemy.pos = s.pos
				enemy.hp = 1
				g.hp = 1
				g.hit(enemy, 50., 1)
				check(g.hp > roundi(.08 * g.max_health()), "healing ember")
			3:
				for j in 6:
					g.hit(s, .1, 0)
		var was = s.hp
		h.pulse(g, .05)
		check(s.hp == was, "delayed " + str(i))
		h.pulse(g, .44)
		check(s.hp < was and h.streak == 0 and h.pending == Vector2.INF, "proc " + str(i))
		if i == 1:
			check(s.conductive > 0., "thunder mark")
	var log = Ledger.new()
	for e in g.events:
		log.account(e, g.zone)
	check(log.sources.size() > 20 and log.sources[20] > 0 and log.damage > log.sources[20], "DPS")
	h.score(g, 0, 530)
	h.score(g, 0, 530)
	check(h.rank(0) == 2 and h.best[0] == 505, "rank and speed")
	g.start(false, 4)
	check(h.pending == Vector2.INF and not h.streak, "no leak")
	print("SIGILS ", failures, " failures")
	quit(int(failures != 0))
