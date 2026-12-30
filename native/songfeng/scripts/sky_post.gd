extends Node3D
## The witnesses hover over walkable, unoccupied portions of the rim. Aerial
## readers see the same contact point as readers arriving on foot.
const N = preload("res://scripts/cloud_letters.gd")
const I = preload("res://scripts/firmament.gd")
const HORIZON = 160
const COUNT = 224
var birds = []
var wings = []
var lamps: MultiMeshInstance3D
var halos: MultiMeshInstance3D
var sites = []
var starts = []
var lamp_clock = -1.


func setup(world):
	name = "Couriers"
	var z = world.zone
	if z in I.FIELDS:
		for j in 3:
			var index = (z - 15) * 3 + j
			var at = N.at(index)
			sites.append(at)
			var bird = world.prop("CloudCourier", world.base(at), 1.071, .0, 134.)
			bird.reparent(self, false)
			birds.append(bird)
			wings.append([bird.find_child("PaperL", true, false), bird.find_child("PaperR", true, false)])
			starts.append(world.base(at, 2.4))
			bird.hide()
	elif z == 20:
		var body = world.land.carving("WishLamp", false, true)
		var unit = body.find_children("*", "MeshInstance3D", true, false)[0]
		lamps = layer(unit.mesh, unit.material_override)
		body.free()
		add_child(lamps)
		lamps.hide()
		var quad = QuadMesh.new()
		quad.size = Vector2(4.84, 4.84)
		var glow = ShaderMaterial.new()
		glow.shader = preload("res://shaders/wishlight.gdshader")
		halos = layer(quad, glow)
		lamps.add_child(halos)


func layer(mesh: Mesh, material: Material):
	var multi = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = COUNT
	multi.custom_aabb = AABB(Vector3(-122., -16., -122.), Vector3(244., 87., 244.))
	var instance = MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


func advance(g, t: float):
	for j in birds.size():
		var i = (g.zone - 15) * 3 + j
		var bird = birds[j]
		var at = sites[j]
		var dx = g.pos.distance_to(at)
		bird.visible = not g.immortal.found(i) and dx < 134.
		if not bird.visible:
			continue
		var a = 4.36 * t + i * 1.46
		var h = (1. - smoothstep(21., 49., dx)) * g.cloud.lift
		bird.position = starts[j] + Vector3.UP * (h + .175 * sin(a - .63))
		bird.rotation.y = (I.site(g.zone, N.SITES[i]) - at).angle_to(Vector2.DOWN) + .63 * sin(a * .238)
		bird.rotation.x = .076 * sin(a)
		wings[j][0].rotation.z = .404 * sin(a)
		wings[j][1].rotation.z = -.404 * sin(a)
	if lamps and lamps.visible != g.immortal.afterword(g):
		lamps.visible = g.immortal.afterword(g)
		lamp_clock = -1.
	if not lamps or not lamps.visible:
		return
	# Keep the fighting area clear on a return visit until the verdict.
	if g.result <= 0:
		lamp_clock = -1.
	elif lamp_clock < .0:
		lamp_clock = t
	var count = COUNT if g.result > 0 else HORIZON
	lamps.multimesh.visible_instance_count = count
	halos.multimesh.visible_instance_count = count
	for i in count:
		var pose = placement(i, t, g.pos)
		lamps.multimesh.set_instance_transform(i, pose)
		halos.multimesh.set_instance_transform(i, pose)


func placement(i: int, t: float, focus: Vector2) -> Transform3D:
	var near = i >= HORIZON
	var a = i * 2.39996
	var drift = fposmod(i * .618, 1.)
	var rate = .899 + drift * .631
	var spread = fposmod(i * .374, 1.)
	var r = 26.4 + spread * 65.
	var high = fposmod(i * .613 + rate * t / 55., 1.)
	var y = high * 48. - 5.
	var fade = smoothstep(.0, .107, high) * (1. - smoothstep(.86, 1., high))
	var size = (1.57 + 1.16 * fposmod(i * .71078, 1.)) * fade
	if near:
		# Two successive rings lift from the paving. Stagger the launch and
		# keep a clear space around the swordswoman and the close camera.
		var u = t - lamp_clock - fposmod(i * .88714, 1.) * 2.43
		r = 11.6 + spread * 8.1
		y = fposmod(maxf(.0, u) * rate * .846, 16.) + .73
		var center = Vector2(r * cos(a), r * sin(a))
		var room = smoothstep(5.86, 10.13, center.distance_to(focus))
		size = (.674 + .569 * drift) * room * smoothstep(.73, 1.52, y) * (1. - smoothstep(10., 16., y))
	var breeze = .683 if near else 2.61
	var p = Vector3(r * cos(a) + breeze * sin(t * .471 + i), y, r * sin(a) + breeze * cos(t * .371 + i))
	var frame = Basis(Vector3.UP, t * .722 + a) * Basis(Vector3.BACK, .136 * sin(i + t * 1.946))
	return Transform3D(frame.scaled(Vector3.ONE * maxf(.001, size)), p)
