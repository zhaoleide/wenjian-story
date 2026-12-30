extends "practice.gd"
## 1.7 format-three files remain format-three, extended without reusing a bit or item ID.
const A = Trial.Atlas
const I = A.Isles


func legacy(g):
	var data = g.snapshot()
	data.erase("immortal")
	data.fashion.dyes.resize(8)
	for k in ["marks", "locker"]:
		data[k] = data[k].slice(0, 200)
	data.seals = data.seals.slice(0, 10)
	data.awakening.insignia = data.awakening.insignia.slice(0, 200)
	for k in ["wins", "records", "ordeals", "fastest", "encounters"]:
		data.journal[k] = data.journal[k].slice(0, 75 if k == "encounters" else 15)
	return data


func safety():
	var old = veteran()
	old.seals[9] = 100
	old.craft(0, 4, 9)
	old.journal.track(9, 3)
	old.journal.encounters[74] = 412
	old.realm_mask = 32767
	old.wild.plain.seen = 127
	var before = legacy(old)
	var g = Trial.new(521)
	check(
		g.restore(JSON.parse_string(JSON.stringify(before))) and legacy(g) == before,
		"1.7 migrates without affecting a single known key"
	)
	check(
		(
			g.journal.wins.slice(15) == [0, 0, 0, 0, 0, 0]
			and g.immortal.seals() == 0
			and g.journal.total(false) == 14
		),
		"human seals separate"
	)
	check(
		(
			g.immortal.lights == [0, 0, 0]
			and g.locker.size() == 260
			and g.pieces() == 1
			and g.journal.wish == 39
		),
		"append-only migration"
	)
	var reloaded = Trial.new()
	for family in range(10, 13):
		g.seals[family] = 512
		for part in 4:
			for q in 5:
				check(g.craft(part, q, family), "craft " + str([family, part, q]))
		check(g.wear_set(family, 4) and g.complete(family), "wear celestial sets together")
		check(g.journal.track(family, 2) and g.journal.target(15 + family - 10) == 2, "track sky drops")
	var state = g.snapshot()
	check(
		(
			g.pieces() == 61
			and reloaded.restore(JSON.parse_string(JSON.stringify(state)))
			and reloaded.snapshot() == state
		),
		"all sixty and final wish persist"
	)
	for key in ["lights", "clears", "lords"]:
		var damaged = state.duplicate(true)
		damaged.immortal[key][2] = -1
		check(not reloaded.restore(damaged) and reloaded.snapshot() == state, "reject damaged " + key)
	var bad = before.duplicate(true)
	bad.marks.resize(198)
	check(not reloaded.restore(bad) and reloaded.snapshot() == state, "reject truncated 1.7 data")
	bad = state.duplicate(true)
	bad.immortal.clears[1] = 1
	check(not reloaded.restore(bad) and reloaded.snapshot() == state, "cannot clear unvisited island")


func passage():
	var g = Trial.new(321)
	check(not A.can_enter(15, g) and not g.start(false, 15), "mortal gate")
	g.realm = 4
	g.level = 47
	check(not A.can_enter(15, g), "needs level")
	g.level = 48
	check(A.can_enter(15, g) and A.gate(15, g) == "", "first ascent without touching human keys")
	g.level = 99
	for z in [16, 17, 18, 19, 20]:
		check(not A.can_enter(z, g) and not A.gate(z, g).is_empty(), "story blocks skips")
	g.immortal.guest = true
	for z in I.ZONES:
		check(A.can_enter(z, g) and A.gate(z, g).is_empty(), "tour access")
	check(not g.snapshot().immortal.has("guest") and g.immortal.seals() == 0, "preview flag transient")
	g.immortal.guest = false
	for z in I.FIELDS:
		check(A.can_enter(z, g), "domain opens in order")
		g.immortal.visit(z, 0)
		for i in [0, 0, 1]:
			g.immortal.clear(z, i)
		check(g.immortal.count(z) == 2 and not g.immortal.ready(z), "different grounds needed")
		g.immortal.clear(z, 2)
		check(g.immortal.ready(z), "three islands")
		g.immortal.clear(z, I.LORD)
	check(g.immortal.seals() == 3 and g.immortal.arts() and not A.can_enter(20, g), "storm art earned")
	g.level = 67
	check(A.can_enter(18, g) and not A.can_enter(19, g), "prison gate")
	g.level = 73
	check(A.can_enter(19, g), "prison available")
	g.journal.wins[18] = 1
	g.journal.ordeals[19] = 1
	check(A.can_enter(20, g) and not g.journal.cleared(), "two trials and lords free final arena")
	var copy = Trial.new()
	check(
		(
			copy.restore(g.snapshot())
			and copy.immortal.arts()
			and copy.immortal.lit(17, 2)
			and A.can_enter(20, copy)
		),
		"record survives returning"
	)
	check(not copy.immortal.guest and copy.realm_mask == 0, "no forged visits")


func rarities():
	var g = veteran()
	var seen = {}
	for f in g.Treasures.SCHOOLS.size():
		for i in 4:
			for r in 5:
				var label = g.tag(i, r, f)
				check(not seen.has(label), "unique wearable " + label)
				seen[label] = true
	check(seen.size() == g.ITEM_COUNT and g.ITEM_COUNT == 260, "all item ids")
	for f in range(10, 13):
		g.seals[f] = 120
		for i in 4:
			g.craft(i, 4, f)
		g.wear_set(f, 4)
		g.marks.fill(0)
		var power = g.attack()
		if f == 10:
			check(g.defense() > .53 and g.max_health() > 6700, "jade aegis")
		else:
			g.start(false)
			g.spawn(-1)
			g.boss.hp = 100000
			g.boss.guard = .0
			g.random.seed = 7710
			var boost = g.hit(g.boss, 1., 9)
			g.random.seed = 7710
			g.families[3] = 0
			var base = g.hit(g.boss, 1., 9)
			check(g.attack() == power and boost.value >= base.value * 1.34, "blade and thunder bonuses")


func _initialize():
	if not Trial.new().snapshot().has("immortal"):
		print("FAIL no immortal record")
		quit(1)
		return
	rarities()
	safety()
	passage()
	print("CELESTIAL_RECORD ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
