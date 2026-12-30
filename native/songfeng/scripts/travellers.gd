extends Node3D
## A local cast, never party members or network players. All routing is
## deterministic and independent of Trial's seed, loot and combat clock.
const Atlas = preload("res://scripts/atlas.gd")
const Wayfarer = preload("res://scripts/wayfarer.gd")
# Name, disposition, address to the player, remark, sword light.
const ROSTER = [
	["谢无咎", "沉静", "道友，前路多保重。", "竹谷有鹿，听水声就能找到。", Color("#58fbe4")],
	["陆绛绡", "好胜", "可敢与我比一比剑？", "听说啸月岭的狼王又来了。", Color("#ff8142")],
	["裴行远", "温厚", "小友，碑上的字可看懂了？", "问道须趁早，归来好饮茶。", Color("#99dcff")],
	["苏问萤", "灵巧", "借过，别踩着药草啦。", "这篮泽兰正好配一炉丹。", Color("#a4f193")],
	["唐照野", "豪爽", "来日同去会一会铁甲雪熊！", "阿砚，再帮我磨一磨刀。", Color("#ffba41")],
	["顾疏桐", "清冷", "此地风凉，添件衣裳。", "渡口落花，又是一年。", Color("#cababf")],
	["晏青禾", "健谈", "方才那道剑光你看见了吗？", "雪岭的白鹿，我画下来了。", Color("#6e9fff")],
	["白霁月", "洒脱", "乘风而去，后会有期。", "天晴，宜御剑。", Color("#ffe6a2")],
]
# Waypoints wind through the two gates, around the stone and up to the
# smith and fruit stalls. Starts and preferred sides keep foot traffic varied.
const ROAD = [
	Vector2(-1.93, 12.68),
	Vector2(-1.72, 17.67),
	Vector2(1.84, 17.59),
	Vector2(2.11, 13.56),
	Vector2(3.02, 8.73),
	Vector2(3.661, 4.37),
	Vector2(6.25, .31),
	Vector2(5.71, -2.46),
	Vector2(2.54, -4.06),
	Vector2(2.8, -8.1),
	Vector2(2.275, -13.1),
	Vector2(1.64, -17.5),
	Vector2(-1.721, -17.58),
	Vector2(-2.43, -12.7),
	Vector2(-3.946, -8.3),
	Vector2(-3.48, -4.51),
	Vector2(-7.47, -1.48),
	Vector2(-7.14, 1.32),
	Vector2(-3.19, 3.95),
	Vector2(-2.326, 8.171)
]
const STARTS = [0, 3, 8, 17, 6, 14, 10]
const PACES = [1.294, 1.691, 1.081, 1.582, 1.407, 1.171, 1.464]
const DAILY = [1, 1, -1, -1, 1, -1, 1]
const STOPS = [[1, 9], [7, 13], [8, 18], [0, 16, 19], [6, 12], [5, 16], [2, 11, 17]]
const Encounter = preload("res://scripts/encounters.gd")
const TEAMS = [[0, 6], [3, 5], [1, 4], [6, 1], [4, 0], [5, 2], [2, 4]]
var hunts = []
var guests = []
var flyer
var age = .0
var zone = -1
var quality = -1
var hush = .0
var combat = false
var flyover = Vector2.ZERO
var outskirts = 0


func clear():
	for duel in hunts:
		duel.free()
	hunts.clear()
	for guest in guests:
		guest.free()
	guests.clear()
	flyer = null
	flyover = Vector2.ZERO
	outskirts = 0
	hide()
	age = .0
	hush = .0
	combat = false
	zone = -1
	quality = -1


func actor(app, id: int):
	var guest = Wayfarer.new()
	add_child(guest)
	guest.setup(app, id, ROSTER[id][4])
	guests.append(guest)
	return guest


