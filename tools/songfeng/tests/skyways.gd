extends "practice.gd"
## Check the same walkable surface and wind lanes used for sky islands and map ink.

const A = Trial.Atlas


func traverse(s, z, from, path, goal):
	var p: Vector2 = from
	var length = 0.
	for q in path:
		var start = p
		var distance = start.distance_to(q)
		var steps = maxi(1, ceili(distance / 1.4))
		for n in range(1, steps + 1):
			var next = start.lerp(q, float(n) / steps)
			check(
				A.can_land(z, next),
				"walking guide crossed cloud %d at %s" % [z, str(next.snapped(Vector2.ONE * 5))]
			)
			check(absf(A.level(z, next) - A.level(z, p)) < .82, "walkable bridge grade")
			p = next
		length += distance
	check(p.distance_to(s.site(z, goal)) < .1 and length < 1300., "ground path arrives")


func explore(s):
	check(A.ORIGINS.size() == 15 and A.CAMPAIGN.size() == 14, "mortal realm left intact")
	var names = {}
	for z in s.ZONES:
		check(A.celestial(z) and A.dungeon(z) == (z in s.HALLS), "realm and hall classification")
		check(A.name_of(z) == s.NAMES[z - 15] and not A.name_of(z).is_empty(), "destination")
		check(A.OPPONENTS[z].size() == 5 and A.REQUIRED[z] >= 48 and A.RANK[z] == 4, "realm content")
		check(A.seek(A.xz(A.origin(z))) == -1, "human flight kept separate")
		check(A.local_point(z, A.world(z, A.stop(z))).is_equal_approx(A.stop(z)), "world roundtrip")
	for z in s.FIELDS:
		check(s.CAMPS.size() == 12 and s.COURTS.size() == 13 and A.roaming(z), "twelve hunts and an altar")
		check(A.can_land(z, A.stop(z)) and not A.can_land(z, Vector2(240, 90)), "solid island and open sky")
		check(s.air(Vector2(800, -700)) == Vector2(250, -200), "flight reaches edge")
		for i in s.COURTS:
			var p = s.site(z, i)
			var name = s.title(z, i)
			check(not names.has(name) and not name.is_empty(), "uniquely named islands")
			names[name] = true
			for a in 16:
				var q = p + Vector2.from_angle(a * PI / 8.) * 21.
				check(A.bound(z, q).is_equal_approx(q) and A.can_land(z, q), "room for full pack")
				check(is_equal_approx(A.level(z, q), A.level(z, p)), "level arena")
			for j in s.COURTS:
				if i != j:
					check(
						p.distance_to(s.site(z, j)) > s.radius(z, i) + s.radius(z, j) + 6.,
						"separate islands"
					)
				traverse(s, z, p, s.route(z, p, j), j)
		for link in s.links(z):
			var a = s.site(z, link.x)
			var b = s.site(z, link.y)
			var middle = (a + b) * .5 + (b - a).normalized().orthogonal() * 1.5
			traverse(s, z, middle, s.route(z, middle, s.LORD), s.LORD)
		for gust in s.winds(z):
			var a = s.site(z, gust.x)
			var b = s.site(z, gust.y)
			var middle = a.lerp(b, .5)
			check(
				(
					s.tailwind(z, middle, (b - a).normalized())
					and not s.tailwind(z, middle, (a - b).normalized())
				),
				"directional wind"
			)
		for i in 50:
			var p = Vector2.from_angle(i * .126) * 275.
			var q = A.bound(z, p)
			check(A.bound(z, q).distance_to(q) < .002 and s.ground(z, q), "edge projection is stable")


func _initialize():
	var script = "res://scripts/firmament.gd"
	if not ResourceLoader.exists(script):
		print("FAIL no celestial geography")
		quit(1)
		return
	explore(load(script))
	print("SKYWAYS ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
