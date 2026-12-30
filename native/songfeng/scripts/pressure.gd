extends RefCounted
## Reactions have simulation time. A cancelled warning neither follows a
## displaced victim nor inflicts a late, invisible hit on the player.
const FLIGHT = .486
const DOWN = .372
const OPEN = 2.55
const NAMES = ["", "疾行", "岩甲", "赤焰"]
const TONES = [Color("#ffeec2"), Color("#7fffd7"), Color("#ffca69"), Color("#ff8461")]
const SWIFT = 1
const PLATE = 2
const FLAME = 3


static func seed_foe(g, s):
	if s.species == g.QUEEN:
		s.guard = 100.
		return
	if s.species not in [g.ELITE, g.RARE]:
		return
	var mutate = s.species == g.RARE or g.random.randf() < (.68 if g.tier() >= 7 else .39)
	if mutate:
		s.affix = g.random.randi_range(1, 3)
		if s.affix == SWIFT:
			s.rate *= 1.386
		elif s.affix == PLATE:
			s.guard = 32.


static func power(slot: int, beat: int, third: bool, discharge: bool) -> float:
	if slot < 0 or beat < 0:
		return 2.2 if slot == -2 else 0.
	var points = [9., 18., 10., 9., 5., 6., 9., 17., 10., 19., 11., 19., 7., 10.][slot]
	if third or (slot in [3, 8, 13] and beat == 2):
		points = 24.
	if discharge:
		points += 21.
	return points


static func resist(s) -> float:
	if s.broken > .0:
		return 1.44
	if s.guard > .0:
		return .91 if s.species == 2 else .58
	return 1.


static func effect(g, s, kind: String):
	if kind == "sunder" and g.awakening.style == 2:
		g.awakening.dive(g, s)
	g.events.append(
		{"kind": kind, "id": s.id, "at": s.pos, "height": s.chest_height(), "boss": s.species == g.QUEEN}
	)


static func stop(s):
	s.warning = .0
	s.lunge = .0
	s.moving = false
	s.delay = maxf(s.delay, .686)
	s.dazed = .0


static func apply(g, s, slot: int, beat: int, discharge: bool, dir: Vector2):
	var third = slot == 0 and g.chain == 3
	var big = s.species == g.QUEEN
	if s.guard > 0. and s.immune_control <= 0.:
		var wear = power(slot, beat, third, discharge) * (1.22 if s.warning > .0 else 1.)
		if g.awakening.style == 2 and g.awakening.bonus(g):
			wear *= 1.35
		s.guard = maxf(.0, s.guard - wear)
		if s.guard <= .0:
			stop(s)
			s.broken = OPEN if big else 1.561
			if big:
				g.hazards.clear()
			effect(g, s, "sunder")
			if g.realm >= 7 and slot >= 0 and beat >= 0:
				g.lineage.prompt(g, 2, s)
			return
	if big or s.guard > .0 or s.broken > .0 or s.immune_control > .0 or slot < 0 or beat < 0:
		return
	var elite = s.species == g.ELITE
	var smash = slot in [3, 8, 13] and beat == 2
	var lift = third or (slot == 2 and beat == 1) or (slot == 11 and discharge) or smash
	var paralyze = slot == 9 or discharge
	if elite and not (smash or discharge):
		return
	if not (lift or paralyze):
		return
	if s.warning > 0.:
		effect(g, s, "interrupt")
	stop(s)
	s.immune_control = 1.75 if elite else 1.336
	if lift:
		s.air = FLIGHT
		s.drive = (dir if not dir.is_zero_approx() else g.face) * (5.28 if smash else 3.671)
		effect(g, s, "launch")
	else:
		s.shock = .78 if discharge else .483
		effect(g, s, "stun")


static func advance(g, s, dt: float) -> bool:
	s.immune_control = maxf(.0, s.immune_control - dt)
	if s.broken > .0:
		s.broken = maxf(.0, s.broken - dt)
		if s.broken == .0 and s.species == g.QUEEN:
			s.guard = 100.
			s.immune_control = .826
		return true
	if s.air > .0:
		s.air = maxf(.0, s.air - dt)
		s.pos = g.border(s.pos + s.drive * dt)
		s.drive *= exp(-dt * 2.13)
		if s.air <= .0:
			s.prone = DOWN
			effect(g, s, "land")
		return true
	if s.prone > .0:
		s.prone = maxf(.0, s.prone - dt)
		return true
	if s.shock > .0:
		s.shock = maxf(.0, s.shock - dt)
		return true
	return false


static func call_pack(g, s):
	if s.rallied:
		return
	s.rallied = true
	for other in g.foes:
		if other.hp > 0 and not other.active and s.pos.distance_squared_to(other.pos) < 8.6 * 8.6:
			other.active = true


static func gather(g, s, dist: float) -> Vector2:
	var heading = g.steer(s.pos, g.pos)
	# The outside two lanes curve in opposite directions and straighten
	# before striking. Keep the normal obstacle avoidance on narrow paths.
	if s.species == g.QUEEN or dist < 2.7 or s.slot % 3 == 0 or heading.dot(s.face) < .97:
		return heading
	var side = 1. if s.slot % 3 == 1 else -1.
	return heading.rotated(side * .472 * smoothstep(2.7, 5.5, dist))


static func can_wind_up(g, s) -> bool:
	if s.species == g.QUEEN:
		return true
	var n = 0
	for other in g.foes:
		if other.hp > 0 and other.warning > 0.:
			n += 1
	return n < (2 if g.boss else 3)
