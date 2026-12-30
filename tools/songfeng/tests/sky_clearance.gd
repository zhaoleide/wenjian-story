extends "practice.gd"
## The opening shot and scenic flight must survive every possible approach.
const A = Trial.Atlas
const I = A.Isles


func _initialize():
	for z in I.ZONES:
		for seed0 in 32:
			var g = Trial.new(seed0)
			g.immortal.guest = true
			g.level = 95
			g.realm = 4
			g.start(false, z)
			for s in g.foes:
				var v = s.pos - g.pos
				check(v.y < .0 or absf(v.x) > 3.3, "camera at spawn has clear view")
				check(v.length() > 4.7, "safe distance at start")
	if ResourceLoader.exists("res://scripts/skyline.gd"):
		for z in I.FIELDS:
			survey(z, load("res://scripts/skyline.gd").survey(z))
	else:
		check(false, "automatic flight clearance missing")
	print("SKY_CLEARANCE ", failures.size(), " failures")
	quit(int(not failures.is_empty()))


func survey(z, plan):
	check(plan.tops.size() > 58, "landscape variety")
	for t in plan.tops:
		for a in 17:
			var p = Vector2.from_angle(float(a) * TAU / 17.) * t.r + t.p
			check(not I.ground(z, p), "keep temples clear of bridges")
			if I.air(p) == p:
				check(I.height(z, p) + plan.lift(p) > t.y + 1., "sword clears mountains")
	for a in I.COURTS:
		var p = I.site(z, a)
		check(absf(plan.lift(p) - 5.8) < .1, "return to battle height")
		for b in I.COURTS:
			var d = I.site(z, b) - p
			var len0 = ceili(d.length() / 1.8)
			var prev = I.height(z, p) + plan.lift(p)
			for j in range(1, len0 + 1):
				var at = p + d * (float(j) / len0)
				var height = I.height(z, at) + plan.lift(at)
				check(absf(height - prev) < 5.8, "no instant vertical jumps")
				prev = height
