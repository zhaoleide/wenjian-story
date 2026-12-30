extends RefCounted
## The inspection model never enters the live encounter or the player's inventory.
const Atlas = preload("res://scripts/atlas.gd")
const Trial = preload("res://scripts/trial.gd")
const Puppet = preload("res://scripts/spirits.gd")
const Items = preload("res://scripts/treasures.gd")
const ROLES = ["近战", "远攻", "首领", "精英", "稀有"]
const TALES = [
	"师姐说，山门外有十四盏引魂灯。第一盏藏在五尾的雪里。",
	"鹿衔竹枝越涧。溪流尽头有枚石印，刻着照水城的旧名。",
	"两枚潮印照见同一轮月，月下有只衔火的鸾鸟。",
	"守阙人的剑鞘里，留着师姐写给云行舟的半封信。",
	"",
	"月鼓又响，苍牙拦在寨前。狼群守着的，是失踪者的归路。",
	"渡船已空。千万片落花在桥下化作蝶翼，等人唤醒春天。",
	"雷兽折角，平原上的石阵才会停转。镇灯的铜芯就在其中。",
	"白鹿踏过封山的霜，冰角巨灵在雪下守着最后一颗火种。",
	"谷底的熔炉三年未熄，吞日衔着铸灯的炉心沉睡。",
	"狐面下有九簇火。一簇照来处，八簇引人误入歧途。",
	"墓门每开一次，便有一盏青灯沿水而去。今夜该让它们回家。",
	"八鼓齐鸣。取下铜甲雷将腰间的印，便可把雷引入灯芯。",
	"断剑指向北方。师姐把最后一句嘱托刻在最旧的剑上。",
	"十三印合，龙门开。破开云蛟的劫阵，带万家灯火回照水城。"
]
var area = 0
var species = 2
var model
var spirit


func open(app):
	area = app.game.zone if app.game.zone != 4 else 0
	species = 2
	display(app)


func close(app):
	if is_instance_valid(model):
		model.visible = false
		model.queue_free()
	model = null
	spirit = null
	for node in [app.hero, app.shadow, app.left_foot, app.right_foot]:
		node.visible = true


func display(app):
	close(app)
	for node in [app.hero, app.shadow, app.left_foot, app.right_foot]:
		node.visible = false
	spirit = Trial.Spirit.new()
	spirit.species = species
	spirit.district = area
	spirit.id = area * 5 + species
	spirit.face = Vector2.DOWN.rotated(-app.hero.rotation.y)
	model = Puppet.new()
	app.add_child(model)
	model.setup(spirit, app.land, app.blades)
	model.elapsed = 1.
	model.scale = Vector3.ONE * (2.31 / spirit.label_height())
	if spirit.rig() in ["wyrm", "moth", "bird", "crawler"]:
		model.scale *= .854
	tick(app, .0)


func tick(app, dt: float):
	if not is_instance_valid(model):
		return
	spirit.age += dt
	model.advance(dt, spirit)
	model.mat.set_shader_parameter("dusk", app.land.dusk)
	model.position = app.hero.position


func receive(b, id: String) -> bool:
	if id.begins_with("area"):
		area = int(id.substr(4))
	elif id.begins_with("species"):
		species = int(id.right(1))
	elif id == "guide":
		b.h.app.chart(Atlas.port(area))
		return true
	else:
		return false
	display(b.h.app)
	return true


func draw(b):
	var h = b.h
	var g = b.g
	var book = g.journal
	var clears = book.ordeals if book.ordeal else book.wins
	var logged = book.discovered()
	h.words(
		("天劫" if book.ordeal else "人间") + "印  %d / 14" % book.total(book.ordeal),
		b.left,
		b.top + 189,
		18,
		h.GOLD,
		h.BRUSH,
		-1
	)
	h.words("已斩妖灵  %d / 70" % logged, b.right, b.top + 189, 17, h.JADE, h.HEAVY, 1)
	for j in 14:
		var z = Atlas.CAMPAIGN[j]
		var x = b.left + j % 7 * 89.57
		var y = b.top + 212 + int(j / 7) * 45
		var rect = Rect2(x, y, 83, 38)
		var hot = h.zone("area" + str(z), rect)
		var color = h.GOLD if z == area else h.JADE if clears[z] else h.DIM
		h.slot(
			rect,
			Color("#1b4949") if z == area or hot else Color("#0b2930"),
			Color(color, .94 if z == area or hot else .26),
			5.
		)
		h.words(Atlas.name_of(z), x + 41.5, y + 19, 16, color, h.BRUSH)
	var family = Atlas.LOOT[area]
	h.words(Atlas.name_of(area), b.left, b.top + 333, 24, h.GOLD, h.BRUSH, -1)
	h.words(
		"推荐 %d 级    ·    %s套" % [Atlas.LEVEL[area], Items.SCHOOLS[family]],
		b.right,
		b.top + 334,
		17,
		h.WHITE,
		h.TEXT,
		1
	)
	var lore = TALES[area]
	if area == 14 and book.cleared():
		lore = "灯火映亮松风台。那半封信的末尾，只有一句「行舟，回家了」。"
	h.words(lore, b.left, b.top + 373, 16, h.DIM, h.TEXT, -1)
	var ordering = [0, 1, 3, 4, 2]
	for j in 5:
		var role = ordering[j]
		var y = b.top + 427 + j * 47
		var rect = Rect2(b.left, y - 20, b.WIDTH, 41)
		var hot = h.zone("species" + str(role), rect)
		var active = species == role
		var count = book.encounters[area * 5 + role]
		var color = [h.DIM, h.DIM, h.GOLD, h.ROSE, h.JADE][role]
		h.slot(
			rect,
			Color("#1a4147") if hot or active else Color("#0b272f"),
			Color(color, .887 if active else .251),
			5.
		)
		h.words(ROLES[role], b.left + 46, y, 16, color, h.HEAVY)
		h.stroke(b.left + 91, y - 11, b.left + 91, y + 11, Color(color, .35))
		h.words(Atlas.OPPONENTS[area][role], b.left + 117, y, 18, h.WHITE, h.BRUSH, -1)
		h.words(
			"击败 %d 次" % count if count else "尚未击败",
			b.right - 18,
			y,
			16,
			h.JADE if count else h.DIM,
			h.TEXT,
			1
		)
	var note = "首领招式  ·  " + Atlas.INVOCATIONS[area]
	if area in Atlas.FIELDS:
		note += "    ·    " + ("宝匣已取" if book.secrets & (1 << area) else "宝匣待寻")
	elif Atlas.dungeon(area):
		var best = book.best_time(area)
		note += "    ·    " + ("最快 %.1f 秒" % (best * .1) if best else "限时 %d 秒" % Atlas.TRIAL_SECONDS[area])
	h.words(note, b.left, b.top + 679, 17, h.JADE, h.TEXT, -1)
	var need = Atlas.gate(area, g)
	var info = need if need else "已平定 %d 次" % clears[area] if clears[area] else "击败首领可得首通奖励"
	h.words(info, b.left, b.top + 749, 17, h.ROSE if need else h.WHITE, h.TEXT, -1)
	h.button("guide", "前往地图", Rect2(b.right - 191, b.top + 724, 191, 51), true, "", 18)
	h.words(Atlas.OPPONENTS[area][species], b.left - 55, h.height - 56, 22, h.GOLD, h.BRUSH, 1)
