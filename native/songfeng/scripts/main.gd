extends Node3D
const Atlas = preload("res://scripts/atlas.gd")
const Painting = preload("res://scripts/painting.gd")
const Trial = preload("res://scripts/trial.gd")
const Reflection = preload("res://scripts/reflection.gd")
const Puppet = preload("res://scripts/spirits.gd")
const HUD = preload("res://scripts/hud.gd")
const Album = preload("res://scripts/save.gd")
const KINDS = {
	"strike": 0,
	"lance": 1,
	"spin": 2,
	"sky": 3,
	"dodge": 4,
	"lotus": 5,
	"phoenix": 6,
	"frost": 7,
	"celestial": 8,
	"bolt": 9,
	"relay": 10,
	"flash": 11,
	"prison": 12,
	"judgment": 13
}

const I = Atlas.Isles
var sky = preload("res://scripts/soar.gd").new()
var map_return = "home"
var next_port = 0
var pending_ordeal = false
var travel_ordeal = false
var land = preload("res://scripts/land.gd").new()
var wardrobe = preload("res://scripts/wardrobe.gd").new()
var hero = preload("res://art/jianxian.glb").instantiate()
var camera = preload("res://scripts/lens.gd").new()
var echo = preload("res://scripts/echo.gd").new()
var blades = preload("res://scripts/blades.gd").new()
var ride = preload("res://scripts/flight.gd").new()
var song = preload("res://scripts/ambience.gd").new()
var game = Trial.new()
var profile = Album.new()
var campaign = {}
var archives = preload("res://scripts/archives.gd").new()
var actors = Node3D.new()
var stagecraft
var introduction = preload("res://scripts/introduction.gd").new()
var procession = preload("res://scripts/wishes.gd").new()
var people = preload("res://scripts/travellers.gd").new()
var companion = preload("res://scripts/familiar.gd").new()
const Ledger = preload("res://scripts/ledger.gd")
var ledger = Ledger.new()
var living = {}
var dead = []
var hud
var rig: Skeleton3D
var sword: int
var anim: AnimationPlayer
var face: MeshInstance3D
var lashes: MeshInstance3D
var shadow: MeshInstance3D
var left_foot: MeshInstance3D
var right_foot: MeshInstance3D
var foot_l: int
var foot_r: int
var mode = "home"
var return_mode = "home"
var hidden = false
var age = 0.
var elapsed = 0.
var cursor = Vector2.ZERO
var pressed = 0
var moved = 0.
var hold_time = 0.
var last_animation = ""
var dirty = false
var autosave = 0.
var offscreen = false
var closing = false
var rehearsal = false
var initial_pose = Transform3D.IDENTITY
var start_yaw = 0.
var art_pick = 0
var studio = preload("res://scripts/studio.gd").new()
var saved_clip = ""
var saved_speed = 1.
var saved_time = 0.
var photo_clips = [
	"Idle",
	"Run",
	"Raise",
	"Sweep",
	"Thrust",
	"Ward",
	"Fly",
	"Cut",
	"Return",
	"Cleave",
	"Dodge",
	"Vermilion",
	"Frost",
	"Starfall",
	"Thunderbolt",
	"Relay",
	"Flash",
	"Storm",
	"Judgment"
]
var camera_mode = "home"
var hit_hold = 0.
var hero_dyes = []


func _ready():
	if OS.get_cmdline_user_args().has("--probe"):
		rehearsal = true
	profile.allow = not rehearsal
	if rehearsal:
		game.random.seed = 77
	if not rehearsal:
		archives.boot(self)
	get_tree().auto_accept_quit = false
	get_window().min_size = Vector2i(856, 534)
	get_window().title = "问剑山海 · 松风台"
	Engine.max_fps = 60
	add_child(land)
	land.enter(game)
	add_child(ride)
	ride.setup(land)
	add_child(actors)
	actors.add_child(procession)
	# The serpent uses the district's materials but shares visibility and
	# pause rules with the opponents, including the studio and wardrobe.
	land.rain.dragon.reparent(actors, false)
	add_child(people)
	add_child(hero)
	rig = hero.find_children("*", "Skeleton3D", true, false)[0]
	anim = hero.find_child("AnimationPlayer", true, false)
	Painting.adorn(rig, anim)
	Painting.paint(hero)
	for mesh in hero.find_children("*", "MeshInstance3D", true, false):
		hero_dyes.append(mesh.material_override)
	face = hero.find_child("Face", true, false)
	lashes = hero.find_child("Lashes", true, false)
	sword = rig.find_bone("Blade")
	foot_l = rig.find_bone("FootL")
	foot_r = rig.find_bone("FootR")
	for title in ["Idle", "Run", "Fly", "Ride"]:
		anim.get_animation(title).loop_mode = Animation.LOOP_LINEAR
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	show_animation("Idle", 1., true)
	anim.advance(.607)
	add_child(camera)
	add_child(blades)
	blades.school.land = land
	blades.add_child(echo)
	echo.setup(rig)
	wardrobe.dress(rig, anim)
	update_attire()
	add_child(song)
	shadow = blades.contact(self, 1.396, 1.066)
	left_foot = blades.contact(self, .286, .464)
	right_foot = blades.contact(self, .286, .464)
	hud = HUD.new()
	hud.app = self
	add_child(hud)
	get_viewport().size_changed.connect(apply_display)
	apply_display()
	lighting(1. if profile.options.night else 0.)
	camera.view("home", 0.)
	camera.aim(0., "home", hero, game)
	simulate(0.)
	if rehearsal:
		print("SONGFENG_READY")


func update_attire():
	wardrobe.sync(game)
	blades.arts.blade_colour = wardrobe.colour
	var blade = wardrobe.weapon()
	blades.equip(blade, rig.get_bone_global_rest(sword))
	echo.equip(blade, wardrobe.looks.get(wardrobe.fitted, []))
	ride.band.set_instance_shader_parameter(
		"tint", Color(wardrobe.colour, .826) if game.gear[0] > 0 else ride.SEA
	)


func lighting(amount: float):
	wardrobe.hour(amount)
	land.hour(amount)
	for dye in hero_dyes:
		dye.set_shader_parameter("dusk", amount)
	for foe in living.values():
		foe.hour(amount)


func render_scale(actual: Vector2i, q: int, portrait: bool) -> float:
	# On a Retina display only the 3D surface is scaled. The calligraphy,
	# combat text, pointer coordinates and menus stay at the window DPI.
	var area = maxf(1., float(actual.x) * actual.y)
	var budget = [1327104., 2304000., 6000000.][q]
	if portrait and q != 0:
		budget *= 1.31
	var cap = .792 if q == 0 else (1.18 if portrait else 1.)
	return clampf(minf(sqrt(budget / area), cap), .25, 1.18)


