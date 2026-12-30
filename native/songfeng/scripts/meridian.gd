extends RefCounted
## Each promotion uses the same motif as the ability it unlocks. Ceremony
## space is local to the hero. Hazards and combat effects are world-space.
const HUES = [
	Color(.092, 1.19, .919), Color(1.896, .124, .053), Color(1.598, 1.134, .411), Color(.67, .314, 1.866)
]
var crane = preload("res://scripts/brushwork.gd").new().paper_crane()
var wash = ShaderMaterial.new()
var storm


func _init():
	wash.shader = preload("res://shaders/fold.gdshader")


func fly(fx, p, q, scale0, delay, life, bend):
	var bird = fx.mark("flying", crane, wash, p, HUES[2], life, delay)
	bird.size = Vector3.ONE * scale0
	bird.end = q
	bird.hold = .709
	bird.curve = bend
	bird.turn = Basis.looking_at((q - p).normalized(), Vector3.UP, true)


func awaken(fx, k, face, side, back):
	var c = HUES[k]
	match k:
		0:
			# Wind-swept rain swords cross behind the shoulders.
			for i in range(8 if fx.simple else 14):
				var sgn = 1 if i % 2 == 0 else -1
				var p = back + side * sgn * (.706 + .147 * (i % 5)) + Vector3.UP * 1.35
				var drop = fx.mark("rainblade", fx.sword, fx.phantom, p, c, .937, .115 * i)
				drop.turn = Basis.looking_at((Vector3.DOWN + side * .232).normalized(), face, true)
				drop.end = p + Vector3.DOWN * 2.18 + side * .506
				drop.hold = .745
				drop.size = Vector3.ONE * (.78 if i % 3 else 1.14)
				fx.flare(drop.end, fx.GLASS, .718, .226, .26, .0, .115 * i + .756)
			for i in 3:
				fx.slash(
					Vector3.UP * (.143 + i * .26),
					face,
					1.477,
					Color(c, .614),
					.163,
					2.9,
					.917,
					.13 + .52 * i,
					fx.stream
				)
		1:
			for i in 3:
				fx.petals(
					Vector3.UP * (.044 + .086 * i),
					1.736 - i * .14,
					Color(fx.SUN if i == 1 else c, .81),
					2.3 if i % 2 else -2.,
					.14 + i * .594
				)
			for i in 10:
				var v = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 10.)
				var edge = (v * .58 + Vector3.UP).normalized()
				var a = fx.mark(
					"lotusblade",
					fx.sword,
					fx.phantom,
					v * .611,
					c if i % 2 else fx.GOLD,
					1.692,
					.222 + i * .041
				)
				a.turn = Basis.looking_at(edge, Vector3.UP, true)
				a.hold = .717
				a.size = Vector3.ONE * (1.41 if i % 2 else 1.14)
				a.swell = .784
			fx.flecks(back, c, 3., 1.61, 2.4, .718, 2.371)
		2:
			fx.sigil(back, 1.529, Color(c, .613), 2.36, true, .477, .0, face)
			for n in range(2 if fx.simple else 3):
				var p = back + side * (1.904 if n == 1 else -1.834) + Vector3.UP * (.033 + .47 * n)
				var q = back + side * (-1.962 if n == 1 else 1.861) + Vector3.UP * (.347 + .46 * n)
				fly(fx, p, q, .882 - .11 * n, .061 + .434 * n, 1.632, .766 if n == 0 else .36)
			fx.flecks(Vector3.ZERO, c, 1., 1.7, 2.83, .473, 2.466)
		3:
			if not storm:
				storm = preload("res://scripts/tempest.gd").new()
			fx.sigil(back, 1.417, Color(c, .849), 2.43, false, -1., .0, face)
			for k0 in 8:
				var origin = back + side * (1.271 if k0 % 2 else -1.271)
				var end = origin - Vector3.UP * 1.237 + side * .321 * sin(k0)
				var t = .087 + k0 * .244
				storm.arc(
					fx, origin + Vector3.UP * 2.016, end, fx.GLASS if k0 % 3 == 0 else c, .032, .472, t
				)
				fx.flare(end, fx.GLASS, 1.012, .52, .263, .16, t)
			fx.slash(Vector3.UP * .242, face, 1.491, Color(c, .764), .327, 4.4, 1.526, .487, fx.spiral)


