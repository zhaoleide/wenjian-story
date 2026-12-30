extends "practice.gd"
## Optional counterplay within the normal and ordeal versions of the
## thunder vault. No separate save schema or progress token.


func primer(g, targets: int):
	g.events.clear()
	for j in g.foes.size():
		var s = g.foes[j]
		s.hp = 9999999
		s.maximum = s.hp
		s.pos = Vector2(j * .92, -1.1)
		s.conductive = 6. if j < targets else 0.
		s.dazed = 7.
	g.cast(13)
	g.thunder.strike(g, 13, 2)


func round_trip(hard: bool):
	var g = veteran()
	g.journal.ordeals.fill(1)
	g.journal.ordeal = hard
	g.start(false, 12)
	var v = g.get("vault")
	if not v:
		check(false, "vault simulation")
		return
	check(v.stage == 0 and v.charge == 0 and not v.reversed, "initial court")
	primer(g, 0)
	check(v.charge == 0, "unmarked damage cannot fill channel")
	primer(g, 2)
	check(v.charge == 2, "two marked targets")
	primer(g, 4)
	check(v.charge == 3 and not v.reversed, "store only one reversal")
	for s in g.foes:
		s.hp = 1
		g.hit(s, 3., 0)
	g.advance(.12)
	check(v.stage == 1 and g.returns.size() == g.threshold() - 4, "reinforcement wave")
	g.advance(3.7)
	for s in g.foes:
		s.hp = 1
		g.hit(s, 3., 0)
	g.advance(1.113)
	var b = g.boss
	check(b != null and v.stage == 2, "arrival")
	if not b:
		return
	g.hazard(g.pos, 2., 2.3)
	g.advance(.72)
	check(
		v.reversed and b.broken > .0 and b.guard <= .0 and g.hazards.is_empty(),
		"counter interrupts and shatters"
	)
	check(g.events.filter(func(e): return e.kind == "reversal").size() == 1, "one strike per run")
	var before = g.seals[7]
	g.hit(b, 999., 9)
	g.advance(.05)
	check(g.result == 1 and g.seals[7] - before == (3 if hard else 2), "one additional earned seal")
	check(v.reversed and v.stage == 3, "result retains earned status")
	g.retry()
	check(v.stage == 0 and not v.reversed and v.charge == 0, "retry clears charge")
	g.spawn(-1)
	var boss = g.boss
	g.advance(.779)
	check(g.hazards.size() >= 3 and g.hazards.size() <= 7, "dragon sweep without reversal")
	for h in g.hazards:
		check(
			h.duration >= 1.0 and h.get("dragon") == true and h.aim.length() <= 17.501,
			"readable sweep warnings"
		)
	boss.frost = 1.
	var remains = g.hazards[0].warning if g.hazards.size() else 0.
	g.advance(.119)
	if g.hazards.size():
		check(g.hazards[0].warning == remains, "freeze suspends sweep")
	g.start(false, 7)
	primer(g, 3)
	check(v.charge == 0 and v.stage == -1 and g.hazards.is_empty(), "no charge or strike outside the vault")


func _initialize():
	for hard in [false, true]:
		round_trip(hard)
	print("DRAKE ", failures.size(), " failures")
	quit(int(not failures.is_empty()))
