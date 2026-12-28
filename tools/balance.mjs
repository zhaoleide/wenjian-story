import { strict as assert } from 'node:assert'
import { Game, idle, parseProgress, learned, skills, points, books } from './logic.mjs'
const dist = (p, q) => Math.hypot(p.x - q.x, p.z - q.z)
export function trial(
  seed,
  {
    move = true,
    cast = true,
    equip = true,
    side = false,
    stop = 8,
    detailed = false,
    branch = seed % 2,
    build = true,
    thunder = false,
    ending = side ? 2 : seed % 2,
    record = () => {},
  } = {}
) {
  const g = new Game(undefined, seed)
  const results = []
  const learnedAt = []
  let total = 0
  for (let i = 0; i < stop; i++) {
    g.enter(i)
    const j = g.journey,
      s = g.save,
      p = g.player
    let min = 100,
      checkpoint = -1,
      wasCombat = false,
      elapsed = 0,
      lastKey = '',
      t = 0,
      c = 0,
      stuck = 0,
      arts = 0
    for (let frame = 0; frame < 60 * 600; frame++) {
      if (['fallen', 'clear'].includes(g.mode)) break
      if (j.scene) {
        if (detailed) console.log(i, s.step, 'dialogue', j.read[1].slice(0, 22))
        j.advance(
          j.asking
            ? j.q?.type === 'riddle' || j.scene.marker?.id === 'wish'
              ? j.scene.choices.findIndex(a => !a.retry)
              : j.scene.choices.length === 3
                ? ending
                : branch
            : -1,
          true
        )
        if (j.scene && j.asking && ending === 2 && i === 7 && s.wishes.filter(w => w === 2).length < 4)
          throw Error('bad ending')
        continue
      }
      if (j.newArt) {
        learnedAt.push([i + 1, g.save.level, s.step, skills[j.newArt].name, Math.round(total + g.time)])
        j.dismissArt()
        continue
      }
      const key = [s.step, s.seals, s.wishes[i], !!j.escort, g.mode].join('/')
      if (lastKey !== key) {
        const snapshot = JSON.stringify(g.snapshot())
        assert(parseProgress(snapshot), 'parse failure ' + snapshot.slice(0, 340))
        if (detailed) console.log(i, key, j.instruction, 'lv', s.level, s.exp, 'time', g.time.toFixed(1))
        record(g, key)
        lastKey = key
        elapsed = 0
        c++
        stuck = 0
      }
      if ((elapsed += 1 / 60) > 168 || stuck > 7 || c > 100) {
        throw Error(
          'stuck ' +
            JSON.stringify({
              key,
              ...j.state(),
              x: p.x,
              z: p.z,
              time: g.time,
              path: j.path.slice(0, 3),
              notices: g.notices,
              alive: g.mobs.length,
            })
        )
      }
      const input = idle()
      if (g.mode === 'fight') {
        wasCombat = true
        t++
        const enc = j.encounter
        const center = enc.duration > 0 ? enc.center : j.route.sites[enc.site]
        if (move) {
          const r = enc.duration > 0 ? 2.8 : 3.9
          input.dx = center.x + Math.sin(g.time * 1.04) * r - p.x
          input.dz = center.z + Math.cos(g.time * 1.04) * r - p.z
          if (!g.target(null, 10.5) && g.mobs.length) {
            input.dx = g.mobs[0].x - p.x
            input.dz = g.mobs[0].z - p.z
          }
        }
        input.attack = true
        if (cast && frame % 25 === 0) {
          if (p.life < g.stat.life * 0.6 && p.bottles) g.cast(7, input)
          else if (g.mobs.length) for (const id of s.spellbook) if (g.cast(id, input)) break
        }
      } else {
        if (checkpoint !== s.step || wasCombat || arts !== s.level) {
          if (equip) {
            g.collect()
            g.box.best()
            g.refresh()
          }
          if (build) {
            const known = learned(s.level)
            if (thunder && s.level >= 3) g.equipThunder(22)
            else
              for (const id of [1, 2, 3, 12, 15])
                if (known.includes(id) && known.length >= 5) g.bind(id, [1, 2, 3, 12, 15].indexOf(id))
            if (s.level > 1)
              while (points(s) > 0) {
                const id = s.spellbook.find(it => s.talents[it] < 5)
                if (!id || !g.train(id)) break
              }
          }
          checkpoint = s.step
          arts = s.level
          wasCombat = false
        }
        if (!j.guiding) {
          const wish = side && j.sideOpen && s.step >= 3 && !j.escort
          j.targetWish = wish
          if (j.near?.id === j.target.id) j.interact()
          else {
            j.guide(wish)
            stuck++
          }
        }
      }
      g.step(1 / 60, input)
      min = Math.min(min, (100 * p.life) / g.stat.life)
      if (!Number.isFinite(p.life + p.x + p.z + p.mp)) throw Error('non-finite')
      g.events = []
      g.notices = []
    }
    assert(parseProgress(JSON.stringify(g.snapshot())))
    results.push({
      chapter: books[i].title,
      result: g.mode,
      level: s.level,
      art: s.spellbook.length,
      kills: s.kills,
      life: Math.floor(min) + '%',
      power: g.stat.power,
      sec: Math.round(g.time),
      battle: Math.round(t / 60),
    })
    total += g.time
    if (g.mode !== 'clear') break
  }
  return { results, learnedAt, game: g, total }
}
if (process.argv[1]?.endsWith('/balance.mjs')) {
  const count = +(process.argv[2] || 36)
  for (const opt of [{}, { side: true }, { move: false, build: false }, { move: false, cast: false, build: false }]) {
    const r = trial(18, { ...opt, detailed: !!process.env.DETAIL })
    console.table(r.results)
    if (!Object.keys(opt).length) console.table(r.learnedAt)
  }
  const report = {}
  for (let i = 0; i < count; i++) {
    const r = trial(i, { side: i % 3 === 2 })
    const n = r.results.filter(r => r.result === 'clear').length
    report[n] = (report[n] || 0) + 1
  }
  console.log(count, report)
}
