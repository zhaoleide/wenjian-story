extends "res://scripts/progress.gd"
## Songfeng Terrace combat runs independently of rendering, save I/O and input events.
## Coordinates are metres on the X/Z plane. Every action uses simulation time.

const Atlas = preload("res://scripts/atlas.gd")
const Isles = Atlas.Isles
const Rider = preload("res://scripts/skyrider.gd")
const FieldFights = preload("res://scripts/field_fights.gd")
const LIMIT = Atlas.LIMITS[0]
const DURATION = 90.
const FOX = 0
const WICK = 1
const QUEEN = 2
const ELITE = 3
const RARE = 4
const Spoils = preload("res://scripts/spoils.gd")
const NAMES = ["赤尾狐", "青灯灵", "霜华 · 五尾灵君"]
const Pressure = preload("res://scripts/pressure.gd")
const Thunder = preload("res://scripts/thunder.gd")
const SKILLS = Cultivation.NAMES[0]
const ICONS = [0, 1, 4, 5, 6, 8, 3, 10, 15, 2, 0, 1, 2, 3]
const SKILL_TEXT = Cultivation.DESCRIPTIONS[0]
const DELAY = [.0, 2.95, 6.35, 12.6, 1.62, 16., 8.4, 11.3, 19.8, 3.81, 5.44, 7.62, 13.18, 21.6]
const INVOCATIONS = Atlas.INVOCATIONS
const BEGIN = Vector2(0., 4.68)
const HOMES = [
	Vector2(-2.16, -1.51),
	Vector2(3.114, -2.75),
	Vector2(.48, -7.53),
	Vector2(7.772, .71),
	Vector2(-7.14, -1.146),
	Vector2(-4.49, -6.51)
]
const COMBO = ["Cut", "Return", "Cleave"]
const ACTS = [
	"Cut",
	"Thrust",
	"Sweep",
	"Raise",
	"Dodge",
	"Ward",
	"Vermilion",
	"Frost",
	"Starfall",
	"Thunderbolt",
	"Relay",
	"Flash",
	"Storm",
	"Judgment"
]
const DURATIONS = [.38, .491, .606, .966, .274, .568, .714, .63, 1.056, .453, .692, .556, .648, 1.108]
const MIDPOINT = [.424, .365, .377, .525, .0, .347, .448, .466, .41, .412, .311, .502, .487, .352]


class Spirit:
	var id: int
	var slot: int
	var species: int
	var district = 0
	var disguise = -1
	var local_kind = -1
	var form = FieldFights.LOCAL
	var area_boss = false
	var vessel = false
	var dummy = false
	var keeper = false
	var guardian = -1
	var mirror = -1
	var beacon = false
	var veiled = false

	func skin() -> int:
		if form != FieldFights.LOCAL:
			return form.x
		return disguise if disguise >= 0 else district

	func appearance() -> int:
		return form.y if form != FieldFights.LOCAL else species

	var hp: int
	var maximum: int
	var pos: Vector2
	var home: Vector2
	var face = Vector2.DOWN
	var aim: Vector2
	var rate: float
	var age: float
	var delay: float
	var warning = 0.
	var duration = 0.
	var radius = 0.
	var lunge = 0.
	var variant = 0
	var dazed = 0.
	var frost = .0
	var conductive = .0
	var burn = .0
	var embers = 0
	var hurt = 0.
	var active = false
	var rallied = false
	var moving = false
	var feint = false

	var phase_two = false
	var affix = 0
	var guard = .0
	var broken = .0
	var air = .0
	var drive = Vector2.ZERO
	var prone = .0
	var shock = .0
	var immune_control = .0

	func lift() -> float:
		var f = air / Pressure.FLIGHT
		return 4. * f * (1. - f) * (.74 if species == 3 else .947)

	func size() -> float:
		if dummy:
			return 1.13
		if mirror >= 0:
			return 1.119
		if guardian >= 0:
			return [1.79, 1.764, 1.432, 1.816][guardian]
		if keeper:
			return 1.754
		if vessel:
			return 1.293
		if Atlas.celestial(district) and species == 2:
			return 2.01 if area_boss else 1.776 if district in Isles.HALLS else 1.547
		if local_kind >= 9:
			return [1.81, 1.43, 1.55][local_kind - 9]
		if area_boss:
			return 1.79 if appearance() == 2 else 2.27
		if species == 2:
			return [
				1.91, 1.73, 1.54, 1.61, 1., 1.661, 1.53, 1.635, 1.7, 1.31, 1.741, 1.75, 1.661, 1.721, 1.553
			][skin()]
		return [.781 if district == 2 else .842, .914, 1., 1.118, 1.096][species]

	func rig() -> String:
		if dummy:
			return "target"
		if mirror >= 0:
			return "mirror"
		if guardian >= 0:
			return "guardian"
		if keeper:
			return "keeper"
		if vessel:
			return "wisp"
		if Atlas.celestial(district):
			return Isles.hosts[district - 15][5 if area_boss else species][1]
		if local_kind != -1:
			return Atlas.storm_models[local_kind][2]
		return Atlas.models[skin()][appearance()][1]

	func chest_height() -> float:
		if mirror >= 0:
			return 1.166 * size()
		if guardian >= 0:
			return [1.13, 1.551, 1.971, 2.168][guardian] * size()
		match rig():
			"crawler":
				return .738 * size()
			"knight", "titan", "wyrm", "keeper", "target":
				return 1.37 * size()
			"wisp", "moth", "bird":
				return 1.221 * size()
		return (1.094 if district == 1 else .936) * size()

	func label_height() -> float:
		if local_kind >= 9:
			return [3.11, 3.12, 3.47][local_kind - 9] * size()
		if mirror >= 0:
			return 2.276 * size()
		if guardian >= 0:
			return [3.863, 3.936, 4.851, 4.863][guardian] * size()
		match rig():
			"crawler":
				return 1.72 * size()
			"knight", "titan", "wyrm", "keeper", "target":
				return 2.611 * size()
			"wisp", "moth", "bird":
				return 2.329 * size()
		return (2.629 if district == 1 or district == 8 else 2.147) * size()

	func body() -> float:
		if mirror >= 0:
			return .568
		if guardian >= 0:
			return [2.059, 1.871, 1.35, 1.418][guardian]
		return [.546, .474, 1.052, .716, .619][species]


var random = RandomNumberGenerator.new()
var foes: Array[Spirit] = []
var returns: Array[Dictionary] = []
var cooldowns = []
var thunder = Thunder.new()
var cloud = Rider.new()
var mandate = preload("res://scripts/mandate.gd").new()
var vault = preload("res://scripts/vault.gd").new()
var lineage = preload("res://scripts/lineage.gd").new()
var duel = preload("res://scripts/duel.gd").new()
var incursion = preload("res://scripts/incursion.gd").new()
var rite = preload("res://scripts/rite.gd").new()
var shield = 0
var protected_for = .0
var pos = BEGIN
var face = Vector2.UP
var glide = Vector2.ZERO
var aim = Vector2.ZERO
var mode = -1
var clip = "Idle"
var span = 0.
var elapsed = 0.
var struck = false
var second = false
var third = false
var running = false
var immune = 0.
var revive = 0.
var pending = -1
var grace = 0.
var chain = 0
var chain_time = 0.
var hit_count = 0
var idle_time = 0.
var serial = 0
var clock = 0.
var power = 66.
var auto_hunt = false
var selected: Spirit
var pursuing = false
var closing_in = false
var boss: Spirit
var next_gate = 0.
var boss_ready = false
var count = 0
var wave = 1
var sessions = 0
var downs = 0
var heal_time = 0.
var dodge_vector = Vector2.ZERO
var force = Vector2.ZERO
var engaged = false
var zone = 0
var time_left = .0
var result = 0
var again = .0
var attempt = 0
var partner_time = 3.
var remedy_time = .0
var charge = 0


# Negative ids let the ground warnings share the same rendering path as a melee warning.
# A cast is a snapshot of the target's position. Walking out of the circles always works.
class Hazard:
	var dragon = false
	var id: int
	var aim: Vector2
	var warning: float
	var duration: float
	var radius: float


var hazards: Array[Hazard] = []
var pulse_serial = -1
var field_tier = 1
var synced_wave = false


func _init(seed_value = 0):
	cooldowns.resize(SKILLS.size())
	cooldowns.fill(.0)
	if seed_value == 0:
		random.randomize()
	else:
		random.seed = seed_value
	hp = max_health()


func tier() -> int:
	if zone == 0:
		return maxi(stage, level + 15) if journal.ordeal else stage
	return field_tier + wild.bonus()


func isolated() -> bool:
	return incursion.active() or duel.active()


func dungeon() -> bool:
	return isolated() or Atlas.dungeon(zone)


