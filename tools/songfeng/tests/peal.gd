extends "controls.gd"


## The outdoor bed, distant weather and confirmed lightning use separate
## clocks. Leaving a district cancels any pending thunder.
func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	var song = app.song
	for sound in ["airbreak", "tension", "fulgur", "peal", "longyin"]:
		check(song.library.has(sound), "original sound " + sound)
		if song.library.has(sound):
			var clip = song.library[sound]
			check(clip.stereo and clip.mix_rate == 44100 and clip.get_length() > .1, "stereo at game rate")
	var g = app.game
	g.realm = 4
	g.level = 70
	g.journal.wins.fill(2)
	app.start(false, 7)
	check(song.get("shower") != null, "independent rain bed")
	if song.get("shower") != null:
		app.age = .0
		for i in 78:
			app.simulate(1. / 60.)
		check(song.shower.playing and song.shower.volume_db > -40., "rain rises outside")
		check(not song.lockout.has("peal"), "sound arrives after lightning")
		for i in 33:
			app.simulate(1. / 60.)
		check(song.lockout.has("peal"), "delayed thunder")
		app.start(false, 12)
		for i in 42:
			app.simulate(1. / 60.)
		check(song.shower.volume_db < -55. and not song.lockout.has("peal"), "no outdoor thunder indoors")
		app.start(false, 7)
		app.age = 1.217
		app.simulate(.02)
		app.start(false, 1)
		for i in 80:
			app.simulate(.01667)
		check(not song.lockout.has("peal"), "no queued thunder on travel")
		app.start(false, 7)
		app.profile.options.sound = false
		app.apply_display()
		app.simulate(.04)
		check(song.shower.volume_db <= -77., "rain respects mute")
		app.profile.options.sound = true
		app.apply_display()
	song.clear_effects()
	song.handle({"kind": "cast", "slot": 13, "chain": 0})
	check(song.lockout.has("tension"), "winding thunder")
	song.clear_effects()
	var fx = {"kind": "effect", "slot": 13, "tick": 2, "contacts": 0, "bursts": 0}
	song.handle(fx)
	check(not song.lockout.has("airbreak") and not song.lockout.has("roll"), "whiff has no heavy sub layer")
	song.clear_effects()
	fx.contacts = 5
	fx.bursts = 3
	song.handle(fx)
	check(song.lockout.has("airbreak") and song.lockout.has("fulgur"), "strike and ignition")
	if song.library.has("airbreak"):
		for i in 12:
			song.handle(fx)
		check(
			(
				song.players.filter(func(p): return p.stream == song.library.airbreak and p.playing).size()
				== 1
			),
			"no stacked bass"
		)
	song.clear_effects()
	song.handle({"kind": "breath"})
	check(song.lockout.has("longyin"), "dragon breath cue")
	song.clear_effects()
	song.handle({"kind": "reversal"})
	check(song.lockout.has("airbreak") and song.lockout.has("longyin"), "directed thunder")
	song.clear_effects()
	song.sounds = false
	song.handle(fx)
	check(song.lockout.is_empty(), "silent effects")
	print("PEAL ", failures.size(), " failures")
	await song.release_audio()
	app.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))