func configure(app):
	var q = app.profile.options.quality
	var district = app.game.zone
	if (
		app.camera_mode == "home"
		or not app.profile.options.visitors
		or Atlas.celestial(district)
		or district in Atlas.DUNGEONS
		or app.game.duel.active()
	):
		if zone >= 0:
			clear()
		hide()
		return
	if zone != district or quality != q:
		clear()
		zone = district
		quality = q
		position = Atlas.ORIGINS[zone]
		if zone == Atlas.TOWN:
			for i in [4, 6, 7][q]:
				var guest = actor(app, i)
				var origin = STARTS[i]
				guest.address = posmod(origin + DAILY[i], ROAD.size())
				guest.at(zone, ROAD[origin])
				guest.face(ROAD[guest.address] - ROAD[origin], 1.)
				if i in [3, 4]:
					live(guest, origin)
				else:
					guest.perform("Walk", PACES[i] / 1.38)
					guest.anim.advance(.167 * i)
		elif zone in Atlas.FIELDS:
			var team = TEAMS[Atlas.FIELDS.find(zone)]
			for index in 1 if q == 0 else 2:
				var hunter = actor(app, team[index])
				var duel = Encounter.new()
				add_child(duel)
				duel.setup(app, hunter, index, arena(app, index))
				hunts.append(duel)
		flyer = actor(app, 7)
		flyer.perform("Fly")
		flyer.hide()
	visible = app.camera_mode == "play"
	if visible:
		step(.0, app)


func overland(app):
	var g = app.game
	var site = g.wild.camp
	if site not in Atlas.Storm.CAMPS:
		return
	site = site if site >= 9 else 0
	if site == outskirts:
		return
	outskirts = site
	for duel in hunts:
		duel.relocate(arena(app, duel.slot) if site == 0 else clearing(g, site, duel.slot))


func clearing(g, site, index):
	# Set the sparring pair to the side of the player's hunt and leave clear
	# ground for both a charge and retreat. Only recompute when changing camp.
	var centre = g.wild.location(zone, site)
	var facing = Vector2(-1., -1.) if index == 0 else Vector2(1., -1.)
	for radius0 in [19., 25., 15., 29., 11.]:
		for k in 24:
			var shift = ceili(k * .5) * (-1 if k % 2 else 1)
			var v = centre + facing.normalized().rotated(shift * TAU / 24.) * radius0
			if v.length() > Atlas.edge(zone, v) - 6.:
				continue
			if zone == Atlas.Storm.ZONE:
				if not Atlas.Groves.free_ground(v, 6.2):
					continue
			elif not Atlas.District.at(zone).free_ground(v, 6.2):
				continue
			if index and hunts[0].origin.distance_to(v) < 12.:
				continue
			var clear = true
			for axis in [Vector2.UP, Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]:
				if not g.wild.path.is_open(zone, v, v + axis * 5.91):
					clear = false
					break
			if clear:
				return v
	return Atlas.bound(zone, centre + facing.normalized() * 12.)


func arena(app, index: int) -> Vector2:
	# Pick open patches to either side of the arrival path, outside the
	# marked groves, quest seals and the player's initial spawn groups.
	var stop = Atlas.stop(zone)
	var result = Vector2.ZERO
	var highest = -INF
	for side in [1., -1.]:
		for x in [5., 8., 11., 14.]:
			for z in [10., 14., 18., 22.]:
				var p = stop + Vector2(x * side, -z)
				if Atlas.bound(zone, p).distance_to(p) > .01:
					continue
				var room = p.distance_to(app.game.pos)
				for foe in app.game.foes:
					room = minf(room, p.distance_to(foe.pos))
				for stand in Atlas.groves(zone):
					room = minf(room, p.distance_to(Vector2(stand.x, stand.y)) - stand.z)
				for mark in Atlas.LANDMARKS:
					room = minf(room, p.distance_to(mark))
				for other in hunts:
					room = minf(room, p.distance_to(other.origin) - 8.7)
				var quality0 = (
					minf(room, 8.) - .24 * absf(z - (11. if index == 0 else 17.)) - .33 * (x - 5.)
				)
				if quality0 > highest:
					result = p
					highest = quality0
	return result