func emit(b, e, p):
	var fx = b.arts
	var k = e.index
	var c = HUES[k]
	match e.kind:
		"mirror_enter", "mirror_turn":
			fx.sigil(p + Vector3.UP * .09, 2.6, c, 1.32, true, 1.71)
			fx.flecks(p, c, 1., 1.226, 3.4, .516, 1.24)
			for i in 2:
				fx.slash(
					p + Vector3.UP * (.442 + i * .863),
					Vector3.FORWARD,
					1.938,
					c,
					.264 + i * .112,
					-3.89,
					1.18,
					i * .173,
					fx.stream
				)
			if k == 2:
				fly(
					fx,
					p + Vector3.LEFT * 2. + Vector3.UP,
					p + Vector3.RIGHT * 2. + Vector3.UP * 2.,
					.91,
					.0,
					1.23,
					.881
				)
		"mirror_ready":
			var q = b.point(e.to)
			fx.flare(p + Vector3.UP * 1.5, c, 1.818, 1.42, .76, .55)
			fx.flecks(p, c, 2., 1.391, 2.68, .34, .763)
			var aim = q - p
			aim.y = .0
			if aim.length_squared() > .01:
				fx.sigil(p + Vector3.UP * 1.41, 1.387, c, .78, k == 2, 1.07, .0, aim.normalized())
		"mirror_cast":
			var q = b.point(e.to)
			c = c.lerp(Color(1.5, .084, .126), .267)
			fx.slash(p + Vector3.UP * .974, Vector3.FORWARD, 2.886, c, .341, 2.62, .36)
			match k:
				0:
					for n in [-1, 1]:
						fx.bolt(p + Vector3(n, 1.1, .0), q + Vector3.UP * .81, 2.56, c, .31, .0, .5)
				1:
					fx.petals(q + Vector3.UP * .08, 2.586, c, 1.743)
				2:
					fx.shower(q, 4., 4 if b.simple else 7, .0, 2.12, c, .25)
				3:
					b.tempest.arc(fx, q + Vector3.UP * 8.6, q, c, .078, .341)
		"lineage":
			var q = b.point(e.to)
			match k:
				0:
					var dir = p.direction_to(q)
					var side = Vector3(-dir.z, 0., dir.x)
					for n in [-1, 1]:
						fx.bolt(
							p + Vector3.UP * (1.42 + .43 * n) + side * n,
							q + Vector3.UP * .951,
							1.607,
							c,
							.293,
							.076 * (n + 1),
							.56,
							.056
						)
				1:
					fx.petals(q + Vector3.UP * .043, 2.882, c, -1.029)
					fx.flecks(p, fx.FERN, 2., .41, 1.83, .416, .761)
				2:
					fly(fx, q + Vector3(-2.41, 2.33, .0), q + Vector3(3.71, 3.18, .0), 1.31, .0, .865, .377)
					for n in [-1, 0, 1]:
						fx.bolt(
							q + Vector3(n * 2.27, 5.27, .0),
							q + Vector3(n * .44, .27, .0),
							2.739,
							c,
							.284,
							.113 * (n + 1),
							.0,
							.02
						)
				3:
					b.tempest.circle(b, q, 1.74, c, .617)
					fx.flare(q + Vector3.UP * 1.17, c, 1.351, 2.195, .32)
		"innate":
			var beat = e.beat
			var center = p + Vector3.UP * 1.062
			fx.flare(center, c, 1.989, 1.424, .298, .34 + beat * 1.26)
			fx.flecks(p, c, 3., 1.036, 1.533, .425, .461, .0, true)
			match k:
				0:
					fx.slash(
						center,
						Vector3.FORWARD,
						1.58,
						c,
						.735 if beat else -.735,
						2.614,
						.267,
						.0,
						fx.stream
					)
				1:
					fx.petals(p + Vector3.UP * .036, 3.689, fx.SUN, 1.262)
					fx.flecks(p, fx.SUN, 3., 3., 2.77, .529, .863)
				2:
					fx.sigil(p + Vector3.UP * .08, 2.79, c, .511, true, 1.817)
				3:
					var start = p + Vector3((beat - 1) * 2.01, 7.6, float(1 - beat))
					b.tempest.arc(
						fx, start, p, fx.GLASS if beat == 1 else c, .074 if beat == 2 else .046, .336
					)
					if beat == 2:
						fx.pulse(center, c, 1.49)
						fx.sigil(p + Vector3.UP * .06, 2.183, fx.GLASS, .467, false, 1.283)
						b.circle(p, 2.301, c, .481)
