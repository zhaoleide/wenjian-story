extends RefCounted
## Local camps and side challenges have their own rewards and return points.
const Storm = preload("res://scripts/stormland.gd")
# Camp rows contain melee, ranged, leader, elite and rare roles. A -1
# keeps that role's native 1.5 resident and its existing attack routine.
const FLOCKS = [
	[0, 1, -1, 6, 4],
	[0, 4, -1, 6, 1],
	[2, 1, -1, 5, 4],
	[2, 4, -1, 5, 7],
	[8, 7, -1, 6, 4],
	[3, 8, -1, 6, 7],
	[0, 1, -1, 2, 7],
	[5, 8, -1, 2, 3],
	[3, 4, -1, 5, 8],
	[5, 2, 9, 2, 5],
	[-1, -1, 10, -1, -1],
	[-1, -1, 11, -1, -1]
]
var cleared = 0
var seen = 0
var wins = [0, 0, 0]
var timer = 25.
var eye = 0


static func variant(site: int, role: int) -> int:
	return FLOCKS[site - 9][role] if site >= 9 and site <= Storm.EYE else -1


func snapshot() -> Dictionary:
	return {"cleared": cleared, "wins": wins.duplicate(), "timer": ceili(timer), "eye": eye, "seen": seen}


func read(d: Dictionary, g) -> bool:
	if not d.has("plain"):
		return true
	return restore(d.plain, g)


func restore(data, g) -> bool:
	if not data is Dictionary or not g.table(data, "wins", 3, 999999999):
		return false
	for pair in [
		["cleared", (1 << Storm.CAMPS.size()) - 1],
		["timer", 180],
		["eye", Storm.CENTRES.size() - 1],
		["seen", 4095]
	]:
		var value = data.get(pair[0])
		if not g.number(value) or value < 0 or value > pair[1]:
			return false
	cleared = int(data.cleared)
	wins = g.unpack(data.wins)
	eye = int(data.eye)
	timer = float(data.timer)
	seen = int(data.seen)
	return (wins[0] == 0 or total() >= 3) and (wins[1] == 0 or (total() >= 6 and wins[0] > 0))


func open(site: int) -> bool:
	match site:
		Storm.TEMPLE:
			return total() >= 3
		Storm.ALTAR:
			return total() >= 6 and wins[0] > 0
		Storm.EYE:
			return timer <= 0.
	return site in Storm.CAMPS


func tick(g, dt: float):
	if timer <= .0:
		return
	timer = maxf(.0, timer - dt)
	if timer <= .0:
		# The event stays on the map until defeated, even after a save.
		eye = (eye + g.random.randi_range(1, 2)) % 3 if wins[2] else g.random.randi_range(0, 2)
		g.events.append({"kind": "tempest", "at": g.wild.location(g.zone, Storm.EYE)})


func win(g, site: int):
	var k = site - Storm.TEMPLE
	var first = wins[k] == 0
	wins[k] = mini(wins[k] + 1, 999999999)
	if site == Storm.EYE:
		timer = g.random.randi_range(120, 180)
	var amount = [8, 12, 10][k] if first else [2, 3, 4][k]
	if g.zone in [1, 2, 5]:
		amount = ceili(amount * .62)
	g.wild.silk = mini(999999999, g.wild.silk + amount)
	g.grant("summit", amount, amount * 2, amount * 80)
	g.events.back().place = site
	g.events.back().first = first
	g.events.back().silk = amount


func total() -> int:
	var count = 0
	for i in Storm.CAMPS.size():
		count += (cleared >> i) & 1
	return count


func done(site: int) -> bool:
	var index = Storm.CAMPS.find(site)
	return index != -1 and (cleared & (1 << index)) != 0


func linked(site: int) -> bool:
	return site == 0 or done(site)


func next_reward(zone: int) -> int:
	return 6 if total() == Storm.CAMPS.size() - 1 else (1 if zone in [1, 2, 5] else 2)


func mark(g, site: int):
	if site not in Storm.CAMPS or done(site):
		return
	var amount = next_reward(g.zone)
	cleared |= 1 << Storm.CAMPS.find(site)
	g.wild.silk = mini(999999999, g.wild.silk + amount)
	g.grant("stone", amount, amount * 2, amount * 60)
	g.events.back().place = site
	g.events.back().silk = amount
