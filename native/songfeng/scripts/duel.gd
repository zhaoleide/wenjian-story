extends RefCounted
## Each mirror telegraphs a pattern on the same clock that applies damage.
## The phase change and result panel never advance the outdoor campaign.
const Pressure = preload("res://scripts/pressure.gd")
const LIFE = [82300, 141000, 214000, 322000]
const FORMS = [["穿雨", "燕回双渡"], ["流火", "红莲绽"], ["归鹤", "金锋十字"], ["天引", "雷极三叠"]]
const VEIL = 1.362
var index = -1
var turn = .0
var casts = 0
var first = false
var used = 0
var safeguard = .0


func active() -> bool:
	return index >= 0


func reset(i: int):
	index = i
	turn = .0
	casts = 0
	first = false
	used = 0
	safeguard = .0


func seed(g):
	reset(index)
	g.pos = Vector2(.0, 5.42)
	g.face = Vector2.UP
	g.power = 100.
	g.spawn(-1)
	var b = g.boss
	b.mirror = index
	b.maximum = LIFE[index]
	b.hp = b.maximum
	b.home = Vector2(.0, -3.73)
	b.pos = b.home
	b.face = Vector2.DOWN
	b.rate = 4.471 + index * .227
	b.delay = .844
	b.variant = 0
	g.events.back().at = b.pos
	g.selected = b if g.auto_hunt else null
	g.events.append({"kind": "mirror_enter", "at": b.pos, "index": index})


func floor_hp(b) -> int:
	return 0 if b.phase_two else roundi(b.maximum * .51)


func damage() -> int:
	# Several petals can overlap at the edge of a ring, but a single beat
	# of the technique should cost at most one hit.
	if safeguard > 0.:
		return 0
	safeguard = .227
	return [752, 1186, 1727, 2317][index]


func warn(g, b):
	casts += 1
	b.variant = 1 if b.phase_two else 0
	b.duration = .806 if b.phase_two else .942
	b.warning = b.duration
	b.aim = g.pos
	var p = b.aim
	var along = b.face if not b.face.is_zero_approx() else Vector2.DOWN
	var side = along.orthogonal()
	if casts % 2:
		side = -side
	var wait = b.duration + .038
	g.events.append({"kind": "mirror_ready", "index": index, "at": b.pos, "to": p, "second": b.phase_two})
	match index:
		0:
			# The sweep passes through the locked point. A second crossing
			# cuts off a straight retreat, leaving both diagonals open.
			for n in range(-3, 3):
				g.hazard(p + along * 2.011 * n, 1.39, wait + n * .037)
			if b.phase_two:
				for n in [-2, -1, 1, 2]:
					g.hazard(p + side * 2.19 * n, 1.59, wait + .514)
			b.aim = g.border(p + along * 2.66)
		1:
			g.hazard(p, 2.036, wait)
			var petals = 7 if b.phase_two else 4
			for j in petals:
				g.hazard(
					p + side.rotated(TAU * (j + .18 * casts) / petals) * 4.219,
					1.643,
					wait + .426 + j * .043
				)
			if b.phase_two:
				g.hazard(p + along * 1.46, 2.46, wait + 1.17)
		2:
			for n in range(-3, 4):
				g.hazard(p + side * 2.55 * n, 1.643, wait + .072 * abs(n))
				if b.phase_two and n != 0:
					g.hazard(p + along * 2.55 * n, 1.643, wait + .507 + .072 * abs(n))
			if b.phase_two:
				b.aim = g.border(p - along * 2.81)
		3:
			g.hazard(p, 2.1, wait)
			for j in 6:
				var dir = side.rotated(TAU * (j + .317 * casts) / 6.)
				g.hazard(p + dir * 5.167, 1.704, wait + .529)
			if b.phase_two:
				for j in [-1, 1]:
					g.hazard(p + side * j * 2.7, 1.982, wait + .822)
				g.hazard(p + along * 1.33, 2.22, wait + 1.262)


func ai(g, b, dt: float):
	if g.revive > 0. or not g.can_hit(b):
		return
	b.active = true
	if b.warning > 0.:
		b.warning = maxf(.0, b.warning - dt)
		if b.warning <= 0.:
			b.lunge = .244
			b.delay = 1.94 if b.phase_two else 2.51
			g.events.append(
				{"kind": "mirror_cast", "index": index, "at": b.pos, "to": b.aim, "second": b.phase_two}
			)
		return
	if b.lunge > 0.:
		if index in [0, 2]:
			b.pos = g.border(b.pos.lerp(b.aim, minf(1., dt / b.lunge)))
		b.lunge = maxf(.0, b.lunge - dt)
		return
	b.face = b.pos.direction_to(g.pos)
	b.delay -= dt
	if b.delay <= .0 and g.hazards.is_empty():
		warn(g, b)
		return
	var d = b.pos.distance_to(g.pos)
	var step = b.face
	if d < 3.72 and b.delay > .64:
		step = step.rotated(1.714 if casts % 2 else -1.714)
	elif d < 2.2:
		return
	b.moving = true
	b.pos = g.border(b.pos + step * b.rate * dt)


func tick(g, dt: float):
	safeguard = maxf(.0, safeguard - dt)
	var b = g.boss
	if not b or b.hp <= 0 or g.revive > 0.:
		return
	if not b.phase_two and b.hp <= floor_hp(b):
		Pressure.stop(b)
		g.hazards.clear()
		b.veiled = true
		b.phase_two = true
		b.broken = .0
		b.frost = .0
		b.guard = 100.
		b.embers = 0
		turn = VEIL
		g.events.append({"kind": "mirror_turn", "index": index, "at": b.pos})
	elif b.veiled:
		turn = maxf(.0, turn - dt)
		if turn <= 0.:
			b.veiled = false
			b.delay = .17
			b.immune_control = 1.16


func finish(g, elapsed: int, won: bool):
	used = elapsed
	# Do not spend a newly earned promotion on another automatic attempt.
	g.auto_hunt = false
	if won:
		first = g.ascent.score(g, index, elapsed)
