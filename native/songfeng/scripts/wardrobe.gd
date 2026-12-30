extends RefCounted
## Every visible part shares the main rig and both animation libraries. The item shelf
## and the breakthrough panel can call fit() without touching player data.
const REGALIA = preload("res://art/Regalia.glb")
const INK = preload("res://shaders/ink.gdshader")
const FROST = ["Locks", "Wisps", "Frostlocks", "Hairline"]
const PART = ["Blade", "Ring", "Shawl", "Jade"]
const GLEAM = [
	Color(.053, .97, .367),
	Color(.143, .537, 1.33),
	Color(.926, .251, 1.19),
	Color(1.447, .611, .068),
	Color(1.68, .079, .112)
]
const DYES = ["148f5e", "337edd", "9046c6", "dc7f22", "c62436"]
const MANTLES = ["156460", "1074a2", "ae1025", "7653bb", "2a243f"]
const SILK = ["39bdb3", "5be4f6", "ff7727", "ebc1ff", "ffdf82"]
const THREADS = [
	"",
	"239075",
	"de6087",
	"3d5997",
	"d63e1b",
	"5cb5e1",
	"148b83",
	"8159bb",
	"3b506d",
	"2d807b",
	"f6ac48",
	"7887de",
	"246699"
]
const Finial = preload("res://scripts/finial.gd")
var finial
var styles = [0, 0, 0, 0]
var temper = [0, 0, 0, 0]
var skeleton: Skeleton3D
var dusk = .0
var items = {}
var originals = {}
var plume = []
var colour = Color(.033, .875, .836)
var cloak = 0
var worn = [-1, -1, -1, -1]
var clock = .0
const MATERIAL = preload("res://shaders/damask.gdshader")
const HIDE = [
	"Belt",
	"Boots",
	"Collar",
	"Crane",
	"Floral",
	"JadeDrop",
	"JadeSilk",
	"Ornaments",
	"Porcelain",
	"SilkTie",
	"Trim",
	"CloudYoke",
	"SilkVeil",
	"Kingfisher"
]
var fitted = -1
var looks = {}
var tailoring = {}
var saved = {}

# The wardrobe index and the material's effect id are separate: the
# four ascension shaders keep their original ids even as more looks arrive.
const BEYOND = 12
const SILKS = [
	["8bdbd0", "125369", "d8fff7", "ffda89", "45ffe0"],
	["b61e37", "33142c", "f7874c", "ffbe63", "fc5451"],
	["fff2d2", "213347", "87a8a0", "eabd76", "57e3d0"],
	["473984", "151437", "b9a1f8", "e0edff", "61d9ff"]
]
var animation: AnimationPlayer


func load_silks():
	if looks.has(BEYOND):
		return
	var tray = load("res://art/Beyond.glb").instantiate()
	var player = tray.find_child("AnimationPlayer", true, false)
	animation.add_animation_library("Beyond", player.get_animation_library(""))
	for i in 4:
		var part = tray.find_child("Beyond" + str(i + 5), true, false)
		var index = BEYOND + i
		part.owner = null
		part.get_parent().remove_child(part)
		skeleton.add_child(part)
		part.skeleton = NodePath("..")
		part.extra_cull_margin = 2.1
		part.hide()
		var mat = ShaderMaterial.new()
		mat.shader = MATERIAL
		mat.set_shader_parameter("look", 8 + i)
		mat.set_shader_parameter("stitches", load("res://art/Silk/Beyond%d.png" % (i + 5)))
		for j in 5:
			mat.set_shader_parameter(
				["primary", "secondary", "lining", "thread", "jewel"][j], rgb(SILKS[i][j])
			)
		part.material_override = mat
		tailoring[index] = mat
		looks[index] = [part]
	tray.free()


func beyond(rank: int):
	load_silks()
	cover()
	fitted = BEYOND + rank - 5
	var mat = tailoring[fitted]
	var palette = SILKS[rank - 5]
	var shine = .0
	# The three fitted accessories keep their own colours without clipping
	# through a second pair of sleeves or a second train. Use the original
	# palette every time so a fitting or a grade change never compounds.
	for slot in range(1, 4):
		var base = rgb(palette[[0, 3, 2, 4][slot]])
		if worn[slot] >= 0:
			var metal = vec(GLEAM[worn[slot]])
			if styles[slot] > 0:
				metal = metal.lerp(rgb(THREADS[styles[slot]]) * 1.34, .41)
			base = base.lerp(metal, [.0, .263, .398, .529][slot])
			if slot == 2:
				shine = .061 * (worn[slot] + 1)
		mat.set_shader_parameter(["", "thread", "lining", "jewel"][slot], base)
	mat.set_shader_parameter("inlay", shine)
	mat.set_shader_parameter("dusk", dusk)
	looks[fitted][0].show()
	plume.append(mat)


