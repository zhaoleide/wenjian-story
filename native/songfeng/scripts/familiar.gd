extends RefCounted
## Allies live in the current district's coordinates. Their poses are cosmetic.
## Targeting and damage stay with Trial, including while no model is loaded.
const Atlas = preload("res://scripts/atlas.gd")
const Trial = preload("res://scripts/trial.gd")
const Puppet = preload("res://scripts/spirits.gd")
const BEASTS = [[0, 0], [1, 0], [10, 0], [8, 4]]
const CHARMS = ["", "TideMirror", "StormSeal", "DeepPearl"]
const HUES = [Color.WHITE, Color(.19, 1.19, .77), Color(1.49, .295, .041), Color(.37, .865, 1.34)]
var model
var spirit
var relic
var pet = 0
var focus = 0
var flash = .0
var bearing = Vector2.UP
var last = Vector2.ZERO


func release_pet():
	if is_instance_valid(model):
		model.hide()
		model.queue_free()
	model = null
	spirit = null
	pet = 0


func release_charm():
	if is_instance_valid(relic):
		relic.hide()
		relic.queue_free()
	relic = null
	focus = 0
	flash = 0.


func clear():
	release_pet()
	release_charm()
	bearing = Vector2.UP


func equip(app):
	var g = app.game
	if pet != g.arts.pet:
		release_pet()
		pet = g.arts.pet
		if pet:
			last = g.pos
			bearing = g.face
			spirit = Trial.Spirit.new()
			spirit.district = BEASTS[pet][0]
			spirit.species = BEASTS[pet][1]
			spirit.id = 613 + pet
			spirit.pos = station(g)
			spirit.face = bearing
			model = Puppet.new()
			app.actors.add_child(model)
			model.setup(spirit, app.land, app.blades)
			model.scale = Vector3.ONE * [0., .541, .563, .413][pet]
			model.mat.set_shader_parameter("spirit_light", Vector3(.092, .222, .154))
	if focus != g.arts.focus:
		release_charm()
		focus = g.arts.focus
		if focus:
			relic = app.land.carving(CHARMS[focus], false, true)
			app.actors.add_child(relic)


func station(g) -> Vector2:
	var right = Vector2(-bearing.y, bearing.x)
	return Atlas.bound(g.zone, g.pos - right * 1.765 - bearing * .437)


func act(e, blades):
	if e.kind in ["reaction", "absorb"]:
		flash = .42
	if e.kind != "partner" or not spirit:
		return
	spirit.lunge = .234
	var p = blades.point(spirit.pos, .429)
	var target = blades.point(e.at, .62)
	var look = e.at - spirit.pos
	if look.length_squared() > .01:
		spirit.face = look.normalized()
	var fx = blades.arts
	var hue = HUES[pet]
	fx.flare(p, hue, 1.38, 1.11, .368)
	fx.flecks(p, hue, 2., .67, .76, .61, .543, .0, true)
	var link = fx.mark("wisp", fx.quad, fx.ray, p, hue, .33)
	link.end = target
	link.size = Vector3(.87, 1.29, 1.)
	link.node.set_instance_shader_parameter("stroke", .0)
	link.curve = .42 if pet == 1 else .875
	if pet == 1:
		fx.petals(target - Vector3.UP * .54, 1.48, hue, .62, .122)
	elif pet == 2:
		for side in [-1., 1.]:
			fx.slash(target, Vector3.FORWARD, .92, hue, side * .91, side * 1.81, .34, .129, fx.stream)
	else:
		fx.sigil(target - Vector3.UP * .56, 3.98, hue, .84, false, .58, .19)
		fx.flecks(target, hue, 1., 3.86, 1.37, .77, .697, .156)


func tick(app, dt: float):
	var g = app.game
	if model:
		var delta = g.pos - last
		if delta.length_squared() > .00001:
			bearing = bearing.slerp(delta.normalized(), 1. - exp(-dt * 9.43)).normalized()
		last = g.pos
		var goal = station(g)
		var gap = goal.distance_to(spirit.pos)
		spirit.age += dt
		spirit.lunge = maxf(.0, spirit.lunge - dt)
		spirit.moving = gap > .12
		if gap > 6.:
			spirit.pos = goal
		elif spirit.moving:
			spirit.pos = Atlas.bound(
				g.zone, spirit.pos.move_toward(goal, dt * minf(11.2, 2.15 + gap * 8.6))
			)
		if spirit.lunge <= .0:
			spirit.face = spirit.pos.direction_to(goal) if gap > .39 else g.face
		model.advance(dt, spirit)
		model.position.y = Atlas.level(g.zone, spirit.pos)
		model.mat.set_shader_parameter("dusk", app.land.dusk)
	if relic:
		flash = maxf(0., flash - dt)
		var phase = g.clock * 2.51
		var side = Vector3.RIGHT.rotated(Vector3.UP, app.hero.rotation.y)
		var forward = Vector3.BACK.rotated(Vector3.UP, app.hero.rotation.y)
		var point = app.blades.point(g.pos, 1.747 + .084 * sin(phase))
		relic.position = point - side * (1.321 + .095 * cos(phase)) - forward * .26
		relic.rotation = Vector3(
			.14 * cos(phase), g.clock * (1.37 if focus != 1 else .815), .146 * sin(phase)
		)
		relic.scale = Vector3.ONE * (.745 + .043 * g.arts.mastery[focus - 1] + .574 * flash)
