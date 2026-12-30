extends Node
## The two tracks are the same original tracks as the web version.
const FOLEY = [
	"edge0",
	"edge1",
	"edge2",
	"strike",
	"gust",
	"jade",
	"heavy",
	"focus",
	"tap",
	"step",
	"verdict",
	"quills",
	"rime",
	"clash",
	"cut",
	"cinder",
	"shatter",
	"quake",
	"snap",
	"body",
	"arc",
	"clap",
	"gather",
	"roll",
	"prize",
	"splinter",
	"airbreak",
	"tension",
	"fulgur",
	"peal",
	"longyin",
	"relay",
	"roar",
	"whistle",
	"sleet",
	"reveal",
	"seal",
	"conch",
	"drum",
	"sunbird",
	"orbit",
	"raincut",
	"blossom",
	"windfeather",
	"stormseal"
]
var day: AudioStreamPlayer
var battle: AudioStreamPlayer
var air: AudioStreamPlayer
var shower: AudioStreamPlayer
var rainfall = .0
var delay = -1.
var rolling = false
var library: Dictionary = {}
var players = []
var progress = 0.
var bed = 0.
var phase = 0.
var lockout = {}
var collision_until = -1.
var music = true
var sounds = true
var quiet = false
var rng = RandomNumberGenerator.new()


func _ready():
	rng.randomize()
	for id in FOLEY:
		library[id] = load("res://sound/" + id + ".wav")
	for i in range(17):
		var p = AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	day = background(load("res://art/guideng.mp3"))
	battle = background(load("res://art/shanhai.mp3"))
	air = background(load("res://sound/breeze.wav"))
	shower = background(load("res://sound/shower.wav"))
	day.play()
	air.play()


func background(clip: AudioStream) -> AudioStreamPlayer:
	var p = AudioStreamPlayer.new()
	p.stream = clip
	if clip is AudioStreamMP3:
		clip.loop = true
	if clip is AudioStreamWAV:
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = int(clip.get_length() * clip.mix_rate)
	p.volume_db = -80.
	add_child(p)
	return p


func tick(dt: float, active: bool, walking: bool):
	phase += dt
	bed = move_toward(bed, 1. if active else 0., dt * .54)
	if active and not battle.playing:
		battle.play()
	if not active and bed <= 0. and battle.playing:
		battle.stop()
	var amp = .14 if quiet else .363
	day.volume_db = linear_to_db(maxf(.00001, amp * (1. - bed) if music else .00001))
	battle.volume_db = linear_to_db(maxf(.00001, amp * bed * .864 if music else .00001))
	air.volume_db = -39. if sounds else -80.
	if walking and not quiet:
		progress += dt
		if progress > .267:
			play("step", .107)
			progress = fmod(progress, .267)


func weather(dt: float, rain, playing: bool):
	var outside = rain.zone == 7 and playing and sounds
	var target = rain.density if outside and not quiet else .0
	rainfall = move_toward(rainfall, target, dt * (1.634 if outside else 2.169))
	if rainfall > .004 and sounds:
		if not shower.playing:
			shower.play()
		shower.volume_db = -27. + linear_to_db(rainfall)
	else:
		shower.volume_db = -80.
		if shower.playing:
			shower.stop()
	if not outside or quiet:
		delay = -1.
		rolling = false
		return
	# The two storm pulses are several seconds apart. Delay the distant
	# thunder in real time even if a sword catches mid-discharge.
	if rain.flash > .381 and not rolling:
		delay = .486
		rolling = true
	elif rain.flash < .12:
		rolling = false
	if delay >= .0:
		delay -= dt
		if delay <= .0:
			play("peal", (.136 if bed > .51 else .211) * rain.density, .967)
			delay = -1.


func play(clip: String, volume = .36, speed = 1.):
	if not sounds or phase < lockout.get(clip, -1.):
		return
	lockout[clip] = phase + .051
	var important = (
		clip
		in ["airbreak", "fulgur", "clap", "roar", "reveal", "seal", "conch", "drum", "sunbird", "orbit"]
	)
	for i in players.size():
		# Leave room for a finishing hit during rapid chained casts.
		if not important and i >= players.size() - 3:
			break
		var n = players[(players.size() + i - 3) % players.size()] if important else players[i]
		if not n.playing:
			n.stream = library[clip]
			n.volume_db = linear_to_db(volume)
			n.pitch_scale = clampf(speed * rng.randf_range(.93, 1.05), .5, 1.78)
			n.play()
			break


