extends SceneTree


## Bundled next to the executable, generated with the actual exporting engine.
func _initialize():
	var target = OS.get_cmdline_user_args()[0]
	var file = FileAccess.open(target, FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_line("Godot Engine " + str(Engine.get_version_info().string))
	file.store_line("https://godotengine.org/license/\n")
	file.store_line(Engine.get_license_text())
	file.store_line("\nGodot Engine · Third-party notices\n")
	var licenses = Engine.get_license_info()
	for record in Engine.get_copyright_info():
		file.store_line(record.name)
		for part in record.parts:
			for holder in part.copyright:
				file.store_line("    " + holder)
			file.store_line("    " + part.license + "\n")
	for name in licenses:
		file.store_line("\n=== " + name + " ===\n")
		file.store_line(licenses[name])
	file.store_line("\n=== Noto CJK SC ===\n")
	file.store_line(FileAccess.get_file_as_string("res://fonts/OFL.txt"))
	file.store_line("\n=== Environment models and foliage ===\n")
	file.store_line(FileAccess.get_file_as_string("res://art/Nature/CREDITS.txt"))
	file.close()
	quit(0)
