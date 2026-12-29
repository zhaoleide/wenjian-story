extends RefCounted
## Local, versioned profile. JSON has no executable/object variants.
var file = "user://terrace.json"
var previous = "user://terrace-previous.json"
var temporary = "user://terrace-writing.json"
const Lens = preload("res://scripts/lens.gd")
const DEFAULTS = {
	"distance": 0.,  # Unset until the player chooses a ground zoom.
	"music": true,
	"sound": true,
	"shake": true,
	"quality": 1,
	"hints": true,
	"numbers": true,
	"night": false,
	"visitors": true
}
var options = DEFAULTS.duplicate()
var allow = true
var failed = false
var primary_valid = false
var recovered = false


func paths(base: String):
	file = base + "terrace.json"
	previous = base + "terrace-previous.json"
	temporary = base + "terrace-writing.json"


func read(game):
	if not allow:
		return
	primary_valid = false
	recovered = false
	for path in [file, previous, temporary]:
		if not FileAccess.file_exists(path):
			continue
		var root = JSON.new()
		if root.parse(FileAccess.get_file_as_string(path)) != OK:
			continue
		var save_data = root.data
		if not save_data is Dictionary or not save_data.get("progress") is Dictionary:
			continue
		if not game.restore(save_data.progress):
			continue
		primary_valid = path == file
		recovered = not primary_valid
		options = DEFAULTS.duplicate()
		if save_data.get("options") is Dictionary:
			for k in options:
				var flag = save_data.options.get(k)
				if k == "distance":
					if (flag is float or flag is int) and is_finite(flag) and flag > 0.:
						options[k] = clampf(float(flag), Lens.NEAR_DISTANCE, Lens.FAR_DISTANCE)
				elif k == "quality" and (flag is float or flag is int):
					options[k] = clampi(int(flag), 0, 2)
				elif k != "quality" and flag is bool:
					options[k] = flag
		return


func write(game):
	if not allow:
		return
	failed = true
	var out = FileAccess.open(temporary, FileAccess.WRITE)
	if not out:
		return
	out.store_string(JSON.stringify({"options": options, "progress": game.snapshot()}))
	out.flush()
	if out.get_error() != OK:
		return
	out.close()
	if primary_valid and FileAccess.file_exists(file):
		if DirAccess.rename_absolute(file, previous) != OK:
			return
	if DirAccess.rename_absolute(temporary, file) == OK:
		primary_valid = true
		failed = false
