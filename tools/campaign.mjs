// Play the shipped offline game by keyboard and visible buttons. No save or scene injection.
import { chromium } from 'playwright'
import { pathToFileURL } from 'node:url'
import { strict as assert } from 'node:assert'
import { mkdirSync, writeFileSync } from 'node:fs'
import { parseProgress } from './logic.mjs'
const dir = 'output/' + (process.env.RUN || 'campaign')
mkdirSync(dir, { recursive: true })
const url = pathToFileURL('dist/问剑山海-归灯.html').href
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const page = await browser.newPage({ viewport: { width: 1440, height: 810 }, offline: true })
page.setDefaultTimeout(6000)
const errors = [],
  network = [],
  reports = [],
  skills = [],
  shots = new Set()
page
  .on('pageerror', e => errors.push(e.message.slice(0, 190)))
  .on('console', m => {
    if (m.type() === 'error') errors.push(m.text().slice(0, 190))
  })
  .on('request', r => {
    if (/^https?:/.test(r.url())) network.push(r.url().slice(0, 120))
  })
const state = () => page.evaluate(() => JSON.parse(window.render_game_to_text()))
const step = (t = 0) =>
  page.evaluate(t => {
    window.advanceTime(t)
    return JSON.parse(window.render_game_to_text())
  }, t)
const key = k => page.keyboard.press(k),
  click = id =>
    page
      .locator('[data-do="' + id + '"]:visible')
      .last()
      .click()
const shot = async (label, always = false) => {
  if (shots.has(label) || (!always && process.env.BRIEF)) return
  shots.add(label)
  await page.waitForTimeout(270)
  await page.screenshot({ path: dir + '/' + label + '.jpg', quality: 95 })
}
const raw = () => page.evaluate(() => localStorage.getItem('wenjian.guideng.v2'))
const activate = async () => {
  await page.waitForSelector('#start-btn')
  await step()
  await click('play')
  await page.waitForSelector('#app.playing')
  return step(40)
}
const reload = async () => {
  const saved = parseProgress(await raw())
  assert(saved)
  await page.reload()
  const rs = await activate()
  assert.equal(rs.stage, saved.stage)
  assert.equal(rs.hero.level, saved.level)
  assert.equal(rs.story.step, saved.step)
  assert.equal(rs.story.seals, saved.seals)
  assert.deepEqual(rs.story.choices, saved.choices)
  assert.deepEqual(rs.story.oaths, saved.oaths)
  assert.deepEqual(rs.story.wishes, saved.wishes)
  assert.deepEqual(rs.book, saved.spellbook)
  assert.equal(rs.bag, saved.stash.length)
  return rs
}
const target = process.env.NO_SIDE ? 0 : 8
let st,
  death = 0,
  lastBattle = false,
  changed = false,
  sealCheck = false
