extends RefCounted
## The two signs use the same convention as the paired Blender pivots.
## Parent limbs before a scale is applied and always pose from their rest axes.
const MODELS = ["Islet", "Drummer", "Cinnabar", "Astrologer"]
const SIGNS = [1., -1.]
const PAIRS = ["L", "R"]
const TONES = [
	Vector3(.074, 1., .721), Vector3(.581, .39, 1.39), Vector3(1.426, .392, .061), Vector3(.12, .619, 1.27)
]


static func mount(n, k):
	var j = n.joints
	if k != 3:
		j.Jaw.reparent(j.Head, true)
	for suffix in PAIRS:
		match k:
			0:
				j["Whisker" + suffix].reparent(j.Head, true)
			1:
				j["Horn" + suffix].reparent(j.Head, true)
				for leg in ["Fore", "Rear"]:
					j["Hoof" + leg + suffix].reparent(j[leg + suffix], true)
			2:
				j["Fan" + suffix].reparent(j["Pinion" + suffix], true)
			3:
				j["Sun" + suffix].reparent(j["Sleeve" + suffix], true)
				j["Veil" + suffix].reparent(j.Mask, true)
				j["Sleeve" + suffix].reparent(j.Harness, true)
	if k == 3:
		j.Mask.reparent(j.Harness, true)


