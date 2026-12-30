extends RefCounted
## Optional side sites share the field's coordinate system. The route and the
## fight are transient. Found caches, letters and the bell's timer survive travel.
const Atlas = preload("res://scripts/atlas.gd")
const C = Atlas.Country
const Storm = Atlas.Storm
const I = Atlas.Isles
const Book = preload("res://scripts/stormbook.gd")
# 1.6 used the key "plain" for one independent journal. Never renumber its bits.
var town = preload("res://scripts/town.gd").new()
var plain = Book.new()
var books = {}
const Footpaths = preload("res://scripts/footpaths.gd")
const FREE = -1
const START = [0, 15, 24, 0, 0, 18, 30, 22, 34, 41]
const MASK = (1 << C.VAULT) | (1 << C.TALE) | (1 << C.KING) | (1 << C.CACHE) | (1 << C.HIDDEN)
const BLANK = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var finds = BLANK.duplicate()
var waits = START.duplicate()
var spots = BLANK.duplicate()
var steps = BLANK.duplicate()
var choices = BLANK.duplicate()
var radius = 1
var silk = 0
var camp = C.CAMP
var cleared = false
var path = Footpaths.new()
var route = PackedVector2Array()
var target = FREE
var stalled = .0


func _init():
	for z in Atlas.P.WILD:
		books[z] = Book.new()


func book(z: int):
	return plain if z == Storm.ZONE else books[z]


func snapshot() -> Dictionary:
	var entries = {}
	for z in Atlas.P.WILD:
		entries[str(z)] = book(z).snapshot()
	return {
		"provinces": entries,
		"lanterns": town.lanterns,
		"finds": finds.duplicate(),
		"waits": waits.map(func(t): return ceili(t)),
		"spots": spots.duplicate(),
		"steps": steps.duplicate(),
		"choices": choices.duplicate(),
		"radius": radius,
		"silk": silk,
		"plain": plain.snapshot()
	}


func read(data: Dictionary, g) -> bool:
	if not data.has("wild"):
		return true
	var d = data.wild
	if not d is Dictionary:
		return false
	for pair in [["finds", MASK], ["waits", 180], ["spots", 2], ["steps", 3], ["choices", 2]]:
		if not g.table(d, pair[0], 10, pair[1]):
			return false
		for k in [0, 3, 4]:
			if d[pair[0]][k] != 0:
				return false
	for key in ["silk", "radius"]:
		if not g.number(d.get(key)) or d[key] < 0 or d[key] > (2 if key == "radius" else 999999999):
			return false
	for z in Atlas.FIELDS:
		if int(d.finds[z]) & ~MASK:
			return false
		var done = bool(int(d.finds[z]) & (1 << C.TALE))
		if done != (d.choices[z] > 0) or (done and d.steps[z] != 3):
			return false
	if not town.read(d.get("lanterns", 0), g):
		return false
	if d.has("provinces"):
		var entries = d.provinces
		if not entries is Dictionary or entries.size() != Atlas.P.WILD.size():
			return false
		for z in Atlas.P.WILD:
			if not book(z).restore(entries.get(str(z)), g):
				return false
	finds = g.unpack(d.finds)
	waits = g.unpack(d.waits)
	spots = g.unpack(d.spots)
	steps = g.unpack(d.steps)
	choices = g.unpack(d.choices)
	silk = int(d.silk)
	radius = int(d.radius)
	return plain.read(d, g)


func set_radius(i: int) -> bool:
	if i < 0 or i >= C.RANGES.size():
		return false
	radius = i
	return true


func reset():
	town.drill = .0
	town.damage = 0
	camp = 0
	cleared = false
	cancel()


func cancel():
	target = FREE
	route.clear()
	stalled = .0


func walking() -> bool:
	return target != FREE


func claimed(z: int, i: int) -> bool:
	return z in Atlas.FIELDS and i >= C.VAULT and i <= C.HIDDEN and (finds[z] & (1 << i)) != 0


func total(i: int) -> int:
	var n = 0
	for z in Atlas.FIELDS:
		n += int(claimed(z, i))
	return n


func ready(z: int) -> bool:
	return z in Atlas.FIELDS and waits[z] <= .0


func tick(g, dt: float):
	var z = g.zone
	if z in Atlas.FIELDS:
		book(z).tick(g, dt)
	if waits[z] <= .0:
		return
	waits[z] = maxf(.0, waits[z] - dt)
	if not waits[z]:
		spots[z] = g.random.randi_range(0, 2)
		g.events.append({"kind": "bell", "at": location(z, C.KING)})


func label(z: int, i: int) -> String:
	if z in I.FIELDS:
		return I.title(z, i) if i in I.COURTS else "云海"
	if z == Atlas.TOWN and town.valid(i):
		return town.W.NAMES[i - town.START]
	return C.name_of(z, i)