func cover():
	for name0 in HIDE:
		saved[name0] = originals[name0].visible
		originals[name0].hide()
	for part in items.values():
		if not String(part.name).contains("Blade"):
			part.hide()


func dress(rig: Skeleton3D, player: AnimationPlayer):
	animation = player
	for part in rig.get_children():
		if part is MeshInstance3D:
			originals[String(part.name)] = part
	var tray = REGALIA.instantiate()
	# The two GLBs use identical rest poses and bone paths. Only keep the
	# animation library and wearable meshes, never a second live skeleton.
	var rites: AnimationPlayer = tray.find_child("AnimationPlayer", true, false)
	player.add_animation_library("Rites", rites.get_animation_library(""))
	skeleton = rig
	attach(tray)
	finial = Finial.new()
	finial.mount(rig)


func attach(tray: Node3D):
	for part in tray.find_children("*", "MeshInstance3D", true, false):
		var name0 = String(part.name)
		items[name0] = part
		part.visible = false
		part.owner = null
		part.get_parent().remove_child(part)
		skeleton.add_child(part)
		part.skeleton = NodePath("..")
		part.extra_cull_margin = 1.891
		var m = ShaderMaterial.new()
		m.shader = INK
		m.set_shader_parameter("textured", false)
		m.set_shader_parameter("family", 6)
		m.set_shader_parameter("dusk", dusk)
		var order = int(name0.right(1))
		var metal = name0.contains("Blade")
		var realm = name0.begins_with("Realm")
		if name0.contains("Jade") or name0.contains("Ring"):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.set_shader_parameter("luminosity", .048 + .038 * order + (.146 if metal else .0))
		m.set_shader_parameter("accent", rgb(SILK[order]) if realm else vec(GLEAM[order]))
		m.set_shader_parameter("steel", metal)
		part.material_override = m
	tray.free()


func vec(c: Color):
	return Vector3(c.r, c.g, c.b)


func rgb(hex: String):
	return vec(Color(hex).srgb_to_linear())


func sync(g):
	var tiers = []
	for i in 4:
		tiers.append(g.rarity[i] if g.gear[i] > 0 else -1)
	temper = g.temper.duplicate()
	fit(g.robe(), tiers, g.families)
	engrave(g, tiers, g.families)
	if g.fashion.current >= 0:
		costume(g.fashion, g.fashion.current, g.fashion.dyes[g.fashion.current])


func engrave(g, tiers, sets):
	var a = g.awakening
	var glow = Finial.STONES[a.style]
	for i in 4:
		if tiers[i] < 0:
			continue
		var bright = bool(a.insignia[a.Items.key(i, tiers[i], sets[i])] & a.AWAKE)
		var mat = garment(i).material_override
		mat.set_shader_parameter("inscribed", bright)
		mat.set_shader_parameter("gem", vec(glow))
		if i == 0 and bright:
			colour = colour.lerp(glow, .746)
		if i == 0 and (bright or a.style):
			finial.choose(a.style, bright)
	if a.style and tiers[0] < 0:
		finial.choose(a.style, false)


func garment(slot: int) -> MeshInstance3D:
	var base = "" if styles[slot] == 0 else "Set" + str(styles[slot])
	return items.get(base + PART[slot] + str(worn[slot]))


func weapon() -> MeshInstance3D:
	return originals.Jian if worn[0] < 0 else garment(0)


