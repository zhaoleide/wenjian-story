extends RefCounted
## Choose a short arc for each confirmed hit, keeping the strike point clear.
## Store its offset on the lifetime record so neighbours do not swap sides.
var taken: Array
var bounds: Rect2


func fits(box: Rect2) -> bool:
	if not bounds.encloses(box):
		return false
	for other in taken:
		if box.intersects(other):
			return false
	return true


func place(n, origin: Vector2, size: Vector2, distant: float, t: float):
	var side = -1. if n.offset < .0 else 1.
	var arc = Vector2(n.offset * (.286 + .513 * t), -9. - (1. - pow(1. - t, 2.)) * 68.)
	var base = origin + arc - size * .5
	var box = Rect2(base + n.get("lane", Vector2.ZERO), size)
	if n.has("lane"):
		if fits(box):
			return box
		# Keep an established arc. Glide past the edge of a moving bar by
		# a few pixels, or yield when a newer main impact occupies the lane.
		for dir in [Vector2.UP, Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]:
			var test = Rect2(box.position + dir * 6., size)
			if fits(test):
				n.lane += dir * 6.
				return test
		return Rect2()
	# Candidate offsets are relative to the target, not the camera.
	var reach = size.x * .5 + lerpf(46., 29., distant)
	var high = 34. + size.y * .5
	var wide = side * reach
	var choices = [
		Vector2(wide, .0),
		Vector2(-wide, .0),
		Vector2(.0, -high),
		Vector2(wide, -high),
		Vector2(-wide, -high),
		Vector2(1.431 * wide, -23.),
		Vector2(-1.431 * wide, -23.),
		Vector2(.0, -high - 42.),
		Vector2(wide, -high - 43.),
		Vector2(-wide, -high - 43.),
		Vector2(1.63 * wide, 31.),
		Vector2(-1.63 * wide, 31.)
	]
	if not n.get("electric", false):
		choices.push_front(Vector2.ZERO)
	for offset in choices:
		box.position = base + offset
		if fits(box):
			n.lane = offset
			return box
	return Rect2()


func layout(h, obstacles: Array) -> Array:
	if h.glyphs.is_empty():
		return []
	var camera = h.app.camera
	taken = obstacles.duplicate()
	taken.append(Rect2(.0, .0, 431., 229.))
	taken.append(Rect2(h.width - 480., .0, 480., 231.))
	if h.g.boss:
		taken.append(Rect2(h.cx - 278., .0, 556., 127.))
	if h.banner_age > .0:
		taken.append(Rect2(h.cx - 241., h.height * .192 - 71., 482., 142.))
	bounds = Rect2(19., 57., h.width - 38., h.height - 139.)
	var distant = smoothstep(12., 36., camera.radius)
	var order = []
	for n in h.glyphs:
		if n.get("lead", false):
			order.push_front(n)
		else:
			order.append(n)
	var result = []
	for n in order:
		if camera.is_position_behind(n.world):
			continue
		var source = camera.unproject_position(n.world)
		if not bounds.grow(63.).has_point(source):
			continue
		var t = n.t / n.span
		var fade = 1. - smoothstep(.44, 1., t)
		if fade < .043:
			continue
		var force = n.get("lead", false)
		var bump = (1. - smoothstep(.041, .234, t)) * (.269 if force else .172)
		var pt = maxi(16, roundi(n.size * (.946 + bump) * (1. - (.149 if force else .236) * distant)))
		var w = h.HEAVY.get_string_size(n.label, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
		var size = Vector2(w + 10., pt * 1.06 + 6.)
		var box = place(n, source, size, distant, t)
		if not box.has_area():
			continue
		taken.append(box)
		result.append(
			{
				"rect": box,
				"label": n.label,
				"pt": pt,
				"tone": Color(n.tone, fade),
				"burst": n.get("burst", false),
				"peak": bump / .269
			}
		)
	return result


func draw(h, row):
	var center = row.rect.get_center()
	var font = h.HEAVY
	var pt = row.pt
	var base = center.y + (font.get_ascent(pt) - font.get_descent(pt)) * .5
	var line = Vector2(roundf(row.rect.position.x + 5.), roundf(base))
	var ink = Color(.014, .039, .076, .879 * row.tone.a)
	if row.burst:
		var x = row.rect.position.x + 2.
		var y = row.rect.end.y - 1.6
		var span = row.rect.size.x - 5.
		var edge = Color(row.tone, row.tone.a * (.46 + .339 * row.peak))
		h.gradient(Rect2(x, y, span, 2.), edge, Color(edge, .0))
		h.diamond(x, y, 3.691, edge)
	h.draw_string_outline(
		font, line, row.label, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, 5 if row.burst else 4, ink
	)
	h.draw_string(font, line, row.label, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, row.tone)
