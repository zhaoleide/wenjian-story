extends RefCounted
## A skippable first meeting, entirely outside the combat and loot clocks.
## The shot uses the actual local terrain, actor, time of day and weapon.
const DURATION = 2.877
const INQUIRY = ["若前路无桥，你敢踏雨而过么？", "掌中尚有余温，你愿护谁归来？", "山河十四印，可有一处令你停步？", "此剑引天雷。接下它，便是你的剑。"]
var index = -1
var age = .0
var saved_view = Transform3D.IDENTITY
var saved_fov = .0


func active() -> bool:
	return index >= 0


func begin(app):
	var g = app.game
	if not g.duel.active() or not g.boss or g.ascent.wins[g.duel.index] > 0:
		return
	index = g.duel.index
	age = .0
	saved_view = app.camera.global_transform
	saved_fov = app.camera.fov
	app.blades.hide()
	app.hud.zones.clear()
	app.song.play(["raincut", "blossom", "windfeather", "stormseal"][index], .33, .74)
	advance(app, .0)


func finish(app):
	if not active():
		return
	index = -1
	app.camera.global_transform = saved_view
	app.camera.fov = saved_fov
	app.blades.show()
	app.hud.zones.clear()
	app.hud.queue_redraw()
	var b = app.game.boss
	if b and app.living.has(b.id):
		var actor = app.living[b.id]
		actor.advance(.0, b)
	app.land.eye(app.camera.position, app.hero.position)


func advance(app, dt):
	var g = app.game
	age += dt
	if age >= DURATION or not g.boss or not app.living.has(g.boss.id):
		finish(app)
		return
	var s = app.living[g.boss.id]
	s.greet(dt)
	var t = age / DURATION
	var motion = smoothstep(.037, 1., t) if app.camera.enabled else .67
	var yaw = lerpf(.428, -.216, motion)
	var actor = s.global_position
	var eye = app.camera
	var away = Vector3.BACK.rotated(Vector3.UP, yaw)
	var side = Vector3.RIGHT.rotated(Vector3.UP, yaw)
	var distance = lerpf(3.08, 5.331, motion)
	var target = actor + Vector3.UP * lerpf(1.873, 1.312, motion) - side * distance * .149
	eye.fov = 33.
	eye.global_position = target + away * distance + Vector3.UP * lerpf(.127, -.171, motion)
	eye.look_at(target)
	app.land.eye(eye.global_position, actor)
	app.hud.queue_redraw()


func draw(h):
	var g = h.g
	var progress = clampf(age / DURATION, .0, 1.)
	var u = smoothstep(.0, .134, progress)
	var tone = g.Ascent.TONES[index]
	var w = h.width
	var height = h.height
	var x = w * .112 - 23. * (1. - u)
	var y = h.cy
	h.gradient(Rect2(0, 0, w * .624, height), Color("#02111be8"), Color("#07161b00"))
	h.gradient(Rect2(0, 0, w * .418, height), Color("#03162666"), Color("#03162600"))
	h.draw_rect(Rect2(0, 0, w, 49), Color("#03121ee4"))
	h.draw_rect(Rect2(0, height - 49, w, 49), Color("#03121ee4"))
	h.words("问 心 试 剑    /    " + ["壹", "贰", "叁", "肆"][index], x, y - 148, 22, Color(h.GOLD, u), h.HEAVY, -1)
	h.words(g.Ascent.NAMES[index], x - 5, y - 71, 79, Color(h.WHITE, u), h.BRUSH, -1)
	h.words(g.REALMS[5 + index] + "剑影", x + 188, y - 52, 26, Color(tone, u), h.BRUSH, -1)
	h.diamond(x + 6, y + 11, 5.4, h.GOLD, 1.4)
	h.stroke(x + 20, y + 11, x + 431, y + 11, Color(h.GOLD, .56))
	h.words(INQUIRY[index], x, y + 64, 25, h.WHITE, h.BRUSH, -1)
	h.words(g.Ascent.HINTS[index], x, y + 136, 19, tone, h.HEAVY, -1)
	h.words("限时 %d 秒    ·    首胜必得仙品" % g.Ascent.LIMITS[index], x, y + 176, 17, h.WHITE, h.TEXT, -1)
	h.words(
		"独立试玩    ·    进度不保存" if h.app.campaign else g.ROBES[5 + index] + "    ·    " + g.Ascent.ARTS[index],
		44,
		height - 25,
		17,
		h.DIM,
		h.TEXT,
		-1
	)
	h.shortcut("skip", "跳过", "空格", w - 186, height - 25, 142)
	h.stroke(0, height - 50, w * progress, height - 50, tone, 2.4)
