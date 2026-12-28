import { clamp, reduced } from './common'

// The blade and the crest of its trail share one time curve. Only the pose
// briefly holds on contact. The attack can always be followed by a dodge.
export function swingAt(combo: number, elapsed: number, contact: boolean) {
  const heavy = combo === 2,
    sign = combo === 1 ? -1 : 1
  const hold = contact && !reduced ? (heavy ? 0.078 : 0.049) : 0
  const phase = clamp((elapsed - hold) / (heavy ? 0.194 : 0.153))
  const sweep = 1 - (contact ? 0.61 : 1) * (1 - phase) ** 3
  const span = heavy ? 3.93 : 3.11
  const theta = (s: number) => ((s * (0.39 + 0.61 * sweep) - 0.55) * span - 0.43 + sweep * 0.68) * sign
  const crest = 0.89
  const height = 0.98 + (crest - 0.5) * (heavy ? -1.46 : 1.17) * sign + 0.125 * Math.sin(crest * Math.PI)
  return { sweep, span, theta, crest, height, sign }
}
