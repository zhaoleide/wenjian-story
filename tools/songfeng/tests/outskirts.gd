extends "practice.gd"


func geography():
	var g = veteran()
	var a = g.Atlas
	var all = 0
	for z in a.FIELDS:
		var points = []
		for i in 8:
			var place = a.Country.site(z, i)
			check(a.suitable(z, place), "site " + str(i) + " legal in " + str(z))
			check(a.seek(a.xz(a.world(z, place))) == z, "under the right island")
			for old in points:
				check(old.distance_to(place) > 9.9, "not on another site " + str(z) + " " + str(i))
			points.append(place)
		var c = a.Country.site(z, 3)
		check(a.bound(z, c + Vector2.RIGHT * 9.).distance_to(c + Vector2.RIGHT * 9.) > 1., "walls")
		for j in 17:
			var q = c + Vector2.UP * j
			check(a.bound(z, q).distance_to(q) < .05, "archway open " + str(z))
		var area = .0
		var largest = .0
		for i in 216:
			var dir = Vector2.UP.rotated(TAU * i / 216.)
			var edge = a.edge(z, dir)
			area += edge * edge * PI / 216.
			for j in [1., .91, .67, .4]:
				var p = dir * edge * j
				var q = a.bound(z, p)
				check(q.length() < a.edge(z, q) + .011, "island border " + str(z))
				check(a.bound(z, q).distance_to(q) < .034, "idempotent " + str(z))
				largest = maxf(largest, a.level(z, q))
				for k in a.ORIGINS.size():
					if k == z:
						continue
					var delta = q + a.xz(a.ORIGINS[z] - a.ORIGINS[k])
					check(delta.length() > a.edge(k, delta) + 1.8, "island gap " + str(z) + "/" + str(k))
		print("Terrain ", z, " ", roundi(area), " m², apex ", snappedf(largest, .01))
		check(area > 8800 and largest > 1., "enlarged and sculpted")
		all += roundi(area)
	check(all > 73000, "seven playable valleys")


func _initialize():
	if Trial.Atlas.LIMITS[1] < 50.:
		check(false, "missing country layout")
	else:
		geography()
	print("OUTSKIRTS ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