func live(guest, stop: int):
	var i = guest.identity
	guest.wait = 2.7 + .49 * (i % 3)
	var look = Vector2.ZERO if stop in [8, 18] else ROAD[stop] + guest.heading
	if stop in [6, 7]:
		look = Vector2(9.6, -1.)
	elif stop in [16, 17]:
		look = Vector2(-10.8, -1.)
	guest.heading = (look - ROAD[stop]).normalized()
	var clip = "Gather" if i == 3 else "Bow" if i in [2, 5] else "Rest"
	guest.perform(clip, 1., true)
	if guest.talk_cooldown <= 0.:
		guest.say(ROSTER[i][3])


func conversation(guest, app):
	if guest.talk_cooldown > .0 or hush > .0:
		return
	var p = Atlas.xz(guest.position)
	var i = guest.identity
	var near = app.game.pos - p
	if near.length() < 4.17 and near.length() > 1.03:
		guest.heading = near.normalized()
		guest.wait = 2.344
		guest.perform("Bow" if i not in [1, 4] else "Rest", 1., true)
		guest.say(ROSTER[i][2])
		hush = 4.73
		return
	for other in guests:
		if other == guest or other == flyer or other.wait > 0. or other.talk_cooldown > .0:
			continue
		var d = Atlas.xz(other.position) - p
		if d.length() > 2.841 or d.length() < 1.2 or other.heading.dot(guest.heading) > -.61:
			continue
		guest.heading = d.normalized()
		other.heading = -guest.heading
		guest.perform("Bow", 1., true)
		other.perform("Bow", .91, true)
		guest.wait = 2.272
		other.wait = 2.504
		guest.say(ROSTER[i][3])
		other.talk_cooldown = 7.87
		hush = 4.47
		break


# Keep the same crowd budget as the old town. Walkers outside the visible
# neighbourhood rejoin on a real road. Do not create new rigs during travel.
func street(guest, app):
	var g = app.game
	var i = guest.identity
	var pos = g.pos
	if not guest.lane.is_empty() and pos.distance_squared_to(guest.neighbourhood) < 32. * 32.:
		return
	var distant = Atlas.xz(guest.position).distance_squared_to(pos)
	if pos.length_squared() < 30. * 30.:
		if guest.lane.is_empty() or distant < 30. * 30.:
			return
		guest.lane.clear()
		guest.at(zone, ROAD[STARTS[i]])
		guest.address = posmod(STARTS[i] + DAILY[i], ROAD.size())
		guest.wait = .0
		guest.speech = ""
		return
	if distant < 43. * 43.:
		return
	var closest = INF
	var path = PackedVector2Array()
	var point = Vector2.ZERO
	var forward = DAILY[i]
	var bias = Vector2.RIGHT.rotated(i * 2.39) * float(3 + i)
	var lean = [1., -1.2, .4, -.6, -1.74, 1.66, .88][i]
	for road in Atlas.District.at(zone).roads:
		var axis = road[0].direction_to(road[1])
		var side = axis.orthogonal() * lean
		var c = Geometry2D.get_closest_point_to_segment(pos + bias, road[0], road[1]) + side
		var gap = c.distance_squared_to(pos + bias)
		if gap >= closest:
			continue
		var a = c.move_toward(road[0] + side, 19. + i * .93)
		var b = c.move_toward(road[1] + side, 20. + i * .813)
		if a.distance_squared_to(b) < 12. * 12. or not g.wild.path.is_open(zone, a, b):
			continue
		path = PackedVector2Array([a, b])
		var offset = [8., 12., 16., -10., -15., -18., 19.][i]
		point = Geometry2D.get_closest_point_to_segment(c - axis * offset * forward, a, b)
		if point.distance_to(pos) < 4.:
			point = a if a.distance_squared_to(pos) > b.distance_squared_to(pos) else b
		closest = gap
	if not path.is_empty():
		guest.neighbourhood = pos
		guest.lane = path
		guest.at(zone, point)
		guest.wait = .0
		guest.speech = ""
		guest.address = 1 if forward > 0 else 0
		if guest.lane[guest.address].distance_squared_to(point) < 1.:
			guest.address = 1 - guest.address
		guest.face(guest.lane[guest.address] - point, 1.)


