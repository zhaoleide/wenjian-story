import { Game, idle } from './sim'
import { skills, spellIds } from './data'

// The player can try a newly learned technique without changing a live encounter,
// skill slots, cooldowns, inventory, RNG, or any field in the stored playthrough.
export class Drill {
  game: Game
  clock = 0
  hits = 0
  damage = 0
  victims = new Set<number>()
  input = idle()
  get framing() {
    const wide = [5, 15, 17, 18, 21, 22].includes(this.id)
    const forward = this.id === 3 || this.id === 14
    return {
      x: 0,
      z: this.game.player.z - (this.id === 21 ? 0.75 : wide ? 2.48 : forward ? 2.36 : 0),
      zoom:
        this.id >= 16
          ? this.id === 19 || this.id === 20
            ? 1.01
            : wide
              ? 1.36
              : 1.23
          : wide
            ? 1.13
            : forward || this.id === 12
              ? 1.027
              : 0.93,
      minAspect:
        this.id >= 16 ? 1.1 : [1, 3, 4, 14, 15].includes(this.id) ? 0.87 : [2, 9, 11].includes(this.id) ? 0.61 : 0.74,
    }
  }
  constructor(
    source: Game,
    public id: number,
    public single: boolean
  ) {
    if (!spellIds.includes(id) || skills[id].lv > source.save.level) throw Error('尚未领悟此招')
    // A checkpoint can include ground loot. The drill only needs a private character copy.
    const save=structuredClone(source.save)
    if(save.sky){save.sky.run=null;save.sky.realm=0}
    const g = (this.game = new Game(save, 2026))
    g.wild.flying = false
    g.mode = 'fight'
    g.armourTime = Infinity
    g.bind(id, 0)
    g.chest.open = true
    const close = [4, 8, 9, 12, 13, 16, 19, 20].includes(id)
    Object.assign(g.player, { x: 0, z: close ? 0.08 : 1.75, a: Math.PI })
    if (id === 13) g.player.life = Math.ceil(g.stat.life * 0.4)
    const poses = close
      ? [
          [0, -2.23],
          [2.47, -0.75],
          [-2.47, -0.75],
          [-1.76, 1.71],
          [1.76, 1.71],
        ]
      : [
          [0, -1.27],
          [-2.21, -1.04],
          [2.21, -1.04],
          [-1.05, -2.94],
          [1.05, -2.94],
        ]
    for (const [k, [x, z]] of poses.slice(0, single ? 1 : 5).entries()) {
      const enemy = g.spawn(g.index * 3 + (k % 3), { x, z }, false, false, true)
      enemy.hp = enemy.max = 10000000
      enemy.stun = 30
    }
    this.input.aim = { x: 0, z: -1.27 }
  }
  step(dt: number) {
    const g = this.game
    this.clock += Math.min(dt, 6.5)
    while (g.time + 1 / 60 <= Math.min(6.52, this.clock) + 1e-8) {
      if (g.time < 0.301 && g.time + 1 / 60 >= 0.301) g.cast(this.id, this.input)
      g.step(1 / 60, this.input)
    }
    for (const v of g.events)
      if (v.kind === 'hit' && v.uid !== undefined) {
        this.hits++
        this.victims.add(v.uid)
        this.damage += Number(v.val)
      }
  }
  state() {
    return {
      skill: this.id,
      name: skills[this.id].name,
      single: this.single,
      hits: this.hits,
      damage: this.damage,
      targets: this.victims.size,
      shield: this.game.player.shield,
    }
  }
}