const gear = async () => {
  await key('b')
  const best = page.locator('#screen [data-do="best"]')
  if (await best.isEnabled()) await best.click()
  await shot('bag')
  await key('Escape')
  if (st.hero.points) {
    await key('k')
    await shot('arts')
    if (process.env.THUNDER && st.hero.level >= 3) {
      await click('stormset')
      st = await step()
      for (const id of st.book.filter(n => n === 2 || n >= 16)) {
        await click('read-' + id)
        const train = page.locator('#screen [data-do="train"]')
        if (await train.isEnabled()) await train.click()
      }
    } else
      for (const [id, slot] of [
        [1, 0],
        [2, 1],
        [3, 2],
        [12, 3],
        [15, 4],
      ]) {
        if (!st.learned.includes(id)) continue
        await click('read-' + id)
        if (st.book.length > slot && st.book[slot] !== id) await click('bind-' + slot)
        const tr = page.locator('#screen [data-do="train"]')
        if (await tr.isEnabled()) await tr.click()
      }
    await key('Escape')
  }
  st = await step()
}
try {
  await page.goto(url)
  await page.waitForSelector('#start-btn')
  await shot('title', true)
  st = await activate()
  assert.equal(st.hero.level, 1)
  assert.equal(st.book.length, 0)
  assert.equal(st.enemies.length, 0)
  await shot('letter', true)
  for (let i = 0; i < 8; i++) {
    let repeats = 0,
      frames = 0,
      previous = '',
      boss = false,
      spellTime = 0,
      mp = 0,
      guards = 0
    assert.equal(st.stage, i)
    while (++frames < 940 && st.mode !== 'clear') {
      const h = st.hero,
        j = st.story,
        q = j.task
      const id = [i, j.step, j.seals, st.mode, j.wishes[i], j.scene?.speaker, j.scene?.page, j.newSkill].join(':')
      if (id === previous) repeats++
      else {
        previous = id
        repeats = 0
      }
      assert(repeats < (st.mode === 'fight' ? 190 : 20), 'no progress ' + id)
      if (st.mode === 'fallen') {
        await shot('fall-' + i, true)
        assert(death++ < 4)
        await click('retry')
        st = await step()
        lastBattle = false
        continue
      }
      if (j.newSkill) {
        console.log('领悟', i + 1, h.level, j.newSkill)
        skills.push([i + 1, h.level, j.newSkill])
        await shot('art-' + h.level)
        await key('e')
        st = await step()
        changed = true
        continue
      }
      if (j.scene) {
        if (j.scene.choices) {
          await shot((j.scene.wish ? 'wish-' : 'choice-') + i, true)
          const select =
            q === 'riddle' && !j.scene.wish
              ? i === 3
                ? '1'
                : '2'
              : j.scene.wish
                ? [1, 5].includes(i)
                  ? '2'
                  : '1'
                : j.scene.choices.length === 3
                  ? target === 8
                    ? '3'
                    : '2'
                  : i === 3
                    ? '2'
                    : '1'
          await key(select)
        } else {
          if (j.step === 0 && j.scene.speaker === '唐梨') await shot('talk')
          if (q === 'outro') await shot('outro-' + i + '-' + j.scene.page)
          await key('e')
        }
        st = await step(420)
        continue
      }
      if (st.mode === 'fight') {
        if (!lastBattle) {
          console.log('战斗', i + 1, j.step, j.battle.kind, h.level, h.power)
          lastBattle = true
        }
        if (st.boss && !boss) {
          boss = true
          await shot('boss-' + i, true)
        }
        if (j.battle.kind === 'guard') {
          await shot('guard-' + i)
          guards++
        }
        if (st.enemies.some(e => e.guardian)) await shot('ward-' + i)
        const center = j.battle.duration > 0 ? j.battle.center : st.sites[j.battle.site]
        const t = st.elapsed,
          d = j.battle.duration > 0 ? 2.15 : 3.72
        const x = center.x + d * Math.sin(t * 1.1) - h.x,
          z = center.z + d * Math.cos(t * 1.1) - h.z
        const moves = [
          Math.abs(x) > 1.6 ? (x > 0 ? 'd' : 'a') : '',
          Math.abs(z) > 1.6 ? (z > 0 ? 's' : 'w') : '',
          'j',
        ].filter(Boolean)
        for (const k of moves) await page.keyboard.down(k)
        if (st.elapsed >= spellTime) {
          if (h.hp / h.max < 0.62 && h.potions > 0 && !st.spells.find(sk => sk.id === 7).cd) await key('q')
          else {
            for (const id of [22, 21, 19, 20, 17, 18, 16, 15, 12, 3, 2, 1, 8, 4, 9]) {
              const slot = st.book.indexOf(id)
              if (slot < 0) continue
              const spell = st.spells.find(sk => sk.id === id)
              if (!spell || h.mp < spell.cost || spell.cd > 0.01) continue
              await key(['1', '2', '3', '4', 'r'][slot])
              if ([1, 2, 3, 12, 15].includes(id) && !shots.has('cast-' + id)) {
                await step(id === 15 ? 560 : 275)
                await shot('cast-' + id)
              }
              mp++
              break
            }
          }
          spellTime = st.elapsed + 0.45
        }
        st = await step(500)
        for (const k of moves) await page.keyboard.up(k)
        if (st.drops.length) await shot('drops-' + i)
        continue
      }
      if (lastBattle || changed) {
        await gear()
        lastBattle = false
        changed = false
        continue
      }
      if (!j.step) await shot('town-' + i, i === 0)
      if (!j.guide && j.step === 3 && i < target && j.wishes[i] !== 2 && j.target.id !== 'wish' && !j.escort) {
        await key('l')
        await shot('journal', true)
        await click('side')
        st = await step(460)
        continue
      }
      if (q === 'bells' && j.seals) {
        await shot('bells-' + i)
        if (j.seals === 2 && !sealCheck) {
          await step()
          st = await reload()
          sealCheck = true
          console.log('敲钟进度刷新', st.story.seals)
          continue
        }
      }
      if (j.escort) await shot('crane-' + i)
      if (j.point && j.point === j.target.id && !j.escort) await key('e')
      else if (!j.guide) await key('v')
      st = await step(860)
      if (!i && j.step === 2) await shot('bridge')
    }
    assert.equal(st.mode, 'clear', 'chapter ' + i)
    assert.equal(st.panel, 'result')
    assert(boss)
    if (i < target) assert.equal(st.story.wishes[i], 2)
    assert.equal(st.clears[i], 1)
    const save = await raw()
    assert(parseProgress(save))
    writeFileSync(dir + '/save-' + i + '.json', save)
    await shot(i + '-result', true)
    reports.push({
      i,
      lv: st.hero.level,
      learned: st.learned.length,
      casts: mp,
      guards,
      ending: st.story.ending,
      time: st.elapsed,
    })
    console.log('完成', reports.at(-1))
    if (i === 0) {
      st = await reload()
      assert.equal(st.stage, 1)
    } else if (i < 7) {
      await click('next')
      st = await step(50)
    }
  }
  assert.equal(st.story.ending, target ? 3 : 2)
  assert(st.hero.level >= 23)
  assert.equal(st.learned.length, 20)
  assert(st.story.oaths.every(Boolean))
  assert(sealCheck)
  await click('next')
  st = await step(0)
  assert.equal(st.cycle, 1)
  assert.equal(st.stage, 0)
  st = await reload()
  assert.equal(st.cycle, 1)
  assert.equal(st.story.ending, target ? 3 : 2)
  await key('m')
  await shot('cycle', true)
  assert.deepEqual(errors, [])
  assert.deepEqual(network, [])
  console.log('PASS 八章、选择、重载、灯愿与重天')
} catch (e) {
  console.log('STOP', String(e).slice(0, 310), JSON.stringify(st?.story).slice(0, 1030), errors.slice(0, 3))
  if (st) writeFileSync(dir + '/last-state.json', JSON.stringify(st, null, 2))
  await shot('failure', true).catch(() => {})
  process.exitCode = 1
} finally {
  writeFileSync(
    dir + '/report.json',
    JSON.stringify({ reports, skills, death, errors, network, ok: !process.exitCode }, null, 2)
  )
  await browser.close()
}