func apply_display():
	var q = profile.options.quality
	var view = get_viewport()
	var actual = DisplayServer.window_get_size()
	# Multisampled depth does not resolve on every software/Metal device.
	# Use a single depth sample for portraits and lake reflections.
	var portrait = camera_mode not in ["play", "soar"]
	var resolution = render_scale(actual, q, portrait)
	var upscale = not portrait and q > 0 and resolution < .891
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if upscale else Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = resolution
	view.mesh_lod_threshold = [9.16, 5.11, 1.62][q]
	view.msaa_3d = (
		Viewport.MSAA_DISABLED
		if portrait
		else [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	)
	view.screen_space_aa = (
		Viewport.SCREEN_SPACE_AA_FXAA if q == 0 or portrait else Viewport.SCREEN_SPACE_AA_DISABLED
	)
	camera.quality = q
	camera.enabled = profile.options.shake
	land.rain.motion = camera.enabled
	camera.cinema.hitstop = profile.options.hitstop
	song.music = profile.options.music
	song.sounds = profile.options.sound
	land.quality(q)
	land.water.set_shader_parameter("steps", [0, 14, 22][q] if camera_mode in ["flight", "soar"] else 0)
	blades.simple = q == 0
	people.configure(self)
	if hud:
		hud.queue_redraw()


func _notification(what):
	if closing or not is_node_ready():
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pressed = 0
		offscreen = true
		if mode == "play" and not game.auto_hunt and not rehearsal:
			tap("pause")
		Engine.max_fps = 24
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		offscreen = false
		Engine.max_fps = 60


func _exit_tree():
	if is_instance_valid(song):
		song.silence()


func quit_game():
	if closing:
		return
	closing = true
	set_process_input(false)
	set_process(false)
	game.settle()
	profile.write(game)
	await song.release_audio()
	get_tree().quit()


func depart():
	var plan = game.patrol
	if not plan.active():
		return
	var keep_hidden = hidden
	start(true, plan.current(), Vector2.INF, true)
	hidden = keep_hidden
	var stage_name = Atlas.name_of(game.zone)
	hud.notice("巡猎  %d / %d    ·    %s" % [plan.index + 1, plan.route.size(), stage_name], 2.1)
	blades.circle(blades.point(game.pos), 2.164, blades.FILIGREE, 1.23)


func start(
	automatic: bool,
	site = 0,
	arrival = Vector2.INF,
	touring = false,
	challenge = -1,
	hunt = -1,
	mirror = -1
):
	if mirror != -1 and not game.can_duel(mirror, site, challenge, touring, arrival, hunt):
		return
	if hunt != -1 and not game.can_join(hunt, site, challenge, touring, arrival):
		return
	if challenge != -1 and (site != 14 or touring or not game.story.allowed(game, challenge)):
		return
	if not Atlas.can_enter(site, game):
		return
	clean_world()
	game.start(automatic, site, arrival, touring, challenge, hunt, mirror)
	land.enter(game)
	camera.far = 592. if Atlas.celestial(site) else 245.
	actors.position = Atlas.origin(site)
	blades.position = actors.position
	blades.district = site
	dirty = true
	mode = "play"
	camera_mode = "play"
	apply_display()
	hidden = false
	hero.position = Atlas.world(game.zone, game.pos, .002 + game.cloud.lift)
	hero.rotation = Vector3(0., PI, 0.)
	camera.view("play", PI)
	if profile.options.distance > 0.:
		camera.desired = profile.options.distance
		camera.radius = camera.desired
	elif game.duel.active():
		camera.desired = 9.73
		camera.radius = camera.desired
		camera.pitch = .241
	elif game.incursion.active():
		camera.desired = 14.389 if hunt >= 3 else 13.428
		camera.radius = camera.desired
		camera.pitch = .196 if hunt >= 3 else .237
	elif site >= 5 or site in Atlas.FIELDS:
		camera.vista = 2.38
	camera.aim(0., "play", hero, game)
	song.play("gust", .33)
	hud.begin()
	sync(0.)
	hero_pose(.001)
	land.eye(camera.position, hero.position)
	people.compose(camera, hero.position, game)
	hud.queue_redraw()


func clean_world():
	introduction.finish(self)
	land.tracks.reset()
	land.rain.clear_wake()
	land.rain.dragon.reset()
	game.settle()
	for e in game.events:
		ledger.account(e, game.zone)
	if mode == "gear":
		hud.book.close()
	update_attire()
	blades.wipe()
	echo.wipe()
	companion.clear()
	people.clear()
	song.clear_effects()
	for node in actors.get_children():
		node.hide()
		if node == procession or node == land.rain.dragon:
			continue
		node.queue_free()
	actors.visible = true
	blades.visible = true
	living.clear()
	dead.clear()
	game.events.clear()
	camera.reset_motion()
	hit_hold = 0.
	pressed = 0
	hud.reset()


func home():
	clean_world()
	var leaving = not campaign.is_empty()
	if leaving:
		install(campaign.game, campaign.profile, campaign.ledger)
		campaign.clear()
		update_attire()
		lighting(1. if profile.options.night else 0.)
	game.zone = 0
	camera.far = 245.
	game.cloud = game.Rider.new()
	game.mandate.reset()
	game.vault.reset(0)
	game.rite.reset(-1, game.story.prize)
	game.incursion.reset(-1)
	game.duel.reset(-1)
	game.lineage.reset()
	game.hunts.reset()
	game.boss = null
	game.hazards.clear()
	game.result = 0
	game.again = .0
	game.wild.reset()
	land.enter(game)
	game.mode = -1
	game.pos = Vector2.ZERO
	actors.position = Vector3.ZERO
	blades.position = Vector3.ZERO
	blades.district = 0
	game.foes.clear()
	game.selected = null
	game.set_auto(false)
	mode = "home"
	camera_mode = mode
	apply_display()
	hidden = false
	if not leaving:
		profile.write(game)
	hero.position = Vector3(0., .001, 0.)
	hero.rotation = Vector3.ZERO
	hero.scale = Vector3.ONE
	show_animation("Idle", 1., true)
	anim.advance(.639)
	camera.view("home", 0.)
	camera.aim(0., "home", hero, game)
	land.eye(camera.position, hero.position)
	hud.queue_redraw()


func use_profile(g, save):
	if mode != "archives":
		return
	install(g, save, Ledger.new())
	home()
	lighting(1. if profile.options.night else 0.)
	hero_pose(.0)


# Slot changes and temporary trial characters replace the same set of references.
func install(g, save, report):
	game = g
	profile = save
	hud.g = g
	hud.book = preload("res://scripts/collection.gd").new()
	hud.survey = preload("res://scripts/survey.gd").new()
	hud.travel = preload("res://scripts/travel_ui.gd").new()
	hud.voyage = preload("res://scripts/sky_chart.gd").new()
	hud.folio = preload("res://scripts/folio.gd").new()
	hud.can_rise = g.ready()
	ledger = report
	# start() or home() restores all world markers with the new zone and visit state.
	next_port = Atlas.next_stop(g)
	dirty = false
	autosave = .0


func scenic_step(delta: int):
	if mode != "play" or not campaign.get("scenic", false):
		return
	if campaign.get("journey", false):
		var index = Atlas.JOURNEY.find(game.zone)
		visit_district(Atlas.JOURNEY[posmod(maxi(0, index) + delta, Atlas.JOURNEY.size())])
		return
	var idx = Atlas.SCENIC.find(game.zone)
	var auto_mode = game.auto_hunt if game.zone != Atlas.TOWN else campaign.get("resume", false)
	var target = Atlas.SCENIC[posmod(idx + delta, Atlas.SCENIC.size())]
	campaign["resume"] = auto_mode
	start(auto_mode, target)


func visit_district(site: int):
	if site == Atlas.TOWN:
		start(false, site, game.wild.town.W.STOPS[10])
		game.face = Vector2.LEFT
		camera.yaw = 1.393
		camera.pitch = .117
		if profile.options.distance <= .0:
			camera.desired = 10.167
			camera.radius = camera.desired
		camera.vista = .0
		camera.aim(.0, "play", hero, game)
		hero_pose(.016)
		land.eye(camera.position, hero.position)
		hud.notice("照水灯桥    ·    Tab 打开坊市图，左右键切换地图", 3.8)
	else:
		start(true, site, game.wild.location(site, 9))
		hud.notice("Y 打开地图    ·    Tab 换页    ·    U 停止自动修行", 2.7)


func storm_trial(
	site: int, scenic = false, disaster = false, mirrors = false, plain = false, journey = false
):
	if mode == "home":
		campaign = {
			"game": game,
			"profile": profile,
			"ledger": ledger,
			"scenic": scenic or journey,
			"journey": journey,
			"disaster": disaster,
			"mirrors": mirrors,
			"plain": plain
		}
		var guest = Album.new()
		guest.allow = false
		guest.options = profile.options.duplicate()
		var visitor = Trial.new()
		visitor.level = (
			99 if mirrors else 96 if disaster else 90 if scenic or journey else 72 if plain else 48
		)
		if disaster:
			visitor.hunts.clock = visitor.Hunts.STEP
			visitor.hunts.exhibition = true
		if scenic or disaster or mirrors or plain or journey:
			for district in Atlas.CAMPAIGN:
				visitor.journal.wins[district] = 1
			visitor.realm_mask = 32767
		visitor.realm = 4
		visitor.relics = 7
		visitor.wild.finds[Atlas.FOREST] |= 1 << Atlas.Country.KING
		visitor.wild.silk = Trial.Fashion.COSTS[3]
		visitor.fashion.wear(visitor, 3, Trial.Fashion.FRESH)
		hud.schools.visitor(visitor, site, 396 if mirrors or disaster else 221 if plain or journey else 174)
		if plain:
			# Readied only on the temporary profile: visit the ancient hall
			# immediately, or light three more return points for the summit.
			visitor.wild.plain.cleared = 7
		if mirrors:
			# Import campaign achievements only into this disposable profile.
			# The four duels and confirmations still use the normal rules.
			for i in 6:
				visitor.hunts.score(visitor, i, 360 + i * 25)
			visitor.hunts.equip(1)
			visitor.story.score(0, 476)
			visitor.fashion.remove()
			visitor.awakening.current = -1
		elif disaster:
			visitor.awakening.load_build(visitor, 1)
			visitor.awakening.order.clear()
		elif scenic or journey:
			visitor.awakening.load_build(visitor, 2)
			if journey:
				for z in Atlas.FIELDS:
					visitor.wild.book(z).cleared = 7
		install(visitor, guest, Ledger.new())
	elif mode != "play" or campaign.is_empty() or game.zone == site:
		return
	if journey:
		visit_district(site)
	elif plain:
		start(false, site, Vector2(-82, 0))
		game.wild.guide(game, 10)
		camera.yaw = PI * .5
		camera.vista = .0
		camera.pitch = .24
		camera.aim(.0, "play", hero, game)
		hud.notice("渡桥前往伏雷林   ·   按 Y 打开惊雷原全图", 4.69)
	elif mirrors:
		challenge(0, true)
	elif disaster:
		start(true, game.hunts.site(1), Vector2.INF, false, -1, 1)
	else:
		start(game.auto_hunt, site)


func challenge(i: int, automatic: bool):
	if not game.ascent.allowed(game, i):
		return
	start(automatic, game.Ascent.SITES[i], Vector2.INF, false, -1, -1, i)
	introduction.begin(self)


func visit_sky():
	if mode != "home":
		return
	campaign = {"game": game, "profile": profile, "ledger": ledger, "celestial": true}
	var guest = Album.new()
	guest.allow = false
	guest.options = profile.options.duplicate(true)
	var visitor = Trial.new()
	visitor.level = 95
	visitor.realm = 4
	visitor.relics = 7
	visitor.immortal.guest = true
	visitor.wild.silk = 60
	visitor.fashion.wear(visitor, 11, Trial.Fashion.FRESH)
	visitor.arts.training.fill(4)
	visitor.funds = 2000
	for family in [10, 11, 12]:
		visitor.funds += visitor.price(4, family) * 4
		visitor.seals[family] = 60
		for part in 4:
			visitor.craft(part, 4, family)
	visitor.wear_set(12, 4)
	install(visitor, guest, Ledger.new())
	start(false, 15)
	hud.notice("仙界试玩    ·    Y 选岛    P 自动巡天    M 换地图", 4.)


func sky_chart(site = -1, local = false):
	if mode == "gear":
		resume_game()
	if mode == "explore":
		resume_game()
	if (
		mode not in ["home", "play", "map", "heaven", "islands"]
		or mode == "map" and (map_return == "soar" or hud.travel.editor.shown)
	):
		return
	hud.voyage.open(self, site, local)


func navigate_sky(site: int, auto: bool):
	if site not in I.ZONES or not Atlas.can_enter(site, game):
		return
	if game.revive > .0:
		return
	if game.wild.town.drill > .0:
		game.end_drill()
		sync(.0)
	if mode == "heaven":
		game.set_ordeal(hud.voyage.hard)
	start(auto, site)
	if site in I.FIELDS:
		hud.notice("F 御剑    ·    Y 选岛    ·    P 自动巡天", 3.54)
	else:
		hud.notice("限时三关    ·    首领半血时进入金色法阵", 3.54)


func open_panel(panel: String, tab = "gear"):
	if mode != "home" and mode != "play":
		return
	return_mode = mode
	mode = panel
	if panel in ["gear", "report", "story", "schools", "hunts"] and not game.pickups.is_empty():
		game.settle()
		sync(.0)
	if panel == "hunts":
		hud.starboard.open(self)
	if panel == "schools":
		hud.schools.open(game)
	if panel == "story":
		hud.folio.open(game)
		camera_mode = panel
		apply_display()
		stagecraft = preload("res://scripts/theatre.gd").new()
		add_child(stagecraft)
		stagecraft.begin(self)
	if panel == "photo":
		studio.enter(self, false)
	if panel == "gear":
		hud.equip_new = false
		hud.book.open(hud, tab)
	hidden = false
	pressed = 0
	if panel in ["photo", "gear", "flight", "soar"]:
		actors.visible = false
		blades.visible = false
		camera.save()
		initial_pose = hero.transform
		start_yaw = hero.rotation.y
		saved_clip = anim.current_animation
		saved_time = anim.current_animation_position
		saved_speed = anim.get_playing_speed()
		hero.scale = Vector3.ONE
		hero.rotation.x = 0.
		hero.rotation.z = 0.
		hero.position.y = Atlas.world(game.zone, game.pos, .002 + game.cloud.lift).y
		if land.aerie.visible:
			land.aerie.sword.hide()
			land.aerie.tail.hide()
			land.aerie.seal.hide()
			land.aerie.pillar.hide()
			land.aerie.post.hide()
			land.aerie.symbol.hide()
		art_pick = 0
		show_animation("Idle", 1., true)
		anim.advance(.472)
		camera_mode = panel
		apply_display()
		if panel in ["flight", "soar"]:
			for decal in [shadow, left_foot, right_foot]:
				decal.visible = false
			show_animation("Fly", 1., true)
			if panel == "soar":
				land.regions.posts.hide_trail(game.zone)
				sky.begin(self, next_port)
			else:
				ride.begin()
				ride.advance(.0, hero, camera)
		else:
			camera.view(panel, start_yaw)
	hud.queue_redraw()


func resume_game():
	if mode in ["heaven", "islands"]:
		hud.voyage.close(self)
		return
	if mode == "hunts":
		hud.starboard.close()
	if mode == "photo" and studio.leave(self):
		return
	if mode == "story":
		stagecraft.release(self)
		stagecraft = null
	if mode == "map":
		mode = map_return
		pressed = 0
		hud.queue_redraw()
		return
	if mode == "gear":
		hud.book.close()
	if mode in ["photo", "gear", "flight", "soar"]:
		if mode in ["flight", "soar"]:
			ride.cranes.visible = true
			ride.visible = false
			for decal in [shadow, left_foot, right_foot]:
				decal.visible = true
		actors.visible = true
		blades.visible = true
		hero.transform = initial_pose
		if land.aerie.visible:
			land.aerie.wave(game, hero)
		camera.recover()
		if anim.has_animation(saved_clip):
			show_animation(saved_clip, saved_speed if saved_speed > .0 else 1., true)
			anim.seek(saved_time, true)
	mode = return_mode
	camera_mode = mode
	apply_display()
	hidden = false
	pressed = 0
	hud.queue_redraw()


func chart(port = -1):
	if port < 0 and Atlas.celestial(game.zone):
		sky_chart()
		return
	if mode == "gear":
		resume_game()
	if mode not in ["home", "play", "soar"]:
		return
	map_return = mode
	hud.travel.editor.shown = false
	pending_ordeal = travel_ordeal if mode == "soar" else game.journal.ordeal
	mode = "map"
	hidden = false
	pressed = 0
	next_port = port if port >= 0 else Atlas.next_stop(game)
	hud.queue_redraw()


func lift(port = -1, instant = false):
	if Atlas.celestial(game.zone):
		if mode == "map" and Atlas.open(port, game) and game.revive <= .0:
			game.journal.ordeal = pending_ordeal
			start(false, Atlas.DISTRICTS[port], Atlas.STOPS[port])
		elif mode == "play":
			if not game.cloud.toggle(game):
				hud.notice("请在岛上或桥面落剑" if game.cloud.flying else "暂时无法御剑", 1.76)
		return
	if port >= 0 and not Atlas.open(port, game):
		return
	if instant and (port < 0 or not game.realm_mask & (1 << Atlas.DISTRICTS[port])):
		return
	if mode == "map":
		travel_ordeal = pending_ordeal
		resume_game()
	elif mode != "soar":
		travel_ordeal = game.journal.ordeal
	if mode == "soar":
		sky.guide(port)
		if instant:
			arrive(Atlas.DISTRICTS[port], Atlas.STOPS[port], true)
		return
	if mode not in ["play", "home"]:
		return
	if mode == "play" and not instant and not Atlas.open_sky(game.zone, game.pos):
		hud.notice(Atlas.TAKEOFF_HINT)
		return
	if mode == "play" and game.revive > .0:
		hud.notice("凝神回气后方可御剑")
		return
	if game.wild.town.drill > .0:
		game.end_drill()
		sync(.0)
	next_port = port
	song.play("gust", .39)
	open_panel("soar")
	if instant:
		arrive(Atlas.DISTRICTS[port], Atlas.STOPS[port], true)


func at_stone(i: int):
	if mode != "explore" or not game.wild.warp(game, i):
		return
	resume_game()
	recalled()


func recalled():
	game.lineage.pending.clear()
	blades.wipe()
	echo.wipe()
	land.tracks.reset()
	land.rain.clear_wake()
	camera.reset_motion()
	sync(.0)
	look_around(.0)
	profile.write(game)


func arrive(site: int, p: Vector2, instant = false):
	var same = (
		not game.isolated()
		and return_mode == "play"
		and site == game.zone
		and game.journal.ordeal == travel_ordeal
	)
	var hunting = return_mode == "play" and game.auto_hunt
	var angle = (
		0.
		if instant or sky.landing == site and site >= 5 and p.distance_to(Atlas.stop(site)) < .1
		else sky.yaw
	)
	resume_game()
	game.set_ordeal(travel_ordeal)
	if same:
		var local = sky.waypoint if not instant and sky.landing == site and Atlas.expanded(site) else -1
		if local >= 0:
			game.set_auto(false)
		game.thunder.reset()
		game.lineage.pending.clear()
		blades.clear_storm()
		game.patrol.stop()
		game.pos = game.border(p)
		game.mode = -1
		game.pending = -1
		game.clip = "Idle"
		game.running = false
		game.pursuing = false
		game.force = Vector2.ZERO
		game.immune = maxf(game.immune, .59)
		game.find_marks()
		game.wild.landing(game)
		if local == Atlas.Country.VAULT:
			# Fly to the mouth and walk the last few metres under the roof.
			game.wild.guide(game, local)
		elif local in Atlas.Storm.CAMPS or local in Atlas.Storm.CHALLENGES or local == Atlas.Country.KING:
			game.wild.activate(game, local)
			game.set_auto(true)
		elif game.auto_hunt and game.zone in Atlas.FIELDS:
			game.wild.resume(game)
		blades.history.clear()
		echo.wipe()
		sync(.0)
		song.play("gust", .217)
	else:
		start(hunting, site, p)
	if site == 4 and game.pos.distance_to(Atlas.STOPS[8]) < 3.:
		angle = -1.472
	if site == 4 and game.pos.distance_to(Atlas.STOPS[5]) < 3.:
		angle = .0
	look_around(angle)
	hud.notice("抵达  ·  " + Atlas.name_of(site), 1.48)
	profile.write(game)


func look_around(angle: float):
	camera.yaw = angle
	camera.pitch = .264
	camera.last_view = ""
	camera.lockout = 1.617
	game.face = Vector2.UP.rotated(-angle)
	hero.rotation.y = angle + PI
	hero_pose(.001)
	camera.aim(.0, "play", hero, game)
	land.eye(camera.position, hero.position)


func smith() -> bool:
	# Keep the original workshop's Y shortcut where its radius overlaps
	# 问道碑, and accept the same approaches as both E service prompts.
	return (
		game.zone == Atlas.TOWN
		and (game.wild.town.near(game) in [2, 8] or game.pos.distance_to(Atlas.STOPS[8]) <= 3.71)
	)


func tap(id: String):
	if introduction.active():
		introduction.finish(self)
		if id == "skip":
			return
	if id == "" or id == "block":
		return
	if not KINDS.has(id):
		song.play("tap", .207)
	if mode in ["heaven", "islands"] and id not in ["stats", "window"]:
		hud.voyage.tap(self, id)
		hud.queue_redraw()
		return
	if mode == "photo" and studio.receive(self, id):
		hud.queue_redraw()
		return
	if mode == "archives" and id not in ["stats", "window"]:
		archives.tap(self, id)
		hud.queue_redraw()
		return
	if mode == "hunts" and id not in ["stats", "window", "back"]:
		hud.starboard.tap(self, id)
		hud.queue_redraw()
		return
	if mode == "schools" and id not in ["stats", "window", "back"]:
		hud.schools.tap(self, id)
		hud.queue_redraw()
		return
	if mode == "story" and id not in ["stats", "window"]:
		hud.folio.receive(self, id)
		hud.queue_redraw()
		return
	if mode == "explore" and hud.survey.receive(self, id):
		hud.queue_redraw()
		return
	if mode == "map" and (id == "patrol" or hud.travel.editor.shown):
		hud.travel.editor.tap(self, id)
		hud.queue_redraw()
		return
	if mode == "map" and (id.begins_with("route") or id.begins_with("point")):
		next_port = int(id.substr(5))
		hud.queue_redraw()
		return
	if mode == "gear" and hud.book.receive(id):
		hud.queue_redraw()
		return
	if mode == "play" and id.begins_with("innate"):
		var rank = int(id.right(1)) + 5
		if rank <= game.realm:
			open_panel("gear", "realm")
			hud.book.receive("form" + str(rank))
		return
	match id:
		"celestial":
			visit_sky()
		"heaven":
			sky_chart()
		"claim":
			if game.duel.active() and game.result:
				open_panel("gear", "realm")
		"mirrors":
			if mode == "home":
				storm_trial(7, false, false, true)
		"disaster":
			if mode == "home":
				storm_trial(7, false, true)
		"hunts":
			var site = -1
			if mode == "map" and map_return != "soar" and not hud.travel.editor.shown:
				site = Atlas.DISTRICTS[next_port]
				resume_game()
			if mode in ["home", "play"]:
				open_panel("hunts")
				if site >= 0:
					for j in 6:
						if site == game.hunts.site(j):
							hud.starboard.choose(self, j)
							break
		"scenic":
			if mode == "home":
				storm_trial(Atlas.SCENIC[0], true)
		"prevview", "nextview":
			scenic_step(-1 if id == "prevview" else 1)
		"journey":
			if mode == "home":
				storm_trial(Atlas.TOWN, false, false, false, false, true)
		"plain":
			if mode == "home":
				storm_trial(7, false, false, false, true)
		"stormfield", "stormvault":
			storm_trial(7 if id == "stormfield" else 12)
		"volumes":
			if mode == "home":
				open_panel("archives")
				archives.open(self)
		"story":
			if Atlas.celestial(game.zone):
				hud.voyage.letters(self)
			else:
				open_panel("story")
		"enter":
			start(false)
		"farm":
			start(true)
		"quit":
			quit_game()
		"back":
			resume_game()
		"home":
			home()
		"pause":
			open_panel("pause")
		"schools":
			open_panel("schools")
		"report":
			open_panel("report")
		"tally", "prizes", "summary":
			if mode == "report":
				ledger.detail = id == "tally"
				ledger.history = id == "prizes"
			hud.queue_redraw()
		"recount":
			if mode == "report":
				ledger = Ledger.new()
		"library":
			if mode == "report":
				resume_game()
				open_panel("gear", "shelf")
		"photo":
			open_panel("photo")
		"flight":
			if game.zone in I.FIELDS:
				if game.cloud.sweep(game):
					hud.notice("正在御剑巡天    U 停止" if game.cloud.cruising else "巡天结束", 1.86)
			elif game.zone in I.HALLS:
				tap("auto")
			else:
				open_panel("flight")
		"soar":
			lift()
		"land":
			if mode == "soar":
				sky.descend(game)
		"center":
			sky.reset_view()
		"map":
			chart()
		"ordeal":
			if mode == "map" and game.level >= 85 and game.journal.cleared():
				pending_ordeal = not pending_ordeal
		"warp":
			if mode == "map":
				lift(next_port, true)
		"engage":
			if mode == "map" and Atlas.open(next_port, game):
				lift(next_port)
		"street", "service":
			if mode == "play" and game.zone == Atlas.TOWN:
				if id == "service":
					game.wild.town.service(self)
				else:
					open_panel("explore")
					hud.survey.open(game)
		"visit":
			if mode == "play" and game.zone in I.FIELDS:
				sky_chart(game.zone, true)
			elif mode == "play" and game.zone in Atlas.FIELDS and not game.isolated():
				open_panel("explore")
				hud.survey.open(game)
			elif mode == "play" and smith():
				open_panel("gear", "shelf")
			elif mode == "play" and game.zone == Atlas.TOWN:
				tap("street")
			elif mode == "play" and game.result and not game.patrol.leaving():
				game.retry()
		"mission":
			var chapter = game.story.mission(game)
			if (
				game.duel.active()
				or (
					game.realm >= 4
					and (game.ready() or (chapter == 0 and game.ascent.allowed(game, game.realm - 4)))
				)
			):
				open_panel("gear", "realm")
			elif chapter > 0:
				open_panel("story")
				hud.folio.choose_tab(game, chapter)
			elif game.ready() or (game.realm < 4 and Atlas.next_stop(game) == Atlas.port(game.zone)):
				open_panel("gear", "realm")
			else:
				chart()
		"workshop":
			chart(8)
		"hold":
			ride.halted = not ride.halted
		"chase":
			ride.reset_view()
		"gear", "shelf", "realm", "arts", "journal", "fashion":
			open_panel("gear", id)
		"prev", "next":
			art_pick = posmod(art_pick + (1 if id == "next" else -1), photo_clips.size())
			show_animation(photo_clips[art_pick], .61, true)
			camera.gallery(photo_clips[art_pick], camera.full_length)
		"fullshot":
			camera.gallery(photo_clips[art_pick], true)
		"closeup":
			camera.gallery(photo_clips[art_pick], false)
			camera.desired = 1.813 if wardrobe.fitted >= 0 else 1.686
			camera.yaw = hero.rotation.y + .026
			camera.pitch = .014
		"auto":
			if mode == "play":
				if game.wild.walking():
					game.set_auto(false)
					hud.notice("已停止寻路", 1.5)
					return
				if game.zone == Atlas.TOWN:
					return
				game.set_auto(not game.auto_hunt)
				hud.notice("自动修行已开启" if game.auto_hunt else "切换为手动", 1.4)
		"night":
			profile.options.night = not profile.options.night
			profile.write(game)
			if mode == "play":
				hud.notice("松间月" if profile.options.night else "枫林晓", 1.36)
		"quality", "hitstop", "music", "sound", "numbers", "shake", "hints", "visitors":
			if id in ["quality", "hitstop"]:
				profile.options[id] = (profile.options[id] + 1) % 3
			else:
				profile.options[id] = not profile.options[id]
			apply_display()
			profile.write(game)
		"stats":
			hud.metrics = not hud.metrics
		"window":
			var f = get_window().mode
			get_window().mode = (
				Window.MODE_WINDOWED if f == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			)
		_:
			if mode == "play" and KINDS.has(id):
				if game.zone == Atlas.TOWN and id != "dodge" and game.wild.town.drill == .0:
					hud.notice("城内休战   ·   打开坊市图前往演武场试招", 1.38)
				elif not game.unlocked(KINDS[id]):
					hud.notice(
						Trial.REALMS[Trial.Cultivation.GATES[KINDS[id]]] + " 后习得" + Trial.SKILLS[KINDS[id]],
						1.42
					)
				elif not game.press(KINDS[id], direction()) and id == "sky" and game.power < 100.:
					hud.notice("剑意未满，命中敌人可积攒剑意", 1.42)
	hud.queue_redraw()


func direction() -> Vector2:
	var keys = Vector2(
		int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
	)
	return camera.relative(keys.limit_length(1.))


func select(p: Vector2):
	var pick = null
	var nearest = INF
	for s in game.foes:
		if s.hp <= 0:
			continue
		# A launch displaces the visible chest, while the stable ground
		# anchor remains selectable throughout the same reaction.
		var centers = [Atlas.world(game.zone, s.pos, s.chest_height() + game.cloud.lift)]
		var model = living.get(s.id)
		if model and (model.recoil.duration > .0 or s.air > 0. or s.prone > 0. or s.broken > 0.):
			centers.append(model.recoil.to_global(Vector3.UP * s.chest_height()))
		for center in centers:
			if camera.is_position_behind(center):
				continue
			var screen = camera.unproject_position(center)
			var w = screen.distance_to(
				camera.unproject_position(center + camera.global_basis.x * s.size() * .84)
			)
			var d = screen.distance_to(p)
			if d < maxf(31., w) and d < nearest:
				nearest = d
				pick = s
	if pick:
		game.focus(pick, true)
	else:
		game.focus(null, false)
		game.press(0)


func _input(e):
	if not hud:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.meta_pressed or e.ctrl_pressed:
			return
		var key = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		if introduction.active():
			introduction.finish(self)
			if key in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_SPACE]:
				return
		if mode in ["play", "soar", "flight"]:
			if key in [KEY_0, KEY_KP_0]:
				if mode == "play":
					camera.chase()
					remember_zoom()
				elif mode == "soar":
					sky.reset_view()
				else:
					ride.reset_view()
				return
			if key in [KEY_MINUS, KEY_KP_SUBTRACT, KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
				zoom(.205 if key in [KEY_MINUS, KEY_KP_SUBTRACT] else -.205)
				return
		if mode == "gear" and hud.book.page == "realm" and key in [KEY_U, KEY_ENTER, KEY_KP_ENTER]:
			if hud.book.shine > .0:
				return
			if game.ready() and key != KEY_U:
				tap("ascend")
			elif game.ascent.allowed(game, game.realm - 4) and not game.ready():
				tap("duel_auto" if key == KEY_U else "duel")
			elif key != KEY_U:
				tap("back")
			return
		if mode == "play" and key in [KEY_ENTER, KEY_KP_ENTER] and game.duel.active() and game.result:
			tap("realm")
			return
		if mode == "gear" and hud.book.page == "fashion" and key == KEY_T:
			tap("portrait")
			return
		if mode == "photo" and studio.KEYS.has(key):
			tap(studio.KEYS[key])
			return
		if mode == "hunts" and key not in [KEY_F3, KEY_F11]:
			hud.starboard.key(self, key)
			return
		if mode in ["heaven", "islands"] and key not in [KEY_F3, KEY_F11]:
			hud.voyage.key(self, key)
			return
		if key == KEY_F6 and mode in ["home", "play", "map", "gear", "explore"]:
			sky_chart()
			return
		if key == KEY_F5 and mode in ["home", "play", "map"]:
			tap("hunts")
			return
		if mode == "home" and key == KEY_8:
			tap("celestial")
			return
		if mode == "home" and key in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7]:
			tap(
				["stormfield", "stormvault", "scenic", "disaster", "mirrors", "plain", "journey"][
					key - KEY_1
				]
			)
			return
		if mode == "play" and not campaign.is_empty() and key in [KEY_LEFT, KEY_RIGHT]:
			if game.immortal.guest and Atlas.celestial(game.zone):
				navigate_sky(
					I.ZONES[posmod(
						I.ZONES.find(game.zone) + (1 if key == KEY_RIGHT else -1), I.ZONES.size()
					)],
					false
				)
			elif campaign.get("plain", false):
				tap("visit")
			elif campaign.get("mirrors", false):
				tap("realm")
			elif campaign.get("disaster", false):
				tap("hunts")
			elif campaign.get("scenic", false):
				scenic_step(-1 if key == KEY_LEFT else 1)
			else:
				tap("stormfield" if key == KEY_LEFT else "stormvault")
			return
		if mode == "schools" and key not in [KEY_F3, KEY_F11]:
			hud.schools.key(self, key)
			return
		if key == KEY_F4 and mode in ["home", "play"]:
			tap("schools")
			return
		if key == KEY_F2 and mode == "home":
			tap("volumes")
			return
		if mode == "archives" and key not in [KEY_F3, KEY_F11]:
			archives.key(self, key)
			hud.queue_redraw()
			return
		if mode == "story" and key not in [KEY_F3, KEY_F11]:
			hud.folio.key(self, key)
			hud.queue_redraw()
			return
		if (
			(mode in ["home", "play"] and key in [KEY_SLASH, KEY_F1])
			or (mode == "play" and key in [KEY_ENTER, KEY_KP_ENTER])
		):
			tap("story")
			return
		if key == KEY_L:
			tap("night")
			return
		if key == KEY_F3:
			tap("stats")
			return
		if key == KEY_F11:
			tap("window")
			return
		if key == KEY_ESCAPE:
			if hidden:
				hidden = false
			elif mode == "play" or mode == "home":
				tap("pause")
			else:
				tap("back")
			return
		if key == KEY_H and mode in ["play", "photo", "home", "flight", "soar"]:
			hidden = not hidden
			hud.queue_redraw()
			return
		if mode == "explore":
			match key:
				KEY_Y:
					tap("back")
				KEY_TAB:
					tap("back" if game.zone == Atlas.TOWN else "pageNext")
				KEY_F:
					tap("overland")
				KEY_R:
					tap("recall")
				KEY_M:
					resume_game()
					chart()
				KEY_DOWN, KEY_RIGHT:
					tap("forward")
				KEY_UP, KEY_LEFT:
					tap("previous")
				KEY_ENTER, KEY_KP_ENTER:
					tap("go")
				KEY_1, KEY_2:
					if hud.survey.can_answer(game):
						tap("answer" + str(key - KEY_1))
			return
		if key == KEY_M and mode in ["map", "play", "home", "soar", "gear"]:
			tap("back" if mode == "map" else "map")
			return
		if mode == "map":
			if key == KEY_R:
				tap("patrol")
			elif hud.travel.editor.shown:
				if key in [KEY_ENTER, KEY_KP_ENTER]:
					tap("depart")
			elif key == KEY_F:
				tap("soar")
			elif key in [KEY_ENTER, KEY_KP_ENTER]:
				tap("engage")
			elif key in [KEY_UP, KEY_DOWN]:
				var index = Atlas.ITINERARY.find(next_port)
				next_port = Atlas.ITINERARY[posmod(
					index + (1 if key == KEY_DOWN else -1), Atlas.ITINERARY.size()
				)]
			return
		if mode == "play" and game.zone == Atlas.TOWN and key in [KEY_TAB, KEY_E]:
			tap("street" if key == KEY_TAB else "service")
			return
		if key == KEY_Y and mode == "play":
			tap("visit")
			return
		if key == KEY_P and mode in ["play", "home", "flight"]:
			tap("back" if mode == "flight" else "flight")
			return
		if key == KEY_F and mode in ["play", "home", "soar", "flight"]:
			tap("land" if mode == "soar" else "back" if mode == "flight" else "soar")
			return
		if key == KEY_C and mode in ["play", "home", "report"]:
			tap("back" if mode == "report" else "report")
			return
		if key == KEY_I and mode == "report":
			tap("library")
			return
		if mode == "soar" and key == KEY_C:
			tap("center")
			return
		if key == KEY_T and mode in ["play", "photo", "home"]:
			tap("back" if mode == "photo" else "photo")
			return
		if key in [KEY_B, KEY_I, KEY_K, KEY_N, KEY_O, KEY_9] and mode in ["home", "play", "gear"]:
			var tab = {
				KEY_B: "gear",
				KEY_I: "shelf",
				KEY_K: "realm",
				KEY_N: "arts",
				KEY_O: "journal",
				KEY_9: "fashion"
			}[key]
			tap("back" if mode == "gear" and hud.book.page == tab else tab)
			return
		if mode == "home":
			if key == KEY_ENTER or key == KEY_SPACE or key == KEY_KP_ENTER:
				tap("enter")
			if key == KEY_U:
				tap("farm")
		elif mode == "play":
			var map = {
				KEY_Z: "lotus",
				KEY_X: "phoenix",
				KEY_V: "frost",
				KEY_G: "celestial",
				KEY_Q: "lance",
				KEY_1: "lance",
				KEY_E: "spin",
				KEY_2: "spin",
				KEY_R: "sky",
				KEY_3: "sky",
				KEY_4: "bolt",
				KEY_5: "relay",
				KEY_6: "flash",
				KEY_7: "prison",
				KEY_8: "judgment",
				KEY_J: "strike",
				KEY_U: "auto",
				KEY_SPACE: "dodge",
				KEY_SHIFT: "dodge"
			}
			if key in map:
				tap(map[key])
			if key == KEY_TAB:
				game.lock_next()
		elif mode == "gear" and hud.book.page == "fashion":
			if key == KEY_LEFT or key == KEY_RIGHT:
				tap("earlier" if key == KEY_LEFT else "later")
			if key in [KEY_ENTER, KEY_KP_ENTER]:
				tap("tailor")
			if key in [KEY_1, KEY_2, KEY_3]:
				tap("pose" + str(key - KEY_1))
		elif mode == "photo":
			if key == KEY_LEFT:
				tap("prev")
			if key == KEY_RIGHT:
				tap("next")
			if key == KEY_1:
				tap("closeup")
			if key == KEY_2:
				tap("fullshot")
		elif mode == "flight":
			if key == KEY_SPACE:
				tap("hold")
			if key == KEY_C:
				tap("chase")
		elif key == KEY_ENTER:
			tap("back")
	if introduction.active() and e is InputEventMouseButton:
		if e.pressed:
			introduction.finish(self)
		return
	if e is InputEventMouseButton:
		var b = e.button_index
		if b == MOUSE_BUTTON_WHEEL_DOWN or b == MOUSE_BUTTON_WHEEL_UP:
			if e.pressed and mode in ["play", "photo", "gear", "flight", "soar"]:
				zoom((.104 if b == MOUSE_BUTTON_WHEEL_DOWN else -.104) * clampf(e.factor, .18, 2.1))
			return
		if b not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			return
		if e.pressed:
			var target = hud.action_at(e.position) if not hidden else ""
			if target != "" and b == MOUSE_BUTTON_LEFT:
				pressed = 0
				tap(target)
				return
			cursor = e.position
			pressed = b
			moved = 0.
			hold_time = 0.
		elif pressed == b:
			if mode == "play" and b == MOUSE_BUTTON_LEFT and moved < 6.1 and hold_time < .21:
				select(e.position)
			pressed = 0
	if e is InputEventMouseMotion:
		hud.cursor = e.position
		if pressed:
			moved += e.relative.length()
			if mode in ["play", "photo", "gear", "flight", "soar"] and moved > 5.:
				turn(e.relative)
	if mode in ["play", "photo", "gear", "flight", "soar"]:
		if e is InputEventMagnifyGesture:
			zoom(-log(maxf(e.factor, .15)))
		if e is InputEventPanGesture:
			turn(e.delta * 5.46)


