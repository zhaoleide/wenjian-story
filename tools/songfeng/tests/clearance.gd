extends SceneTree
## Cast line segments against the same roof and bridge meshes the game draws.
var obstacles = []
var geometry = {}
var struck = {}
var instant = 0.
var lead
var app


func _initialize():
	call_deferred("run")


func record(what: String, landmark: Node3D):
	var tag = what + " / " + str(landmark.name) + " " + str(landmark.global_position.snapped(Vector3.ONE))
	if tag not in struck:
		struck[tag] = [instant, instant]
	else:
		struck[tag][1] = instant


func test(label: String, a: Vector3, b: Vector3):
	var bound = AABB(a, Vector3.ZERO).expand(b).grow(.01)
	for item in obstacles:
		if not item[0].intersects(bound):
			continue
		var inverse: Transform3D = item[1]
		var triangle: TriangleMesh = item[2]
		if not triangle.intersect_segment(inverse * a, inverse * b).is_empty():
			record(label, item[3])


func run():
	app = load("res://scene/Songfeng.tscn").instantiate()
	app.rehearsal = true
	root.add_child(app)
	app.set_process(false)
	app.tap("flight")
	var ride = app.ride
	for landmark in app.land.habitat.get_children():
		for part in landmark.find_children("*", "MeshInstance3D", true, false):
			if (
				String(part.name)
				not in [
					"Hall",
					"Tower",
					"Door",
					"Cloth",
					"Inscription",
					"Bridge",
					"Lamp",
					"Tree",
					"Pine",
					"Lantern"
				]
			):
				continue
			var mesh = part.mesh
			if not geometry.has(mesh):
				geometry[mesh] = mesh.generate_triangle_mesh()
			obstacles.append(
				[
					part.global_transform * mesh.get_aabb(),
					part.global_transform.affine_inverse(),
					geometry[mesh],
					landmark
				]
			)
	print(obstacles.size(), " objects / ", geometry.size(), " meshes")
	var near_bird = 100.
	var nearest_time = 0.
	var frames = ceil(ride.length / ride.SPEED * 20.)
	for i in int(frames):
		instant = float(i) / 20.
		app.simulate(.05)
		var sword = ride.mount.global_transform
		var head = sword * Vector3(0., 1.96, 0.)
		test("rider", sword.origin, head)
		test("weapon", sword * Vector3(0., 0., -2.), sword * Vector3(0., 0., 2.))
		test("lens", app.camera.position, sword * Vector3(0., 1.24, 0.))
		for f in ride.cranes.flock:
			var bird = f[0].global_transform
			test("wings", bird * Vector3(-1.2, 0., 0.), bird * Vector3(1.2, 0., 0.))
			test("crane", bird * Vector3(0., 0., -.87), bird * Vector3(0., 0., 1.143))
			var d = bird.origin.distance_to(head)
			if d < near_bird:
				near_bird = d
				nearest_time = instant
		if i % 40 == 0:
			await process_frame
	print("Crane to player minimum ", near_bird, " m at ", nearest_time)
	for id in struck:
		print("INTERSECTION ", id, " from ", struck[id])
	print("CLEARANCE ", struck.size(), " intersections")
	await app.song.release_audio()
	app.queue_free()
	for i in 4:
		await process_frame
	quit(0 if struck.is_empty() and near_bird > 2. else 1)
