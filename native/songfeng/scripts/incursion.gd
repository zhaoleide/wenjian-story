extends RefCounted
## One contract owns a sequence of battles. Advance it only after removing
## defeated actors; a rune or a burn can land the last hit inside the AI loop.
const Hunts = preload("res://scripts/hunts.gd")
const Pressure = preload("res://scripts/pressure.gd")
const LIFE = [12500, 43500, 79500, 137000, 193000, 251000]
const TITLES = ["潮灯推海", "雷蹄冲阵", "绯羽流火", "北斗星罗"]
const MINIONS = ["潮灯灵", "悬雷鼓", "绯羽鸾", "断刃傀"]
const CLUES = ["横潮逐排落下，沿缺口穿行", "雷蹄直冲，横移避开来路", "赤羽落在脚下，随后火环合围", "双列星光交错，穿过两翼空隙"]
const SEALS = ["先熄灭两盏潮灯", "先击碎三面雷鼓", "先斩落三只绯羽鸾", "先击破两尊断刃傀"]
var index = -1
var rounds = 0
var interval = .0
var pursuit = .0
var pulses = 0
var support = .0
var personal = false
var first = false
var used = 0


func active() -> bool:
	return index >= 0


func reset(i: int):
	index = i
	rounds = 0
	interval = .0
	pulses = 0
	pursuit = .0
	support = .0
	personal = false
	first = false
	used = 0


func total() -> int:
	return Hunts.LINEUP[index].size() if active() else 0


func current() -> int:
	return Hunts.LINEUP[index][maxi(0, rounds - 1)]


func complete() -> bool:
	return active() and rounds == total()


func level(g) -> int:
	if index >= 3:
		return Hunts.LEVELS[index] + (index - 2) * 4
	return clampi(g.level, Hunts.LEVELS[index], Hunts.LEVELS[index] + 12)


func seed(g):
	reset(index)
	g.pos = Vector2(0., 7.4)
	g.face = Vector2.UP
	g.power = 100.
	summon(g)


func summon(g):
	rounds += 1
	pulses = 0
	pursuit = .0
	var k = current()
	g.spawn(-1)
	var b = g.boss
	b.guardian = k
	b.maximum = roundi(LIFE[index] * (1.23 if k == 3 else 1.))
	b.hp = b.maximum
	b.home = g.border(
		Vector2(.0, -4.1) if rounds == 1 else g.pos.limit_length(7.) - g.pos.normalized() * 9.63
	)
	if b.home.distance_to(g.pos) < 5.:
		b.home = g.border(g.pos + Vector2.UP * 7.6)
	b.pos = b.home
	b.face = b.pos.direction_to(g.pos)
	b.delay = 1.021
	b.rate = [2.2, 3.42, 3.12, 2.85][k]
	b.variant = 1
	g.events.back().at = b.pos
	g.events.append({"kind": "descent", "at": b.pos, "index": k, "round": rounds})
	g.selected = b if g.auto_hunt else null


func floor_hp(b) -> int:
	return 0 if b.phase_two else roundi(b.maximum * .52)


func seal(g, b):
	b.veiled = true
	pursuit = .0
	b.phase_two = true
	b.guard = 100.
	b.broken = .0
	b.frost = .0
	b.conductive = .0
	b.embers = 0
	support = 1.31
	g.hazards.clear()
	Pressure.stop(b)
	var center = b.pos.limit_length(7.)
	var dir = b.pos.direction_to(g.pos)
	if dir.length_squared() < .1:
		dir = Vector2.DOWN
	var k = b.guardian
	var count = [2, 3, 3, 2][k]
	for j in count:
		var side = j - .5 * (count - 1)
		var point = g.border(center + dir.rotated(side * 1.65 + .25) * 4.86)
		g.spawn(j)
		var s = g.foes.back()
		s.disguise = [2, 12, 2, 13][k]
		s.species = [g.WICK, g.WICK, g.FOX, g.FOX][k]
		s.beacon = k <= 1
		s.affix = 0
		s.guard = .0
		s.pos = point
		s.home = point
		s.face = point.direction_to(g.pos)
		s.maximum = roundi(b.maximum * (.091 if k == 3 else .061))
		s.hp = s.maximum
		s.rate = 3.139
		g.events.back().at = point
		g.events.back().species = s.species
	g.selected = g.nearest()
	g.pursuing = false
	g.cooldowns[10] = .0
	g.cooldowns[12] = .0
	g.events.append({"kind": "veil", "index": k, "at": b.pos})


func release(g, b):
	b.veiled = false
	b.broken = 1.6
	b.guard = .0
	b.delay = .42
	g.hazards.clear()
	g.selected = b
	g.pursuing = false
	g.power = minf(100., g.power + 28.)
	g.events.append({"kind": "unseal", "index": b.guardian, "at": b.pos})


