extends RefCounted
## State belongs to one run, independent of the 14 seals and the story.
## Breaking a mark feeds the dragon. A full meter turns a single breath
## against the general. Plain swordplay can dodge the same timed sweep.
const Pressure = preload("res://scripts/pressure.gd")
const DISTRICT = 12
const FULL = 3
const TITLES = ["雷鼓前庭", "双翼唤龙", "天钧雷阵", "龙息已平"]
var stage = -1
var charge = 0
var reversed = false
var delay = .0
var breath = 0
var focus = Vector2.ZERO


func reset(zone: int):
	stage = 0 if zone == DISTRICT else -1
	charge = 0
	reversed = false
	delay = .0
	breath = 0
	focus = Vector2.ZERO


func arrive():
	if stage < 0:
		return
	stage = 2
	delay = .619


func contact(g, hit):
	if stage < 0 or stage >= 3 or reversed:
		return
	if hit.discharge and charge < FULL:
		charge += 1
		g.events.append({"kind": "resonate", "at": hit.at, "level": charge})
	if stage == 2 and charge >= FULL and g.boss and (delay <= .0 or g.boss.hp <= 0):
		counter(g)


func counter(g):
	reversed = true
	var b = g.boss
	focus = b.pos
	g.hazards.clear()
	Pressure.stop(b)
	b.guard = .0
	b.broken = Pressure.OPEN
	g.events.append({"kind": "reversal", "at": b.pos, "id": b.id, "height": b.chest_height()})
	if b.hp > 0:
		Pressure.effect(g, b, "sunder")
	breath = maxi(breath, 1)


func advance(g, dt: float):
	if stage != 2 or not g.boss or g.boss.frost > .0 or g.revive > .0:
		return
	delay = maxf(.0, delay - dt)
	if delay > .0:
		return
	if charge >= FULL and not reversed:
		counter(g)
		return
	var b = g.boss
	if breath > 1 or (breath == 1 and not b.phase_two):
		return
	if b.broken > .0 or b.warning > .0 or b.lunge > .0 or not g.hazards.is_empty():
		return
	focus = g.pos
	var front = b.pos.direction_to(focus)
	if front.length_squared() < .1:
		front = Vector2.DOWN
	var axis = front.orthogonal() if breath == 0 else front.rotated(.413)
	var width = 2 if breath == 0 else 3
	g.events.append({"kind": "breath", "at": focus, "phase": breath})
	# Static centres, long visible warning and no overlapping melee combo.
	for j in range(-width, width + 1):
		g.hazard(
			focus + axis * (3.29 * j), 1.629 if breath == 0 else 1.877, 1.053 + .133 * (j + width), true
		)
	b.delay = maxf(b.delay, 2.13)
	breath += 1
