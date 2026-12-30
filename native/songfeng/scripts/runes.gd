extends RefCounted
## Thunder engravings stay with the four sockets. Runtime cooldowns and
## unclaimed ground visuals are independent of the persistent collection.
const NAMES = ["九霄", "天罚", "苍雷", "归元", "雷神降临"]
const LIMIT = 6
const BLADE = 0
const BAND = 1
const ROBE = 2
const CHARM = 3
const HALO = 4
const REACH = 5.6
const PULSE = 2.67
var ranks = [0, 0, 0, 0]
var lit = 0
var dry = 0
var until = [.0, .0, .0, .0, .0]
var last_swing = -1.
var combat_until = .0


func reset():
	until.fill(.0)
	last_swing = -1.
	combat_until = .0


func snapshot() -> Dictionary:
	return {"ranks": ranks.duplicate(), "lit": lit, "dry": dry}


func read(data: Dictionary, g) -> bool:
	if not data.has("runes"):
		return true
	var row = data.runes
	if not row is Dictionary or not g.table(row, "ranks", 4, 3):
		return false
	if not g.number(row.get("lit")) or row.lit < 0 or row.lit > 15:
		return false
	if not g.number(row.get("dry")) or row.dry < 0 or row.dry >= LIMIT:
		return false
	for i in 4:
		if not row.ranks[i] and int(row.lit) & (1 << i):
			return false
	ranks = g.unpack(row.ranks)
	lit = int(row.lit)
	dry = int(row.dry)
	return true


func active(g, slot: int) -> bool:
	return g.gear[slot] > 0 and (lit & (1 << slot)) != 0


func active_count(g) -> int:
	var n = 0
	for i in 4:
		if active(g, i):
			n += 1
	return n


func full(g) -> bool:
	return lit == 15 and not g.gear.has(0)


func toggle(slot: int) -> bool:
	if slot < 0 or slot >= 4 or not ranks[slot]:
		return false
	lit ^= 1 << slot
	return true


func reward(g, s):
	if s.species not in [g.QUEEN, g.ELITE, g.RARE] or ranks.min() == 3:
		return
	dry += 1
	var leader = s.species == g.QUEEN
	var chance = .67 if s.species == g.RARE else .43 if leader else .29 if s.affix else .14
	if dry < LIMIT and (not leader or ranks.max() > 0) and g.random.randf() >= chance:
		return
	dry = 0
	# Complete the set before any duplicates. First drop also works for a
	# returning player who has already outlevelled the terrace.
	var n = 0
	if ranks.max() > 0:
		var options = []
		var low = ranks.min()
		for index in 4:
			if ranks[index] == low:
				options.append(index)
		n = options[g.random.randi_range(0, options.size() - 1)]
	ranks[n] += 1
	if ranks[n] == 1:
		lit |= 1 << n
	g.events.append({"kind": "rune", "rune": n, "grade": ranks[n], "at": s.pos, "id": s.id})


func interval(slot: int) -> float:
	return [1.19, .0, 7.5 - ranks[ROBE], 4. - ranks[CHARM] * .5, PULSE][slot]


func ready(g, slot: int) -> bool:
	return g.clock >= until[slot] and active(g, slot)


func emit(g, index: int, at: Vector2, radius: float):
	until[index] = g.clock + interval(index)
	g.events.append({"kind": "proc", "rune": index, "at": at, "from": g.pos, "radius": radius})


func sweep(g, index: int, center: Vector2, radius: float, mult: float):
	emit(g, index, center, radius)
	for s in g.foes:
		if g.can_hit(s) and center.distance_to(s.pos) <= radius + s.body():
			if index == BLADE:
				s.conductive = 6.
			g.hit(s, mult, -2, 0, false, center.direction_to(s.pos))


func on_contact(g, s, slot: int, detonated: bool):
	combat_until = g.clock + 6.
	if slot == 0 and last_swing != g.clock and ready(g, BLADE):
		# Roll once per attack, not once per victim in an area swing.
		last_swing = g.clock
		if g.random.randf() < .22 + .08 * ranks[BLADE]:
			sweep(g, BLADE, s.pos, 2.12, 1.56)
	if detonated and ready(g, CHARM):
		emit(g, CHARM, s.pos, .0)
		g.hp = mini(g.max_health(), g.hp + ceili(g.max_health() * .045))
		g.power = minf(100., g.power + 12.)


func on_wound(g):
	combat_until = g.clock + 6.
	if ready(g, ROBE):
		sweep(g, ROBE, g.pos, 4.49, 1.733)


func tick(g):
	if not full(g) or g.clock < until[HALO] or g.zone == 4 or g.next_gate > 0.:
		return
	if g.clock >= combat_until and not g.auto_hunt:
		return
	# An unlocked outfit must not pull an idle target while exploring.
	for s in g.foes:
		if s.hp > 0 and (s.active or g.auto_hunt) and g.pos.distance_to(s.pos) <= REACH + s.body():
			sweep(g, HALO, g.pos, REACH, .893)
			return
	until[HALO] = g.clock + .18