func fit(rank: int, tiers: Array, schools = [0, 0, 0, 0]):
	# Only instantiate a school when first equipped or viewed. The meshes
	# remain on the shared skeleton so later swaps do not perform scene I/O.
	clear_costume()
	finial.hide()
	styles = schools.duplicate()
	for n in styles:
		if n > 0 and not items.has("Set%dBlade0" % n):
			attach(load("res://art/Robes/Set%d.glb" % n).instantiate())
	cloak = rank
	worn = tiers.duplicate()
	for mesh in items.values():
		mesh.visible = false
	originals.Jian.visible = tiers[0] < 0
	colour = GLEAM[tiers[0]] if tiers[0] >= 0 else Color(.033, .875, .836)
	plume.clear()
	for i in 5:
		var current = items.get("Realm" + str(rank)) if i == 4 else garment(i)
		if current == null:
			continue
		current.visible = true
		var material = current.material_override
		plume.append(material)
		if i < 4:
			material.set_shader_parameter("inscribed", false)
			var heat = temper[i]
			var glow_stage = (
				int(heat >= 5) + int(heat >= 10) + int(heat >= 20) + int(heat >= 35) + int(heat >= 50)
			)
			material.set_shader_parameter("heat", float(glow_stage))
			material.set_shader_parameter(
				"luminosity", .048 + .038 * tiers[i] + (.146 if i == 0 else .0) + glow_stage * .051
			)
			if i == 0:
				colour *= 1. + glow_stage * .131
	var attire = tiers[2]
	var jade = tiers[3]
	# Large ceremonial collars and the sun mantle supply their own silhouette.
	originals.CloudYoke.visible = rank == 0 and attire < 2
	originals.SilkVeil.visible = rank < 3 and attire < 3
	var tint_rank = mini(rank, 4)
	var sleeve = rgb(MANTLES[tint_rank])
	var dye = rgb(DYES[attire]) if attire >= 0 else sleeve
	if styles[2] > 0 and attire >= 0:
		var cloth = rgb(THREADS[styles[2]])
		sleeve = cloth.lerp(sleeve, .26)
		dye = cloth.lerp(dye, .23)
	var glow = rgb(SILK[tint_rank])
	for name0 in originals:
		var mat = originals[name0].material_override
		var mix0 = .0
		var accent = dye
		match name0:
			"Porcelain":
				mix0 = (.435 + .084 * attire) if attire >= 0 else (.0 if rank == 0 else .514)
				if rank > 0:
					accent = dye.lerp(sleeve, .353)
			"JadeSilk", "Boots", "Crane", "Collar":
				mix0 = .887 if rank > 0 or attire >= 0 else .0
				accent = sleeve if rank > 0 else dye
			"SilkTie", "Belt":
				mix0 = .873 if jade >= 0 or rank > 0 else .0
				accent = rgb(DYES[jade]) if jade >= 0 else glow
			"CloudYoke", "SilkVeil":
				mix0 = .806 if rank > 0 or attire >= 0 else .0
				accent = sleeve.lerp(dye, .32) if rank > 0 else dye
			"Locks", "Wisps", "Frostlocks":
				mix0 = [.0, .026, .083, .431, .814, .067, .173, .282, .903][rank]
				accent = [
					Vector3.ZERO,
					Vector3(.041, .07, .081),
					Vector3(.141, .008, .022),
					Vector3(.383, .291, .624),
					Vector3(.966, .916, .806),
					Vector3(.028, .236, .211),
					Vector3(.217, .043, .084),
					Vector3(.116, .124, .201),
					Vector3(.727, .732, 1.096)
				][rank]
		mat.set_shader_parameter("dye_ratio", mix0)
		mat.set_shader_parameter("accent", accent)
	for knot in FROST:
		originals[knot].material_override.set_shader_parameter("silver", rank == 8)
	if rank >= 5:
		beyond(rank)
	return colour


func clear_costume():
	if fitted < 0:
		return
	plume.erase(tailoring[fitted])
	for piece in looks[fitted]:
		piece.hide()
	for name0 in saved:
		originals[name0].visible = saved[name0]
	saved.clear()
	fitted = -1


func load_look(index: int):
	var base = "Look" + str(index)
	var tray = load("res://art/Silk/" + base + ".glb").instantiate()
	var mat = ShaderMaterial.new()
	mat.shader = MATERIAL
	mat.set_shader_parameter("look", index if index < 8 else index + 4)
	mat.set_shader_parameter("stitches", load("res://art/Silk/Pattern%d.png" % index))
	tailoring[index] = mat
	var parts = []
	for name0 in ["Silk", "Trim", "Comb"]:
		var part = tray.find_child(base + name0, true, false)
		part.owner = null
		part.get_parent().remove_child(part)
		skeleton.add_child(part)
		part.skeleton = NodePath("..")
		part.material_override = mat
		part.extra_cull_margin = 2.1
		parts.append(part)
	looks[index] = parts
	tray.free()


func costume(fashion, index: int, design: Array):
	if not looks.has(index):
		load_look(index)
	clear_costume()
	cover()
	for name0 in FROST:
		originals[name0].material_override.set_shader_parameter("dye_ratio", .0)
		originals[name0].material_override.set_shader_parameter("silver", false)
	var palette = fashion.palette(index, design)
	var mat = tailoring[index]
	for j in 5:
		mat.set_shader_parameter(["primary", "secondary", "lining", "thread", "jewel"][j], rgb(palette[j]))
	mat.set_shader_parameter("dusk", dusk)
	fitted = index
	for part in looks[index]:
		part.show()
	looks[index][2].visible = bool(design[3])
	originals.Kingfisher.visible = not design[3]
	plume.append(mat)


func tick(t: float, light: Vector3, lantern = Vector4.ZERO):
	clock = fmod(t, 4096.)
	finial.move(clock)
	for mat in plume:
		mat.set_shader_parameter("age", clock)
		mat.set_shader_parameter("aura", light)
		mat.set_shader_parameter("lantern", lantern)


func hour(amount: float):
	dusk = amount
	if fitted >= 0:
		tailoring[fitted].set_shader_parameter("dusk", amount)
	for part in items.values():
		part.material_override.set_shader_parameter("dusk", amount)
