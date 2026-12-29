extends RefCounted
## Forge and merchant use the same clock as the weather. The hammer pivots around
## the shoulder, with the sound and sparks keyed to its contact with the steel.
const Atlas = preload("res://scripts/atlas.gd")
const BENCH = Vector2(9.6, -1.)
const FRUIT = Vector2(-10.8, -1.)
var workers = []
var root: Node3D
var hearth: OmniLight3D
var flash: OmniLight3D
var sparks = []
var beat = -1
var driver: Node3D


func setup(regions):
	var k = Atlas.TOWN
	root = regions.zones[k]
	driver = regions.prop(k, "Forge", BENCH, .0, -PI / 2., 1.42)
	hearth = lamp(Vector3(-1.1, 1.304, .811), Color("#ff8c47"), 4.166)
	flash = lamp(Vector3(-.233, 1.411, 1.419), Color("#ffd792"), 3.262)
	for j in [-1, 1]:
		regions.prop(k, "Strings", Vector2(0., -6.1 if j < 0 else 6.81), .0, .0, 1., 1., 62.)
	for m in [-1, 1]:
		for i in [-1, 1]:
			regions.ceiling(
				"Lamp", root.global_position + Vector3(m * 5.83, 2.67, -6.1 if i < 0 else 6.81), 1., 1.
			)
	var smith = regions.prop(k, "Tinker", BENCH, .0, -PI / 2., 1.42, 1., 46.)
	var trader = regions.prop(k, "Host", FRUIT - Vector2(.711, .0), .463, PI / 2., 1.204, 1., 46.)
	for actor in [smith, trader]:
		var joints = {}
		for part in actor.find_children("*", "MeshInstance3D", true, false):
			joints[String(part.name)] = part
		workers.append(joints)
	# A small, reusable burst. No particle timers tick in unvisited areas.
	var mesh = SphereMesh.new()
	mesh.radius = .012
	mesh.height = .071
	mesh.radial_segments = 5
	mesh.rings = 3
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(2.56, 1.144, .314)
	mesh.material = material
	for i in 14:
		var n = MeshInstance3D.new()
		n.mesh = mesh
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		driver.add_child(n)
		n.visible = false
		sparks.append(n)


func lamp(at: Vector3, tint: Color, r: float):
	var n = OmniLight3D.new()
	driver.add_child(n)
	n.position = at
	n.light_color = tint
	n.omni_range = r
	n.light_energy = .0
	n.distance_fade_enabled = true
	n.distance_fade_begin = 17.
	n.distance_fade_length = 6.
	return n


func animate(t: float):
	if not root.visible:
		return
	var phase = fposmod(t, 1.69)
	var action = smoothstep(.156, 1.034, phase) - smoothstep(1.037, 1.287, phase)
	var elapsed = phase - 1.284
	var power = 1. - smoothstep(.0, .364, elapsed) if elapsed >= .0 else .0
	var tap = sin(phase * 14.86) * power
	var smith = workers[0]
	smith.Mask.rotation = Vector3(
		.088 - .12 * action + .173 * power, .126 * sin(t * 1.431), -.073 + .096 * action
	)
	smith.Hammer.rotation = Vector3(-.839 * action - .066 * absf(tap), -.039 * action, -.071 * action)
	smith.Brush.rotation.z = sin(t * 2.463) * .213
	var host = workers[1]
	host.Mask.rotation = Vector3(-.052 * sin(t * 2.43), .342 * sin(t * 1.23), .095 * cos(t * .92))
	host.Hammer.rotation.x = -.146 - .211 * sin(t * 1.28)
	host.Brush.rotation.z = sin(t * 1.572) * .246
	hearth.light_energy = .94 + .192 * sin(t * 9.7) + .144 * cos(t * 17.39)
	flash.light_energy = .383 + power * 2.23
	for j in sparks.size():
		var n = sparks[j]
		var alive = elapsed - .022 * (j % 3)
		n.visible = alive > 0. and alive < .243 + .041 * (j % 4)
		if n.visible:
			var dir = Vector3.FORWARD.rotated(Vector3.UP, j * 2.399)
			var velocity = dir * (1.37 + .217 * (j % 4)) + Vector3.UP * (1.36 + .381 * (j % 5))
			n.position = Vector3(-.227, 1.091, .873) + velocity * alive - Vector3.UP * alive * alive * 6.364
			n.basis = (
				Basis.looking_at(velocity - Vector3.UP * 12.728 * alive, Vector3.UP)
				* Basis(Vector3.RIGHT, PI * .5)
			)
			n.scale = Vector3.ONE * maxf(.06, 1. - alive * 2.59)
	var count = floori((t - 1.284) / 1.69)
	if beat != count:
		beat = count
		return elapsed >= .0 and elapsed < .087
	return false