static func pose(n, s, t, walk, duck, jump, hit):
	var j = n.joints
	var k = s.guardian
	var rise = smoothstep(0., 1., 1. - s.warning / maxf(s.duration, .01)) if s.warning > 0. else .0
	var focus = maxf(duck, rise * smoothstep(.0, .184, s.warning))
	var broken = smoothstep(.0, .217, s.broken)
	var angry = 1. if s.phase_two else .0
	var beat = sin(t)
	var drift = cos(t * .863)
	n.mat.set_shader_parameter("resonance", focus * .64 + .31 * jump + .18 * angry)
	n.mat.set_shader_parameter(
		"surge", TONES[k] * (.091 * beat + .18 * angry + .391 * focus) + Vector3(.68, .357, .231) * hit
	)
	n.body.position.y = n.radius * (-.184 * broken - .063 * hit)
	if k < 2:
		var bull = k == 1
		var gait = n.gait * (.73 if bull else .41)
		n.body.position.y += n.radius * (.077 * walk * absf(sin(gait)) + .097 * jump)
		n.body.rotation.x = (.224 if bull else .093) * focus - .123 * jump + .107 * hit
		j.Head.rotation = Vector3(
			.128 * beat + .127 * walk - .418 * focus + .24 * jump + .36 * broken,
			.158 * drift,
			.07 * cos(t * .76) + .173 * hit
		)
		j.Jaw.rotation.x = .067 + .047 * cos(t * 1.36) + .398 * focus + .157 * jump
		j.Tail.rotation = Vector3(.114 * drift, .334 * sin(t * .569), .161 * cos(t * .67))
		for i in 2:
			var p = PAIRS[i]
			var side = SIGNS[i]
			var swing = sin(gait) * walk * side
			var step = cos(gait) * walk * side
			j["Fore" + p].rotation.x = swing * .594 + .092 * beat - .378 * focus + .224 * jump
			j["Rear" + p].rotation.x = -swing * .494 - .049 * beat + .194 * focus
			if bull:
				j["HoofFore" + p].rotation.x = .737 * maxf(.0, step) - .468 * swing + .43 * focus
				j["HoofRear" + p].rotation.x = -.79 * maxf(.0, -step) + .41 * swing - .269 * focus
				j["Seal" + p].rotation = Vector3(
					.229 * beat + .217 * swing, 0., side * .214 * cos(t * 1.623)
				)
				j["Horn" + p].rotation.z = side * (.04 * drift - .184 * focus + .114 * jump - .231 * broken)
			else:
				j["Whisker" + p].rotation = Vector3(
					.239 * sin(t + i), .118 * beat * side, .131 * drift * side
				)
		if bull:
			j.Chest.rotation.z = .051 * sin(gait) * walk + .037 * drift + .164 * hit
			j.ThunderWheel.rotation.z = t * .153 + .63 * focus - .451 * jump
			j.Clapper.rotation = Vector3(.138 * drift, .276 * beat, .43 * beat + .859 * focus - 1.1 * jump)
		else:
			j.Carapace.rotation.z = .049 * sin(gait) * walk + .037 * drift
			j.Temple.rotation = Vector3(
				.053 * cos(t * .913) - .117 * focus, .151 * beat, .048 * sin(t * .718)
			)
			for i in range(2, 15):
				var phase = t * 1.34 + .417 * i
				j["TideLamp" + str(i)].rotation = Vector3(
					.172 * sin(phase) - .236 * walk, .183 * cos(phase * .77), .143 * cos(phase) + .181 * hit
				)
	elif k == 2:
		var flap = t * 2.34
		var up = .791 * sin(flap) * (.566 - .224 * walk) + .149 * sin(2. * flap + .27)
		n.body.position.y += n.radius * (.587 + .131 * cos(flap - .68) + .872 * focus - .317 * jump)
		n.body.rotation = Vector3(
			.181 * walk + .011 * beat - .34 * focus + .453 * jump, .116 * drift, .057 * beat
		)
		j.Chest.rotation.x = .061 * sin(flap - .47)
		j.Head.rotation = Vector3(
			.114 * cos(flap + .44) + .331 * focus - .207 * jump, .173 * drift, .04 * beat
		)
		j.Jaw.rotation.x = .11 + .117 * beat + .45 * focus + .18 * jump
		j.SolarSeal.rotation.z = -.31 * t + .42 * focus
		for i in 2:
			var p = PAIRS[i]
			var side = SIGNS[i]
			j["Pinion" + p].rotation = Vector3(
				.087 * drift, side * (.049 + .147 * walk), side * (up + .216 * focus - .264 * jump)
			)
			j["Fan" + p].rotation = Vector3(
				.161 * sin(flap - .341),
				side * (.096 * sin(flap - .761) + .539 * walk + .427 * jump),
				side * (.271 * sin(flap - .71) - .131 + .219 * focus)
			)
			j["Talon" + p].rotation = Vector3(
				.146 * beat + .271 * walk - .33 * focus + .741 * jump,
				side * .071 * drift,
				side * .088 * beat
			)
		for i in 9:
			var side = (i - 4) * .25
			var phase = t * 1.417 - absf(side) * .691
			j["Tail" + str(i)].rotation = Vector3(
				.143 + .18 * sin(phase) + .293 * focus,
				.207 * cos(phase) - side * (.336 * focus - .242 * jump),
				.089 * beat - side * .134 * focus
			)
	else:
		n.body.position.y += n.radius * (.347 + .11 * beat + .48 * focus - .161 * jump)
		j.Harness.rotation = Vector3(
			.152 * walk - .184 * focus + .294 * jump, .113 * drift + .386 * focus - .592 * jump, .046 * beat
		)
		j.Mask.rotation = Vector3(
			.069 * beat + .234 * hit + .394 * broken, -.49 * j.Harness.rotation.y, .058 * cos(.69 * t)
		)
		j.Clock.rotation.z = .209 * t + .487 * focus - .429 * jump
		j.Epicycle.rotation.z = -.317 * t - .664 * focus + .33 * jump
		for i in 2:
			var p = PAIRS[i]
			var side = SIGNS[i]
			j["Sun" + p].rotation = Vector3(.206 * beat, side * t * .63, side * t * 1.07)
			j["Sleeve" + p].rotation = Vector3(
				.116 * sin(t + .736 * i) - .787 * focus + .379 * jump,
				side * (.119 * drift + .451 * jump),
				side * (.117 * cos(t + i) + .579 * focus - .286 * broken)
			)
			j["Veil" + p].rotation = Vector3(
				.16 * drift + .319 * walk + .282 * focus, side * .169 * beat, side * .126 * sin(t + i)
			)
			j["Sash" + p].rotation = Vector3(
				.219 * sin(t * 1.24 + i) + .339 * walk,
				side * .137 * drift,
				side * (.143 * beat + .36 * focus - .281 * jump)
			)
