extends RefCounted
## Follow-up hits have distinct report sources (-8…-11). Only a player
## skill can enqueue one and each queue is shorter than its own cooldown.
const RECOVERY = [3.6, 6.7, 3.8, 5.2]
const DAMAGE = [.84, 1.38, 1.12, 1.31]
const RADIUS = [1.42, 3.77, 2.77, 2.1]
const COUNT = [2, 1, 3, 3]
const ARRIVAL = [.218, .229, .198, .123]
const GAP = [.161, .0, .116, .181]
var recovery = [.0, .0, .0, .0]
var pending = []


func reset():
	recovery.fill(.0)
	pending.clear()


func prompt(g, i: int, s):
	if g.realm < i + 5 or recovery[i] > .0 or g.revive > .0 or not s or g.zone == 4 or g.result:
		return
	if i == 0 and (not g.can_hit(s) or s.pos.distance_to(g.pos) > 13.):
		return
	recovery[i] = RECOVERY[i]
	for j in COUNT[i]:
		pending.append({"id": s.id, "at": s.pos, "index": i, "beat": j, "wait": ARRIVAL[i] + j * GAP[i]})
	g.events.append({"kind": "lineage", "at": g.pos, "to": s.pos, "index": i})


func contact(g, s, discharge: bool):
	prompt(g, 1, s)
	if discharge:
		prompt(g, 3, s)


func tick(g, dt: float):
	for i in 4:
		recovery[i] = maxf(.0, recovery[i] - dt)
	for j in range(pending.size() - 1, -1, -1):
		var next = pending[j]
		next.wait -= dt
		if next.wait > .0:
			continue
		pending.remove_at(j)
		pulse(g, next)


func pulse(g, next):
	var i = next.index
	var center = next.at
	var victim = null
	for s in g.foes:
		if s.id == next.id and g.can_hit(s):
			victim = s
			break
	if not victim and i == 0:
		var other = g.nearest(center)
		if not other or other.pos.distance_to(center) > 6.:
			return
		victim = other
	if victim:
		center = victim.pos
	var before = g.hp
	if i == 1:
		g.hp = mini(g.max_health(), g.hp + ceili(g.max_health() * .046))
	g.events.append(
		{
			"kind": "innate",
			"at": center,
			"origin": g.pos,
			"index": i,
			"beat": next.beat,
			"restored": g.hp - before
		}
	)
	for s in g.foes:
		if not g.can_hit(s) or s.pos.distance_to(center) > RADIUS[i] + s.body():
			continue
		g.hit(s, DAMAGE[i], -8 - i, next.beat, false, g.pos.direction_to(s.pos))