func title(kind: int) -> String:
	if zone == Atlas.TOWN:
		return "演武木人"
	if duel.active():
		return Ascent.TITLES[duel.index]
	if incursion.active():
		return (
			Hunts.TITLES[incursion.current()] if kind == QUEEN else incursion.MINIONS[incursion.current()]
		)
	if rite.active() and zone == 14:
		return rite.BOSS if kind == QUEEN else rite.CELL
	if zone in Isles.FIELDS and kind == QUEEN and wild.camp == Isles.LORD:
		return Isles.LORDS[zone - 15]
	if kind == QUEEN and wild.camp == Atlas.Country.KING:
		return Atlas.Country.name_of(zone, wild.camp) + " · 游灵"
	if zone == Atlas.Storm.ZONE:
		var local = wild.plain.variant(wild.camp, kind)
		if local >= 0:
			return Atlas.storm_models[local][0]
	elif zone in Atlas.P.WILD and wild.camp >= 9:
		if kind == QUEEN and wild.camp in Atlas.Storm.CHALLENGES:
			return Atlas.P.GUARDIANS[zone][wild.camp - 18]
		var form = FieldFights.model(zone, wild.camp, kind)
		if form != FieldFights.LOCAL:
			return Atlas.OPPONENTS[form.x][form.y]
	return Atlas.OPPONENTS[zone][kind]


func population() -> int:
	if wild.special():
		return 4 if wild.camp in [Atlas.Country.VAULT, Atlas.Storm.TEMPLE] else 1
	return 14 if Atlas.roaming(zone) else 10 if zone == 0 else 4


func threshold() -> int:
	if wild.special():
		return population() + int(wild.camp == Atlas.Storm.TEMPLE)
	if zone != 0:
		return Atlas.QUOTA[zone]
	return mini(10, 6 + floori(float(stage - 1) / 2.))


func time_limit() -> float:
	if duel.active():
		return Ascent.LIMITS[duel.index]
	if incursion.active():
		return Hunts.LIMITS[incursion.index]
	return Story.LIMIT * .1 if rite.active() else float(Atlas.TRIAL_SECONDS[zone])


func can_join(hunt, site, challenge, touring, arrival) -> bool:
	return (
		challenge == -1
		and not touring
		and arrival == Vector2.INF
		and hunts.allowed(self, hunt)
		and hunts.site(hunt) == site
	)


func can_duel(i, site, challenge, touring, arrival, hunt) -> bool:
	return (
		challenge == -1
		and hunt == -1
		and not touring
		and arrival == Vector2.INF
		and ascent.allowed(self, i)
		and Ascent.SITES[i] == site
	)


func start(
	automatic: bool,
	site = 0,
	arrival = Vector2.INF,
	touring = false,
	challenge = -1,
	hunt = -1,
	mirror = -1
):
	if mirror != -1 and not can_duel(mirror, site, challenge, touring, arrival, hunt):
		return false
	if hunt != -1 and not can_join(hunt, site, challenge, touring, arrival):
		return false
	if challenge != -1 and (site != 14 or touring or not story.allowed(self, challenge)):
		return false
	if not Atlas.can_enter(site, self):
		return false
	if touring and (not automatic or patrol.current() != site):
		return false
	if not touring:
		patrol.stop()
	settle()
	thunder.reset()
	runes.reset()
	awakening.reset()
	zone = site
	vault.reset(zone)
	rite.reset(challenge, story.prize)
	incursion.reset(hunt)
	duel.reset(mirror)
	hunts.reset()
	lineage.reset()
	wild.reset()
	cloud = Rider.new()
	mandate.reset()
	if zone in Isles.FIELDS:
		immortal.visit(zone, 0)
	elif not Atlas.celestial(zone):
		realm_mask |= 1 << zone
	time_left = time_limit()
	result = 0
	attempt = 1
	partner_time = 3.
	charge = 0
	again = .0
	hazards.clear()
	prepare_wave()
	foes.clear()
	events.clear()
	returns.clear()
	pos = Atlas.bound(zone, Atlas.stop(zone) if arrival == Vector2.INF else arrival)
	face = Vector2.UP
	force = Vector2.ZERO
	glide = Vector2.ZERO
	selected = null
	boss = null
	pursuing = false
	boss_ready = false
	engaged = false
	next_gate = 0.
	clock = 0.
	hp = max_health()
	power = 66.
	closing_in = false
	immune = .65
	revive = 0.
	pending = -1
	mode = -1
	clip = "Idle"
	running = false
	chain = 0
	chain_time = 0.
	cooldowns.fill(0.)
	protected_for = .0
	shield = 0
	auto_hunt = automatic and zone != 4
	count = 0
	wave = 1
	hit_count = 0
	sessions = 0
	downs = 0
	idle_time = 0.
	heal_time = .0
	if zone == 4:
		find_marks()
		return true
	if Atlas.roaming(zone) and not isolated():
		find_marks()
		if arrival != Vector2.INF:
			wild.landing(self)
			if wild.camp != 0:
				if auto_hunt:
					wild.resume(self)
				return true
	seed_wave()
	return true


func seed_wave():
	if duel.active():
		duel.seed(self)
		return
	if incursion.active():
		incursion.seed(self)
		return
	if rite.active():
		rite.ready(self)
		return
	for i in 4:
		spawn(i)
	if not dungeon():
		for i in range(4, population()):
			returns.append({"slot": i, "after": 1.1 + (i - 4) * .473})


func prepare_wave():
	# Keep the rate for a fight that started in patrol even if the player takes over.
	synced_wave = patrol.active() and not journal.ordeal
	field_tier = encounter_level()


func encounter_level() -> int:
	if duel.active():
		return LEVELS[duel.index + 5]
	if incursion.active():
		return incursion.level(self)
	if rite.active():
		return Story.RECOMMENDED[rite.stage] + rite.stage * 6
	if zone == 0:
		return stage
	if zone == 4:
		return 1
	if journal.ordeal:
		return level + 15 + int(Atlas.LEVEL[zone] * .23)
	var base = Atlas.LEVEL[zone]
	if synced_wave:
		return maxi(level, base)
	return clampi(roundi(level * .62) + floori(base * .375), base, Atlas.CEILING[zone])


func find_marks():
	if (
		zone in Atlas.FIELDS
		and not (journal.secrets & (1 << zone))
		and pos.distance_squared_to(Atlas.SECRETS[zone]) <= 5.76
	):
		journal.secrets |= 1 << zone
		grant("cache", 3, 5, 125)
	if zone == 4:
		wild.town.visit(self)
		if pos.length() <= 4.:
			discover(0)
	elif zone == 2:
		for i in [1, 2]:
			if pos.distance_squared_to(Atlas.LANDMARKS[i]) <= 6.25:
				discover(i)


func retry():
	if result == 0 or not dungeon():
		return
	runes.reset()
	awakening.reset()
	hunts.reset()
	lineage.reset()
	mandate.reset()
	attempt += 1
	wave += 1
	time_left = time_limit()
	again = .0
	count = 0
	result = 0
	prepare_wave()
	pos = Atlas.stop(zone)
	face = Vector2.UP
	hp = max_health()
	power = 66.
	revive = .0
	immune = 1.
	force = Vector2.ZERO
	cooldowns.fill(.0)
	vault.reset(zone)
	seed_wave()
	events.append({"kind": "round", "stage": stage})


func conclude(won: bool):
	if result != 0:
		return
	thunder.reset()
	lineage.reset()
	mandate.reset()
	result = 1 if won else -1
	if vault.stage >= 0:
		vault.stage = 3
	if not won:
		patrol.finish(false)
	var elapsed0 = clampi(ceili((time_limit() - time_left) * 10.), 1, int(time_limit() * 10.))
	var jade = 136 + Atlas.LEVEL[zone] * 4 if won else 0
	if duel.active():
		jade = 210 + duel.index * 150 if won else 0
		funds += jade
		duel.finish(self, elapsed0, won)
	elif incursion.active():
		jade = (160 + incursion.index * 93) if won else 0
		funds += jade
		incursion.finish(self, elapsed0, won)
	elif rite.active():
		rite.time = elapsed0
		if won:
			story.score(rite.stage, elapsed0)
			funds += jade
	elif won:
		if not Atlas.celestial(zone):
			dungeon_wins += 1
		funds += jade
		reward_first(elapsed0)
		if zone == Atlas.SUMMIT and not journal.ordeal:
			record = journal.records[zone]
	again = 5.
	boss = null
	boss_ready = false
	selected = null
	pursuing = false
	mode = -1
	clip = "Idle"
	shield = 0
	protected_for = .0
	pending = -1
	revive = .0
	running = false
	engaged = false
	for s in foes:
		if s.hp > 0:
			events.append({"kind": "retire", "id": s.id, "at": s.pos})
	foes.clear()
	returns.clear()
	hazards.clear()
	settle()
	events.append({"kind": "verdict", "won": won, "used": elapsed0, "jade": jade})


