extends MultiMeshInstance3D
## One rolling buffer for actual steps. Sample by distance, and only while
## the running clip is on the ground. Neither teleports nor flight draw a line.
const Atlas = preload("res://scripts/atlas.gd")
const LIMIT = 28
const STRIDE = .893
const LIFE = [0., 2.13, 1.06, 0., 0., 2.54, 3.91, .837, 7.35, 5.22]
var zone = -1
var count = 0
var cursor = 0
var side = 1
var last_side = -1
var last = Vector2.INF
var left = STRIDE
var until_time = .0


func _ready():
	var stamp = PlaneMesh.new()
	stamp.size = Vector2(1.17, 1.17)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = stamp
	multimesh.instance_count = LIMIT
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/sole.gdshader")
	mat.render_priority = -15
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reset()


func reset():
	count = 0
	cursor = 0
	zone = -1
	side = 1
	last_side = -1
	left = STRIDE
	last = Vector2.INF
	until_time = .0
	multimesh.visible_instance_count = 0
	hide()


func advance(k, p, running, t):
	if k not in Atlas.FIELDS:
		if zone != -1:
			reset()
		return
	if k != zone:
		reset()
		zone = k
		position = Atlas.ORIGINS[k]
		material_override.set_shader_parameter("zone", k)
	if visible and t > until_time:
		hide()
		count = 0
		cursor = 0
		multimesh.visible_instance_count = 0
	var span = p.distance_to(last)
	if not running or not is_finite(span) or span > 2.1:
		last = p
		left = STRIDE
	elif span > .0001:
		var forward = (p - last) / span
		while span >= left:
			last += left * forward
			span -= left
			left = STRIDE
			step(last, forward, t)
		left -= span
		last = p
	if visible:
		material_override.set_shader_parameter("clock", t)


func step(at, forward, t):
	var p = at + forward.orthogonal() * (.12 * side)
	var px = Vector2(.14, 0.)
	var pz = Vector2(.0, .14)
	var normal = (
		Vector3(
			Atlas.level(zone, p - px) - Atlas.level(zone, p + px),
			.28,
			Atlas.level(zone, p - pz) - Atlas.level(zone, p + pz)
		)
		. normalized()
	)
	var orient = Basis(Quaternion(Vector3.UP, normal)) * Basis(Vector3.UP, atan2(-forward.x, -forward.y))
	var foot = Vector3(p.x, Atlas.level(zone, p) + .028, p.y)
	multimesh.set_instance_transform(cursor, Transform3D(orient, foot))
	multimesh.set_instance_custom_data(cursor, Color(t, LIFE[zone], side, 1.))
	last_side = side
	side = -side
	count = mini(count + 1, LIMIT)
	cursor = (cursor + 1) % LIMIT
	multimesh.visible_instance_count = count
	until_time = t + LIFE[zone]
	show()
