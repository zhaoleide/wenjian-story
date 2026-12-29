extends "controls.gd"


func run():
	check(ProjectSettings.get_setting("application/config/version") == "0.9.0", "release version")
	check(ProjectSettings.get_setting("rendering/rendering_device/driver.macos") == "metal", "Mac driver")
	for path in [
		"art/Silk/Silk.png",
		"scripts/atelier.gd",
		"scripts/fashion.gd",
		"shaders/damask.gdshader",
		"art/Travellers.glb",
		"art/Stage/Grotto.glb",
		"art/Stage/RiftBell.glb",
		"art/Stage/Wayflag.glb",
		"art/Stage/OathLamp.glb",
		"scripts/survey.gd",
		"scripts/footpaths.gd",
		"scripts/exploration.gd",
		"art/Finery.glb",
		"scripts/forms.gd",
		"scripts/travellers.gd",
		"scripts/encounters.gd",
		"scripts/sunlight.gd",
		"scripts/reactions.gd",
		"scripts/fracture.gd",
		"scripts/cinema.gd",
		"art/StormArts.png",
		"scripts/thunder.gd",
		"scripts/pressure.gd",
		"scripts/offerings.gd",
		"scripts/runes.gd",
		"shaders/corona.gdshader",
		"sound/splinter.wav",
		"sound/prize.wav",
		"scripts/tempest.gd",
		"scripts/filament.gd",
		"sound/gather.wav",
		"sound/body.wav",
		"sound/arc.wav",
		"sound/clap.wav",
		"sound/roll.wav",
		"shaders/discharge.gdshader",
		"shaders/lei_seal.gdshader",
		"shaders/ink.gdshader"
	]:
		check(ResourceLoader.exists("res://" + path), "packaged " + path)
	print("EDITION ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