func border(p: Vector2) -> Vector2:
	if zone in Isles.FIELDS and cloud.flying:
		return Isles.air(p)
	if isolated() and zone in Atlas.FIELDS:
		p = p.limit_length(19.8)
	return p.limit_length(LIMIT) if zone == 0 else Atlas.bound(zone, p)


func steer(p: Vector2, goal: Vector2) -> Vector2:
	var line = p.direction_to(goal)
	if zone not in Atlas.FIELDS:
		return line
	for row in Atlas.Country.OUTER if wild.camp > 0 else Atlas.groves(zone):
		var d = Vector2(row.x, row.y) - p
		var along = d.dot(line)
		if along < .0 or along > minf(row.z + 2.87, p.distance_to(goal)):
			continue
		var offset = absf(d.cross(line))
		if offset >= row.z + .29:
			continue
		var side = 1. if d.cross(line) >= .0 else -1.
		var toward = d.normalized()
		return (
			(toward.orthogonal() * side + toward * clampf((d.length() - row.z - .59) * .44, -.28, .98))
			. normalized()
		)
	return line


func spawn(slot: int):
	serial += 1
	var s = Spirit.new()
	s.id = serial
	s.slot = slot
	s.district = zone
	var big = slot < 0
	if big:
		s.species = QUEEN
	elif slot == 3 or (slot == 11 and not dungeon() and random.randf() < .56):
		s.species = ELITE
	elif (
		slot == 1
		and (
			(((journal.ordeals if journal.ordeal else journal.wins)[zone] + 1) % 5 == 0)
			or random.randf() < .089
		)
	):
		s.species = RARE
	else:
		s.species = WICK if (slot + wave) % 3 == 0 else FOX
	if zone == 20 and count >= 4 and not big:
		s.species = ELITE
	if zone == Atlas.Storm.ZONE:
		s.local_kind = wild.plain.variant(wild.camp, s.species)
	elif zone in Atlas.P.WILD:
		s.form = FieldFights.model(zone, wild.camp, s.species)
		s.area_boss = big and wild.camp in Atlas.Storm.CHALLENGES
	elif zone in Isles.FIELDS:
		s.area_boss = big and wild.camp == Isles.LORD
	var outdoors = Atlas.roaming(zone)
	var spots = Atlas.WILD_ORIGINS if outdoors else HOMES
	var center = Vector2(0., -5.) if big else spots[slot % spots.size()]
	if not big and not dungeon() and slot >= spots.size():
		# A second fan closes in from the sides of the first group.
		center = (
			Vector2.UP.rotated((slot - spots.size()) * 1.317 + .724) * (10.73 if not outdoors else 12.392)
		)
	if dungeon():
		center *= Atlas.LIMITS[zone] / 13.
	if clock > 0.:
		center = center.rotated(.47 * (wave - 1) + random.randf_range(-.171, .171))
	if center.distance_to(pos - (wild.anchor(self) if wild.camp > 0 else Vector2.ZERO)) < 3.:
		center = -center
	if zone >= 5 and outdoors and not big:
		center *= 1.12 + .073 * sin(float(zone))
		center = center.rotated(.341 * zone)
	var anchor = wild.anchor(self) if outdoors else Vector2.ZERO
	if outdoors:
		if wild.camp in Atlas.Storm.CHALLENGES:
			center = Vector2.UP * 5.82 if big else Vector2.UP.rotated(slot * TAU / 4. + .79) * 7.28
		elif wild.camp == Atlas.Country.VAULT:
			center = Vector2.UP.rotated(slot * TAU / 4. + .645) * 4.65
		elif wild.camp == Atlas.Country.KING:
			s.disguise = Atlas.Country.ROAMERS[zone]
			center = Vector2.UP * 4.722
		elif wild.camp > 0:
			center *= .686
		if not wild.special():
			center = center.limit_length(minf(wild.reach() - .95, 17.25 if wild.camp else 25.))
	if Atlas.celestial(zone) and not big and clock == 0. and slot in [0, 1, 2, 3]:
		# Leave the space between the arrival camera and the heroine clear.
		var line = [Vector2(-4.96, 3.76), Vector2(4.83, 1.19), Vector2(1.66, -9.4), Vector2(-8.98, -3.77)]
		center = line[slot] + Vector2.from_angle(zone * 17. + slot * 4.) * .68
	s.home = border(anchor + center)
	if not big and not dungeon() and slot >= 4:
		for i in 9:
			if (
				s.home.distance_to(pos) >= 3.
				and (not outdoors or s.home.distance_to(anchor) <= (17.77 if wild.camp else wild.reach()))
				and not foes.any(func(other): return other.hp > 0 and other.pos.distance_to(s.home) < 1.92)
			):
				break
			s.home = border(anchor + center.rotated((i + 1) * .621))
	if outdoors:
		var bound0 = minf(wild.reach(), 17.91 if wild.camp else 32.)
		for j in range(1, 11):
			if s.home.distance_to(anchor) <= bound0:
				break
			s.home = border(anchor + center.rotated(j * 1.736) * .79)
	s.pos = s.home
	s.aim = pos
	s.face = (pos - s.pos).normalized()
	var base = [151., 122., 1248., 238., 216.][s.species]
	var weight = 1. + minf(24., .163 * (tier() - 1))
	if dungeon():
		weight *= 1.91 if big else 1.33
	if synced_wave:
		weight *= 1. + minf(82., level) * (.018 if big else .012)
	elif zone >= 5:
		weight *= 1. + Atlas.LEVEL[zone] * (.018 if big else .012)
	if journal.ordeal:
		weight *= 1.773
	# Leave a brief opportunity to react to an elite tell and the boss's
	# enraged moves even after unlocking a full set of inscriptions.
	if big and not dungeon():
		weight *= 1.32
	elif s.species in [ELITE, RARE]:
		weight *= 1.29 if dungeon() else 1.55
	if wild.special():
		weight *= 1.87 if big else 1.491
	s.maximum = roundi(base * weight)
	s.hp = s.maximum
	s.delay = .92 + random.randf_range(.07, .941)
	s.rate = [2.596, 1.621, 2.97, 2.433, 3.641][s.species] * random.randf_range(.93, 1.066)
	s.age = .0
	Pressure.seed_foe(self, s)
	s.active = (
		big
		or wild.special()
		or dungeon()
		or (auto_hunt and s.species in [ELITE, RARE])
		or (zone == 0 and engaged and clock >= 2.)
	)
	foes.append(s)
	if big:
		boss = s
		vault.arrive()
		boss_ready = false
	events.append({"kind": "spawn", "id": s.id, "species": s.species, "at": s.pos})


func nearest(near = Vector2.INF) -> Spirit:
	var best_dist = INF
	var result: Spirit
	if near == Vector2.INF:
		near = pos
	for spirit in foes:
		if spirit.hp <= 0 or spirit.veiled:
			continue
		var d = near.distance_to(spirit.pos) - spirit.body()
		if d < best_dist:
			best_dist = d
			result = spirit
	return result


func focus(s: Spirit, chase: bool):
	selected = nearest() if s and s.veiled else s
	pursuing = chase and selected != null
	if chase:
		cloud.cancel()
		wild.cancel()
		patrol.stop()
		auto_hunt = false


func lock_next():
	if foes.is_empty():
		return
	var start = foes.find(selected)
	for step in range(1, foes.size() + 1):
		var target = foes[(start + step) % foes.size()]
		if target.hp > 0 and not target.veiled:
			focus(target, false)
			return
	focus(null, false)


func set_auto(value: bool):
	cloud.cancel()
	wild.cancel()
	awakening.current = -1
	auto_hunt = value and zone != 4
	if auto_hunt and Atlas.roaming(zone) and not isolated():
		wild.resume(self)
	if not auto_hunt:
		patrol.stop()
	pursuing = false
	if not value:
		pending = -1


func learned(rank: int) -> String:
	if rank >= 5 and rank < REALMS.size():
		return Ascent.ARTS[rank - 5]
	var list = PackedStringArray()
	for i in SKILLS.size():
		if Cultivation.GATES[i] == rank:
			list.append(SKILLS[i])
	return "、".join(list)


func skill_name(slot: int) -> String:
	return Cultivation.NAMES[arts.paths[slot]][slot]


func switch_art(slot: int, path: int) -> bool:
	if mode == slot or thunder.holding(slot) or not arts.unlocked(slot, path, self):
		return false
	arts.paths[slot] = path
	return true