func stroll(guest, dt: float, app):
	street(guest, app)
	var i = guest.identity
	var p = Atlas.xz(guest.position)
	guest.wait = maxf(.0, guest.wait - dt)
	if guest.wait <= .0:
		conversation(guest, app)
	if guest.wait <= .0:
		var goal = ROAD[guest.address] if guest.lane.is_empty() else guest.lane[guest.address]
		var delta = goal - p
		var stride = delta.normalized()
		# Yield to the player. Pass other walkers on the right. This offset
		# affects the traveller alone, never a hero's navigation or targeting.
		var drift = avoid(p, app.game.pos, stride)
		for other in guests:
			if other != guest and other != flyer:
				drift += avoid(p, Atlas.xz(other.position), stride)
		guest.speed = move_toward(guest.speed, PACES[i], dt * 5.61)
		var aim = (stride + drift).normalized()
		var next = Atlas.bound(zone, p + aim * minf(delta.length(), guest.speed * dt))
		guest.face(aim, dt)
		guest.at(zone, next)
		var pace = p.distance_to(next) / maxf(dt, .001)
		guest.perform("Walk", clampf(pace / 1.38, .17, 1.46))
		if delta.length() < .365 or (delta.length() < 1.14 and drift.length() > .491):
			var stop = guest.address
			if guest.lane.is_empty():
				guest.address = posmod(stop + DAILY[i], ROAD.size())
				if stop in STOPS[i]:
					live(guest, stop)
			else:
				guest.address = 1 - stop
				guest.wait = 1.61 + .68 * (i % 3)
				guest.perform("Gather" if i == 3 else "Rest")
	else:
		guest.speed = .0
		guest.face(guest.heading, dt)
		if guest.wait < .581 and guest.action != "Rest":
			guest.perform("Rest")
	guest.pose(dt, app)


func avoid(p: Vector2, other: Vector2, stride: Vector2) -> Vector2:
	var v = other - p
	if v.length_squared() > 3.15 or v.dot(stride) < -.092:
		return Vector2.ZERO
	var side = stride.orthogonal()
	var sign0 = -1. if side.dot(v) > .19 else 1.
	return side * sign0 * 1.8 * (1. - smoothstep(.37, 1.756, v.length()))


func passing(dt: float, app):
	var period = 24.63
	var t = age + 2.23
	var lap = floori(t / period)
	var seconds = fposmod(t, period)
	if seconds < dt or age <= dt:
		flyover = app.game.pos if Atlas.expanded(zone) and app.game.pos.length() > 32. else Vector2.ZERO
	flyer.visible = seconds < 9.166
	if not flyer.visible:
		return
	var dir = (
		Vector2.DOWN if zone == Atlas.TOWN else Vector2.RIGHT.rotated(.396 + .181 * zone + lap * 1.297)
	)
	if lap % 2:
		dir = -dir
	var center = Vector2(1.61, 0.) if zone == Atlas.TOWN else Vector2(.0, -7.611)
	var p = flyover + center + dir * (seconds - 4.583) * 11.87
	var altitude = (6.15 + 6.4 * smoothstep(11., 25., absf(p.y))) if zone == Atlas.TOWN else 4.77
	var top = app.land.regions.clearance(p + Atlas.xz(position)) - position.y
	var h = maxf(altitude + .614 * sin(seconds * 1.04), top + .88)
	flyer.position = Vector3(p.x, h, p.y)
	flyer.face(dir, 1.)
	flyer.rotation.z = .122 * sin(t * 1.739)
	flyer.pose(dt, app)


