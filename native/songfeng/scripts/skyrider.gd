extends RefCounted
## Temporary movement state. Air combat keeps the same attack ranges and tells
## as combat on foot. Rendering lifts the entire encounter above the terrace.
const I = preload("res://scripts/firmament.gd")
const Notes = preload("res://scripts/cloud_letters.gd")
var tracing = -1
const Skyline = preload("res://scripts/skyline.gd")
const LIFT = Skyline.BATTLE
const SPEED = 24.
const GALE = 42.
var flying = false
var lift = 0.
var rise = .0
var wind = false
var cruising = false
var depart = 0.
var repeat = 0.
var reminded = false


func cancel():
	tracing = -1
	cruising = false
	depart = 0.
	repeat = 0.


func toggle(g) -> bool:
	if g.zone not in I.ZONES or g.revive > 0. or g.result:
		return false
	if flying and g.zone in I.FIELDS and not I.ground(g.zone, g.pos):
		return false
	cancel()
	g.wild.cancel()
	flying = not flying
	wind = false
	g.events.append({"kind": "loft", "flying": flying, "at": g.pos})
	return true


func guide(g, i: int, fly: bool) -> bool:
	var z = g.zone
	if z not in I.FIELDS or not g.wild.available(g, i):
		return false
	var line = [I.site(z, i)] if fly else I.route(z, g.pos, i)
	if line.is_empty():
		return false
	g.set_auto(false)
	g.selected = null
	g.engaged = false
	g.closing_in = false
	g.force = Vector2.ZERO
	g.wild.target = i
	g.wild.route = PackedVector2Array(line)
	if flying != fly:
		flying = fly
		g.events.append({"kind": "loft", "flying": fly, "at": g.pos})
	wind = false
	return true


func seek_letter(g, i: int) -> bool:
	if i < 0 or i >= 9 or g.zone != Notes.district(i) or g.immortal.found(i):
		return false
	if not guide(g, Notes.SITES[i], true):
		return false
	tracing = i
	g.wild.route = PackedVector2Array([Notes.at(i)])
	return true


func collect(g):
	var data = g.immortal
	for j in 3:
		var i = 3 * (g.zone - 15) + j
		if data.found(i) or g.pos.distance_squared_to(Notes.at(i)) > 2.41 * 2.41:
			continue
		data.visit(g.zone, Notes.SITES[i])
		data.letters |= 1 << i
		g.grant("sky_letter", 3, 2, 240)
		g.events.back().letter = i
		return


func sweep(g) -> bool:
	if g.zone not in I.FIELDS or g.revive > 0.:
		return false
	if cruising:
		g.set_auto(false)
		return true
	var target = g.immortal.next_camp(g.zone)
	if not guide(g, target, true):
		return false
	cruising = true
	return true


func speed(g, heading: Vector2) -> float:
	if g.zone in I.HALLS:
		return 9.
	wind = I.tailwind(g.zone, g.pos, heading)
	if g.auto_hunt and not g.wild.walking():
		return 9.
	return GALE if wind else SPEED


func nearby(g) -> int:
	var i = I.island(g.zone, g.pos)
	if i < 0 or g.pos.distance_squared_to(I.site(g.zone, i)) > 29. * 29.:
		reminded = false
		return -1
	if i == I.LORD and not g.immortal.ready(g.zone):
		if not reminded:
			reminded = true
			g.events.append({"kind": "sky_lock", "at": g.pos})
		return -1
	return i


func look(g):
	var w = g.wild
	if w.walking():
		if tracing >= 0:
			if w.camp != -1 and g.pos.distance_to(w.anchor(g)) > 31.:
				w.activate(g, -1)
			return
		if w.camp != -1 and g.pos.distance_to(w.anchor(g)) > 31.:
			w.activate(g, -1)
		if g.pos.distance_to(I.site(g.zone, w.target)) < 27.:
			w.activate(g, w.target)
		return
	if not g.auto_hunt:
		collect(g)
		var i = nearby(g)
		if i != w.camp:
			w.activate(g, i)


func clear(g):
	var w = g.wild
	var first = g.immortal.clear(g.zone, w.camp)
	if w.camp == I.LORD:
		g.grant(
			"sky_seal" if first else "sky_repeat",
			8 if first else 2,
			9 if first else 3,
			1660 if first else 320
		)
		repeat = 5.
	elif first:
		g.grant("sky_camp", 2, 3, 188)
	if cruising:
		depart = 2.6


func tick(g, dt: float):
	wind = false
	var prev = rise
	rise = move_toward(rise, 1. if flying else 0., 2.04 * dt)
	if rise == 0.:
		lift = .0
	elif flying:
		var target = Skyline.survey(g.zone).lift(g.pos) if g.zone in I.FIELDS else LIFT
		lift = smoothstep(.0, 1., rise) * target
	else:
		lift *= smoothstep(.0, 1., rise) / smoothstep(.0, 1., prev)
	if g.revive > 0. or g.zone not in I.FIELDS:
		return
	if depart > 0. and cruising:
		depart = maxf(.0, depart - dt)
		if depart == 0.:
			var i = g.immortal.next_camp(g.zone)
			if g.immortal.count(g.zone) == I.CAMPS.size() and g.immortal.won(g.zone, I.LORD):
				i = I.COURTS[(I.COURTS.find(g.wild.camp) + 1) % I.COURTS.size()]
			cruising = guide(g, i, true)
	if repeat > 0. and g.auto_hunt and g.wild.cleared:
		repeat = maxf(0., repeat - dt)
		if repeat == 0.:
			g.wild.activate(g, I.LORD)