func study(slot: int) -> bool:
	if not unlocked(slot) or mode == slot or thunder.holding(slot):
		return false
	var cost = arts.study_cost(slot)
	if not cost or arts.insight < cost:
		return false
	arts.insight -= cost
	arts.training[slot] += 1
	return true


func delay(slot: int) -> float:
	var period = DELAY[slot] * (.84 if complete(7) else 1.)
	if slot == 4:
		return period * [1., .76, 1.26][arts.paths[slot]] * (1. - arts.training[slot] * .037)
	return period * (1. - arts.training[slot] * .013)


func unlocked(action: int) -> bool:
	return arts.unlocked(action, 0, self)


func start_drill() -> bool:
	var town = wild.town
	if town.drill > .0 or town.near(self) != town.YARD or not foes.is_empty():
		return false
	set_auto(false)
	var s = Spirit.new()
	serial += 1
	s.id = serial
	s.dummy = true
	s.district = zone
	s.home = town.W.STOPS[town.YARD] + Vector2.UP * 5.
	s.pos = s.home
	s.face = s.pos.direction_to(pos)
	s.maximum = 1000000000
	s.hp = s.maximum
	foes.append(s)
	face = -s.face
	selected = s
	power = 100.
	cooldowns.fill(.0)
	town.drill = town.SESSION
	town.damage = 0
	return true


func end_drill():
	var town = wild.town
	if town.drill <= .0:
		return
	for s in foes:
		events.append({"kind": "retire", "id": s.id, "at": s.pos})
	foes.clear()
	events.append({"kind": "practiceend", "damage": town.damage, "seconds": town.SESSION - town.drill})
	town.drill = .0
	thunder.reset()
	awakening.reset_attack()
	runes.reset()
	hunts.reset()
	lineage.reset()
	mode = -1
	clip = "Idle"
	selected = null
	pending = -1
	chain = 0
	chain_time = .0
	charge = 0
	power = 66.
	pursuing = false
	closing_in = false
	engaged = false
	force = Vector2.ZERO
	cooldowns.fill(.0)


func press(action: int, heading = Vector2.ZERO):
	if wild.walking():
		cloud.cancel()
	wild.cancel()
	if (
		result
		or (zone == 4 and wild.town.drill == .0 and action != 4)
		or not unlocked(action)
		or revive > 0
		or cooldowns[action] > .14
	):
		return false
	if action == 3 and power < 100.:
		return false
	if action == 4 and heading.length_squared() > .005:
		dodge_vector = heading.normalized()
	else:
		dodge_vector = face
	# Begin an available manual spell immediately. A second key from the
	# same input batch then queues behind it, just as on a faster display.
	if (action == 4 or (mode < 0 and action >= Thunder.BOLT)) and cooldowns[action] <= .0:
		cast(action)
		return true
	closing_in = false
	pending = action
	grace = (
		maxf(.256, span - elapsed + .167)
		if mode >= 0 and (mode >= Thunder.BOLT or action >= Thunder.BOLT)
		else .256
	)
	return true


func cast(slot: int):
	closing_in = false
	engaged = true
	mode = slot
	elapsed = 0.
	struck = false
	second = false
	third = false
	pending = -1
	cooldowns[slot] = delay(slot)
	span = DURATIONS[slot]
	clip = ACTS[slot]
	var target = selected if selected and selected.hp > 0 else null
	if not target and slot in [Thunder.CHAIN, Thunder.DASH]:
		target = thunder.marked_target(self, slot)
	if not target:
		target = nearest()
	if slot != 4:
		if slot == 0 and target and pos.distance_to(target.pos) > 3.2 + target.body() and not pursuing:
			target = nearest()
		if target:
			var direction = target.pos - pos
			if direction.length_squared() > .01:
				face = direction.normalized()
		aim = target.pos if target else pos + face * 2.5
		aim = pos + (aim - pos).limit_length(Thunder.REACH if slot >= Thunder.BOLT else 9.37)
	if slot == 0:
		chain = (chain % 3) + 1 if chain_time > 0 else 1
		chain_time = .986
		clip = COMBO[chain - 1]
		span = [.349, .373, .455][chain - 1]
	elif slot == 2:
		immune = maxf(immune, .166)
	elif slot == 3:
		power = 0.
		immune = .889
	elif slot == 8:
		immune = .813
	elif slot >= Thunder.BOLT:
		thunder.begin(self, slot, target)
	elif slot == 4:
		immune = .531 if arts.paths[slot] == 1 else .368
		glide = face if dodge_vector.is_zero_approx() else dodge_vector
		face = glide
	if realm >= 5 and slot in [4, Thunder.DASH]:
		lineage.prompt(self, 0, target)
	running = false
	events.append(
		{
			"kind": "cast",
			"slot": slot,
			"path": arts.paths[slot],
			"at": pos,
			"to": aim,
			"face": face,
			"span": span,
			"chain": chain
		}
	)


func companion(dt: float):
	remedy_time = maxf(.0, remedy_time - dt)
	if not arts.pet or zone == 4 or foes.is_empty():
		return
	partner_time -= dt
	if partner_time > 0.:
		return
	var s = nearest()
	if (
		not s
		or (not engaged and not s.active and pos.distance_to(s.pos) > 3.)
		or pos.distance_to(s.pos) > 12.
	):
		return
	partner_time = 5.
	var target = s.pos
	var was = hp
	match arts.pet:
		1:
			hp = mini(max_health(), hp + roundi(max_health() * .096))
			target = pos
		2:
			hit(s, 1.917, -1)
			s.embers = maxi(s.embers, 2)
			s.burn = .499
		3:
			for e in foes:
				if target.distance_to(e.pos) < 4.06 and e.hp > 0:
					hit(e, .867, -1)
					e.frost = .411 if e.species == QUEEN else 1.31
	events.append({"kind": "partner", "at": target, "pet": arts.pet, "restored": hp - was})


func can_hit(s: Spirit) -> bool:
	return (
		s.hp > 0
		and not s.veiled
		and not mandate.sealed(s)
		and (s.guardian < 0 or s.hp > incursion.floor_hp(s))
		and (s.mirror < 0 or s.hp > duel.floor_hp(s))
		and (not s.keeper or s.hp > rite.floor_hp(s))
	)


func hit(
	spirit: Spirit, mult: float, source: int, beat = 0, discharge = false, incoming = Vector2.ZERO
) -> Dictionary:
	if not can_hit(spirit):
		return {}
	Pressure.call_pack(self, spirit)
	spirit.active = true
	mult *= Pressure.resist(spirit)
	if source >= 0:
		mult *= 1. + .057 * arts.training[source]
		if arts.focus == 2:
			charge += 1
			if charge >= 6:
				charge = 0
				mult += 1.771 + arts.mastery[1] * .391
				events.append({"kind": "reaction", "at": spirit.pos})
	if spirit.species == QUEEN and arts.focus == 3:
		mult *= 1.27 + arts.mastery[2] * .061
	if spirit.species == QUEEN:
		if complete(5):
			mult *= 1.28
		elif complete(11):
			mult *= 1.36
	if (source >= Thunder.BOLT or source == mandate.SOURCE) and complete(12):
		mult *= 1.36
	if source > 0 and complete(8):
		mult *= 1.2
	if spirit.species == ELITE and spirit.warning > 0. and spirit.frost <= .0:
		mult *= .68
	var crit = random.randf() < lucky()
	var amount = roundi(attack() * mult * random.randf_range(.922, 1.09) * (1.73 if crit else 1.))
	if spirit.mirror >= 0:
		amount = mini(amount, spirit.hp - duel.floor_hp(spirit))
	if spirit.guardian >= 0:
		amount = mini(amount, spirit.hp - incursion.floor_hp(spirit))
	if spirit.keeper:
		amount = mini(amount, spirit.hp - rite.floor_hp(spirit))
		if amount <= 0:
			return {}
	var gate = mandate.threshold(self, spirit)
	if gate:
		amount = mini(amount, spirit.hp - gate)
	var dealt = mini(spirit.hp, amount)
	spirit.hurt = .161
	if spirit.dummy:
		wild.town.damage += dealt
	else:
		spirit.hp = maxi(0, spirit.hp - amount)
	if gate and spirit.hp == gate:
		mandate.bind(self, spirit)
	if source >= Thunder.BOLT:
		mandate.call_storm(self, spirit)
	if source not in [3, 8, Thunder.SKY, mandate.SOURCE]:
		power = minf(100., power + 5.)
	if not spirit.dummy and spirit.species != QUEEN and spirit.warning == 0.:
		spirit.dazed = maxf(spirit.dazed, (.244 if chain == 3 else .126) if source == 0 else .093)
		var n = incoming if not incoming.is_zero_approx() else (spirit.pos - pos).normalized()
		var push = .315 if source == 2 else (.436 if source == 0 and chain == 3 else .141)
		spirit.pos = border(spirit.pos + n * push)
	events.append(
		{
			"kind": "hit",
			"at": spirit.pos,
			"value": amount,
			"dealt": dealt,
			"critical": crit,
			"lethal": spirit.hp <= 0,
			"id": spirit.id,
			"slot": source,
			"height": spirit.chest_height() + spirit.lift(),
			"chain": chain,
			"path": arts.paths[source] if source >= 0 else 0,
			"beat": beat,
			"boss": spirit.species == QUEEN,
			"rig": spirit.rig(),
			"discharge": discharge,
			"direction":
			(
				incoming
				if not incoming.is_zero_approx()
				else (spirit.pos - pos).normalized() if spirit.pos != pos else face
			)
		}
	)
	var contact: Dictionary = events.back()
	if realm >= 6 and source >= 0 and beat >= 0:
		lineage.contact(self, spirit, discharge)
	if source >= 0 and hunts.equipped > 0:
		hunts.contact(self, contact)
	if awakening.style and source >= 0:
		awakening.contact(self, spirit, contact)
	if zone == 12:
		vault.contact(self, contact)
	if spirit.hp <= 0:
		fell(spirit)
	elif not spirit.dummy:
		Pressure.apply(self, spirit, source, beat, discharge, contact.direction)
	if source >= 0:
		runes.on_contact(self, spirit, source, discharge)
	return contact