func contact(e: Dictionary):
	if (
		not sounds
		or e.slot < 0
		or e.get("beat", 0) < 0
		or phase < collision_until
		or not e.get("principal", true)
	):
		return
	# A many-target slash has a single transient. Preserve headroom for
	# the floor impact and two following strikes of either finisher.
	collision_until = phase + .064
	var hard = e.get("rig", "") in ["knight", "titan", "crawler", "wyrm"]
	var pitch = .91 if e.get("boss", false) else 1.
	var force = .523 if e.critical else .421
	var chain = e.get("chain", 1)
	var heavy = (e.slot == 0 and chain == 3) or (e.slot in [3, 8, 13] and e.get("beat", 0) == 2)
	if e.slot != 10 or e.get("beat", 0) == 0:
		play("body", .557 if heavy else (.397 if e.critical else .307), pitch * (.817 if heavy else 1.087))
	var path = e.get("path", 0)
	if e.slot >= 9:
		play("snap", force * (1.07 if e.get("discharge", false) else .614), pitch)
	elif e.slot == 7 or (e.slot == 2 and path != 2):
		play("shatter", force, pitch)
	elif e.slot == 6 or (e.slot == 2 and path == 2):
		play("cinder", force * .872, pitch)
	elif e.slot == 4:
		play("snap", force, pitch)
	elif hard:
		play("clash", force, pitch * (1.115 if e.slot == 1 else 1.))
	else:
		play("cut", force, pitch * (.851 if e.slot == 0 and e.get("chain", 1) == 3 else 1.))
	if e.slot == 0 and chain == 3:
		play("quake", .227, 1.215)
	if e.critical or e.slot in [3, 8]:
		play("strike", .159, .767 * pitch)


func handle(e: Dictionary):
	match e.kind:
		"loft":
			play("gust", .335, 1.08 if e.flying else .78)
		"sky_chase":
			play(["snap", "fulgur", "peal"][e.beat], .312 if e.beat == 2 else .185, 1.25 - .198 * e.beat)
		"sky_bind":
			play("seal", .427, .938)
		"sky_repel":
			play("jade" if e.left else "splinter", .4, 1.169 if e.left else .81)
		"sky_miss":
			play("tension", .33, .737)
		"sky_seal":
			play("reveal", .371, .93)
		"sky_camp", "sky_repeat", "sky_letter":
			play("jade", .364, .93)
		"mirror_ready":
			play(["sleet", "blossom", "quills", "gather"][e.index], .234, .893)
		"mirror_turn":
			play("tension", .384, .749)
			play(["raincut", "blossom", "windfeather", "stormseal"][e.index], .336, .784)
		"mirror_cast":
			play(["raincut", "cinder", "airbreak", "peal"][e.index], .309, .938)
		"lineage":
			if e.index != 3:
				play(["raincut", "blossom", "windfeather"][e.index], .235)
		"innate":
			if e.index == 2:
				play("clash", .186, 1.123 - .071 * e.beat)
			if e.index == 3:
				play(
					"stormseal" if e.beat == 2 else "snap",
					.276 if e.beat == 2 else .183,
					1.213 - .163 * e.beat
				)
		"omen":
			play(["conch", "drum", "sunbird", "orbit"][e.index], .426, .961 + .121 * e.phase)
		"stormbreak":
			play(["roll", "clap", "cinder", "shatter"][e.index], .374, .782)
		"pursuit":
			play("whistle", .326, .896)
		"descent", "veil":
			play("tension", .336, .732)
		"unseal":
			play("splinter", .418, .696)
		"sigil":
			play("seal" if e.raised else "reveal", .383, .89)
		"aura":
			play(["jade", "relay", "cinder", "quills"][e.index], .24, 1.279)
		"cast":
			if e.slot >= 9:
				play("gather", .32, [1.543, 1.393, 1.46, 1.089, .762][e.slot - 9])
				if e.slot == 11:
					play("gust", .392, 1.33)
				if e.slot == 13:
					play("tension", .289, .989)
			match e.slot:
				0:
					play("edge" + str(e.chain - 1), .278)
				1:
					play("quills", .395)
				2:
					play("gust", .468, .827)
				3:
					play("focus", .589)
				4:
					play("gust", .415, 1.318)
				5:
					play("jade", .221, .86)
					play("gust", .274, .726)
				6:
					play("gust", .497, .679)
					play("quills", .267, .881)
				7:
					play("rime", .339, .743)
				8:
					play("focus", .524, .791)
		"effect":
			if e.slot >= 9:
				thunder(e)
			if e.slot in [3, 8] and e.tick == 2:
				play("quake", .323, .953)

			match e.slot:
				6:
					play("heavy", .242, 1.41)
				7:
					play("rime", .317, 1.029)
				8:
					play("verdict" if e.tick == 2 else "quills", .369, 1.143 - e.tick * .142)
			if e.slot == 3:
				if e.tick == 2:
					play("verdict", .423)
				else:
					play("heavy", .271, 1.295 - e.tick * .104)
			if e.slot == 2:
				play("rime", .273, 1.114 - .223 * e.tick)
				play("edge2", .309, .873)
		"hit":
			contact(e)
		"sunder":
			play("splinter", .539 if e.boss else .323, .84 if e.boss else 1.14)
		"interrupt":
			play("shatter", .223, 1.31)
		"land":
			play("body", .206, .769)
		"fury":
			play("roll", .389, .71)
			play("heavy", .281, .83)
		"manifest":
			if e.school == 2:
				play("roar", .44)
		"manifest_hit":
			match e.school:
				1:
					play("relay", .25, 1. + .087 * e.index)
				2:
					play("heavy", .45, .714)
				3:
					play("whistle", .174, 1. + .096 * e.index)
				4:
					play("sleet", .411, .937)
		"drop":
			if e.get("imprint", 0) > 0 or e.rank == 4:
				play("reveal" if e.rank == 4 else "seal", .36, 1. + .055 * e.get("imprint", 0))
			elif e.rank >= 3:
				play("prize", .357 if e.rank == 4 else .23, 1.04 if e.rank == 4 else 1.32)
		"rune":
			play("prize", .354, .93)
		"proc":
			if e.rune != 3:
				play("arc", .152 if e.rune == 4 else .241, .976 if e.rune == 0 else .839)
		"breath":
			play("longyin", .437, .867)
		"reversal":
			play("longyin", .403, 1.183)
			play("airbreak", .572, .823)
		"resonate":
			play("fulgur", .212, .829 + e.level * .138)
		"wound":
			play("strike", .329, .68)
		"gear":
			play("jade", .14, 1.15)
		"down":
			play("heavy", .436, .731)
		"level", "revive", "break":
			play("jade", .349, .766)
		"rupture":
			play(
				[
					"heavy",
					"rime",
					"gust",
					"quills",
					"gust",
					"heavy",
					"gust",
					"quills",
					"rime",
					"heavy",
					"gust",
					"rime",
					"quills",
					"heavy",
					"rime",
					"blossom",
					"raincut",
					"arc",
					"whistle",
					"clap",
					"airbreak"
				][e.zone],
				.331,
				.678
			)
		"first":
			play("verdict", .291, 1.238)
		"reaction":
			play("quills", .267, 1.381)
		"partner":
			play(["jade", "jade", "gust", "rime"][e.pet], .199, 1.365)
		"remedy":
			play("jade", .219, 1.279)
		"impact":
			if e.heavy:
				play("heavy", .274, .842)
				play("quake", .216, .873)
		"evade":
			play("gust", .194, 1.31)


