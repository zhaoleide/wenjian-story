extends RefCounted
## Palace, blade and storm encounters use a readable half-health transition.
## A missed seal heals the boss once. A player can always finish the fight.
const I = preload("res://scripts/firmament.gd")
const ROOMS = [["踏风阁", "追剑坪", "百剑天门"], ["雷池", "连环劫道", "神雷绝顶"], ["接引殿", "四方仙将", "问罪天台"]]
const HINTS = ["镇守玉坛", "踏破剑阵", "穿过风眼", "逐剑追光", "夺取雷眼", "破除仙印"]
const ART = "天律追雷"
const SOURCE = -12
const RECOVERY = 7.6
const LIMIT = 10.8
const REACH = 2.18
var keeper = -1
var left = 0
var until = 0.
var held = 0.
var point = Vector2.ZERO
var bearing = 0.
var recharge = 0.
var beats = 0
var delay = 0.
var victim = -1
var center = Vector2.ZERO


func reset():
	keeper = -1
	left = 0
	held = 0.
	until = 0.
	beats = 0
	recharge = 0.


func steps(z: int) -> int:
	return [1, 2, 2, 2, 2, 3][z - 15]


func room(g) -> int:
	if g.result == 1 or g.boss_ready or g.boss:
		return 2
	return int(g.count >= 4)


func active() -> bool:
	return left > 0


func sealed(s) -> bool:
	return active() and s.id == keeper


func threshold(g, s) -> int:
	if (
		s.species != g.QUEEN
		or ((not s.area_boss or g.zone not in I.FIELDS) and g.zone not in I.HALLS)
		or keeper == s.id
	):
		return 0
	return ceili(s.maximum * .5)


func target(g) -> Vector2:
	var anchor = g.wild.anchor(g) if g.zone in I.FIELDS else Vector2.ZERO
	if g.zone == 15:
		return anchor
	var turn = .0
	if g.zone in [17, 19]:
		turn = (LIMIT - until) * (.47 if g.zone == 17 else -.61)
	var angle = bearing + turn + (steps(g.zone) - left) * (PI * .72 if g.zone == 18 else TAU / 3.)
	return anchor + Vector2.from_angle(angle) * (8.18 if g.zone in [18, 20] else 6.73)


func hold_time(z: int) -> float:
	return 1.18 if z == 15 else .37 if z in [16, 20] else .15


func bind(g, s):
	keeper = s.id
	held = 0.
	left = steps(g.zone)
	until = LIMIT
	bearing = (g.pos - s.pos).angle() + PI * .59
	point = target(g)
	s.warning = 0.
	s.lunge = 0.
	s.moving = false
	g.hazards.clear()
	g.events.append({"kind": "sky_bind", "at": point, "id": s.id, "goal": HINTS[g.zone - 15]})
	invoke(g, s)


func pilot(g, dt: float):
	g.running = g.pos.distance_squared_to(point) > .2
	if g.running:
		g.face = g.pos.direction_to(point)
		g.pos = g.pos.move_toward(point, (10.6 if g.cloud.flying else 7.83) * dt)
		g.clip = "Run"
	else:
		g.clip = "Idle"


func contest(g, dt: float):
	var s = g.boss
	if not s or s.id != keeper:
		left = 0
		return
	until = maxf(.0, until - dt)
	point = target(g)
	if g.pos.distance_to(point) <= REACH:
		held += dt
		if held >= hold_time(g.zone):
			left -= 1
			g.events.append({"kind": "sky_repel", "at": point, "id": s.id, "left": left})
			held = 0.
			g.immune = maxf(g.immune, .57)
			g.power = minf(100., g.power + 25.)
			if left <= 0:
				s.guard = .0
				s.broken = 3.45
				s.delay = 1.55
				g.hazards.clear()
				g.Pressure.effect(g, s, "sunder")
			else:
				point = target(g)
				g.hazard(g.pos, 2.32, 1.37)
	else:
		held = .0
	if left > 0 and until <= 0.:
		left = 0
		s.hp = mini(s.maximum, s.hp + ceili(s.maximum * .08))
		g.hazard(g.pos, 3.76, 1.13)
		g.events.append({"kind": "sky_miss", "at": s.pos})


func invoke(g, s):
	var p = g.pos
	var front = s.face if not s.face.is_zero_approx() else Vector2.DOWN
	var side = front.orthogonal()
	var r = 1 if s.phase_two else 0
	var strong = s.area_boss or g.zone in I.HALLS
	match g.zone:
		15:
			for i in 6 if strong else 4:
				var angle = i * TAU / (6 if strong else 4)
				g.hazard(p + front.rotated(angle) * 4.64, 1.76, .96 + .09 * (i % 2))
			g.hazard(p, 2.24, 1.66)
		16:
			for i in range(-2, 3):
				g.hazard(p + side * i * 3.04, 1.69, .88 + abs(i) * .14)
			if strong or r:
				for i in [-2, -1, 1, 2]:
					g.hazard(p + front * i * 3.04, 1.64, 1.52 + .09 * abs(i))
		17:
			for i in 7 + r * 2 if strong else 4:
				var a = i * .832
				g.hazard(p + front.rotated(a) * (.0 if not i else 4.7), 2.05, .93 + i * .139)
		18:
			for i in range(-2, 3):
				g.hazard(p + front * (i * 3.46), 1.86, .96 + (i + 2) * .173)
			if r:
				for i in [-2, -1, 1, 2]:
					g.hazard(p + side * i * 3.64, 1.78, 1.92 + abs(i) * .17)
		19:
			for j in 3:
				for i in 3 + r:
					g.hazard(
						p + side.rotated(i * TAU / (3 + r) + .71 * j) * (6.88 - 2.13 * j),
						1.886,
						.9 + j * .62
					)
			g.hazard(p, 1.96, 2.74)
		20:
			for i in 4:
				var a = front.rotated(i * PI * .5)
				g.hazard(p + a * 6.12, 2.21, .96)
				g.hazard(p + a * 3.04, 1.657, 1.48)
				if r:
					g.hazard(p + a.rotated(PI * .25) * 4.61, 1.86, 2.41)
			g.hazard(p, 2.4, 1.968)
	g.events.append({"kind": "sky_invoke", "at": s.pos, "id": s.id, "to": p, "zone": g.zone})


func call_storm(g, s):
	if recharge > 0. or g.zone == 4 or (not g.immortal.guest and not g.immortal.arts()):
		return
	recharge = RECOVERY
	beats = 3
	delay = .29
	center = s.pos
	victim = s.id


func pursue(g):
	var enemy = null
	for s in g.foes:
		if s.id == victim and g.can_hit(s):
			enemy = s
			break
	if not enemy:
		enemy = g.nearest(center)
	if enemy and g.can_hit(enemy) and enemy.pos.distance_to(center) < 10.:
		center = enemy.pos
		victim = enemy.id
	var index = 3 - beats
	beats -= 1
	delay = .238
	var radius = 4.1 if beats == 0 else 2.99
	g.events.append({"kind": "sky_chase", "at": center, "beat": index, "radius": radius, "to": g.pos})
	for s in g.foes:
		if s.pos.distance_to(center) <= radius + s.body() and g.can_hit(s):
			g.hit(s, 1.94 if beats == 0 else .97, SOURCE, index, beats == 0)


func tick(g, dt: float):
	if active():
		contest(g, dt)
	recharge = maxf(.0, recharge - dt)
	if beats > 0:
		delay -= dt
		if delay <= 0.:
			pursue(g)
