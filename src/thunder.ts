import { along, angle, clamp, dist, TAU, type Pos } from './common'
import { clearedRealm } from './pilgrimage'
import { skills } from './data'
import type { Enemy, Game, Zone } from './sim'

const point = (p: Pos) => ({ x: p.x, z: p.z })

// Each moving front has a simulation-space path shared by the hit test and the mesh.
export const ageOf = (z: Zone) => z.duration - z.life
export function waveRadius(t: number) {
  return t < 0.84 ? 5.86 * (1 - (1 - clamp((t - 0.06) / 0.78)) ** 2) : 5.86 * (1 - clamp((t - 1.02) / 0.86) ** 1.35)
}
export function pearl(z: Zone, t: number, n: number) {
  const a = z.heading! + t * 3.74 + Math.PI * n
  return { ...along(z, a, 1.9 + 0.38 * Math.sin(t * 5)), y: 1.34 + 0.55 * Math.sin(a * 2.5 + n * 2) }
}
export function track(z: Zone, lane: number, d: number) {
  const a = z.heading!,
    rush = z.art === 21
  const start = along(z, a + Math.PI / 2, lane * (rush ? 2.46 : 0.26))
  return along(start, a + lane * (rush ? 0.057 : 0.43), d)
}
export function travel(z: Zone, lane: number, t = ageOf(z)) {
  const rush = z.art === 21
  const u = clamp((t - (rush ? 0.4 : 0.12) - Math.abs(lane) * (rush ? 0.18 : 0.065)) / (rush ? 1.46 : 0.69))
  return rush ? -2.4 + u * 14.8 : u * 11.8
}
export function aftershock(z: Zone, t = ageOf(z)) {
  return z.art === 21 ? 12.4 * clamp((t - 0.78) / 1.66) : 11.8 * (1 - clamp((t - 1.09) / 0.88))
}
export const drumBeat = (n: number) => 0.2 + n * 1.21
export const skyBeat = (n: number) => (n === 8 ? 4.21 : 0.43 + n * 0.425)
export function invokeThunder(g: Game, id: number, to: Pos, a: number, mult: number) {
  const [radius, duration] = [
    [5.86, 2.12],
    [4.95, 4.25],
    [1.08, 2.26],
    [7.8, 5.26],
    [5.48, 4.8],
    [1.55, 2.7],
    [6.6, 4.96],
  ][id - 16]
  g.zone('storm', id === 17 || id === 22 ? to : g.player, radius, duration, mult, skills[id].color, {
    art: id,
    tracking: id === 22 && clearedRealm(g.save.sky, 3),
    heading: a,
    beat: 0,
    struck: new Set(),
    returned: new Set(),
  })
}

// The last mark is consumed before the secondary hit. Discharges have no element of their own.
export function charge(g: Game, e: Enemy) {
  e.charges = g.time < e.chargedUntil ? e.charges + 1 : 1
  e.chargedUntil = g.time + 4
  if (e.charges < (g.stat.count[4] === 4 ? 2 : 3)) return
  e.charges = 0
  g.fx('spark', e, 0x96edff, 2.12, { weight: 0.63 })
  g.notice('discharge', 'sound')
  g.area(e, 2.12, g.stat.count[4] >= 2 ? 0.96 : 0.64, 0x96edff, 0, undefined, { weight: 0.51 })
}

function nearest(g: Game, p: Pos, r: number, skip: Enemy[] = []) {
  let best: Enemy | undefined
  for (const e of g.mobs) {
    if (e.hp <= 0 || skip.includes(e)) continue
    const d = dist(e, p)
    if (d <= r) {
      best = e
      r = d
    }
  }
  return best
}

