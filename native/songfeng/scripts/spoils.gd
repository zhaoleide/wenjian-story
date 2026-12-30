extends RefCounted
## Loot belongs to the local school. A boss always gives a piece plus a
## spendable seal. High grade items scale beyond the next few ordinary drops.
const Atlas = preload("res://scripts/atlas.gd")
const BASE = [29, 31, 219, 69, 156]
const FUNDS = [5, 6, 55, 17, 47]
const PROBABILITY = [.218, .256, 1., .71, 1.]


static func experience(g, species: int) -> int:
	if g.level == 99:
		return 0
	var power = mini(100, g.tier())
	var bonus = 1. + g.stat(5) * .01 + (.25 if g.complete(1) else .0)
	if g.arts.meals[1] > 0:
		bonus += .35
	var base = BASE[species] + power * [3, 3, 9, 6, 7][species]
	if g.isolated():
		base = (620 + power * 31) if species == 2 else 33 + power * 3
	elif g.rite.active():
		base = g.rite.base_experience(g, g.rite.stage)
	elif g.zone != 0 and not g.journal.ordeal:
		if not g.synced_wave:
			bonus *= maxf(.19, 1. - .052 * maxi(g.level - Atlas.CEILING[g.zone], 0))
		if Atlas.dungeon(g.zone):
			bonus *= 1.16
	elif g.zone == 0 and g.level > 30 and not g.journal.ordeal:
		bonus *= .82
	var gain = roundi(base * bonus)
	return mini(gain, g.next_level() - g.xp) if g.level == 98 else gain


static func grade(g, species: int) -> int:
	var roll = g.random.randf()
	if species == 2:
		if g.duel.active():
			return 4 if not g.ascent.wins[g.duel.index] or roll < .274 else 3
		if g.incursion.active():
			if g.incursion.complete() and (g.incursion.index >= 3 or g.hunts.wins[g.incursion.index] == 0):
				return 4
			return 4 if roll < .218 else 3
		if g.zone in Atlas.Isles.FIELDS and g.wild.camp == Atlas.Isles.LORD:
			return 4 if not g.immortal.won(g.zone, g.wild.camp) or roll < .33 else 3
		if g.wild.camp in Atlas.Storm.CHALLENGES:
			var index = g.wild.camp - Atlas.Storm.TEMPLE
			return 4 if not g.wild.book(g.zone).wins[index] or roll < [.251, .391, .443][index] else 3
		if g.wild.camp == Atlas.Country.KING:
			return 4 if roll < .35 else 3
		var clears = g.journal.ordeals if g.journal.ordeal else g.journal.wins
		if g.zone == Atlas.SUMMIT or (Atlas.dungeon(g.zone) and not clears[g.zone]):
			return 4
		if roll < (.12 if Atlas.dungeon(g.zone) else .039):
			return 4
		return 3 if roll > .43 or Atlas.dungeon(g.zone) else 2
	if species == 4:
		return 4 if roll < .22 else 3 if roll < .78 else 2
	if species == 3:
		return 4 if roll < .011 else 3 if roll < .174 else 2 if roll < .614 else 1
	return 3 if roll > .978 else 2 if roll > .79 else 1 if roll > .416 else 0


static func award(g, s):
	var family = Atlas.LOOT[g.zone]
	var elite = s.species == 3
	var rare = s.species == 4
	var leader = s.species == 2
	var shards = (2 if g.journal.ordeal else 1) if leader or rare else 0
	if leader and g.zone == 12 and g.vault.reversed:
		shards += 1
	var dust = 3 if rare else 1 if leader or (elite and g.random.randf() < .32) else 0
	g.dust += dust
	g.seals[family] += shards
	if shards + dust:
		g.events.append({"kind": "resource", "family": family, "seals": shards, "dust": dust})
	# A fresh hero gets a weapon. Re-entering the map does not reset the drop roll.
	if (
		g.kills > 1
		and not leader
		and not rare
		and g.random.randf() >= PROBABILITY[s.species] + .018 * g.wild.bonus()
	):
		return
	var missing = g.gear.duplicate()
	for pending in g.pickups:
		missing[pending.slot] = 1
	var slot = missing.find(0)
	var wish = g.journal.target(g.zone)
	if (
		leader
		and not g.isolated()
		and not g.wild.special()
		and wish >= 0
		and g.journal.remaining(g.zone, g.journal.ordeal) == 1
	):
		slot = wish
	elif slot < 0:
		slot = g.random.randi_range(0, 3)
	var rank = grade(g, s.species)
	var level = g.level if g.synced_wave else mini(Atlas.CEILING[g.zone], g.level)
	if g.zone == 0:
		level = mini(level, g.stage + 4)
	if g.journal.ordeal:
		level = g.level + 12
	if g.duel.active():
		level = g.tier()
	elif g.incursion.active():
		level = mini(g.level, g.tier()) + maxi(0, g.incursion.index - 2) * 4
	level += g.wild.bonus()
	var base = level * 3 + rank * (4 + floori(level * .1)) + (9 if Atlas.dungeon(g.zone) else 0)
	if leader or rare:
		base += 8 + floori(level * .162)
		if g.duel.active():
			base += 18 + g.duel.index * 16
		elif g.incursion.active():
			base += g.incursion.index * 8
		elif g.journal.ordeal:
			base += g.random.randi_range(37, 95)
	var r = g.random.randi_range(1, 5)
	var mark = (rank * 5 + r) if rank > 0 else 0
	var item = {
		"kind": "drop",
		"slot": slot,
		"rank": rank,
		"family": family,
		"mark": mark,
		"trophy": leader,
		"imprint": g.Awakening.drop(g.zone, leader, rare, rank, g.kills),
		"rating": mini(g.MAX_SCORE - 50, base + g.random.randi_range(0, 6)),
		"at": s.pos,
		"after": .958,
		"id": s.id
	}
	g.pickups.append(item)
	g.events.append(item.duplicate())
