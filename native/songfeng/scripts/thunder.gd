extends RefCounted
## Local combat simulation. No render callbacks, no references to past enemies.
## Arc victims are unique per cast. A deployed field owns its own clock.
const BOLT = 9
const CHAIN = 10
const DASH = 11
const FIELD = 12
const SKY = 13
const REACH = 15.
const PULSE = .611
const LEAP = .079
const SEAL = 6.
var start = Vector2.ZERO
var finish = Vector2.ZERO
var previous = Vector2.ZERO
var previous_height = .0
var primary = -1
var visited = []
var next_arc = .0
var extra = 0
var center = Vector2.ZERO
var next_pulse = .0
var pulses = 0


func reset():
	visited.clear()
	primary = -1
	next_arc = .0
	pulses = 0
	next_pulse = .0


func holding(slot: int) -> bool:
	return slot == FIELD and pulses > 0


func dash_length(g) -> float:
	return 11.7 if g.arts.paths[DASH] == 1 else 9.1


func marked_target(g, slot: int):
	# Prefer a primed enemy on a manual follow-up if no one is locked.
	var closest = dash_length(g) + 1.23 if slot == DASH else REACH
	var target = null
	for s in g.foes:
		if not g.can_hit(s) or s.conductive <= .0:
			continue
		var d = s.pos.distance_to(g.pos)
		if d <= closest:
			closest = d
			target = s
	return target


func begin(g, slot: int, target):
	start = g.pos
	primary = target.id if target else -1
	if slot == CHAIN:
		extra = g.runes.ranks[1] if g.runes.active(g, 1) else 0
		visited.clear()
		next_arc = .0
		previous = start
		previous_height = 1.397
	if slot == DASH:
		# Trace the entire route, even when the next visual frame comes late.
		var span = maxf(.0, start.distance_to(g.aim) - (1.23 if target else .0))
		span = minf(span, dash_length(g))
		var steps = maxi(1, ceili(span / .16))
		finish = start
		for k in range(1, steps + 1):
			var sample = start + g.face * (span * k / steps)
			if g.border(sample).distance_squared_to(sample) > .0001:
				break
			finish = sample
		g.aim = finish
		g.immune = maxf(g.immune, .616 if g.arts.paths[DASH] == 1 else .397)
	if slot == SKY:
		g.immune = maxf(g.immune, .741)


func move(g, f: float):
	if g.mode == DASH and f < .59:
		g.pos = start.lerp(finish, smoothstep(.137, .491, f))
	if g.mode == CHAIN and next_arc > .0 and g.elapsed >= next_arc:
		jump(g)


func tick(g):
	if pulses > 0 and g.clock >= next_pulse:
		var beat = 3 - pulses
		pulses -= 1
		next_pulse += PULSE
		area(g, FIELD, center, beat)


func strike(g, slot: int, beat: int):
	match slot:
		BOLT:
			# Keep a moving primary inside the strike, within casting range.
			for s in g.foes:
				if s.id == primary and g.can_hit(s) and start.distance_to(s.pos) <= REACH:
					g.aim = s.pos
					break
			area(g, slot, g.aim, beat)
		CHAIN:
			jump(g)
		DASH:
			area(g, slot, g.pos, beat)
		FIELD:
			center = g.aim
			pulses = 2
			next_pulse = g.clock + PULSE
			area(g, slot, center, beat)
		SKY:
			area(g, slot, g.aim, beat)


func effect(
	g,
	slot: int,
	path: int,
	origin: Vector2,
	to: Vector2,
	beat: int,
	radius: float,
	source_height = .0,
	height = .0
) -> Dictionary:
	g.events.append(
		{
			"kind": "effect",
			"contacts": 0,
			"bursts": 0,
			"slot": slot,
			"path": path,
			"tick": beat,
			"at": to,
			"from": origin,
			"face": origin.direction_to(to) if origin != to else g.face,
			"chain": g.chain,
			"radius": radius,
			"start_height": source_height,
			"height": height
		}
	)
	return g.events.back()


# Resolve before the event queue is consumed. A sealed boss or a miss gives
# an empty receipt. Every body reacts, but only one drives the lens and sound.
func resolve(g, cast: Dictionary, contacts: Array):
	var best = -1
	var chosen = {}
	for hit in contacts:
		if hit.is_empty():
			continue
		hit.principal = false
		cast.contacts += 1
		cast.bursts += int(hit.discharge)
		var priority = (
			8 * int(hit.discharge) + 4 * int(hit.critical) + 2 * int(hit.boss) + int(hit.id == primary)
		)
		if priority > best:
			chosen = hit
			best = priority
	if best >= 0:
		chosen.principal = true
		cast.focus = chosen.at
		cast.strong = chosen.critical or chosen.discharge
	g.confirm(cast.slot, cast.contacts, cast.tick == 0)


