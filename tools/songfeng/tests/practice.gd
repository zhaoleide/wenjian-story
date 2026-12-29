extends SceneTree
## Practice paths change the actual simulator, not only skill names.
const Trial = preload("res://scripts/trial.gd")
var failures = []


func check(valid, description):
	if not valid and description not in failures:
		failures.append(description)
		print("FAIL ", description)


func veteran():
	var g = Trial.new(177)
	g.level = 93
	g.realm = 4
	g.funds = 50000
	g.journal.wins.fill(1)
	g.arts.insight = 1000
	g.arts.herbs = 33
	g.arts.cores = 200
	return g


func dummy(g):
	g.start(false)
	var foe = g.foes[0]
	g.foes.assign([foe])
	g.returns.clear()
	foe.pos = g.pos + Vector2.UP * 1.43
	foe.hp = 94022
	foe.maximum = foe.hp
	foe.delay = 10.
	g.power = 100.
	g.hp = int(g.max_health() * .5)
	g.events.clear()
	return foe


func strike(slot, path, upgrades = 0):
	var g = veteran()
	check(g.switch_art(slot, path), "learn and equip " + str([slot, path]))
	for j in upgrades:
		var before = g.arts.insight
		var cost = g.arts.study_cost(slot)
		check(g.study(slot) and before - g.arts.insight == cost, "upgrade cost")
	if upgrades == 5:
		check(not g.study(slot), "skill cap")
	var enemy = dummy(g)
	check(g.press(slot, Vector2.UP), "cast selection")
	g.advance(1.28)
	var casts = g.events.filter(func(e): return e.kind == "cast")
	check(casts.size() == 1 and casts[0].get("path") == path, "combat snapshots path")
	var total = enemy.maximum - enemy.hp
	return [total, enemy.frost, enemy.embers, g.shield, g.cooldowns[slot], g.hp, g.pos, g.power, enemy.pos]


func paths():
	var g = Trial.new(3)
	check(not g.switch_art(0, 1) and not g.switch_art(4, 2) and not g.study(5), "bound arts stay locked")
	check(not g.choose_partner(2) and not g.choose_focus(1) and not g.brew(0), "no free rewards")
	g = veteran()
	var titles = {}
	for i in g.SKILLS.size():
		var moves = []
		for j in 3:
			check(g.switch_art(i, j), "path available")
			titles[g.skill_name(i)] = true
			moves.append(strike(i, j))
		check(
			moves[0] != moves[1] and moves[0] != moves[2] and moves[1] != moves[2],
			"three different results " + str(i)
		)
		var trained = strike(i, 2, 5)
		check(trained[0] > moves[2][0] or trained[4] < moves[2][4], "training affects skill " + str(i))
	check(titles.size() == 42, "42 technique names")
	check(not g.switch_art(14, 0) and not g.switch_art(1, 3) and not g.study(-1), "invalid study choices")
	dummy(g)
	g.switch_art(1, 1)
	g.press(1)
	g.advance(.037)
	check(not g.switch_art(1, 2) and not g.study(1), "mid-cast changes refused")
	g.advance(.7)
	check(g.switch_art(1, 2) and not g.press(1), "changing path never resets cooldown")


func companions():
	var g = veteran()
	var enemy = dummy(g)
	var before = enemy.hp
	var hp = g.hp
	check(g.choose_partner(1), "healer")
	g.advance(6.)
	check(g.hp > hp and g.events.any(func(ev): return ev.kind == "partner"), "pet visibly restores HP")
	check(g.choose_partner(2), "fox")
	g.advance(6.)
	check(enemy.hp < before, "pet hits real target")
	check(g.choose_partner(3), "ice")
	g.advance(6.)
	check(g.events.any(func(ev): return ev.kind == "partner" and ev.pet == 3), "pet changes skill")
	check(g.choose_partner(0), "withdraw")
	g.start(false, 4)
	g.choose_partner(2)
	g.advance(12.)
	check(not g.events.any(func(ev): return ev.kind == "partner"), "no town fights")
	g = veteran()
	enemy = dummy(g)
	var base = g.defense()
	check(g.choose_focus(1) and g.defense() > base, "armour relic")
	var higher = g.defense()
	check(g.enhance_focus() and g.defense() > higher and g.arts.cores < 200, "feed a relic")
	check(g.choose_focus(2), "thunder")
	for j in 8:
		g.hit(enemy, 1., 0)
	check(g.events.any(func(ev): return ev.kind == "reaction"), "relic lightning")
	check(g.choose_focus(3) and g.defense() == base, "only active relic grants stats")
	var saved = g.snapshot()
	var h = Trial.new(12)
	check(
		h.restore(JSON.parse_string(JSON.stringify(saved))) and h.snapshot() == saved, "pet and relic saved"
	)
	var broken = saved.duplicate(true)
	broken.arts.paths[0] = 5
	check(not h.restore(broken) and h.snapshot() == saved, "bad spell rejected")
	broken = saved.duplicate(true)
	broken.journal.wins.fill(0)
	check(not h.restore(broken), "unearned companion rejected")


func medicine():
	var g = veteran()
	var enemy = dummy(g)
	var n = g.arts.herbs
	check(g.brew(0) and g.brew(1) and g.brew(2) and g.arts.herbs < n, "three real recipes")
	check(not g.brew(3), "invalid recipe")
	var life = g.hp
	g.immune = .0
	g.hurt(roundi(g.max_health() * .2))
	check(g.arts.pills[0] == 0 and g.hp > life, "automatic potion saves a wounded player")
	var before = g.attack()
	check(g.take(1) and g.attack() > before and not g.take(1), "damage potion for kills")
	check(g.take(2) and g.arts.meals[1] > 0, "experience boost")
	var left = g.arts.meals.duplicate()
	g.hit(enemy, 5000., 0)
	check(g.arts.meals[0] == left[0] - 1 and g.arts.meals[1] == left[1] - 1, "consume one charge per kill")
	var h = Trial.new(38)
	check(h.restore(g.snapshot()) and h.arts.meals == g.arts.meals, "buff persists")
	g = Trial.new(37)
	g.start(true)
	g.advance(59.)
	check(g.arts.cores > 0 and g.arts.herbs > 0 and g.arts.insight > 0, "earn materials by playing")


func _initialize():
	if not Trial.new().has_method("switch_art"):
		print("FAIL technique paths and cultivation unavailable")
		quit(1)
		return
	paths()
	companions()
	medicine()
	print("PRACTICE ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