func zoom(delta: float):
	if mode == "soar":
		sky.zoom(delta)
	elif mode == "flight":
		ride.zoom(delta)
	else:
		camera.zoom(delta, mode != "play")
		if mode == "play":
			remember_zoom()


func remember_zoom():
	profile.options.distance = camera.desired
	dirty = true
	hud.zoom_age = 1.4


func turn(motion: Vector2):
	if mode == "soar":
		sky.orbit(motion)
	elif mode == "flight":
		ride.orbit(motion)
	else:
		camera.orbit(motion, mode != "play")


func show_animation(title: String, speed: float, now = false):
	if now or last_animation != title or not anim.is_playing():
		var blend = .0 if now else (.061 if title in ["Idle", "Run", "Fly"] else .038)
		if not now and mode == "gear":
			blend = .134
		anim.play(title, blend, speed)
		if now:
			anim.seek(0., true)
		last_animation = title
	anim.speed_scale = 1.


func update_shadow():
	for pad in [shadow, left_foot, right_foot]:
		pad.visible = game.cloud.lift <= .1 and mode not in ["flight", "soar"]
	if not shadow.visible:
		return
	var floor0 = Atlas.world(game.zone, game.pos).y
	shadow.position = Vector3(hero.position.x, floor0 + .028, hero.position.z)
	shadow.rotation.y = hero.rotation.y
	for pair in [[left_foot, foot_l], [right_foot, foot_r]]:
		var at = rig.global_transform * rig.get_bone_global_pose(pair[1])
		var pad: MeshInstance3D = pair[0]
		pad.position = Vector3(at.origin.x, floor0 + .031, at.origin.z)
		pad.set_instance_shader_parameter(
			"density", .691 * (1. - smoothstep(.135, .361, at.origin.y - floor0))
		)
		pad.rotation.y = hero.rotation.y