func volley(g, b):
	var k = b.guardian
	var target = g.pos
	var dir = b.pos.direction_to(target)
	if dir.length_squared() < .1:
		dir = Vector2.DOWN
	b.face = dir
	b.aim = target
	var side = dir.orthogonal()
	var speed = 1.15 - .055 * maxi(0, index - 2) - (.134 if b.phase_two else .0)
	b.duration = speed
	b.warning = speed
	b.radius = .0
	pulses += 1
	match k:
		0:
			# Two staggered tide fronts with a telegraphed opening.
			var gap = 1 if pulses % 2 == 1 else -1
			for j in range(-2, 3):
				if j != gap:
					g.hazard(target + side * j * 3., 1.62, speed)
					if b.phase_two:
						g.hazard(target + side * j * 3. + dir * 3.3, 1.62, speed + .406)
		1:
			# The bull commits to a straight charge, never a homing strike.
			var stride = clampf(b.pos.distance_to(target) + 2.6, 5.2, 17.)
			b.aim = g.border(b.pos + dir * stride)
			g.hazard(target, 1.917, speed + .142)
			for j in range(1, ceili(stride / 2.55) + 1):
				g.hazard(b.pos + dir * minf(j * 2.55, stride), 1.78, speed + .29 * j * 2.55 / stride)
			if b.phase_two:
				for sign0 in [-1, 1]:
					g.hazard(target + side * 4. * sign0, 1.84, speed + .572)
		2:
			# Move out of the first plume, back inside the delayed ring.
			g.hazard(target, 2.279, speed)
			var n = 9 if b.phase_two else 6
			for j in n:
				g.hazard(target + dir.rotated(TAU * j / n) * 4.63, 1.721, speed + .751)
		3:
			var axis = side.rotated(pulses * .619)
			g.hazard(target, 1.925, speed)
			for j in range(1, 4):
				for sign0 in [-1, 1]:
					g.hazard(target + axis * sign0 * 3.01 * j, 1.63, speed + j * .123)
					if b.phase_two:
						g.hazard(
							target + axis.orthogonal() * sign0 * 3.01 * j, 1.58, speed + .484 + j * .119
						)
	g.events.append(
		{"kind": "omen", "at": b.pos, "to": target, "time": speed, "index": k, "phase": int(b.phase_two)}
	)


func ai(g, b, dt: float):
	if g.revive > .0 or b.age < .412 or not g.can_hit(b):
		return
	b.active = true
	if b.warning > .0:
		b.warning = maxf(.0, b.warning - dt)
		if not b.warning:
			b.lunge = .234
			if index >= 4 and (b.phase_two or index == 5):
				pursuit = .361
			b.delay = 2.41 - .13 * maxi(0, index - 2) - (.58 if b.phase_two else .0)
			g.events.append({"kind": "stormbreak", "at": b.pos, "to": b.aim, "index": b.guardian})
		return
	if b.lunge > .0:
		if b.guardian in [1, 2]:
			b.pos = g.border(b.pos.lerp(b.aim, minf(1., dt / b.lunge)))
		b.lunge = maxf(.0, b.lunge - dt)
		return
	b.face = b.pos.direction_to(g.pos)
	b.delay -= dt
	if b.delay <= .0 and g.hazards.is_empty():
		volley(g, b)
	elif g.pos.distance_to(b.pos) > [3.12, 4.67, 3.93, 5.36][b.guardian]:
		b.moving = true
		b.pos = g.border(b.pos + g.steer(b.pos, g.pos) * b.rate * dt)


func damage() -> int:
	return [211, 452, 739, 1231, 1873, 2419][index]


func fell(g, b):
	if b.guardian < 0:
		return
	g.boss = null
	g.hazards.clear()
	g.events.append({"kind": "fall", "index": b.guardian, "at": b.pos})
	if complete():
		g.next_gate = 1.
	else:
		interval = 1.492


func tick(g, dt: float):
	if interval > .0:
		interval = maxf(.0, interval - dt)
		if not interval:
			summon(g)
		return
	var b = g.boss
	if not b or b.hp <= 0 or g.revive > .0:
		return
	if b.broken > .0:
		pursuit = .0
	elif pursuit > .0 and b.frost <= .0:
		pursuit = maxf(.0, pursuit - dt)
		if not pursuit:
			# The late pulse locks a second, visible point after the first dodge.
			g.hazard(g.pos, 2.411, .763)
			g.events.append({"kind": "pursuit", "at": g.pos, "index": b.guardian})
	if b.veiled:
		if g.foes.size() == 1:
			release(g, b)
			return
		support -= dt
		if support <= .0:
			support = 2.819
			g.hazard(g.pos, 1.97, 1.208)
	elif not b.phase_two and b.hp <= floor_hp(b):
		seal(g, b)


func finish(g, elapsed: int, won: bool):
	used = elapsed
	if not won:
		return
	first = g.hunts.wins[index] == 0
	personal = first or elapsed < g.hunts.best[index]
	g.hunts.score(g, index, elapsed)
