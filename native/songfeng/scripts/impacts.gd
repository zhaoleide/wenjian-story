extends RefCounted
## Small on-target silhouettes are distinct from the large spell windups.
## They use the existing accent pool; never advance the simulation or its RNG.
const Tempest = preload("res://scripts/tempest.gd")
const Shard = preload("res://scripts/shards.gd")
const Crack = preload("res://scripts/fracture.gd")
var bursts = []
var rubble = Shard.new().stones()
var burst = ShaderMaterial.new()
var stone = ShaderMaterial.new()
var ground = ShaderMaterial.new()
var contacts = 0
var cooldown = .0


func _init():
	for i in 7:
		bursts.append(Shard.new().bloom(i))
	burst.shader = preload("res://shaders/impact.gdshader")
	stone.shader = preload("res://shaders/debris.gdshader")
	ground.shader = preload("res://shaders/fracture.gdshader")
	burst.render_priority = 2
	ground.render_priority = -8


func advance(dt: float):
	contacts = 0
	cooldown = maxf(.0, cooldown - dt)


func family(e: Dictionary) -> int:
	var path = e.get("path", 0)
	match e.slot:
		0:
			return Shard.STEEL if e.get("chain", 1) != 3 else Shard.SUN
		1:
			return Shard.JADE if path != 2 else Shard.STEEL
		2:
			return Shard.FIRE if path == 2 else Shard.ICE
		3, 8:
			return Shard.SUN if path != 1 else Shard.JADE
		4, 9, 10, 11, 12, 13:
			return Shard.THUNDER
		5:
			return Shard.PETAL if path != 2 else Shard.SUN
		6:
			return Shard.FIRE
		7:
			return Shard.ICE
	return Shard.JADE


func colour(fx, e):
	var path = e.get("path", 0)
	match e.slot:
		0:
			return fx.GOLD if e.get("chain", 1) == 3 else fx.blade_colour
		1:
			return fx.FERN if path != 2 else fx.SUN
		2:
			return fx.FIRE if path == 2 else fx.GLASS
		3:
			return [fx.GOLD, fx.FROST, fx.FIRE][path]
		4:
			return fx.ORCHID
		5:
			return fx.FERN if path != 2 else fx.GOLD
		6:
			return fx.FIRE
		7:
			return fx.GLASS if path == 2 else fx.ORCHID
		9, 10, 11, 12, 13:
			return Tempest.tint(e)
		8:
			return fx.MINT if path == 1 else fx.GOLD
	return fx.MINT


func contact(fx, e: Dictionary, center: Vector3):
	var hue = colour(fx, e)
	var tick = e.get("beat", 0)
	if tick < 0 or e.slot < 0:
		fx.flecks(center, hue, .0, .57, .59, .685, .266, .0, true)
		return
	var combo = e.slot == 0 and e.get("chain", 1) == 3
	var heavy = combo or (e.slot in [3, 8, 13] and tick == 2) or e.get("discharge", false)
	var k = 1.376 if heavy else (1.172 if e.critical else .911)
	var turn = .632 if e.id % 2 else -.671
	fx.flare(center, Color(hue, .817), k * 1.586, k * .824, .193, turn)
	if contacts >= (3 if fx.simple else 7) and not e.get("boss", false):
		return
	contacts += 1
	var style = family(e)
	var hold = [.292, .408, .546, .368, .513, .659, .396][style]
	var dir: Vector2 = e.get("direction", Vector2.UP)
	var angle = atan2(dir.x, dir.y)
	var a = fx.mark("contact", bursts[style], burst, center, hue, hold)
	a.turn = Basis(Vector3.UP, angle + .48 * sin(2.399 * e.id + tick + style))
	if style in [Shard.STEEL, Shard.SUN]:
		a.turn *= Basis(Vector3.BACK, turn + .457 * tick)
	a.size = Vector3.ONE * k * (1.08 if e.get("boss", false) else .897)
	a.hold = .58
	if not fx.simple and (heavy or e.critical):
		fx.flecks(center, fx.IVORY, .0, k * 1.627, k * 1.184, k, .491, .021, true)


func landing(fx, e: Dictionary, district: int, p: Vector3, dir: Vector3):
	var last = e.slot in [3, 8] and e.tick == 2
	var sweep = e.slot == 0 and e.chain == 3
	var palm = e.slot == 5 and e.get("path", 0) == 2
	if not (last or sweep or palm):
		return
	var radius = (3.978 if last else 3.357) if not sweep else 1.878
	if sweep:
		p += dir * 1.689
		p.y = Crack.Atlas.level(district, Vector2(p.x, p.z))
	quake(fx, district, p, radius, colour(fx, e), atan2(dir.x, dir.z), sweep)


func quake(
	fx, district: int, p: Vector3, radius: float, tone: Color, angle = .0, small = false, fulgurite = false
):
	# A simultaneous wave of boss missiles shares a single large ground burst.
	if cooldown > .0 and not fulgurite:
		return
	cooldown = .167
	var mesh = Crack.new().lay(district, p, radius, angle, fx.simple)
	var a = fx.mark(
		"fulgurite" if fulgurite else "fissure",
		mesh,
		ground,
		p,
		Color(tone, .917),
		1.619 if fulgurite else .784 if small else 1.184
	)
	a.node.set_instance_shader_parameter("volt", fulgurite)
	a.hold = .691 if fulgurite else .56
	if not fx.simple or not small:
		var b = fx.mark("debris", rubble, stone, p + Vector3.UP * .07, tone, .594 if small else .76)
		b.turn = Basis(Vector3.UP, angle)
		b.size = Vector3.ONE * radius * .719
		b.hold = .66