func hero_pose(dt: float):
	if mode == "play":
		var title = "Fly" if game.cloud.flying and game.mode < 0 else game.clip
		if game.revive > 0.:
			title = "Ward"
		var speed = .94
		if title == "Run":
			speed = 1.03
		elif game.mode >= 0:
			speed = anim.get_animation(title).length / game.span
		show_animation(title, speed)
		hero.position = Atlas.world(game.zone, game.pos, .002 + game.cloud.lift)
		if game.mode in [3, 8, 13]:
			hero.position.y += .316 * sin(game.elapsed / game.span * PI)
		if game.mode in [4, 11]:
			hero.position.y += .118 * sin(game.elapsed / game.span * PI)
		if game.revive > 0.:
			hero.position.y -= .357 * sin(game.revive / 1.776 * PI)
		var goal = atan2(game.face.x, game.face.y)
		hero.rotation.y = lerp_angle(
			hero.rotation.y, goal, 1. - exp(-dt * (35.4 if game.mode >= 0 else 16.26))
		)
		hero.rotation.z = -.091 * hit_hold
		hero.rotation.x = .043 * hit_hold
		if land.aerie.visible:
			land.aerie.wave(game, hero)
		hit_hold = maxf(0., hit_hold - dt * 4.994)
		hero.scale = Vector3.ONE
	elif mode == "gear" and hud.book.page == "fashion":
		var atelier = hud.book.atelier
		show_animation(atelier.CLIPS[atelier.pose], [1., .762, .521][atelier.pose])
	elif mode == "gear" and hud.book.shine > .172:
		show_animation(hud.book.RITES[hud.book.look], 1.)
	elif mode in ["flight", "soar"]:
		show_animation("Fly", 1.)
	elif mode == "photo":
		if not studio.frozen and not anim.is_playing():
			show_animation(photo_clips[art_pick], .616)
	else:
		show_animation("Idle", 1.)
	var still = mode == "photo" and studio.frozen
	var time = studio.fixed_time if still else age
	anim.advance(0. if still else dt)
	# A long display frame can contain several combat ticks, including a
	# telegraph, expiry and the next cast. Match the actual contact phase.
	if mode == "play" and game.mode >= 0 and game.revive <= .0:
		var exact = game.elapsed * anim.current_animation_length / game.span
		if absf(exact - anim.current_animation_position) > .002:
			anim.seek(exact, true)
	var blink = 1. - smoothstep(.005, .104, absf(fposmod(time - 1.952, 4.127) - .114))
	var soft = .272 + .204 * sin(time * .836) if mode in ["home", "photo"] else .0
	if mode == "photo":
		if still:
			blink = .0
		if studio.expression != 0:
			soft = [.0, .95, .0, .273][studio.expression]
			blink = 1. if studio.expression == 3 else 0.
	face.set_blend_shape_value(face.find_blend_shape_by_name("Blink"), blink)
	lashes.set_blend_shape_value(lashes.find_blend_shape_by_name("Blink"), blink)
	var smile = face.find_blend_shape_by_name("Soft")
	if smile >= 0:
		face.set_blend_shape_value(smile, soft)
	update_shadow()
	if mode == "play":
		blades.stream(dt, rig, sword, game.mode, game.elapsed / game.span if game.mode >= 9 else .0)
		echo.step(
			dt,
			game.mode,
			game.elapsed,
			blades.arts.GLASS if game.mode == 11 else blades.arts.blade_colour,
			blades.simple
		)
	var light = Vector3.ZERO
	if mode == "play":
		var fx = blades.arts
		light = Vector3(fx.high_colour.r, fx.high_colour.g, fx.high_colour.b) * fx.resonance
	var lantern = land.air.nearby(hero.position + Vector3.UP * 1.38)
	wardrobe.tick(time, light, lantern)
	for mat in [land.lacquer, land.deck]:
		mat.set_shader_parameter("aura", light)
		mat.set_shader_parameter("origin", blades.to_global(blades.arts.pivot))
	for dye in hero_dyes:
		dye.set_shader_parameter("aura", light)
		dye.set_shader_parameter("lantern", lantern)


