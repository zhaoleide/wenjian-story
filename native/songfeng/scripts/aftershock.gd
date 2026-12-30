extends MeshInstance3D
## A camera-local edge pass. It never samples the screen and cannot obscure UI.
const Atlas = preload("res://scripts/atlas.gd")
var force = .0
var anchor = Vector2.ZERO
var height = .0
var duration = .0
var tint = Vector3.ZERO


func _ready():
	mesh = QuadMesh.new()
	mesh.size = Vector2(2., 2.)
	position.z = -1.2
	extra_cull_margin = 4.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink = ShaderMaterial.new()
	ink.shader = preload("res://shaders/pressure.gdshader")
	ink.render_priority = 91
	material_override = ink
	reset()


func reset():
	force = .0
	visible = false


func contact(e: Dictionary, automatic: bool):
	if not e.get("principal", true) or e.get("beat", 0) < 0:
		return
	if e.slot < 9 or not e.has("at"):
		reset()
		return
	var burst = e.get("discharge", false)
	var last = e.slot == 13 and e.beat == 2
	anchor = e.at
	height = e.height
	var scale0 = [.694, .396, .794, .451, .478][e.slot - 9]
	if last:
		scale0 = 1.
	elif e.slot in [10, 12] and e.beat > 0:
		scale0 = .113
	force = minf(1., scale0 + (.159 if burst else .0)) * (.216 if automatic else 1.)
	duration = .277 if last else .16 if e.slot in [9, 11] else .109
	tint = Vector3(.968, .574, .262) if burst else Vector3(.262, .524, 1.138)


func compose(cam: Camera3D, g, active: bool, assist: float):
	visible = false
	if not active:
		reset()
		return
	var film = cam.cinema
	if film.passage >= duration or film.force <= .0:
		force = .0
	var windup = .0
	var point = anchor
	var y = height
	if film.shot == 13 and g.mode == 13 and force < .01:
		var t = film.clock / film.span
		windup = smoothstep(.0, .263, t) * (1. - smoothstep(.723, .811, t)) * (.36 if g.auto_hunt else 1.)
		point = g.aim
		y = 1.34
	if assist < .012 or (windup <= .001 and force <= .012):
		return
	var site = Atlas.world(g.zone, point, y)
	if cam.is_position_behind(site):
		return
	var frame = cam.get_viewport().get_visible_rect().size
	var uv = cam.unproject_position(site) / frame
	if not Rect2(-.12, -.12, 1.24, 1.24).has_point(uv):
		return
	visible = true
	material_override.set_shader_parameter("point", uv)
	material_override.set_shader_parameter("tint", tint)
	material_override.set_shader_parameter("charge", windup * assist)
	material_override.set_shader_parameter("force", force * assist)
	material_override.set_shader_parameter("age", clampf(film.passage / maxf(.001, duration), .0, 1.))
