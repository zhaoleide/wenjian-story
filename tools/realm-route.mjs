import assert from 'node:assert/strict'
import { trials, domains, markersByDomain } from './logic.mjs'
const dist = (p, q) => Math.hypot(p.x - q.x, p.z - q.z)
const keys = ['1', '2', '3', '4', 'r']

// The browser only receives regular input. Read the same text state as a
// player using the accessibility interface and advance the fixed game clock.
export async function expedition(api, log, route = [1]) {
  const { page, key, click, step, start, state, raw, shot, initial } = api
  const rec = async label => {
    const s = await state()
    const data = {
      label,
      realm: s.voyage?.realm,
      level: s.hero.level,
      power: s.hero.power,
      pet: s.voyage?.pet,
      chapter: s.voyage?.chapters,
    }
    console.log(label, 'lv', data.level, 'power', data.power)
    log.push(data)
  }
  async function dialogue(choice = 0) {
    for (let j = 0; j < 24; j++) {
      const { story } = await state()
      if (story.newSkill) await key('e')
      else if (story.scene) await key(story.scene.choices ? String(choice + 1) : 'Escape')
      else return
    }
    throw Error('dialogue did not end')
  }
  const forge = async () => {
    if (initial.hero.level === 99) return
    await dialogue()
    await step(400)
    await key('b')
    if ((await state()).panel !== 'bag') throw Error('bag unavailable ' + JSON.stringify((await state()).panel))
    const levels = Object.fromEntries((await raw()).items.filter(Boolean).map(i => [i.uid, i.plus]))
    await page.evaluate(plus => {
      const btn = k => document.querySelector('#screen [data-do="' + k + '"]')
      btn('best').click()
      for (const el of document.querySelectorAll('#screen .equipped button[data-do]')) {
        const id = el.dataset.do
        btn(id).click()
        for (let n = plus[id.split('-')[1]] ?? 0; n < 6; n++) {
          const b = btn('refine')
          if (!b || b.disabled) break
          b.click()
        }
      }
    }, levels)
    await key('Escape')
    await step(50)
  }
  const act = async (s, i) => {
    const p = s.hero,
      b = s.world.mission
    const devices = b.objects.filter(
      o => !o.used && ['rune', 'soul', 'lamp', 'ferry', 'tomb', 'wind', 'safe', 'well'].includes(o.kind)
    )
    const byDistance = (a, b) => dist(a, p) - dist(b, p)
    const priority = s.enemies.filter(e => e.guardian).sort(byDistance)[0]
    const target = priority ?? s.enemies.find(e => e.boss) ?? s.enemies.sort(byDistance)[0]
    const aim = devices[0] ?? target
    const movement = []
    if (aim) {
      let dx = aim.x - p.x,
        dz = aim.z - p.z
      if (dist(aim, p) < 2.3 && !devices.length) [dx, dz] = [dz, -dx]
      if (Math.abs(dx) > 0.67) movement.push(dx < 0 ? 'a' : 'd')
      if (Math.abs(dz) > 0.67) movement.push(dz < 0 ? 'w' : 's')
    }
    if (target) movement.push('j')
    for (const code of movement) await page.keyboard.down(code)
    if (p.hp < p.max * 0.56 && p.potions && s.spells.at(-1).cd <= 0.01) await key('q')
    const danger =
      s.zones.some(z => z.kind === 'hazard' && dist(z, p) < z.r + 0.65 && z.time < 0.64) ||
      s.enemies.some(e => e.casting?.delay < 0.47 && dist(e, p) < 4.6)
    if (danger && s.spells.at(-2).cd <= 0.01) await key('Space')
    else if (target && priority?.away?.role !== 'rod') {
      const index = s.spells
        .slice(1, 6)
        .findIndex(sk => sk.cd <= 0.01 && p.mp >= sk.cost && (sk.id !== 16 || dist(p, target) < 6.2))
      if (index !== -1) await key(keys[index])
    }
    const next = await step(devices.length || priority ? 300 : 450)
    for (const code of movement) await page.keyboard.up(code)
    if ((i === 6 || (i === 37 && b.kind === 'lord')) && b.kind !== 'crypt')
      await shot('battle-' + b.zone + '-' + b.kind + '-' + i)
    return next
  }
  const fight = async () => {
    let s = await state()
    for (let i = 0; i < 750 && s.world.mission; i++) {
      if (s.mode === 'fallen')
        throw Error('defeated ' + JSON.stringify([s.world.mission.name, s.world.mission.instruction, s.hero]))
      if (s.story.newSkill || s.story.scene) {
        await dialogue()
        s = await state()
      } else s = await act(s, i)
    }
    assert(!s.world.mission, JSON.stringify(s.world.mission))
    await dialogue()
    await step(2100)
  }
  async function chapter(zone) {
    const region = domains[zone].name
    for (let j = 0; j < 5; j++) {
      const point = markersByDomain[zone][[0, 1, 2, 3, 0][j]]
      let s = await state()
      assert.equal(s.world.follow.id, 'site' + point.id)
      if (s.world.near?.id !== s.world.follow.id) {
        await key('v')
        s = await step(45000)
        assert(
          !s.story.guide && !s.world.flying && s.story.point === 'site' + point.id,
          JSON.stringify([region, j, s.world.x, s.world.z, s.story.point, s.world.follow])
        )
      }
      if (!j || j === 3) await shot('story-' + zone + '-' + j)
      await key('e')
      if (j === 1 || j === 3) {
        assert((await state()).world.mission)
        await fight()
      } else await dialogue(zone % 2)
      await step(150)
      s = await state()
      assert.equal(s.voyage.chapters[zone], j + 1, point.name)
      await rec(region + ' ' + (j + 1) + '/5')
      if (j === 3 || j === 4) await forge()
    }
    if (zone < 3) assert.equal((await state()).voyage.pet, zone)
    const power = (await state()).hero.power
    const saved = await raw()
    assert.equal(saved.sky.decisions[zone], (zone % 2) + 1)
    await page.reload()
    const reloaded = await raw()
    assert(reloaded, 'browser dropped localStorage on reload')
    assert.equal(reloaded.level, saved.level)
    assert.deepEqual(reloaded.sky.chapters, saved.sky.chapters)
    const restored = await start()
    assert.equal(restored.voyage.chapters[zone], 5)
    assert.equal(restored.voyage.pet, saved.sky.pet)
    assert.equal(restored.hero.power, power)
  }
  const dungeon = async id => {
    await key('y')
    for (const k of ['rb-2', 'rf-' + id, 'renter-' + id]) await click(k)
    let s = await step(100)
    assert.equal(s.world.dungeon.id, id)
    for (let leg = 0; leg < 18; leg++) {
      if (s.world.mode === 'victory') break
      if (s.world.mode === 'rest') {
        await key('e')
        await dialogue()
      }
      s = await state()
      assert(s.world.mission, JSON.stringify([s.world.mode, s.panel]))
      if (!s.world.leg) await shot('crypt-' + id + '-' + s.world.room)
      await fight()
      s = await state()
      await rec(trials[id].name + ' · ' + s.world.stop)
    }
    assert.equal(s.world.mode, 'victory')
    assert.equal(s.voyage.wins[id * 4], 1)
    assert.equal(s.voyage.tokens[id * 4], 1)
    await shot('prize-' + id)
    await key('e')
    assert(!(await step(550)).world.dungeon)
    await forge()
  }
  const travel = async realm => {
    for (const k of ['realm', 'rr-' + realm, 'travelrealm-' + realm]) await click(k)
    if (realm === 1 && !(await state()).voyage?.realm) {
      assert.equal((await state()).story.scene.painting, 'beyond1')
      await shot('letter')
      await dialogue()
    }
    assert.equal((await step(100)).voyage.realm, realm)
  }
  assert(initial.story.ending > 0)
  await rec(initial.hero.level === 99 ? '预设角色' : '人间结局')
  for (const realm of route) {
    await travel(realm)
    await forge()
    for (let j = 0; j < 3; j++) await chapter((realm - 1) * 3 + j)
    const s = await state()
    if (realm === 1 && s.hero.level < 48) assert(s.world.follow.action.includes(trials[7].name))
    await shot('ascend-' + realm)
    if (realm === 1) {
      for (const id of [5, 6, 7]) await dungeon(id)
      assert((await state()).hero.level >= 48)
    }
    await travel(0)
    assert.equal((await state()).story.ending, initial.story.ending)
    await travel(realm)
    assert.equal((await state()).world.zone, realm * 3 - 1)
    if (realm === 1) {
      await travel(3)
      await rec('飞升仙界')
      await shot('arrival-immortal')
    }
  }
}