func thunder(e: Dictionary):
	var confirmed = e.get("contacts", 0) > 0
	var ignited = e.get("bursts", 0) > 0
	var last = e.slot == 13 and e.tick == 2
	if confirmed:
		if last or e.slot in [9, 11] or (e.slot == 12 and e.tick == 0):
			play("airbreak", .561 if last else .387, .893 if last else 1.082)
		if ignited:
			play("fulgur", .397 if last else .312, .954 if last else 1.249)
	match e.slot:
		9:
			play("clap", .419 if confirmed else .174, 1.129)
			if confirmed:
				play("roll", .194, 1.214)
		10:
			play("arc", .321 if confirmed else .146, 1.212 - .079 * e.tick)
		11:
			play("arc", .394 if confirmed else .19, .973)
			play("edge2", .251, 1.21)
		12:
			play("clap", .287 if confirmed else .129, .947 + e.tick * .164)
			if confirmed and e.tick == 0:
				play("roll", .193, .89)
		13:
			play("clap", (.497 if last else .287) if confirmed else .147, 1.2 - .177 * e.tick)
			if last and confirmed:
				play("roll", .364, .824)


func clear_effects():
	# Wind and music use dedicated players and keep their continuous fades.
	for player in players:
		player.stop()
	delay = -1.
	rolling = false
	lockout.clear()
	collision_until = -1.
	progress = .0


func silence():
	for player in get_children():
		player.stop()
		player.stream = null
	library.clear()


func release_audio():
	# AudioServer releases stopped streams on its mixing thread, then reclaims
	# playback objects on a later main-thread frame. Keep the tree alive for both.
	silence()
	var until = Time.get_ticks_msec() + 90
	var frames = 0
	while frames < 3 or Time.get_ticks_msec() < until:
		await get_tree().process_frame
		frames += 1