func sync(dt: float):
	if land.aerie.visible:
		actors.position = Atlas.origin(game.zone) + Vector3.UP * game.cloud.lift
		blades.position = actors.position
	else:
		land.tracks.advance(game.zone, game.pos, game.running and game.clip == "Run", age)
		land.regions.posts.sync(game)
		land.regions.plain.sync(game)
		land.regions.outlands.sync(game)
	if game.zone == 12:
		land.rain.dragon.pose(game, dt)
	companion.equip(self)
	if game.zone != Atlas.TOWN:
		ledger.seconds += dt
	for event in game.events:
		if game.zone != Atlas.TOWN or event.kind == "lampvisit":
			ledger.account(event, game.zone)
		if game.zone == 12:
			land.rain.dragon.handle(event, blades)
		camera.cue(event, game.auto_hunt)
		match event.kind:
			"cast":
				last_animation = ""
			"hit":
				if not land.aerie.visible and event.slot >= 9 and event.get("principal", false):
					var power = (
						1.31 if event.slot == 13 and event.beat == 2 else .81 if event.discharge else .59
					)
					land.rain.strike(Atlas.world(game.zone, event.at), blades.tempest.tint(event), power)
				if living.has(event.id):
					living[event.id].struck(event)
			"sunder":
				if living.has(event.id):
					living[event.id].shatter(blades)
			"kill", "retire":
				if living.has(event.id):
					var model = living[event.id]
					model.retire(event.kind == "retire")
					dead.append(model)
					living.erase(event.id)
				dirty = true
			"wound":
				hit_hold = 1.
			"arrival", "sky_camp", "sky_seal", "sky_repeat", "sky_letter":
				if game.zone in I.FIELDS:
					dirty = true
			"sealwave", "relight", "edict":
				if event.kind != "edict":
					var lifted = event.kind == "relight"
					song.play("verdict" if lifted else "gust", .32, .81)
					blades.circle(
						blades.point(event.at), 3.186, blades.FILIGREE if lifted else blades.TURQUOISE, 1.21
					)
				else:
					song.play("gather", .312, .689)
			"bell", "wander", "light", "stone", "summit", "tempest", "lampvisit":
				dirty = true
				song.play("jade", .431)
				if event.kind not in ["bell", "tempest"]:
					blades.circle(blades.point(event.at), 1.97, blades.FILIGREE, 1.1)
			"cache":
				land.regions.frontier.show_caches(game.journal.secrets)
				song.play("jade", .411)
				dirty = true
			"discover":
				land.regions.update_signs(game.relics)
				song.play("jade", .321)
				profile.write(game)
			"build":
				update_attire()
				dirty = true
			"verdict", "gear", "level", "break":
				if event.kind == "verdict" and event.won and (game.rite.active() or game.isolated()):
					profile.write(game)
				if event.kind == "gear" and event.improved:
					update_attire()
				dirty = true
		companion.act(event, blades)
		song.handle(event)
		blades.handle(event)
		hud.handle(event)
	game.events.clear()
	for spirit in game.foes:
		if not living.has(spirit.id):
			var puppet = Reflection.new() if spirit.mirror >= 0 else Puppet.new()
			actors.add_child(puppet)
			puppet.setup(spirit, land, blades)
			living[spirit.id] = puppet
		living[spirit.id].advance(dt, spirit)
		if land.aerie.visible:
			living[spirit.id].shadow.visible = game.cloud.lift <= .1
	for i in range(dead.size() - 1, -1, -1):
		if dead[i].fade(dt):
			dead[i].queue_free()
			dead.remove_at(i)
	companion.tick(self, dt)
	procession.fight(self, dt)
	blades.cycle(dt, game, camera)
	autosave += dt
	if dirty and autosave > 1.536:
		dirty = false
		autosave = 0.
		profile.write(game)


