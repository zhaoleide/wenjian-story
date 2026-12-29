extends "controls.gd"


func run():
	check(ProjectSettings.get_setting("application/config/version") == "0.5.0", "release version")
	check(ProjectSettings.get_setting("rendering/rendering_device/driver.macos") == "metal", "Mac driver")
	for path in [
		"art/Travellers.glb",
		"art/Finery.glb",
		"scripts/forms.gd",
		"scripts/travellers.gd",
		"scripts/encounters.gd",
		"scripts/sunlight.gd",
		"scripts/reactions.gd",
		"scripts/fracture.gd",
		"scripts/cinema.gd",
		"shaders/ink.gdshader"
	]:
		check(ResourceLoader.exists("res://" + path), "packaged " + path)
	print("EDITION ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