function chain(g: Game, z: Zone, origin: Pos, height: number, count: number, power: number) {
  let from = origin
  const used: Enemy[] = []
  for (let i = 0; i < count; i++) {
    const e = nearest(g, from, i ? 5.2 : 8, used)
    if (!e || g.cleared >= 0) break
    g.fx('spark', from, z.hue, i ? 0.57 : 0.79, { art: z.art, to: point(e), height: i ? 0.9 : height })
    g.hurt(e, z.power * power * (i ? 0.65 : 1), z.hue, 0, from, { art: z.art, weight: i ? 0.2 : 0.39 })
    from = e
    used.push(e)
  }
  if (used.length) g.notice('arc', 'sound')
}
export function drumAttack(g: Game) {
  const z = g.zones.find(z => z.kind === 'storm' && z.art === 20 && z.life > 0)
  if (z) chain(g, z, g.player, 1.32, 3, 0.52)
}

function ring(g: Game, z: Zone, t: number) {
  if (t < 0.06 || t > 1.91) return
  const back = t > 1.02,
    r = waveRadius(t)
  const seen = back ? z.returned! : z.struck!
  if (back && z.beat === 0) {
    z.beat = 1
    g.notice('reel', 'sound')
  }
  for (const e of g.mobs) {
    if (e.hp <= 0) continue
    const d = dist(z, e)
    if (!seen.has(e.uid) && (back ? d >= r - e.r - 0.21 && d < z.r + e.r + 0.5 : d <= r + e.r + 0.1)) {
      seen.add(e.uid)
      g.hurt(e, z.power * (back ? 1.93 : 1.47), z.hue, back ? 0 : 2.05, z, { art: 16, weight: back ? 0.83 : 0.52 })
      if (back && !e.boss && !e.wild?.lord) {
        e.stun = Math.max(e.stun, 0.24)
        e.cast = null
        e.dash = 0
      }
    }
    if (back && !e.boss && !e.wild?.lord && !e.pillar && seen.has(e.uid) && d > 1.08) {
      const a = angle(e, z),
        v = Math.min((d - 0.8) * 9, 8.6) * (e.elite ? 0.7 : 1)
      e.pushX = Math.sin(a) * v
      e.pushZ = Math.cos(a) * v
    }
  }
}

function sweep(g: Game, z: Zone, t: number) {
  const rush = z.art === 21,
    d = aftershock(z, t)
  if (t < (rush ? 0.38 : 0.1)) return
  if (z.beat === 0 && t >= (rush ? 0.76 : 1.09)) {
    z.beat = 1
    g.notice(rush ? 'stamp' : 'reel', 'sound')
  }
  for (let lane = -1; lane <= 1; lane++) {
    const travelD = travel(z, lane)
    const at = track(z, lane, travelD),
      echo = track(z, lane, d)
    for (const e of g.mobs) {
      if (e.hp <= 0) continue
      const key = rush ? e.uid * 3 + lane : e.uid
      if (
        travelD > (rush ? -2.4 : 0) &&
        travelD < (rush ? 12.4 : 11.8) &&
        !z.struck!.has(key) &&
        dist(at, e) <= e.r + z.r
      ) {
        z.struck!.add(key)
        g.hurt(e, z.power * (rush ? 3.07 : 1.98), z.hue, rush ? 6.8 : 1.88, z, {
          art: z.art,
          weight: rush ? 1.15 : 0.72,
        })
      }
      if (d > 0 && d < (rush ? 12.4 : 11.8) && !z.returned!.has(e.uid) && dist(e, echo) <= e.r + z.r + 0.32) {
        z.returned!.add(e.uid)
        g.hurt(e, z.power * (rush ? 2.1 : 1.68), z.hue, 1.5, z, { art: z.art, weight: rush ? 0.91 : 0.75 })
      }
    }
  }
}

// The second strike follows the marked enemy only. A kill or a retreat
// cancels it instead of carrying it over into the next patrol.
export function followBolt(g: Game, hit: Enemy, power: number, index: number) {
  if (hit.hp <= 0 || !clearedRealm(g.save.sky, 3)) return
  g.zone('pursuit', hit, 1.04, 0.38 + 0.042 * index, 1.69 * power, 0xffd580, { target: hit, art: 2 })
}