func step(dt: float, app):
	if not visible or guests.is_empty():
		return
	age += dt
	hush = maxf(.0, hush - dt)
	passing(dt, app)
	if not hunts.is_empty():
		overland(app)
	for duel in hunts:
		duel.step(dt, app)
	if zone == Atlas.TOWN:
		for guest in guests:
			if guest != flyer:
				stroll(guest, dt, app)


func needs_clear_view(game) -> bool:
	# Trial.engaged also records ordinary movement and stays set for the
	# rest of a visit. Only active threats should interrupt sightseeing.
	if zone == Atlas.TOWN:
		return game.wild.town.drill > .0
	if zone not in Atlas.FIELDS:
		return false
	if game.mode >= 0 or game.revive > .0 or not game.hazards.is_empty():
		return true
	for foe in game.foes:
		if foe.hp <= 0:
			continue
		if foe.warning > .0 or foe.lunge > .0:
			return true
		if foe.active and foe.pos.distance_squared_to(game.pos) < 100.:
			return true
	return false


func compose(cam: Camera3D, hero: Vector3, game):
	# A passerby between camera and protagonist should never conceal a tell.
	if not visible:
		return
	combat = needs_clear_view(game)
	var eye = Atlas.xz(cam.global_position)
	var line = Atlas.xz(hero) - eye
	var span = maxf(.01, line.length_squared())
	for guest in guests:
		if guest == flyer:
			continue
		var offset = Atlas.xz(guest.global_position) - eye
		var u = offset.dot(line) / span
		var overlap = u >= 0. and u <= 1. and (offset - u * line).length_squared() < .973
		guest.visible = not overlap and offset.length_squared() > 1.917
		if (
			zone == Atlas.TOWN
			and combat
			and Atlas.xz(guest.position).distance_squared_to(Atlas.District.Wards.STOPS[6]) < 12. * 12.
		):
			guest.hide()

	for duel in hunts:
		duel.frame(eye - Atlas.xz(position), Atlas.xz(hero - position), combat)


func draw_labels(h, occupied: Array):
	if not visible or combat:
		return
	var cam = h.app.camera
	var spoken = false
	for guest in guests:
		if not guest.visible or guest == flyer:
			continue
		var center = guest.global_position + Vector3.UP * guest.scale.y * 2.586
		var dist = h.app.hero.position.distance_to(guest.global_position)
		if dist > (23.4 if zone != Atlas.TOWN else 16.4) or cam.is_position_behind(center):
			continue
		var p = cam.unproject_position(center)
		if (
			p.y < 112.
			or p.y > h.height - 157.
			or absf(p.x - h.cx) < 238. and h.banner_age > 0. and p.y < h.height * .192 + 121.
		):
			continue
		var voice = not spoken and not guest.speech.is_empty() and dist < 8.421
		var text = ROSTER[guest.identity][0]
		if zone != Atlas.TOWN:
			for duel in hunts:
				if duel.actor == guest:
					text += " · " + duel.caption()
		elif dist < 6.1:
			text += "  ·  " + ROSTER[guest.identity][1]
		var w = 16. * text.length() + 27.
		if voice:
			w = maxf(w, guest.speech.length() * 16. + 21.)
		var box = Rect2(p.x - w * .5, p.y - 61. if voice else p.y - 26., w, 61. if voice else 26.)
		if (
			box.position.x < 14.
			or box.end.x > h.width - 14.
			or box.position.y < 246. and (box.position.x < 407. or box.end.x > h.width - 464.)
		):
			continue
		if occupied.any(func(old): return old.intersects(box)):
			continue
		occupied.append(box)
		h.slot(Rect2(box.position.x, p.y - 26., w, 25.), Color(h.VOID, .618), Color(h.JADE, .317), 4.)
		h.words(text, p.x, p.y - 14., 16, h.JADE, h.HEAVY)
		if voice:
			spoken = true
			h.slot(Rect2(box.position.x, p.y - 61., w, 32.), Color(h.VOID, .856), Color(h.GOLD, .369), 5.)
			h.words(guest.speech, p.x, p.y - 46., 16, h.WHITE, h.TEXT)
