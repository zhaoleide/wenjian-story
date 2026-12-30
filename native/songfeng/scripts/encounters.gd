extends Node3D
## Visual-only fights on the seven open maps. Both sides, their animation
## clock and the three reusable effects are owned here, outside Trial.
const Trial = preload("res://scripts/trial.gd")
const Atlas = preload("res://scripts/atlas.gd")
const Puppet = preload("res://scripts/spirits.gd")
# Each companion has an opening and a different way of answering an enemy.
const FORMS = [
	["Cut", "Thrust", "Cleave", "Sweep"],
	["Thrust", "Cut", "Return", "Vermilion"],
	["Sweep", "Thrust", "Cut", "Cleave"],
	["Cut", "Thrust", "Sweep", "Frost"],
	["Cleave", "Sweep", "Cut", "Cleave"],
	["Thrust", "Frost", "Cut", "Return"],
	["Cut", "Sweep", "Return", "Thrust"]
]
const SALUTES = ["风停了。", "再来一场！", "好身法。", "该采药了。", "痛快！", "收剑。", "这一式，记下了。"]
const SPEED = [.93, 1.24, .88, 1.04, .91, 1.08, 1.15]
var actor
var zone = 0
var slot = 0
var origin = Vector2.ZERO
var center = Vector2.ZERO
var direction = Vector2.RIGHT
var prey
var model
var slash: MeshInstance3D
var spark: MeshInstance3D
var guard: MeshInstance3D
var phase = "approach"
var timer = .0
var span = .0
var victories = 0
var combo = 0
var clip = ""
var contact = false
var flare = .0


func setup(app, guest, number: int, anchor: Vector2):
	actor = guest
	slot = number
	zone = app.game.zone
	origin = anchor
	slash = app.blades.object(self, app.blades.crescent, app.blades.trace)
	spark = app.blades.object(self, app.blades.spark, app.blades.trace)
	spark.set_instance_shader_parameter("style", 2.)
	guard = app.blades.object(self, app.blades.plane, app.blades.emblem)
	guard.set_instance_shader_parameter("rune", 1.)
	guard.set_instance_shader_parameter("ink", Color(guest.tint, .72))
	slash.hide()
	spark.hide()
	guard.hide()
	begin(app)


func relocate(anchor: Vector2):
	# The fight keeps its own animation clock, attack and opponents when a
	# distant district comes into view. Its transforms are in map space.
	var shift = anchor - origin
	origin = anchor
	center += shift
	actor.at(zone, Atlas.bound(zone, Atlas.xz(actor.position) + shift))
	if prey:
		prey.home = Atlas.bound(zone, prey.home + shift)
		prey.pos = Atlas.bound(zone, prey.pos + shift)
		model.last = prey.pos
		model.position = Atlas.world(zone, prey.pos) - Atlas.ORIGINS[zone]


func begin(app):
	var turn = sin(slot * 1.926 + victories * 1.743 + zone * .35)
	center = origin + Vector2(turn * 1.56, sin(victories * 2.21) * 1.946)
	direction = Vector2(-1. if slot else 1., .0).rotated(turn * .731)
	var role = (
		Trial.ELITE
		if (victories + slot) % 3 == 0
		else Trial.FOX if (victories + slot) % 3 == 1 else Trial.WICK
	)
	prey = Trial.Spirit.new()
	prey.district = zone
	prey.id = -1 - slot - 3 * victories
	prey.species = role
	prey.maximum = 151 if role == Trial.ELITE else (79 if role == Trial.FOX else 62)
	prey.hp = prey.maximum
	prey.home = Atlas.bound(zone, center + direction * 1.56)
	prey.pos = prey.home
	prey.face = -direction
	model = Puppet.new()
	add_child(model)
	model.setup(prey, app.land, app.blades)
	# Moonlit edging distinguishes sparring partners from red-bar enemies.
	model.mat.set_shader_parameter("practice", true)
	if victories == 0:
		actor.at(zone, Atlas.bound(zone, center - direction * 3.619))
	actor.face(prey.pos - Atlas.xz(actor.position), 1.)
	actor.draw_sword = true
	actor.speech = ""
	actor.perform("Run", .844)
	phase = "approach"
	timer = .0
	combo = 0


func move_goal(goal: Vector2, speed: float, dt: float):
	var p = Atlas.xz(actor.position)
	actor.at(zone, Atlas.bound(zone, p.move_toward(goal, speed * dt)))


func play(name0: String, duration: float):
	timer = .0
	span = duration
	clip = name0
	var length = actor.anim.get_animation("Main/" + clip).length
	actor.perform(clip, length / span, true)


func attack():
	phase = "attack"
	contact = false
	var name0 = FORMS[actor.identity][combo % 4]
	var duration = .977 if name0 in ["Cleave", "Vermilion", "Frost"] else .736
	play(name0, duration / SPEED[actor.identity])


