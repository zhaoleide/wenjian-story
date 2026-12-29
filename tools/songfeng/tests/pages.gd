extends "practice.gd"
## All paths must produce short, complete subtitle lines, never placeholders.
const ScriptBook = preload("res://scripts/libretto.gd")


func checks():
	var g = veteran()
	var book = g.story
	var lang = ScriptBook
	var names = []
	for p in book.PAGES:
		check(not lang.TITLES[p] in names, "unique chapter title")
		names.append(lang.TITLES[p])
		check(lang.TITLES[p].length() <= 6 and lang.BLURBS[p].length() <= 29, "menu title " + str(p))
		check(
			(
				lang.place(p)
				== (g.Atlas.CAMPAIGN[p - 1] if p in range(1, 15) else 14 if p == 15 else g.Atlas.TOWN)
			),
			"on location " + str(p)
		)
		var fields = []
		for pass0 in 3:
			book.vows.fill(pass0)
			for z in g.Atlas.FIELDS:
				g.wild.choices[z] = pass0
			var scene = lang.lines(g, p)
			check(scene.size() >= 4, "complete scene")
			for turn in scene:
				check(turn[0] in range(lang.NAMES.size()) and turn[2] in range(8), "speaker shot")
				check(
					turn[1].length() >= 1 and turn[1].length() <= 38 and not "{" in turn[1],
					"subtitle " + str(p) + " " + turn[1]
				)
			fields.append(scene)
		if p in [15, 18]:
			check(fields[1] != fields[2], "earlier promises change scene " + str(p))
		if book.decision(p) >= 0:
			check(lang.CHOICES[p].size() == 2, "both options")
			check(lang.reply(p, 1) != lang.reply(p, 2), "both replies")
	book.vows.fill(1)
	var clean = lang.lines(g, 18)
	for z in g.Atlas.FIELDS:
		g.wild.choices[z] = 1
		check(clean != lang.lines(g, 18), "individual echo " + str(z))
		g.wild.choices[z] = 2
	for j in 3:
		book.vows[j] = 2
		check(clean != lang.lines(g, 18), "personal memory " + str(j))
		book.vows[j] = 1


func _initialize():
	checks()
	print("PAGES ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
