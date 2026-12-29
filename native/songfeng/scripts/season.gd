extends Node3D
## Each part is batched by surface. Sway and flutter use the scene clock on the GPU.
const LEAF = preload("res://shaders/drift.gdshader")
const LIGHT = preload("res://shaders/glimmers.gdshader")
var rng = RandomNumberGenerator.new()
var materials = []
var layers = []
var lanterns = []


func mesh_leaf() -> ArrayMesh:
	# Five pointed lobes with folded ridges and a tapered stem.
	var vertices = [Vector3(0., .031, .188)]
	var tones = [Color(.414, .227, .254)]
	var indices = []
	var crown = [
		Vector2(.081, .271),
		Vector2(.247, .285),
		Vector2(.204, .228),
		Vector2(.438, .218),
		Vector2(.303, .129),
		Vector2(.376, .093),
		Vector2(.181, .064),
		Vector2(.268, -.014),
		Vector2(.239, -.012),
		Vector2(.428, -.27),
		Vector2(.202, -.174),
		Vector2(.216, -.273),
		Vector2(.091, -.139),
		Vector2(.114, -.283),
		Vector2(.072, -.26)
	]
	var edge = crown.duplicate()
	edge.append(Vector2(0., -.512))
	for i in range(crown.size() - 1, -1, -1):
		edge.append(Vector2(-crown[i].x, crown[i].y))
	for i in edge.size():
		var p = edge[i]
		var ridge = .5 + .5 * cos(i * .843)
		var height = .041 + .033 * sin(i * 1.56) + .035 * absf(p.x)
		vertices.append(Vector3(p.x, height, p.y))
		tones.append(Color(.61 + .375 * ridge, .468 + .494 * ridge, .63 + .25 * ridge))
		indices.append_array([0, 1 + i, 1 + (i + 1) % edge.size()])
	var k = vertices.size()
	vertices.append_array([Vector3(-.022, .035, .199), Vector3(.021, .035, .199), Vector3(.076, .016, .559)])
	tones.append_array([Color(.275, .23, .14), Color(.514, .48, .224), Color(.367, .25, .127)])
	indices.append_array([k, k + 1, k + 2])
	var mesh = ArrayMesh.new()
	var surface = []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = PackedVector3Array(vertices)
	surface[Mesh.ARRAY_COLOR] = PackedColorArray(tones)
	surface[Mesh.ARRAY_INDEX] = PackedInt32Array(indices)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	return mesh


func layer(shape: Mesh, shader: Shader, opt: String, count: int) -> MultiMesh:
	var batch = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = shape
	batch.instance_count = count
	batch.custom_aabb = AABB(Vector3(-42, -5, -42), Vector3(84, 22, 84))
	var material = ShaderMaterial.new()
	material.shader = shader
	if opt != "":
		material.set_shader_parameter(opt, true)
	var display = MultiMeshInstance3D.new()
	display.multimesh = batch
	display.material_override = material
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(display)
	materials.append(material)
	layers.append(batch)
	return batch


func place(batch: MultiMesh, id: int, p: Vector3, size: float, color: Color):
	var theta = rng.randf() * TAU if batch.mesh is ArrayMesh else 0.
	batch.set_instance_transform(id, Transform3D(Basis(Vector3.UP, theta).scaled(Vector3.ONE * size), p))
	batch.set_instance_custom_data(id, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	batch.set_instance_color(id, color)


func color_leaf(lower: bool):
	var tone = Color(1.221, .047, .008).lerp(Color(1.111, .416, .039), pow(rng.randf(), 2.7))
	if lower:
		tone *= rng.randf_range(.513, .973)
	tone.a = 1.
	return tone


func arrange(layout):
	rng.seed = 1307
	for row in layout.pieces:
		if row.model == "Lamp" or row.model == "Lantern":
			var h = 0. if row.model == "Lantern" else 1.373 * row.scale
			lanterns.append([Vector3(row.x, row.y + h, row.z), row.scale * (2.63 if h == 0. else 1.647)])
	var maple = mesh_leaf()
	var plane = QuadMesh.new()
	plane.size = Vector2.ONE
	var leaves = layer(maple, LEAF, "falling", 198)
	var ground = layer(maple, LEAF, "", 510)
	var fire = layer(plane, LIGHT, "", 171)
	var lamps = layer(plane, LIGHT, "lamp", lanterns.size())
	for i in leaves.instance_count:
		var p = Vector3(rng.randf_range(-17., 17.), rng.randf_range(0., 9.17), rng.randf_range(-15., 15.))
		place(leaves, i, p, rng.randf_range(.093, .249), color_leaf(false))
	for i in ground.instance_count:
		var angle = float(i % 4) * PI * .5 + PI * .25 + clampf(rng.randfn(.0, .39), -.743, .743)
		var distance = 12.91 - absf(rng.randfn(.0, 2.446))
		if i % 15 == 0:
			distance = rng.randf_range(2.1, 10.65)
		var at = Vector3(sin(angle) * distance, .003 + .004 * (i % 3), cos(angle) * distance)
		place(ground, i, at, rng.randf_range(.088, .247), color_leaf(true))
	for i in fire.instance_count:
		var theta = rng.randf() * TAU
		var d = rng.randf_range(4., 17.)
		var p = Vector3(sin(theta) * d, rng.randf_range(.44, 5.81), cos(theta) * d)
		place(fire, i, p, rng.randf_range(.049, .149), Color(1.122, .713, .253))
	for i in lanterns.size():
		var source = lanterns[i]
		place(lamps, i, source[0], source[1], Color(1.32, .447, .094))


func quality(index: int):
	var ratio = [.43, .818, 1.][index]
	for i in 3:
		layers[i].visible_instance_count = roundi(layers[i].instance_count * ratio)


func wind(age: float):
	for m in materials:
		m.set_shader_parameter("age", age)


func hour(amount: float):
	for m in materials:
		m.set_shader_parameter("dusk", amount)