func parry():
	phase = "defend"
	prey.duration = .644 if prey.species == Trial.ELITE else .501
	prey.warning = prey.duration
	play("Ward", prey.duration + .35)


func hit():
	contact = true
	combo += 1
	var strong = clip in ["Cleave", "Sweep", "Frost", "Vermilion"]
	var damage = (43 if strong else 27) + (8 if actor.identity == 4 else 0)
	prey.hp = maxi(0, prey.hp - damage)
	prey.hurt = .16
	model.struck({"slot": 2 if strong else 0, "direction": direction, "chain": combo, "critical": strong})
	flare = .251
	spark.position = Vector3(prey.pos.x, Atlas.level(zone, prey.pos) + prey.chest_height(), prey.pos.y)
	spark.rotation = Vector3(.862 if combo % 2 == 1 else -.591, atan2(direction.x, direction.y), .0)
	if prey.hp == 0:
		model.retire()
		victories += 1
		actor.say(SALUTES[actor.identity], 1.692)
		phase = "victory"
		timer = .0


func effects(dt: float):
	var f = timer / maxf(.01, span)
	slash.visible = phase == "attack" and f > .194 and f < .816
	if slash.visible:
		var a = smoothstep(.193, .816, f)
		var flipped = -1. if combo % 2 else 1.
		slash.rotation = Vector3(
			.0, atan2(direction.x, direction.y) + (.49 - a) * flipped * .941, .373 * flipped
		)
		slash.position = actor.position + Vector3.UP * 1.146
		slash.scale = Vector3.ONE * (1.546 + .966 * a)
		slash.set_instance_shader_parameter("phase", a)
		slash.set_instance_shader_parameter("tint", Color(actor.tint, .703 * sin(a * PI)))
	flare = maxf(.0, flare - dt)
	spark.visible = flare > 0.
	if spark.visible:
		var q = flare / .251
		spark.scale = Vector3(.671 * q, .471 * q, 2.841 - 1.591 * q)
		spark.set_instance_shader_parameter("tint", Color(actor.tint, q))
	guard.visible = phase == "defend"
	if guard.visible:
		guard.scale = Vector3.ONE * (.518 + 1.175 * sin(f * PI))
		guard.set_instance_shader_parameter("spin", f * .297)
		guard.position = actor.position + Vector3(direction.x * .597, 1.11, direction.y * .597)
		guard.rotation = Vector3(PI * .5, atan2(direction.x, direction.y), .0)


func step(dt: float, app):
	timer += dt
	var p = Atlas.xz(actor.position)
	if prey and prey.hp > 0:
		var offset = prey.pos - p
		if offset.length_squared() > .002:
			direction = offset.normalized()
		actor.face(direction, dt)
		prey.face = -direction
		prey.age += dt
		prey.moving = false
		prey.hurt = maxf(.0, prey.hurt - dt)
		prey.lunge = maxf(.0, prey.lunge - dt)
		match phase:
			"approach":
				# Two-sided closing leaves neither blade swinging into empty air.
				var reach = 1.736 + prey.body() * .462
				if offset.length() < reach + .194:
					attack()
				else:
					move_goal(prey.pos - direction * reach, 3.67 * SPEED[actor.identity], dt)
					prey.moving = true
					prey.pos = Atlas.bound(zone, prey.pos.move_toward(p + direction * reach, dt * 1.41))
			"attack":
				if timer >= span * .442 and not contact:
					hit()
				if prey.hp > 0 and timer >= span:
					if combo % 2 == 1:
						parry()
					else:
						attack()
			"defend":
				var old = prey.warning
				prey.warning = maxf(.0, prey.warning - dt)
				if old > 0. and prey.warning <= .0:
					prey.lunge = .234
				if prey.lunge > 0.:
					move_goal(p - direction * .368, 1.083, dt)
				if timer >= span:
					phase = "approach"
					actor.perform("Run", .919)
	if phase == "victory":
		if timer > .419 and actor.draw_sword:
			actor.draw_sword = false
			actor.perform("Gather" if actor.identity == 3 else "Rest")
		if timer > 2.816 + .313 * slot:
			begin(app)
	if model:
		model.mat.set_shader_parameter("dusk", app.land.dusk)
		if model.dead:
			if model.fade(dt):
				model.free()
				model = null
				prey = null
		else:
			model.advance(dt, prey)
	actor.pose(dt, app)
	effects(dt)


func caption() -> String:
	if phase == "victory" or not prey:
		return "休整"
	if prey.species == Trial.ELITE:
		return "挑战精英"
	return "历练中"


func frame(eye: Vector2, player: Vector2, combat: bool):
	var p = Atlas.xz(actor.position)
	var limit = 4.61 if combat else 1.73
	if prey:
		p = p.lerp(prey.pos, .5)
	if p.distance_to(player) < limit or p.distance_to(eye) < 2.13:
		actor.hide()
	visible = actor.visible