func _process(raw: float):
	var dt = minf(.105, raw)
	if pressed:
		hold_time += dt
	var hold = (
		Input.is_physical_key_pressed(KEY_J)
		or (pressed == MOUSE_BUTTON_LEFT and moved <= 6.1 and hold_time >= .165)
	)
	var vertical = (
		int(Input.is_physical_key_pressed(KEY_SPACE)) - int(Input.is_physical_key_pressed(KEY_SHIFT))
	)
	simulate(dt, direction(), hold, float(vertical))


func simulate(dt: float, move = Vector2.ZERO, holding = false, vertical = .0):
	elapsed += dt
	if introduction.active():
		if move.length_squared() > .01 or holding:
			introduction.finish(self)
		else:
			age += dt
			land.wind(age)
			introduction.advance(self, dt)
			song.tick(dt, false, false)
			hud.tick(dt)
			return
	var goal = 1. if profile.options.night else 0.
	if game.rite.active() and mode == "play":
		goal = maxf(goal, .764 + .118 * game.rite.phase)
	if mode == "story":
		hud.folio.tick(self, dt)
		stagecraft.step(dt, self)
	elif land.dusk != goal:
		lighting(move_toward(land.dusk, goal, dt * .826))
	var step = camera.cinema.step(dt) if mode == "play" else dt
	if mode == "hunts":
		hud.starboard.advance(dt)
	if mode not in ["pause", "map", "report", "explore", "story", "schools", "hunts", "heaven", "islands"]:
		age += step
		land.wind(age)
		if (
			not land.aerie.visible
			and land.regions.market.animate(age)
			and game.zone == Atlas.TOWN
			and mode == "play"
		):
			var closeness = 1. - smoothstep(3., 15., game.pos.distance_to(Atlas.STOPS[8]))
			if closeness > 0.:
				song.play("strike", .191 * closeness, 1.519)
		if mode == "play":
			game.advance(step, move, holding)
			sync(step)
			people.step(step, self)
			if game.patrol.ready():
				game.patrol.advance()
				depart()
		hero_pose(step)
		if mode == "flight":
			ride.advance(step, hero, camera)
		elif mode == "soar":
			sky.advance(step, self, move, vertical)
		else:
			var left = hud.book.shine
			camera.ceremony = smoothstep(.0, .5, hud.book.RITE_TIME - left) * smoothstep(.003, .502, left)
			camera.aim(step, camera_mode, hero, game)
		people.compose(camera, hero.position, game)
		land.eye(camera.position, hero.position)
	song.quiet = offscreen or mode == "pause"
	var battle = mode == "play" and game.zone != Atlas.TOWN and game.engaged
	song.tick(dt, battle, mode == "play" and game.running)
	song.weather(dt, land.rain, mode in ["play", "soar", "photo"])
	hud.tick(dt)