func jump(g):
	var path = g.arts.paths[CHAIN]
	var beat = visited.size()
	var neighbor = null
	var nearest = REACH if beat == 0 else [6.35, 8.41, 5.61][path]
	for s in g.foes:
		if not g.can_hit(s) or s.id in visited:
			continue
		var d = s.pos.distance_to(previous)
		if beat == 0 and s.id == primary and d <= REACH:
			neighbor = s
			break
		if d > nearest:
			continue
		nearest = d
		neighbor = s
	next_arc = .0
	if neighbor == null:
		if not beat:
			effect(g, CHAIN, path, start, g.aim, 0, .0, previous_height, 1.)
		return
	var dest = neighbor.pos
	var chest = neighbor.chest_height()
	var cast = effect(g, CHAIN, path, previous, dest, beat, .0, previous_height, chest)
	visited.append(neighbor.id)
	var multiplier = [1.639, 1.293, 2.287][path] * pow(.959, beat) * (1. + .08 * maxi(0, extra - 1))
	var detonate = neighbor.conductive > .0
	if detonate:
		neighbor.conductive = .0
		multiplier += 1.864 if path == 2 else 1.025
	var contact = g.hit(neighbor, multiplier, CHAIN, beat, detonate, previous.direction_to(dest))
	resolve(g, cast, [contact])
	previous = dest
	previous_height = chest
	if visited.size() < [4, 6, 2][path] + (3 if extra else 0):
		# Keep all nine hops inside Relay, even with uneven frame boundaries.
		next_arc = g.span * g.MIDPOINT[CHAIN] + visited.size() * .054 if extra else g.elapsed + LEAP


func area(g, slot: int, point: Vector2, beat: int):
	var path = g.arts.paths[slot]
	var radius: float
	var strength: float
	var daze = .0
	var origin = g.pos
	match slot:
		BOLT:
			radius = [1.652, 3.34, .835][path]
			strength = [2.12, 1.687, 2.461][path]
			daze = .677 if path == 1 else .34
		DASH:
			radius = [1.623, 2.544, 1.12][path]
			origin = start
			strength = [2.214, 1.934, 2.823][path]
			daze = .359
		FIELD:
			radius = [4.639, 6.324, 3.12][path]
			strength = [1.173, .931, 1.65][path]
			daze = .15
		SKY:
			radius = [5.364, 7.661, 3.431][path]
			strength = [1.374, 1.267, 3.136][beat] * [1., .821, 1.124][path]
			daze = .568 if path == 1 else .179
	var cast = effect(g, slot, path, origin, point, beat, radius)
	var hits = []
	for s in g.foes:
		if not g.can_hit(s):
			continue
		var closest = point
		if slot == DASH and not point.is_equal_approx(origin):
			closest = Geometry2D.get_closest_point_to_segment(s.pos, origin, point)
		if closest.distance_to(s.pos) > radius + s.body():
			continue
		var damage = strength
		var discharge = false
		var force = g.pos.direction_to(s.pos)
		if slot == BOLT or slot == FIELD or (slot == SKY and beat == 0):
			s.conductive = SEAL
		elif (slot == DASH or (slot == SKY and beat == 2)) and s.conductive > .0:
			s.conductive = .0
			discharge = true
			damage += 1.427 if slot == DASH else (2.641 if path == 2 else 1.743)
			if slot == DASH and path == 2:
				g.power = minf(100., g.power + 13.)
		if s.species == g.QUEEN:
			if path == 2 and slot in [BOLT, SKY]:
				damage *= 1.331
		elif s.warning <= .0:
			s.dazed = maxf(s.dazed, daze)
			if slot == FIELD:
				force = s.pos.direction_to(point)
				s.pos = g.border(s.pos.move_toward(point, 1.67 if path == 1 else .857))
		if slot == DASH:
			force = g.face
		hits.append(g.hit(s, damage, slot, beat, discharge, force))
	resolve(g, cast, hits)


func recommend(g, d: float) -> int:
	if g.arts.style == 2 or d > 13.8:
		return -1
	var marked = g.selected.conductive > .0
	var packed = g.foes.size() >= 3
	if g.unlocked(SKY) and g.cooldowns[SKY] <= .0 and (marked or g.boss or packed) and d < 10.:
		return SKY
	if g.unlocked(FIELD) and g.cooldowns[FIELD] <= .0 and (packed or g.boss) and d < 11.:
		return FIELD
	if marked and g.cooldowns[CHAIN] <= .0:
		return CHAIN
	if g.unlocked(DASH) and g.cooldowns[DASH] <= .0 and d < 9. and (d > 3.1 or marked):
		return DASH
	if g.cooldowns[BOLT] <= .0:
		return BOLT
	if g.cooldowns[CHAIN] <= .0 and (g.boss or g.foes.size() >= 2):
		return CHAIN
	return -1