func resolve(slot: int, tick: int):
	if slot >= Thunder.BOLT:
		thunder.strike(self, slot, tick)
		return
	var path = arts.paths[slot]
	var origin = aim if slot in [3, 7, 8] else pos
	if slot == 5:
		var was = hp
		hp = mini(max_health(), hp + roundi(max_health() * [.1, .2, .048][path]))
		shield = ceili(max_health() * [.23, .31, .128][path])
		protected_for = 4.3 if path == 1 else 3.
		events.append({"kind": "ward", "at": pos, "restored": hp - was, "shield": shield})
	events.append(
		{
			"kind": "effect",
			"slot": slot,
			"path": path,
			"tick": tick,
			"at": origin,
			"face": face,
			"chain": chain
		}
	)
	var n_hits = 0
	for s in foes:
		if s.hp <= 0 or s.veiled:
			continue
		var delta = s.pos - origin
		var dist = delta.length() - s.body()
		var dot = delta.normalized().dot(face)
		match slot:
			0:
				if (
					dist < (3.68 if path == 1 else 2.63)
					and (path == 1 or dot > -.36 or dist < .8 or chain == 3)
				):
					var bonus = [1., .91, 1.665 if s.species == QUEEN else 1.248][path]
					hit(s, [.99, 1.09, 1.593][chain - 1] * bonus, slot, tick)
					n_hits += 1
			1:
				var near = dist < [9.97, 10.14, 13.61][path]
				if near and (dot > [.731, .137, .962][path] or dist < 1.):
					hit(s, [1.924, 1.626, 3.186][path], slot, tick)
					if path == 1:
						s.pos = border(s.pos + delta.normalized() * .644)
					n_hits += 1
			2:
				if dist < [4.166, 5.651, 4.521][path]:
					hit(s, (1.43 if tick == 0 else 1.17) * [1., .922, 1.086][path], slot, tick)
					if path == 1:
						s.frost = .28 if s.species == QUEEN else 1.17
					if path == 2:
						s.embers = 3
						s.burn = .499
					n_hits += 1
			3:
				if dist < [4.893, 7.197, 3.22][path]:
					hit(s, [1.776, 1.46, 2.511][path], slot, tick)
					n_hits += 1
			4:
				if path == 2 and dist < 3.368:
					hit(s, 1.248, slot, tick)
					n_hits += 1
			5:
				if dist < [3.14, 3.761, 5.42][path]:
					hit(s, [1.034, .728, 2.647][path], slot, tick)
					if s.species != QUEEN:
						s.pos = border(s.pos + delta.normalized() * (2.163 if path == 2 else 1.057))
					n_hits += 1
			6:
				if (
					dist < [9.21, 6.45, 11.73][path]
					and (path == 1 or dot > (.883 if path == 2 else .626) or dist < 1.1)
				):
					hit(s, (1.381 if tick == 0 else 1.09) * [1., .86, 1.63][path], slot, tick)
					s.embers = [3, 5, 1][path]
					s.burn = .499
					n_hits += 1
			7:
				if dist < [4.27, 6.115, 3.786][path]:
					hit(s, [2.364, 1.891, 3.192][path], slot, tick)
					s.frost = [.475, .776, .203][path] if s.species == QUEEN else [1.678, 2.991, .468][path]
					if path == 2:
						power = minf(100., power + 15.)
					n_hits += 1
			8:
				if dist < [6.13, 9., 3.972][path]:
					var multiplier = [1.73, 1.73, 2.52][tick]
					if s.hp < s.maximum * .265:
						multiplier *= 1.397
					if path == 1 and s.species != QUEEN:
						s.pos = border(s.pos.move_toward(origin, 1.868))
					hit(
						s, multiplier * [1., .901, 1.677 if s.species == QUEEN else 1.253][path], slot, tick
					)
					n_hits += 1
	confirm(slot, n_hits)


func confirm(slot: int, n_hits: int, first = true):
	var path = arts.paths[slot]
	if n_hits > 0:
		if slot != 3 and first:
			power = minf(100., power + 6.)
		var restore_hp = 2
		if slot == 0:
			restore_hp = [2, 2 + ceili(max_health() * .009), 0][path]
		hp = mini(max_health(), hp + mini(n_hits, 3) * restore_hp)
		hit_count += n_hits


func fell(s: Spirit):
	if s.vessel:
		rite.release(self, s)
		return
	var big = s.species == QUEEN
	kills += 1
	if not isolated() and not s.keeper and not (big and wild.special()):
		quest_hit(zone, big)
	sessions += 1
	if s.local_kind >= 0:
		wild.plain.seen |= 1 << s.local_kind
	elif s.form != FieldFights.LOCAL:
		wild.book(zone).seen |= 1 << (wild.camp - 9)
	elif not isolated() and not s.keeper and not (big and wild.special()):
		journal.encounters[zone * 5 + s.species] += 1
	var gain = Spoils.experience(self, s.species)
	for i in 2:
		arts.meals[i] = maxi(0, arts.meals[i] - 1)
	if big or s.species == RARE:
		arts.cores += 1
		arts.insight += 2
	if kills % 9 == 0:
		arts.insight += 1
	if s.species in [ELITE, RARE] or (Atlas.roaming(zone) and kills % 7 == 0):
		arts.herbs += 1
	var jade = Spoils.FUNDS[s.species]
	funds += jade
	xp += gain
	power = minf(100., power + (33. if big else 11.))
	hp = mini(max_health(), hp + int(max_health() * (.34 if big else .119 if complete(2) else .069)))
	events.append(
		{"kind": "kill", "id": s.id, "at": s.pos, "gain": gain, "jade": jade, "species": s.species}
	)
	if s == selected:
		focus(null, false)
	while level < 99 and xp >= next_level():
		xp -= next_level()
		level += 1
		hp = max_health()
		events.append({"kind": "level", "value": level, "at": pos})
	if level == 99:
		xp = 0
	if s.keeper:
		rite.award(self, s)
	else:
		Spoils.award(self, s)
	runes.reward(self, s)
	if duel.active():
		boss = null
		hazards.clear()
		next_gate = 1.
		return
	if incursion.active():
		incursion.fell(self, s)
		return
	if wild.special():
		count += 1
		if count >= threshold():
			wild.finish(self)
		elif wild.camp == Atlas.Storm.TEMPLE and count == population():
			boss_ready = true
			returns.append({"slot": -1, "after": 1.21})
		return
	if big:
		if zone in Atlas.FIELDS and not isolated():
			wild.book(zone).mark(self, wild.camp)
		elif zone in Isles.FIELDS:
			cloud.clear(self)
		if not dungeon():
			reward_first(0)
		if zone == 0:
			best = maxi(best, stage)
			stage = mini(9999, stage + 1)
		else:
			prepare_wave()
		count = 0
		wave += 1
		next_gate = 2.241
		hazards.clear()
		boss = null
		events.append({"kind": "break", "stage": stage, "at": s.pos})
	elif not boss and not boss_ready and next_gate <= 0.:
		count += 1
		if count >= threshold():
			boss_ready = true
			returns.clear()
			returns.append({"slot": -1, "after": 1.073})
		else:
			if dungeon():
				if count == 4:
					if zone == 12:
						vault.stage = 1
					for j in threshold() - 4:
						returns.append({"slot": j, "after": .976 + .336 * j})
					events.append({"kind": "reinforce"})
			else:
				returns.append({"slot": s.slot, "after": random.randf_range(2.199, 3.785)})


