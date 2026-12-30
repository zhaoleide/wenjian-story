extends BoneAttachment3D
## Guard ornament. The quillons are closed ridged ribbons, bound to the sword
## wrist so their orbit plane follows actual parries, emotes and scabbard poses.
const FINISH = preload("res://shaders/bloom_blade.gdshader")
const STONES = [
	Color(1.99, .109, .047),
	Color(.113, .724, 2.21),
	Color(2.18, .369, .043),
	Color(.088, 1.92, 1.187),
	Color(.821, .453, 2.127)
]
var gems = {}
var ornament = MeshInstance3D.new()
var lively = false
var builder: SurfaceTool


func mount(rig: Skeleton3D):
	rig.add_child(self)
	bone_name = "Blade"
	var paint = ShaderMaterial.new()
	paint.shader = FINISH
	ornament.material_override = paint
	ornament.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ornament)
	hide()


func vein(turn: Basis, points: Array, jade = true):
	# x, height, half-width. Duplicate the ridge so each facet has its own glint.
	for i in range(1, points.size()):
		for v in [0, 1, 4, 0, 4, 3, 1, 2, 5, 1, 5, 4]:
			var u = i - 1 + int(v >= 3)
			var w = v % 3 - 1
			var p = points[u]
			builder.set_color(Color(0., float(jade), float((u + 1) % 2) * .033))
			builder.set_uv(Vector2(w, float(u) / (points.size() - 1)))
			builder.add_vertex(turn * Vector3(p[0] + w * p[2], p[1], p[2] * .41 * (1 - abs(w))))


func cut(form: int) -> ArrayMesh:
	builder = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count = [5, 3, 2, 3, 6][form]
	for j in count:
		var b = Basis(Vector3.UP, TAU * j / count)
		for i in 21:
			var t = i / 20.
			var theta = (t - .5) * TAU / count
			# The arc is sampled separately to keep the gilt edge circular.
			for w in [-1, 1]:
				if i == 20:
					continue
				for v in [0, 1, 3, 0, 3, 2]:
					var angle = theta + (TAU / count / 20. if v >= 2 else .0)
					var q = float(v % 2) if w == 1 else float(v % 2) - 1.
					builder.set_color(Color.BLACK)
					builder.set_uv(Vector2(q, t))
					builder.add_vertex(
						(
							b
							* Basis(Vector3.UP, angle)
							* Vector3(.158 + q * .006, .005 * (1. - abs(q)) + .036 * cos(t * TAU), .0)
						)
					)
		match form:
			1:
				vein(b, [[.141, -.11, 0.], [.108, .057, .044], [.194, .044, .018], [.127, .361, 0.]])
				vein(b, [[.152, .088, 0.], [.206, .123, .023], [.169, .263, 0.]], false)
			2:
				vein(
					b,
					[
						[.143, -.142, 0.],
						[.197, -.036, .027],
						[.246, .039, .047],
						[.178, .234, .02],
						[.239, .426, 0.]
					],
					false
				)
				vein(b, [[.249, .039, .009], [.281, .176, .03], [.245, .294, 0.]])
				vein(b, [[.142, .018, .002], [.126, .158, .024], [.15, .281, .001]])
			3:
				vein(b, [[.141, -.134, 0.], [.148, -.037, .014], [.151, .019, .031], [.095, .45, 0.]])
				vein(b, [[.156, -.044, 0.], [.151, -.019, .075], [.142, .006, .0]], false)
			_:
				vein(b, [[.081, .091, 0.], [.182, .003, .037], [.235, .031, .018], [.293, -.035, 0.]])
				vein(b, [[.156, -.112, 0.], [.176, -.043, .025], [.233, .151, 0.]], false)
	var mesh = builder.commit()
	builder = null
	return mesh


func choose(form: int, awakened: bool):
	lively = awakened
	if not gems.has(form):
		gems[form] = cut(form)
	ornament.mesh = gems[form]
	ornament.set_instance_shader_parameter("radiance", Color(STONES[form], 1.87 if awakened else .39))
	show()


func move(age: float):
	if not visible:
		return
	ornament.rotation.y = fmod(age * (1.928 if lively else .812), TAU)
	ornament.position.y = .247 + .02 * sin(age * 3.41)
	ornament.scale = Vector3.ONE * (1. + .066 * sin(age * 4.1) if lively else .753)
	ornament.set_instance_shader_parameter("flow", age)
