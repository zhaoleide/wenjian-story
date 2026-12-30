extends Node3D
## Landmarks remain readable without labels or sound. The birds, sword array
## and storm fronts share the same pause clock as floating dust and flowers.
const Cranes = preload("res://scripts/cranes.gd")
const Filament = preload("res://scripts/filament.gd")
const LIMIT = 512
var motif: String
var beacons = []
var perch: Vector3
var flurries: ShaderMaterial
var petals: MultiMesh
var q = 1
var area: int


func setup(world, hall: bool):
	name = "Atmosphere"
	area = world.theme
	motif = ["crane", "sword", "bolt"][area]
	perch = Vector3(0., -3.6, -81.) if hall else world.plan.main
	match motif:
		"crane":
			for j in 2:
				var flock = Cranes.new()
				add_child(flock)
				flock.spawn(world.land)
				flock.scale = Vector3.ONE * (.846 if j == 0 else 1.137)
				beacons.append(flock)
		"sword":
			for i in 17:
				var blade = world.land.carving("WinterJian", false, true)
				add_child(blade)
				for m in blade.find_children("*", "MeshInstance3D", true, false):
					m.lod_bias = .087
					m.visibility_range_end = 237.
				beacons.append(blade)
		"bolt":
			var material = world.shader(preload("res://shaders/discharge.gdshader"))
			material.render_priority = -44
			for i in 9:
				var spark = MeshInstance3D.new()
				spark.mesh = Filament.new().bake(2424 + i * 71, true)
				spark.material_override = material
				spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(spark)
				beacons.append(spark)
	var motes = MultiMeshInstance3D.new()
	flurries = world.shader(preload("res://shaders/billow.gdshader"))
	flurries.set_shader_parameter("province", area)
	flurries.render_priority = -32
	var surface = QuadMesh.new()
	surface.size = Vector2.ONE
	petals = MultiMesh.new()
	petals.mesh = surface
	petals.transform_format = MultiMesh.TRANSFORM_3D
	petals.instance_count = LIMIT
	for i in LIMIT:
		petals.set_instance_transform(i, Transform3D.IDENTITY)
	petals.custom_aabb = AABB(Vector3(-290., -40., -260.), Vector3(580., 200., 520.))
	motes.multimesh = petals
	motes.material_override = flurries
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)


func quality(level: int):
	q = level
	petals.visible_instance_count = [134, 337, LIMIT][level]


func wind(t: float, motion: bool):
	flurries.set_shader_parameter("clock", t)
	match motif:
		"crane":
			for i in beacons.size():
				var flock = beacons[i]
				flock.visible = q > 0 or i == 0
				var a = .097 * t + .1 + PI * i
				flock.position = Vector3(164. * sin(a) - 21., 19. + 10. * sin(t * .31 + i), -54. * cos(a))
				flock.rotation.y = a
				flock.advance(t + 6.17 * i)
		"sword":
			for i in beacons.size():
				var blade = beacons[i]
				blade.visible = q > 0 or not i % 2
				var ar = i >= 11
				var u = t * (.33 if ar else -.21) + TAU * ((i - 11) / 6. if ar else i / 11.)
				var radius = 9.346 if ar else 19.72
				var axis = Vector3(sin(u), 0., cos(u))
				var amp = 2.23 * cos(u * 2. + t * 1.05)
				blade.position = (
					perch + axis * radius + Vector3.UP * ((38. if ar else 23.) + amp + 4.4 * sin(u))
				)
				blade.rotation = Vector3(.823 if ar else .544, u, .164 * sin(u))
				blade.scale = Vector3.ONE * (.113 if ar else .239)
		"bolt":
			for j in beacons.size():
				var strike = beacons[j]
				var speed = 7.841 if not j else 9.6
				var phase = fposmod(t + (0. if not j else 1.201 * j + .34), speed)
				strike.visible = motion and phase < .738
				var at = perch + Vector3.UP * 38.3
				if j > 0:
					var theta = TAU * j / 8. + .193
					at = Vector3(sin(theta) * 223., -28., cos(theta) * 238.)
				var drift = cos(t * .144 + j * 9.)
				var top = at + Vector3(15. * drift, 116., 23. * sin(t * .08 + j))
				var rot = Basis.looking_at((at - top).normalized(), Vector3.RIGHT, true)
				strike.transform = Transform3D(
					rot.scaled_local(Vector3(73., 68., top.distance_to(at))), top
				)
				if not strike.visible:
					continue
				var opacity = exp(-6.1 * phase) + .69 * exp(-9.4 * absf(phase - .283))
				strike.set_instance_shader_parameter("progress", phase)
				strike.set_instance_shader_parameter("dye", Color(.36, .91, 1.76, minf(1., opacity * 1.32)))
				strike.set_instance_shader_parameter("gauge", .48 if not j else .883)