func reward_first(tenths: int):
	patrol.finish(true)
	if not journal.victory(zone, tenths):
		return
	grant("first", 3, 4, 150 + Atlas.LEVEL[zone] * 7)


func grant(kind: String, shards: int, dust0: int, jade: int):
	seals[Atlas.LOOT[zone]] += shards
	dust += dust0
	funds += jade
	events.append(
		{
			"kind": kind,
			"zone": zone,
			"place": wild.camp,
			"ordeal": journal.ordeal,
			"at": pos,
			"jade": jade,
			"seals": shards,
			"dust": dust0
		}
	)


func hurt(amount: int):
	if amount <= 0 or immune > 0. or revive > 0.:
		return
	idle_time = 0.
	var n = maxi(1, roundi(amount * (1. - defense())))
	if shield > 0:
		var absorb = mini(shield, n)
		shield -= absorb
		n -= absorb
		events.append({"kind": "absorb", "at": pos, "value": absorb})
		if n == 0:
			return
	hp = maxi(hp - n, 0)
	power = minf(power + 8., 100.)
	events.append({"kind": "wound", "at": pos, "value": n})
	if hp > 0 and hp <= max_health() * .4 and arts.pills[0] > 0 and remedy_time <= .0:
		arts.pills[0] -= 1
		remedy_time = 12.
		var amount0 = roundi(max_health() * .3)
		hp += amount0
		events.append({"kind": "remedy", "restored": amount0, "at": pos})
	if hp > 0:
		hunts.protect(self)
		runes.on_wound(self)
	if hp == 0:
		lineage.pending.clear()
		mandate.beats = 0
		incursion.pursuit = .0
		thunder.reset()
		revive = 1.776
		downs += 1
		if dungeon():
			time_left = maxf(.0, time_left - 4.)
		pending = -1
		mode = -1
		running = false
		hazards.clear()
		events.append({"kind": "down", "at": pos})
		for spirit in foes:
			spirit.warning = 0.
			spirit.delay = 1.33
			spirit.active = false


func hazard(at: Vector2, radius: float, delay: float, dragon := false):
	var h = Hazard.new()
	h.dragon = dragon
	h.id = pulse_serial
	pulse_serial -= 1
	h.aim = border(at)
	h.radius = radius
	h.duration = delay
	h.warning = delay
	for other in hazards:
		if other.aim.distance_squared_to(h.aim) < 1.44:
			return
	hazards.append(h)
	events.append({"kind": "warning", "at": h.aim, "id": h.id, "time": delay, "radius": radius})


func invocation(s: Spirit):
	if s.keeper:
		if rite.pulse > 1.825 and hazards.is_empty():
			rite.volley(self, s)
			rite.pulse = 4.15
		else:
			hazard(pos, 1.996, .977)
		return
	var front = s.face
	var side = front.orthogonal()
	if Atlas.celestial(zone):
		mandate.invoke(self, s)
		return
	if s.area_boss:
		FieldFights.warning(self, s)
		return
	if s.species == QUEEN and wild.camp in Atlas.Storm.CHALLENGES:
		# Preserve a dodge lane between successive telegraphs. A storm eye
		# advances down the player's previous heading instead of tracking.
		match wild.camp:
			Atlas.Storm.TEMPLE:
				for j in 4:
					hazard(pos + front.rotated(j * PI * .5) * 4.31, 1.77, .99)
				hazard(pos, 2.17, 1.62)
				if s.phase_two:
					for j in 4:
						hazard(pos + front.rotated((j + .5) * PI * .5) * 4.73, 1.69, 2.13)
			Atlas.Storm.ALTAR:
				hazard(pos, 2.12, .93)
				for j in 6:
					hazard(pos + front.rotated((j + .5) * PI / 3.) * 4.15, 1.58, 1.26 + j * .136)
				if s.phase_two:
					hazard(pos - front * 3.53, 1.71, 2.18)
					hazard(pos + front * 3.53, 1.71, 2.18)
			Atlas.Storm.EYE:
				for j in 7 if s.phase_two else 5:
					var step = j - 2
					hazard(pos + side * step * 2.36 + front * sin(step * 1.7) * 1.78, 1.82, .86 + j * .213)
		return
	match s.skin():
		1:
			# A three-step line of roots, running beyond the original target.
			for j in 3:
				hazard(pos + front * (j * 2.68), 1.417, .931 + j * .264)
		2:
			# The wings mark two outlying flames before the centre erupts.
			for i in [-1, 1]:
				hazard(pos + side * 3.166 * i + front * .778, 1.721, .975)
			hazard(pos, 1.948, 1.404)
		3:
			# The swords close in from either side. At half life a delayed pair
			# covers both ends of the cross, leaving diagonal escape paths.
			for i in [-1, 1]:
				hazard(pos + side * 3.053 * i, 1.647, .947)
			hazard(pos, 1.976, 1.259)
			if s.hp * 2 <= s.maximum:
				for i in [-1, 1]:
					hazard(pos + front * 3.21 * i, 1.514, 1.593)

		5:
			for i in [-1, 1]:
				for j in 2:
					hazard(
						pos + side * i * (3.73 - 2.913 * j) + front * 2.74 * (1 - j), 1.636, .854 + j * .492
					)
		6:
			hazard(pos, 1.86, .88)
			for i in 5:
				hazard(pos + front.rotated(TAU * i / 5.) * 4.19, 1.585, 1.34 + i * .093)
		7:
			for i in 5:
				hazard(pos + side * (i - 2) * 2.643 + front * (i % 2) * 1.82, 1.866, .86 + i * .227)
		8:
			for j in 3:
				hazard(pos + front * (j - 1) * 3.7, 2.28, .944 + j * .281)
			if s.phase_two:
				for k in [-1, 1]:
					hazard(pos + side * 3.811 * k, 1.94, 1.779)
		9:
			for i in 7:
				hazard(
					pos + front.rotated((i - 3) * .474) * 5. - front * 5., 1.871, .892 + abs(i - 3) * .19
				)
		10:
			for i in 3:
				hazard(pos + side * (i - 1) * 2.917, 1.816, .912 + i * .283)
			if s.phase_two:
				hazard(pos - front * 3.11, 2.032, 1.734)
		11:
			for j in 6:
				hazard(pos + side.rotated(TAU * j / 6.) * 3.631, 1.763, .84)
			hazard(pos, 2.184, 1.683)
		12:
			for x in [-1, 0, 1]:
				for y in [-1, 0, 1]:
					if s.phase_two or (abs(x) == abs(y)):
						hazard(
							pos + front * y * 3.92 + side * x * 3.92,
							1.852,
							.87 + abs(y) * .45 + abs(x) * .17
						)
		13:
			for i in 7:
				hazard(pos + side * (i - 3) * 2.21, 1.481, .87 + abs(i - 3) * .227)
			if s.phase_two:
				for i in [-1, 1]:
					hazard(pos + front * 3.29 * i, 1.761, 1.598)
		14:
			for i in 8:
				hazard(pos + side.rotated(TAU * i / 8.) * (5.82 - i * .336), 1.864, .917 + i * .143)
			hazard(pos, 2.365, 1.191 if s.phase_two else 1.74)
			if s.phase_two:
				hazard(pos + front * 6.38, 2.36, 2.13)


func resolve_hazards(dt: float):
	if not boss or boss.frost > .0 or revive > .0:
		return
	for i in range(hazards.size() - 1, -1, -1):
		var h = hazards[i]
		h.warning = maxf(.0, h.warning - dt)
		if h.warning > 0.:
			continue
		hazards.remove_at(i)
		events.append(
			{"kind": "rupture", "at": h.aim, "zone": zone, "radius": h.radius, "dragon": h.dragon}
		)
		if h.aim.distance_squared_to(pos) < h.radius * h.radius:
			if immune > 0.:
				events.append({"kind": "evade", "at": pos})
			else:
				hurt(
					(
						duel.damage()
						if duel.active()
						else (
							incursion.damage()
							if incursion.active()
							else roundi(
								(
									[
										0.,
										57.,
										67.,
										92.,
										0.,
										71.,
										79.,
										85.,
										88.,
										91.,
										84.,
										91.,
										99.,
										111.,
										122.,
										102.,
										111.,
										117.,
										114.,
										122.,
										129.
									][zone]
									* (1. + minf(.114 * (tier() - 1), 12.))
								)
							)
						)
					)
				)
				# A reactive rune can break the boss or the last seal and cancel
				# all remaining warnings inside hurt().
				if revive > .0 or not boss or hazards.is_empty():
					return