func location(z: int, i: int) -> Vector2:
	if z in I.FIELDS:
		return I.site(z, i) if i in I.COURTS else Atlas.stop(z)
	if z == Atlas.TOWN:
		return town.W.STOPS[i - town.START] if town.valid(i) else Atlas.stop(z)
	if i == Storm.EYE:
		return Storm.CENTRES[plain.eye] if z == Storm.ZONE else Atlas.P.site(z, i, book(z).eye)
	if i == C.SECRET:
		return Atlas.SECRETS[z]
	if i == C.TALE:
		var shift = [Vector2.ZERO, Vector2(12, -5), Vector2(15, 4), Vector2(15, 4)][steps[z]]
		return C.site(z, i) + Vector2(shift.x * C.side(z), shift.y)
	return C.site(z, i, spots[z])


func available(g, i: int) -> bool:
	if g.zone in I.FIELDS:
		return g.revive <= 0. and (i in I.CAMPS or (i == I.LORD and g.immortal.ready(g.zone)))
	if g.zone == Atlas.TOWN:
		return town.valid(i)
	if g.zone not in Atlas.FIELDS or g.isolated() or i < 0 or g.revive > 0.:
		return false
	if i > C.SECRET:
		return book(g.zone).open(i)
	if i == C.KING:
		return ready(g.zone)
	if i == C.SECRET:
		return not g.journal.secrets & (1 << g.zone)
	if i in [C.CACHE, C.HIDDEN, C.TALE]:
		return not claimed(g.zone, i)
	return true


func guide(g, i: int) -> bool:
	if g.zone in I.FIELDS:
		return g.cloud.guide(g, i, g.cloud.flying)
	if not available(g, i):
		return false
	var line = path.plan(g.zone, g.pos, location(g.zone, i))
	if line.is_empty():
		return false
	g.end_drill()
	g.set_auto(false)
	g.selected = null
	g.closing_in = false
	g.engaged = false
	target = i
	route = line
	return true


func move(g, dt: float):
	var p = route[0]
	var speed = g.cloud.speed(g, g.pos.direction_to(p)) if g.cloud.flying else 7.83
	var step = g.pos.move_toward(p, dt * speed)
	var at = g.border(step)
	if g.pos.distance_squared_to(at) < .00001 and at.distance_to(p) > .15:
		stalled += dt
	else:
		stalled = .0
	if stalled > .225:
		if g.zone in I.FIELDS:
			route = PackedVector2Array(I.route(g.zone, at, target))
		else:
			route = path.plan(g.zone, at, location(g.zone, target))
		stalled = .0
		if route.is_empty():
			cancel()
		return
	if not step.is_equal_approx(g.pos):
		g.face = g.pos.direction_to(step)
	g.pos = at
	g.running = true
	g.clip = "Run"
	if at.distance_to(p) > .13:
		return
	route.remove_at(0)
	if not route.is_empty():
		return
	var i = target
	cancel()
	g.running = false
	g.clip = "Idle"
	if g.zone in I.FIELDS and g.cloud.tracing >= 0:
		g.cloud.cancel()
		return
	if i in Storm.CAMPS or i in Storm.CHALLENGES or i in [C.VAULT, C.KING]:
		g.auto_hunt = true
		activate(g, i)


func special() -> bool:
	return camp in [C.VAULT, C.KING] or camp in Storm.CHALLENGES


func bonus() -> int:
	if camp >= 9:
		return Storm.UPLIFT[camp - 9]
	return C.UPLIFT[camp] if camp > 0 else 0


func reach() -> float:
	if camp == C.VAULT:
		return 6.84
	if camp == C.KING:
		return 10.
	if camp in Storm.CHALLENGES:
		return 13.5
	return C.RANGES[radius]


func anchor(g) -> Vector2:
	return location(g.zone, camp)


func constrain(g, p: Vector2) -> Vector2:
	if not g.auto_hunt or camp < 0 or walking():
		return p
	var c = anchor(g)
	var distance0 = g.pos.distance_to(c)
	if distance0 > reach() + .3:
		return p
	return c + (p - c).limit_length(reach())


func landing(g):
	cancel()
	if not Atlas.roaming(g.zone):
		return
	var nearest = near(g)
	if nearest != camp:
		activate(g, nearest)
	look(g)


func near(g) -> int:
	if g.zone in I.FIELDS:
		return g.cloud.nearby(g)
	if g.pos.length() < 25.:
		return 0
	if g.zone in Atlas.FIELDS:
		for i in Storm.CHALLENGES:
			if book(g.zone).open(i) and g.pos.distance_squared_to(location(g.zone, i)) <= 11.5 * 11.5:
				return i
		for i in range(9, Storm.TEMPLE):
			if g.pos.distance_squared_to(location(g.zone, i)) <= 26. * 26.:
				return i
	for i in [C.WEST, C.EAST, C.VAULT, C.KING]:
		if i == C.KING and not ready(g.zone):
			continue
		if g.pos.distance_to(location(g.zone, i)) < (14. if i <= C.EAST else 6.5):
			return i
	return FREE


func resume(g):
	if camp != FREE and not cleared and g.pos.distance_to(anchor(g)) <= reach():
		return
	var closest = 0
	for i in Storm.CAMPS:
		if g.pos.distance_to(location(g.zone, i)) < g.pos.distance_to(location(g.zone, closest)):
			closest = i
	if camp != FREE and not cleared:
		closest = camp
	if guide(g, closest):
		g.auto_hunt = true


