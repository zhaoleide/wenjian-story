extends Node3D
## Guided, looping cruise. The curve is sampled by arc length so bends do not
## change the ground speed. The camera follows a separate offset from the path.
const PATH = [
	Vector3(0., 1.286, 0.),
	Vector3(0., 1.517, 10.),
	Vector3(.0, 2.228, 21.12),
	Vector3(.14, 3.641, 30.16),
	Vector3(5.926, 8.827, 35.24),
	Vector3(13.377, 12.685, 32.88),
	Vector3(16.24, 13.886, 24.184),
	Vector3(23.456, 13.494, 14.958),
	Vector3(34.641, 10.025, 6.194),
	Vector3(36.216, 7.773, -6.862),
	Vector3(32.883, 6.784, -18.953),
	Vector3(28.317, 8.52, -28.47),
	Vector3(17.252, 13.416, -36.31),
	Vector3(6.974, 14.417, -31.493),
	Vector3(.951, 12.511, -22.692),
	Vector3(.0, 10.035, -13.841),
	Vector3(.0, 4.866, -6.512)
]
const SPEED = 5.146
const SEA = Color(.111, .813, 1.15, .8)
var path = Curve3D.new()
var length = 0.
var travelled = 0.
var bank = 0.
var laps = 0
var halted = false
var mount: Node3D
var cranes = preload("res://scripts/cranes.gd").new()
var stripes = ImmediateMesh.new()
var band = MeshInstance3D.new()
var t = 0.
var look = Vector2.ZERO
var pan = Vector2.ZERO
var wanted = 7.112
var radius = 7.112
var controls = false


func setup(land):
	path.bake_interval = .087
	for i in range(PATH.size() + 1):
		var a = PATH[posmod(i - 1, PATH.size())]
		var b = PATH[i % PATH.size()]
		var c = PATH[(i + 1) % PATH.size()]
		var tangent = (c - a).normalized()
		path.add_point(b, -tangent * b.distance_to(a) * .34, tangent * b.distance_to(c) * .34)
	length = path.get_baked_length()
	mount = land.carving("Cloudblade", false, true)
	add_child(mount)
	add_child(cranes)
	cranes.spawn(land)
	band.mesh = stripes
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/trace.gdshader")
	band.material_override = mat
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(band)
	band.set_instance_shader_parameter("style", 1.)
	band.set_instance_shader_parameter("tint", SEA)
	visible = false


func begin():
	reset_view()
	halted = false
	travelled = 0.
	bank = 0.
	laps = 0
	t = 0.
	look = Vector2.ZERO
	radius = wanted
	visible = true


func reset_view():
	pan = Vector2.ZERO
	wanted = 7.112
	controls = false


func orbit(d: Vector2):
	controls = true
	pan.x -= d.x * .00594
	pan.y = clampf(pan.y + d.y * .00476, -.393, .722)


func zoom(d: float):
	wanted = clampf(wanted * exp(d), 3.94, 36.)


func progress() -> float:
	return travelled / length


func sample_at(d: float) -> Vector3:
	return path.sample_baked(fposmod(d, length), true)


func basis_at(d: float, roll: float) -> Basis:
	var ahead = sample_at(d + .893) - sample_at(d - .893)
	ahead.y *= .313
	return Basis.looking_at(ahead.normalized(), Vector3.UP, true) * Basis(Vector3.BACK, roll)


func trails():
	stripes.clear_surfaces()
	var frames = []
	for i in 26:
		var k = float(i) / 25.
		var along = travelled - .724 - 4.736 * k
		var frame = basis_at(along, bank * (1. - k))
		var position0 = sample_at(along) + Vector3.UP * (.057 * sin(t * 1.523 - k) - .023)
		frames.append([frame, position0])
	for j in [-1, 0, 1]:
		stripes.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 26:
			var k = float(i) / 25.
			var ref = frames[i]
			var frame: Basis = ref[0]
			var anchor: Vector3 = ref[1]
			anchor += frame.x * j * (.305 + .33 * k + .138 * cos(t * 1.74 - k * 5.16))
			anchor += frame.y * (j * .193 * sin(t * 2.364 - 4. * k + j * .66) - .059 - .186 * k)
			var width = (.111 if j == 0 else .046) * (1. - k) * (.83 + .11 * cos(7.267 * k + t))
			var wing = frame.x + frame.y * j * .894
			stripes.surface_set_uv(Vector2(1. - k, 0.))
			stripes.surface_add_vertex(anchor - wing * width)
			stripes.surface_set_uv(Vector2(1. - k, 1.))
			stripes.surface_add_vertex(anchor + wing * width)
		stripes.surface_end()


func advance(dt: float, hero: Node3D, camera: Camera3D):
	t += dt
	cranes.advance(t)
	if not halted:
		travelled += dt * SPEED
		if travelled >= length:
			travelled = fmod(travelled, length)
			laps += 1
	var p = sample_at(travelled)
	var behind = p - sample_at(travelled - 2.916)
	var ahead = sample_at(travelled + 2.916) - p
	var curve = behind.normalized().cross(ahead.normalized()).y
	bank = lerpf(bank, clampf(-curve * .396, -.213, .213), 1. - exp(-dt * 4.44))
	var base = Transform3D(basis_at(travelled, bank), p + Vector3.UP * (.056 * sin(t * 1.523)))
	mount.transform = base
	hero.transform = base.translated_local(Vector3.UP * .023)
	trails()
	var blend = 1. - exp(-dt * 10.12)
	look = look.lerp(pan, blend)
	radius = lerpf(radius, wanted, blend)
	var back = sample_at(travelled - radius) - p
	var yaw = atan2(back.x, back.z) + look.x
	if not controls:
		var arc = smoothstep(.307, .484, progress()) * (1. - smoothstep(.561, .725, progress()))
		yaw += .316 * sin(progress() * TAU * 3. + .261) + arc * .836
	var pitch = clampf(.229 + back.y / radius * .487 + look.y, -.165, 1.18)
	if not controls:
		pitch += .121 * sin(progress() * TAU * 2. - 1.46)
	pitch = lerpf(pitch, .67 + .506 * pitch, smoothstep(10., 36., radius))
	var focus = p + Vector3.UP * 1.268
	var pos = focus + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * radius
	pos.y = maxf(.399, pos.y)
	# Cross the ridge above the tiled arch, including on steep descents.
	if absf(pos.z + 16.25) < 6.2 and absf(pos.x) < 8.77:
		pos.y = maxf(pos.y, 9.41 * (1. - smoothstep(3.411, 6.19, absf(pos.z + 16.25))))
	camera.optics.visible = false
	camera.fov = 42.86
	camera.position = pos
	camera.look_at(focus)
	camera.rotate_object_local(Vector3.BACK, bank * .139)
