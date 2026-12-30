extends RefCounted
## Only the world clock and earned records survive travel. Ranks are derived
## from clears so a victory and its drop can never be saved separately.
const Atlas = preload("res://scripts/atlas.gd")
const SITES = [[1, 2, 6], [5, 7], [8, 9], [3], [11], [13]]
const LINEUP = [[0], [1], [2], [0, 3], [1, 2, 3], [0, 1, 2, 3]]
const NAMES = ["驮灯渡海", "惊雷击鼓", "赤羽焚天", "天关一重", "天关二重", "天关绝顶"]
const TITLES = ["负岳 · 驮灯玄鼋", "夔音 · 叩雷神牛", "焚霞 · 绯羽天鸾", "司辰 · 北斗星君"]
const SIGILS = ["沧澜", "鸣霆", "丹烬", "星裁"]
const TONES = [Color("#76ffe3"), Color("#b4aaff"), Color("#ff9664"), Color("#ffe384")]
const LEVELS = [12, 32, 56, 78, 87, 96]
const RANKS = [1, 4, 4, 4, 4, 4]
const LIMITS = [75, 85, 95, 140, 165, 190]
const COST = [1, 3, 7, 12, 18]
const STEP = 12000
const CYCLE = 6 * STEP
var clock = 0
var fraction = .0
var wins = [0, 0, 0, 0, 0, 0]
var best = [0, 0, 0, 0, 0, 0]
var equipped = -1
var exhibition = false
var cooldown = .0
var streak = 0
var pending = Vector2.INF
var delay = .0


func advance(g, dt: float):
	var index = clock / STEP
	fraction += dt * 100.
	var t = floori(fraction + .0000001)
	fraction -= t
	clock = (clock + t) % CYCLE
	if index != clock / STEP and g.level >= LEVELS[0] and not g.incursion.active():
		g.events.append({"kind": "rotation"})


func site(i: int) -> int:
	return SITES[i][(clock / STEP) % SITES[i].size()]


func remaining() -> int:
	return ceili(float(STEP - clock % STEP) * .01)


func required(i: int) -> int:
	return maxi(LEVELS[i], Atlas.REQUIRED[site(i)])


func realm(i: int) -> int:
	return maxi(RANKS[i], Atlas.RANK[site(i)])


func gate(g, i: int) -> String:
	if i < 0 or i >= 6:
		return "未开放"
	if g.level < required(i) or g.realm < realm(i):
		return "%d级 · %s" % [required(i), g.REALMS[realm(i)]]
	if i >= 3 and not exhibition:
		for j in i:
			if not wins[j]:
				return "先过" + NAMES[j]
	return ""


func allowed(g, i: int) -> bool:
	return gate(g, i).is_empty()


func copies(k: int) -> int:
	if k == 3:
		return wins[3] + 2 * wins[4] + 3 * wins[5]
	return wins[k]


func rank(k: int) -> int:
	var count = copies(k)
	var r = 0
	for n in COST:
		if count >= n:
			r += 1
	return r


func reset():
	cooldown = .0
	streak = 0
	pending = Vector2.INF
	delay = .0


func equip(k: int) -> bool:
	if k < -1 or k >= 4 or (k >= 0 and rank(k) == 0):
		return false
	if equipped != k:
		equipped = k
		# Switching cancels a pending proc. Never refresh a running cooldown.
		streak = 0
		pending = Vector2.INF
		delay = .0
	return true


func score(g, i: int, elapsed: int):
	var k = mini(i, 3)
	var was = rank(k)
	var improved = best[i] == 0 or elapsed < best[i]
	wins[i] = mini(999999999, wins[i] + 1)
	if improved:
		best[i] = elapsed
	if equipped == -1 and wins.count(0) == 5 and wins[i] == 1:
		equip(k)
	g.events.append(
		{
			"kind": "sigil",
			"index": k,
			"raised": rank(k) > was,
			"record": improved,
			"amount": maxi(1, i - 2),
			"at": g.pos
		}
	)


func protect(g):
	if equipped != 0 or cooldown > .0 or g.hp > g.max_health() * .42 or g.hp <= 0:
		return
	var amount = roundi(g.max_health() * (.18 + .04 * rank(0)))
	g.shield += amount
	g.protected_for = maxf(g.protected_for, 3.6)
	cooldown = 13.
	g.events.append({"kind": "aura", "at": g.pos, "index": 0, "value": amount})


func contact(g, e):
	if equipped <= 0 or cooldown > .0 or pending != Vector2.INF:
		return
	var restored = 0
	match equipped:
		1:
			if e.slot < 9:
				return
			streak += 1
			if streak < 4:
				return
		2:
			if not e.lethal or g.hp <= 0:
				return
			restored = mini(g.max_health() - g.hp, roundi(g.max_health() * (.04 + .01 * rank(2))))
			g.hp += restored
		3:
			streak += 1
			if streak < 6:
				return
	pending = e.at
	streak = 0
	cooldown = [.0, .46, .74, .67][equipped]
	delay = [.0, .116, .146, .339][equipped]
	g.events.append(
		{"kind": "aura", "at": g.pos if equipped == 2 else pending, "index": equipped, "value": restored}
	)


func pulse(g, dt: float):
	cooldown = maxf(.0, cooldown - dt)
	if pending == Vector2.INF:
		return
	delay -= dt
	if delay > .0:
		return
	var center = pending
	pending = Vector2.INF
	var k = equipped
	var mult = [.0, 1.19, 1.69, 2.45][k] + rank(k) * .292
	var radius = [.0, 3.71, 4.06, 4.43][k]
	g.events.append({"kind": "aurahit", "at": center, "index": k, "radius": radius})
	for s in g.foes:
		if not g.can_hit(s) or center.distance_to(s.pos) > radius + s.body():
			continue
		if k == 1:
			s.conductive = maxf(s.conductive, 3.)
		g.hit(s, mult, -7, 0, false, center.direction_to(s.pos))


func snapshot() -> Dictionary:
	return {"clock": clock, "wins": wins.duplicate(), "best": best.duplicate(), "equipped": equipped}


func read(data: Dictionary, g) -> bool:
	if not data.has("hunts"):
		return true
	var d = data.hunts
	if (
		not d is Dictionary
		or not g.table(d, "wins", 6, 999999999)
		or not g.table(d, "best", 6, LIMITS[5] * 10)
	):
		return false
	if not g.number(d.get("clock")) or d.clock < 0 or d.clock >= CYCLE:
		return false
	if not g.number(d.get("equipped")) or d.equipped < -1 or d.equipped >= 4:
		return false
	wins = g.unpack(d.wins)
	best = g.unpack(d.best)
	clock = int(d.clock)
	for i in 6:
		if (wins[i] == 0) != (best[i] == 0) or best[i] > LIMITS[i] * 10:
			return false
		if wins[i] and (data.level < LEVELS[i] or data.get("realm", 0) < RANKS[i]):
			return false
		if wins[i] and i >= 3 and 0 in wins.slice(0, i):
			return false
	return equip(int(d.equipped))
