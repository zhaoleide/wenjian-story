extends SceneTree
## Optional bridge to Blender. Export the runtime placement of the outer
## regions without transcribing the procedural layout or any player data.
const Atlas = preload("res://scripts/atlas.gd")


func _initialize():
	call_deferred("write_world")


func row(kind, at: Transform3D, zone):
	var scale0 = at.basis.get_scale()
	return {
		"model": kind,
		"x": at.origin.x,
		"y": at.origin.y,
		"z": at.origin.z,
		"scale": scale0.x,
		"vertical": scale0.y / scale0.x,
		"angle": rad_to_deg(atan2(at.basis.z.x, at.basis.z.z)),
		"grade": 0,
		"region": zone
	}


func write_world():
	var args = OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Specify a destination such as output/songfeng/Regions.json")
		quit(1)
		return
	var land = preload("res://scripts/land.gd").new()
	root.add_child(land)
	var data = {"pieces": [], "terrain": [], "centres": []}
	var meadow = 0
	var fields = {}
	var decorations = DisplayServer.get_name() != "headless"
	for k in land.regions.zones.size():
		var folder = land.regions.zones[k]
		var origin = folder.global_position
		data.centres.append({"name": Atlas.name_of(k), "x": origin.x, "y": origin.y, "z": origin.z})
		for n in folder.get_children():
			if n.scene_file_path.ends_with(".glb"):
				var label = n.scene_file_path.get_file().get_basename()
				data.pieces.append(row(label, n.global_transform, k))
			elif n is MeshInstance3D and n.mesh is ArrayMesh:
				var surface = n.mesh.surface_get_arrays(0)
				var pts = []
				for point in surface[Mesh.ARRAY_VERTEX]:
					pts.append([point.x, -point.z, point.y])
				data.terrain.append(
					{"region": k, "vertices": pts, "indices": Array(surface[Mesh.ARRAY_INDEX])}
				)
			elif n is MultiMeshInstance3D and decorations:
				var batch = n.multimesh
				var model = batch.mesh.resource_path.get_file().split(".glb")[0]
				# Generated grass is a shader effect. Keep the three scanned plants.
				if model.is_empty():
					continue
				assert(model in ["Grass", "Calendula", "Lace"])
				for j in batch.instance_count:
					var transform = n.global_transform * batch.get_instance_transform(j)
					if transform.basis.x.length_squared() < .01:
						continue
					var entry = row(model, transform, k)
					entry["meadow"] = true
					fields[transform.origin] = true
					data.pieces.append(entry)
					meadow += 1
	if decorations and (meadow < 100 or fields.size() * 100 < 99 * meadow):
		push_error("The renderer did not supply the vegetation positions.")
		quit(1)
		return
	var file = FileAccess.open(args[0], FileAccess.WRITE)
	if not file:
		push_error(error_string(FileAccess.get_open_error()))
		quit(1)
		return
	file.store_string(JSON.stringify(data))
	file.close()
	print(data.pieces.size(), " placements, ", meadow, " meadow stems, ", data.terrain.size(), " fields.")
	land.queue_free()
	await process_frame
	quit(0 if data.terrain.size() == Atlas.FIELDS.size() + 1 and data.pieces.size() > 100 else 1)