const reachable = (e: Enemy) => e.hp > 0 && (!e.away || e.away.active) && (!e.wild || e.wild.state === 'chase')

export function pursuit(g: Game, z: Zone) {
  const target = z.target!
  if (!reachable(target) || !g.mobs.includes(target) || g.cleared >= 0) {
    z.life = 0
    return
  }
  z.x = target.x
  z.z = target.z
  if (z.life > 0) return
  g.fx('bolt', target, z.hue, 1.17, { art: 2, weight: 0.75 })
  g.hurt(target, z.power, z.hue, 0, z, { art: 2, echo: true, weight: 0.77 })
  g.notice('peal', 'sound')
}

// Follow the local group, never an idle pack beyond the cloud. A capped
// velocity keeps the telegraph and all nine impacts on the same path.
function drift(g: Game, z: Zone, dt: number) {
  let dx = 0,
    dz = 0,
    n = 0
  for (const e of g.mobs)
    if (reachable(e) && dist(e, z) < z.r + 3) {
      dx += e.x - z.x
      dz += e.z - z.z
      n++
    }
  if (!n) return
  const scale = Math.min((1 - Math.exp(-3.75 * dt)) / n, (dt * 5.4) / Math.max(0.001, Math.hypot(dx, dz)))
  z.x += dx * scale
  z.z += dz * scale
}
export function pulseThunder(g: Game, z: Zone, dt: number) {
  const t = ageOf(z),
    beat = z.beat!,
    art = z.art!,
    h = z.hue
  if (z.tracking && beat <= 8) drift(g, z, dt)
  if (art === 16) return ring(g, z, t)
  if (art === 18 || art === 21) return sweep(g, z, t)
  if (art === 19 || art === 20) {
    z.x = g.player.x
    z.z = g.player.z
  }
  if (art === 17 && beat < 5 && t >= 0.29 + 0.81 * beat) {
    g.area(
      z,
      z.r,
      z.power * (beat === 4 ? 1.32 : 0.84),
      h,
      0,
      e => {
        e.chill = Math.max(e.chill, 1.22)
      },
      { art, weight: beat === 4 ? 0.95 : 0.43 }
    )
    g.fx('spark', z, h, z.r, { art, beat })
    g.notice('cage', 'sound')
  } else if (art === 19 && beat < 12 && t >= 0.22 + 0.415 * beat) {
    const p = pearl(z, t, beat % 2)
    chain(g, z, p, p.y, 2, 0.725)
  } else if (art === 20 && beat < 4 && t >= drumBeat(beat)) {
    g.notice('drum', 'sound')
    g.area(z, z.r, z.power * (beat === 3 ? 2.32 : 1.03), h, beat === 3 ? 5 : 1.68, undefined, {
      art,
      weight: beat === 3 ? 1.24 : 0.67,
    })
    g.fx('spark', z, h, z.r, { art, beat })
  } else if (art === 22 && beat <= 8 && t >= skyBeat(beat)) {
    const last = beat === 8
    const wanted = along(z, beat * TAU * 0.3819, z.r * 0.61)
    const pack = g.mobs.filter(e => e.hp > 0 && dist(e, z) <= z.r + e.r)
    const p = last ? z : (pack.sort((a, b) => dist(a, wanted) - dist(b, wanted))[0] ?? wanted)
    const radius = last ? z.r : 1.97,
      hue = last ? h : 0xad60ff
    g.fx('spark', p, hue, radius, { art, beat, weight: last ? 1.46 : 0.64 })
    g.area(p, radius, z.power * (last ? 5.44 : 1.16), hue, last ? 8 : 0, undefined, {
      art,
      weight: last ? 1.45 : 0.57,
    })
    g.notice(last ? 'judgement' : 'peal', 'sound')
  } else return
  z.beat = beat + 1
}