func enemy_ai(s: Spirit, dt: float):
	s.age += dt
	s.moving = false
	s.hurt = maxf(0., s.hurt - dt)
	s.dazed = maxf(0., s.dazed - dt)
	s.conductive = maxf(.0, s.conductive - dt)
	if s.embers > 0 and revive <= .0:
		s.burn -= dt
		if s.burn <= 0.:
			s.burn += .499
			s.embers -= 1
			hit(s, .388, 6, -1)
			if s.hp <= 0:
				return
	if s.dummy:
		s.frost = maxf(.0, s.frost - dt)
	if s.vessel or s.beacon or s.dummy:
		s.pos = s.home
		return
	if s.veiled or mandate.sealed(s):
		s.face = s.pos.direction_to(pos)
		return
	if s.frost > 0.:
		s.frost = maxf(0., s.frost - dt)
		return
	if Pressure.advance(self, s, dt):
		return
	if s.mirror >= 0:
		duel.ai(self, s, dt)
		return
	if s.guardian >= 0:
		incursion.ai(self, s, dt)
		return
	var delta = pos - s.pos
	var dist = delta.length()
	var big = s.species == QUEEN
	if s.hp * 2 <= s.maximum and not s.phase_two and (zone >= 5 or big):
		s.phase_two = true
		if big:
			s.rate *= 1.32
			s.delay = minf(.51, s.delay)
			events.append({"kind": "fury", "at": s.pos, "id": s.id})
		if s.species == RARE:
			s.pos = border(s.pos + s.face.orthogonal() * 3.821)
			s.delay = .39
	# On the approach to a new clearing, keep the pack idle until the
	# player arrives or takes back control. Ongoing fights still resolve.
	if wild.camp >= 9 and not s.active and wild.target == wild.camp:
		return
	if auto_hunt and s.species in [ELITE, RARE] and s.age > .5:
		s.active = true
	if not s.active and (dist < 4.61 or (engaged and dist < 9.673)) and s.age > .445:
		Pressure.call_pack(self, s)
		s.active = true
	if revive > 0. or s.age < .391 or s.dazed > 0.:
		return
	if not s.active:
		var t = clock * .46 + s.id * 1.43
		var goal = s.home + Vector2(sin(t), .621 * cos(t * .72)) * .82
		s.pos = s.pos.move_toward(goal, .376 * dt)
		return
	if s.warning > 0.:
		s.warning = maxf(0., s.warning - dt)
		if s.warning == 0.:
			if big and zone != 0 and s.variant == 1:
				s.lunge = .234
				s.delay = .953 if s.phase_two else 1.563
				return
			var leap = s.species in [FOX, RARE] or (big and s.variant == 1)
			var impact = s.aim
			s.lunge = .234
			s.delay = random.randf_range(1.51, 2.37) if not big else .86 if s.phase_two else 1.079
			if s.affix == Pressure.SWIFT:
				s.delay *= .67
			events.append({"kind": "impact", "at": impact, "radius": s.radius, "id": s.id, "heavy": big})
			if impact.distance_to(pos) < s.radius:
				var strength = [22., 28., 62., 42., 33.][s.species] * (1. + minf(.114 * (tier() - 1), 12.))
				if s.affix == Pressure.FLAME:
					strength *= 1.27
				if immune > 0.:
					events.append({"kind": "evade", "at": pos})
				else:
					hurt(roundi(strength))
					force = (pos - impact).normalized() * (3.86 if big else 1.18)
			if leap:
				s.pos = s.pos.lerp(impact, .233)
		return
	if s.lunge > 0.:
		s.lunge = maxf(0., s.lunge - dt)
		if s.species in [FOX, RARE] or (big and zone == 0 and s.variant == 1):
			s.pos = s.pos.move_toward(s.aim - s.face * .735, dt * 5.3)
		return
	if dist > .022:
		s.face = delta / dist
	var reach = [1.586, 5.906, 2.243, 2.416, 4.031][s.species]
	if big and zone != 0 and s.variant == 0:
		reach = 8.973
	s.delay = maxf(0., s.delay - dt)
	if dist > reach + .093:
		s.pos += Pressure.gather(self, s, dist) * s.rate * dt
		s.moving = true
	elif s.delay <= 0.:
		if not Pressure.can_wind_up(self, s):
			s.delay = .19 + .043 * (s.id % 4)
			return
		s.variant = (s.variant + 1) % 3
		s.duration = [.489, .789, .936, .821, .652][s.species]
		s.radius = [1.046, 1.657, 3.133, 2.247, 1.563][s.species]
		if big and s.variant == 0:
			s.radius = 4.347
		s.aim = s.pos if big and s.variant != 1 else pos
		if s.species == ELITE and s.variant == 0:
			s.aim = s.pos
			s.radius = 3.211
		if s.species == RARE:
			s.rate = 5.93 if s.affix == Pressure.SWIFT else 4.832
		if s.affix == Pressure.FLAME:
			s.radius *= 1.33
			s.duration += .19
		if big and s.phase_two:
			s.duration *= .86
		s.warning = s.duration
		if big and zone != 0 and s.variant == 1:
			invocation(s)
			return
		events.append({"kind": "warning", "at": s.aim, "id": s.id, "time": s.duration, "radius": s.radius})
	elif s.species != WICK and dist < reach * .764:
		s.pos -= s.face * .776 * dt


func avoid(dt: float):
	for i in foes.size():
		var a = foes[i]
		if a.hp <= 0 or a.dummy:
			continue
		for j in range(i):
			var b = foes[j]
			var diff = a.pos - b.pos
			var d2 = diff.length_squared()
			var safe = (a.body() + b.body()) * 1.664
			if d2 >= safe * safe:
				continue
			var len0 = sqrt(d2)
			var away = diff / len0 if len0 > .001 else Vector2.RIGHT
			var push = away * ((safe - len0) * minf(.495, dt * 6.68))
			if a.warning <= 0.:
				a.pos += push
			if b.warning <= 0.:
				b.pos -= push
		var delta = a.pos - pos
		var safe_dist = a.body() + .434
		if delta.length() < safe_dist and a.warning <= 0. and mode != 4:
			var away = delta.normalized() if delta.length() > .011 else -face
			a.pos = a.pos.lerp(pos + away * safe_dist, minf(1., dt * 12.03))
		a.pos = border(a.pos)


func escape_direction() -> Vector2:
	var best = -INF
	var path = face
	for i in 12:
		var option = face.rotated(TAU * i / 12.)
		var target = border(pos + option * 3.176)
		var safe = 6.
		for h in hazards:
			safe = minf(safe, target.distance_to(h.aim) - h.radius)
		var score = safe + .113 * target.distance_to(pos) - .118 * boss.pos.distance_to(target)
		if score > best:
			best = score
			path = option
	return path


func decide_automatic() -> int:
	if cooldowns[4] <= 0.:
		for h in hazards:
			if .0 < h.warning and h.warning <= .246 and h.aim.distance_to(pos) < h.radius + .131:
				dodge_vector = escape_direction()
				return 4
		for spirit in foes:
			if spirit == boss and zone != 0 and spirit.variant == 1:
				continue
			if (
				spirit.warning > .022
				and spirit.warning < .197
				and spirit.aim.distance_to(pos) < spirit.radius
				and (spirit.species == QUEEN or hp < max_health() * .512)
			):
				var out = (pos - spirit.aim).normalized()
				if out.length_squared() < .45:
					out = (pos - spirit.pos).normalized()
				if out.length_squared() < .45:
					out = -face
				if border(pos + out * 3.).distance_to(pos + out * 3.) > .2:
					out = -pos.normalized()
				dodge_vector = out
				return 4
	var near = nearest()
	if not near:
		return -1
	if (
		not selected
		or not foes.has(selected)
		or selected.hp <= 0
		or (selected != boss and pos.distance_to(selected.pos) > pos.distance_to(near.pos) + 1.342)
	):
		selected = near
	if boss and not boss.veiled and pos.distance_to(boss.pos) < 6.53:
		selected = boss
	var d = pos.distance_to(selected.pos) - selected.body()
	if not awakening.order.is_empty():
		if realm >= 1 and cooldowns[5] <= .0 and hp < max_health() * .41:
			return 5
		return awakening.pick(self, d)
	if realm >= 1 and cooldowns[5] <= .0 and (hp < max_health() * .753 or d < 2.763 and boss):
		return 5
	var lightning = thunder.recommend(self, d)
	if lightning >= 0 and arts.style == 0:
		return lightning
	if realm >= 4 and cooldowns[8] <= .0 and d < 8.7 and (boss or foes.size() >= 3):
		return 8
	if d < 8.8 and cooldowns[3] <= 0. and power >= 100.:
		return 3
	if realm >= 3 and cooldowns[7] <= .0 and d < 7.337:
		return 7
	if realm >= 2 and cooldowns[6] <= .0 and d < 8.61:
		return 6
	if lightning >= 0:
		return lightning
	if d < 3.253 and cooldowns[2] <= 0.:
		return 2
	if d < 8.832 and cooldowns[1] <= 0.:
		return 1
	if d <= 1.917:
		return 0
	return -1