func warp(g, i: int) -> bool:
	if g.zone == Atlas.TOWN:
		if not town.valid(i) or (i != town.START and not town.done(i - town.START)):
			return false
		g.end_drill()
	elif g.zone in I.FIELDS:
		if not available(g, i) or not g.immortal.lit(g.zone, i):
			return false
		g.cloud.flying = false
		g.cloud.wind = false
		g.cloud.lift = 0.
		g.cloud.rise = .0
	elif g.zone not in Atlas.FIELDS or i == camp or not available(g, i) or not book(g.zone).linked(i):
		return false
	g.set_auto(false)
	g.force = Vector2.ZERO
	g.mode = -1
	g.clip = "Idle"
	g.running = false
	g.pos = location(g.zone, i)
	g.face = Vector2.UP
	if g.zone == Atlas.TOWN:
		g.find_marks()
		return true
	g.auto_hunt = true
	activate(g, i)
	return true


func acquire(g, i: int):
	var first = not claimed(g.zone, i)
	finds[g.zone] |= 1 << i
	var amount = 2
	if i == C.KING:
		waits[g.zone] = g.random.randi_range(96, 180)
		amount = 6 if first else 3
	elif i == C.VAULT:
		amount = 4 if first else 1
	elif i == C.TALE:
		amount = 5
	silk = mini(999999999, silk + amount)
	g.grant("wander", amount, amount + 2, amount * 50)
	g.events.back().silk = amount
	g.events.back().place = i
	g.events.back().first = first


func answer(g, choice: int) -> bool:
	var z = g.zone
	if (
		choice not in [0, 1]
		or not available(g, C.TALE)
		or steps[z] != 3
		or g.pos.distance_to(location(z, C.TALE)) > 3.
	):
		return false
	choices[z] = choice + 1
	if choice == 0:
		g.arts.herbs += 18
	else:
		g.arts.cores += 3
	acquire(g, C.TALE)
	return true


func exit_radius() -> float:
	if camp == C.CAMP:
		return 29.
	if camp in Storm.CAMPS:
		return 31. if camp >= 9 else 23.
	return 17. if camp in Storm.CHALLENGES else 10.


func look(g):
	var z = g.zone
	if z in I.FIELDS:
		g.cloud.look(g)
		return
	if walking():
		# Seed an outlying pack while it is still ahead on the road. Retain
		# the same residents when navigation hands over to combat.
		if target >= 9 and target < Storm.TEMPLE:
			if g.pos.distance_squared_to(location(z, target)) <= 30. * 30.:
				activate(g, target)
				return
		# Do not abandon a live fight for a point that is already nearby.
		if (
			camp != FREE
			and g.pos.distance_to(anchor(g)) > (26. if camp == 0 else 21. if camp in Storm.CAMPS else 11.)
		):
			activate(g, FREE)
		if target == C.SECRET and not available(g, C.SECRET):
			cancel()
		return
	if not g.auto_hunt:
		var where = near(g)
		if where != FREE and where != camp:
			activate(g, where)
		elif camp != FREE and where == FREE and g.pos.distance_to(anchor(g)) > exit_radius():
			activate(g, FREE)
	for i in [C.CACHE, C.HIDDEN]:
		if not claimed(z, i) and g.pos.distance_squared_to(location(z, i)) <= 5.76:
			acquire(g, i)
	if steps[z] < 3 and g.pos.distance_squared_to(location(z, C.TALE)) <= 5.76:
		steps[z] += 1
		g.events.append({"kind": "light", "step": steps[z], "at": g.pos})


func activate(g, i: int):
	if camp == i and not cleared:
		return
	g.thunder.reset()
	g.mandate.left = 0
	g.mandate.beats = 0
	g.settle()
	for s in g.foes:
		if s.hp > 0:
			g.events.append({"kind": "retire", "id": s.id, "at": s.pos})
	g.foes.clear()
	g.boss = null
	g.boss_ready = false
	g.next_gate = .0
	g.hazards.clear()
	g.returns.clear()
	g.pursuing = false
	g.selected = null
	g.count = 0
	camp = i
	cleared = false
	if i == FREE:
		return
	if g.zone in I.FIELDS:
		g.immortal.visit(g.zone, i)
	g.prepare_wave()
	g.events.append({"kind": "arrival", "place": i, "at": g.pos})
	if i in [C.KING, Storm.ALTAR, Storm.EYE]:
		g.spawn(-1)
	else:
		g.seed_wave()


func finish(g):
	if g.zone in I.FIELDS:
		g.cloud.clear(g)
	elif camp in Storm.CHALLENGES:
		book(g.zone).win(g, camp)
	else:
		acquire(g, camp)
	g.boss = null
	g.boss_ready = false
	g.next_gate = .0
	g.hazards.clear()
	g.returns.clear()
	if g.zone not in I.FIELDS:
		g.set_auto(false)
	g.engaged = false
	cleared = true
