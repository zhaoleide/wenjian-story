extends "practice.gd"
const Atlas = Trial.Atlas
const Model = preload("res://scripts/spirits.gd")


func _initialize():
	var g = veteran()
	g.start(false, 7)
	var plain = g.wild.plain
	var library = Model.new()
	var originals = {}
	for row in Atlas.models:
		for item in row:
			originals[item[0]] = 1
	var shapes = {}
	var families = {}
	var kinds = {}
	var stamps = {}
	var champion = []
	if not plain.has_method("variant"):
		check(false, "independent inhabitants of the outlying zones")
	else:
		for site in range(9, 21):
			plain.cleared = 4095
			plain.wins[0] = 1
			plain.timer = 0.
			g.start(false, 7, g.wild.location(7, site))
			check(g.wild.camp == site, "habitat %d" % site)
			var group = []
			if site == 18:
				for s in g.foes.duplicate():
					s.hp = 0
					g.fell(s)
				g.advance(1.34)
			elif site < 18:
				for j in 13:
					g.spawn(j % 4)
			for s in g.foes.duplicate():
				var k = s.get("local_kind")
				if k == null or k < 0:
					continue
				var name0 = g.title(s.species)
				check(k == plain.variant(site, s.species), "label and creature correspond")
				if name0 not in group:
					group.append(name0)
				if shapes.has(k):
					continue
				shapes[k] = library.model_for(s)
				families[s.rig()] = 1
				kinds[name0] = 1
				check(not originals.has(shapes[k]), "outlying creature has a different mesh")
				var file = "res://art/Stage/" + shapes[k] + ".glb"
				check(ResourceLoader.exists(file), "model imported " + shapes[k])
				if s.species == 2:
					champion.append(k)
					g.hazards.clear()
					g.invocation(s)
					var n = g.hazards.size()
					g.hazards.clear()
					s.phase_two = true
					g.invocation(s)
					print(k, " hazards ", n, "->", g.hazards.size(), " face ", s.face)
					check(n >= 4 and g.hazards.size() > n, "second phase changes attack %d" % k)
				if s.hp > 0:
					s.hp = 0
					g.fell(s)
			for role in [0, 1, 3, 4] if site < 18 else [2]:
				stamps[g.title(role)] = true
			if site < 18:
				check(group.size() >= 3, "at least three regular local variants")
		check(
			shapes.size() == 12 and kinds.size() == 12 and stamps.size() == 12,
			"all 12 additions fight and have individual names"
		)
		check(families.size() >= 7 and champion.size() == 3, "seven silhouettes and three leaders")
		check(plain.seen == 4095, "all twelve names sealed")
		var restored = Trial.new(1)
		check(restored.restore(g.snapshot()) and restored.wild.plain.seen == 4095, "save discoveries")
		g.start(false, 7)
		for s in g.foes:
			check(s.local_kind == -1 and originals.has(library.model_for(s)), "keep original courtyards")
		print(shapes, " ", stamps)
	library.free()
	print("STORMSPIRITS ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