func approach(dt: float, move: Vector2, holding: bool) -> bool:
	# Only commit to a short run. WASD, dodge and any new skill take
	# precedence, and distant enemies never pull a tap across the map.
	if mode >= 0 or auto_hunt or pursuing or pending > 0 or (zone == 4 and wild.town.drill == .0):
		closing_in = false
		return false
	if move.length_squared() > .021:
		if closing_in:
			pending = -1
		closing_in = false
		return false
	if pending != 0 and not holding:
		closing_in = false
		return false
	var target = nearest()
	if not target:
		return false
	var d = pos.distance_to(target.pos) - target.body()
	if d <= 3.383 or d > 7.98:
		return false
	if not closing_in:
		grace = maxf(grace, .832)
	closing_in = true
	engaged = true
	face = steer(pos, target.pos)
	pos += face * 6.448 * dt
	running = true
	clip = "Run"
	return true


func act(dt: float, move: Vector2, holding: bool):
	if wild.walking():
		if move.length_squared() > .021 or holding:
			cloud.cancel()
			wild.cancel()
		elif mode < 0:
			wild.move(self, dt)
			return
	if move.length_squared() > .021:
		if auto_hunt:
			set_auto(false)
		pursuing = false
		engaged = true
	if auto_hunt and mode < 0 and mandate.active():
		mandate.pilot(self, dt)
		return
	if approach(dt, move, holding):
		return
	var decision = decide_automatic() if auto_hunt else -1
	if decision == 4 and mode != 4 and immune <= 0.:
		cast(4)
	if pending >= 0 and mode < 0 and cooldowns[pending] <= 0.:
		if pending != 3 or power >= 100.:
			cast(pending)
	if mode < 0:
		var chase = (auto_hunt or pursuing) and selected and selected.hp > 0
		if decision >= 0:
			cast(decision)
		elif chase and pos.distance_to(selected.pos) < 1.91 + selected.body():
			cast(0)
		elif (
			holding and not chase and (zone != 4 or wild.town.drill > .0) and move.length_squared() <= .021
		):
			cast(0)
		elif chase:
			move = steer(pos, selected.pos)
	if mode < 0:
		if move.length_squared() > .001:
			face = move.normalized()
			running = true
			pos += move.limit_length(1.) * (cloud.speed(self, face) if cloud.flying else 6.448) * dt
			clip = "Run"
		else:
			running = false
			clip = "Idle"
		return
	if cloud.flying and mode != 4 and mode != Thunder.DASH and move.length_squared() > .02:
		pos += move.limit_length(1.) * 6.85 * dt
	elapsed += dt
	var f = elapsed / span
	if mode == 4:
		if arts.paths[4] == 2 and not struck:
			struck = true
			resolve(4, 0)
		pos += glide * dt * (16.1 - 8.32 * f)
	else:
		if mode >= Thunder.BOLT:
			thunder.move(self, f)
		if mode == 0 and f < .452:
			var room = maxf(.0, aim.distance_to(pos) - 1.556)
			var step = lerpf(2.48 if chain == 3 else 1.905, 8.54, smoothstep(.31, 1.56, room))
			pos += face * minf(step * dt, room)
		if mode == 1 and f < .47 and aim.distance_to(pos) > 2.421:
			pos += face * 4.45 * dt
		if not struck and f >= MIDPOINT[mode]:
			struck = true
			resolve(mode, 0)
		if ((mode in [2, 3, 6, 8] and f > .722) or (mode == Thunder.SKY and f >= .572)) and not second:
			second = true
			resolve(mode, 1)
		if ((mode in [3, 8] and f > .904) or (mode == Thunder.SKY and f >= .796)) and not third:
			third = true
			resolve(mode, 2)
	if f >= 1.:
		mode = -1
		clip = "Idle"


func advance(delta: float, move = Vector2.ZERO, holding = false):
	var remaining = delta
	while remaining > .000001:
		var dt = minf(1. / 60., remaining)
		remaining -= dt
		tick(dt, move, holding)


func tick(dt: float, move: Vector2, holding: bool):
	if patrol.active():
		if move.length_squared() > .021:
			set_auto(false)
		elif patrol.leaving():
			patrol.delay = maxf(.0, patrol.delay - dt)
			if patrol.ready():
				# A straggler killed after its leader can still have pickups in flight.
				settle()
				return
	clock += dt
	if Atlas.celestial(zone):
		cloud.tick(self, dt)
	# The story's final duels use a separate clock and leave the world on hold.
	if (
		zone != 4
		and not Atlas.celestial(zone)
		and not rite.active()
		and not duel.active()
		and (not result or auto_hunt)
	):
		hunts.advance(self, dt)
	if zone in Atlas.FIELDS and not isolated():
		wild.tick(self, dt)
	if dungeon():
		if result:
			if move.length_squared() > .021:
				set_auto(false)
			if auto_hunt:
				again -= dt
				if again <= 0.:
					retry()
			return
		time_left -= dt
		if time_left <= 0.:
			time_left = 0.
			conclude(false)
			return
	for i in cooldowns.size():
		cooldowns[i] = maxf(0., cooldowns[i] - dt)
	chain_time = maxf(0., chain_time - dt)
	immune = maxf(0., immune - dt)
	protected_for = maxf(.0, protected_for - dt)
	if protected_for <= 0.:
		shield = 0
	grace -= dt
	if grace <= 0.:
		pending = -1
	idle_time += dt
	if revive > 0.:
		revive = maxf(0., revive - dt)
		if revive == 0.:
			pos = (
				Vector2(.0, 7.4)
				if isolated()
				else (wild.anchor(self) if wild.camp > 0 else Atlas.stop(zone))
			)
			hp = max_health()
			face = Vector2.UP
			immune = 2.351
			power = 100.
			clip = "Idle"
			events.append({"kind": "revive", "at": pos})
	else:
		if idle_time > 4.6 and hp < max_health():
			heal_time -= dt
			if heal_time <= 0.:
				heal_time = .5
				hp = mini(max_health(), hp + ceili(max_health() * .019))
		if not awakening.pair.is_empty():
			awakening.switch_for(self)
		act(dt, move, holding)
		thunder.tick(self)
		mandate.tick(self, dt)
		if awakening.style:
			awakening.tick(self, dt)
		runes.tick(self)
		if hunts.equipped >= 0:
			hunts.pulse(self, dt)
		if realm >= 5:
			lineage.tick(self, dt)
		companion(dt)
		if Atlas.roaming(zone) and not isolated():
			pos = border(wild.constrain(self, pos + force * dt))
		else:
			pos = border(pos + force * dt)
		if not isolated() and (zone in Atlas.FIELDS or zone == 4):
			find_marks()
		if Atlas.roaming(zone) and not isolated():
			wild.look(self)
		force = force.lerp(Vector2.ZERO, minf(dt * 10.446, 1.))
	if wild.town.drill > .0:
		if wild.town.drill <= dt or pos.distance_squared_to(wild.town.W.STOPS[wild.town.YARD]) > 16. * 16.:
			end_drill()
		else:
			wild.town.drill -= dt
	if zone == 12:
		vault.advance(self, dt)
	if not hazards.is_empty():
		resolve_hazards(dt)
	for i in range(foes.size() - 1, -1, -1):
		var s = foes[i]
		if s.hp > 0:
			enemy_ai(s, dt)
		if s.hp <= 0:
			foes.remove_at(i)
	if rite.active():
		rite.tick(self, dt)
	if duel.active():
		duel.tick(self, dt)
	if incursion.active():
		incursion.tick(self, dt)
	avoid(dt)
	for i in range(returns.size() - 1, -1, -1):
		returns[i].after -= dt
		if returns[i].after <= 0.:
			spawn(returns[i].slot)
			returns.remove_at(i)
	for item in pickups:
		item.after -= dt
	while not pickups.is_empty() and pickups[0].after <= 0.:
		equip(pickups.pop_front())
	if next_gate > 0.:
		if dungeon():
			next_gate = .0
			conclude(true)
			return
		next_gate = maxf(0., next_gate - dt)
		if next_gate == 0.:
			thunder.reset()
			for s in foes:
				events.append({"kind": "retire", "id": s.id, "at": s.pos})
			foes.clear()
			selected = null
			pursuing = false
			boss_ready = false
			count = 0
			for i in population():
				returns.append({"slot": i, "after": .072 + i * .224})
			events.append({"kind": "round", "stage": stage})
