// Record the standalone file, including its HUD, at fixed game-time intervals.
// DRY=1 captures a low frame-rate cut for checking every scene before recording.
import assert from 'node:assert/strict'
import { mkdirSync, writeFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'
import { chromium } from 'playwright'
import { trial } from './balance.mjs'
import { domains, markersByDomain, parseProgress, realmOf } from './logic.mjs'
import { advanced, equipped, play, setup, snapshot } from './pilgrim.mjs'
import { advance, muxGameAudio, prepareSound, rate, soundtrack, writer } from './movie.mjs'

const dry = process.env.DRY === '1'
const fps = dry ? 2 : 30
const dir = dry ? 'output/realm-rushes' : 'output/realm-reel'
const dest = dry ? dir + '/demo.mp4' : 'preview/归灯-五界归灯-实机演示.mp4'
for (const p of [dir, 'preview']) mkdirSync(p, { recursive: true })
const url = pathToFileURL('dist/问剑山海-归灯.html').href
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const silent = dir + '/game.mp4'
const writerVideo = writer(silent, fps)
const report = { fps, frames: 0, scenes: [], errors: [] }
const audio = []

function at(zone, slot, dx = 0, dz = 0, flying = false, pet = zone % 3, mount = 2, endgame = false) {
  const s = endgame ? advanced() : advanced(equipped(Math.max(73, domains[zone].start), 3, 3))
  const p = markersByDomain[zone][slot]
  const r = realmOf(zone)
  s.sky.realm = r
  s.sky.stops[r - 1] = [p.x + dx, p.z + dz, flying]
  s.sky.pet = pet
  s.mount = { id: mount, riding: flying }
  return s
}

async function take(id, seconds, data, options = {}) {
  const { caption, events = [], prepare, check, mark = seconds * 0.55 } = options
  if (data) assert(parseProgress(JSON.stringify(data)), id + ' invalid save')
  const page = await browser.newPage({ viewport: { width: 1440, height: 810 }, offline: true })
  const fail = message => report.errors.push(id + ' ' + message.slice(0, 200))
  page.on('pageerror', e => fail(e.message))
  page.on('console', m => {
    if (m.type() === 'error') fail(m.text())
  })
  page.on('request', r => {
    if (/^https?:/.test(r.url())) fail(r.url())
  })
  await page.clock.setFixedTime(1800000000523)
  await prepareSound(page, 1)
  const seed =
    data && (await page.addInitScript(save => localStorage.setItem('wenjian.guideng.v2', JSON.stringify(save)), data))
  const click = key =>
    page
      .locator('[data-do="' + key + '"]:visible')
      .last()
      .click()
  const key = k => page.keyboard.press(k)
  const tick = ms => advance(page, ms)
  const start = report.frames / fps
  const still = dir + '/' + id + '.jpg'
  console.log(start.toFixed(1) + 's', id, caption ?? '')
  try {
    await page.goto(url)
    await seed?.dispose()
    await page.waitForSelector('#start-btn')
    await tick(0)
    if (data) {
      await click('play')
      await page.waitForSelector('#app.playing')
      await tick(0)
    }
    await page.mouse.move(1340, 425)
    if (prepare) await prepare({ key, tick, click })
    // A small lower third names the location. Leave all gameplay and menus intact.
    if (caption)
      await page.evaluate(text => {
        const label = document.createElement('div')
        label.style.cssText =
          'pointer-events:none;position:fixed;bottom:117px;left:28px;z-index:999;padding:11px 42px 12px 17px;background:linear-gradient(90deg,#0a1723e8,#0a1723b8 68%,transparent);border-left:3px solid #e0bc79;font:700 25px var(--song);letter-spacing:3px;color:#ffe6b2;text-shadow:0 2px 4px #03131e'
        label.textContent = text
        document.body.append(label)
      }, caption)
    const actions = events.map(([t, k]) => [Math.round(t * fps), k])
    const n = Math.round(seconds * fps)
    let s
    for (let i = 0; i < n; i++) {
      await page.evaluate(t => {
        window.fxTime = t
        window.audible = true
      }, i / fps)
      for (const [when, action] of actions) {
        if (when !== i) continue
        if (action.startsWith('+')) await page.keyboard.down(action.slice(1))
        else if (action.startsWith('-')) await page.keyboard.up(action.slice(1))
        else if (action.startsWith('@')) await click(action.slice(1))
        else await key(action)
      }
      s = await advance(page, 1000 / fps, i / fps)
      const photo = await page.screenshot({ type: 'jpeg', quality: 95, timeout: 60000 })
      if (i === Math.min(n - 1, Math.round(mark * fps))) writeFileSync(still, photo)
      await writerVideo.write(photo)
      report.frames++
    }
    if (check) check(s)
    const exists = await page.evaluate(() => !!window.sfx)
    if (data) assert(exists, id + ' no audio context')
    audio.push(exists ? await soundtrack(page, n / fps, 1) : Buffer.alloc(((n * rate) / fps) * 4))
    report.scenes.push({
      id,
      caption,
      start,
      seconds,
      still,
      location: s.world?.name,
      level: s.hero?.level,
      kills: s.kills,
      mode: s.world?.mode ?? s.mode,
    })
    console.log('OK', id, s.world?.mode ?? s.mode, s.world?.name ?? '', s.kills ?? '')
  } finally {
    await page.close()
    writeFileSync(dir + '/report.json', JSON.stringify(report, null, 2))
  }
}

const move = (key, until) => [
  [0, '+' + key],
  [until, '-' + key],
]
const duel = [
  [0, 'e'],
  [0.5, '+j'],
  [1, '2'],
  [1.5, '+d'],
  [2, 'Space'],
  [2.5, '-d'],
  [2.5, '-j'],
  [3, '4'],
  [3.5, 'r'],
]
const alive = s => assert(s.hero.hp > 0 && !s.panel)
try {
  await take('01-cover', 2, null)
  // Enter the spirit realm from a real human campaign ending. Later cuts
  // use separate mid- and late-game saves to show optional routes and loot.
  const human = trial(19, { thunder: true }).game.snapshot()
  await take('02-letter', 5, human, {
    events: [
      [1, 'y'],
      [1.5, '@rr-1'],
      [2.5, '@travelrealm-1'],
    ],
    check: s => assert(s.story.scene?.pages > 1),
    mark: 4,
  })
  await take('03-tree', 3.5, at(0, 0, -8, 5, false, 0), {
    caption: '灵界　长生树屋',
    events: [
      [0, '+w'],
      [0.5, '-w'],
      [0.5, '+d'],
      [2.5, '-d'],
    ],
    check: alive,
  })
  await take('04-lake', 3, at(1, 0, -38, 5, true, 1, 1), {
    caption: '镜月灵湖　倒月渡',
    events: move('d', 2.5),
    check: s => assert(s.world.flying),
  })
  const canopy = markersByDomain[2][4]
  await take('05-canopy', 3.5, at(2, 4, -43, 0, true, 2, 2), {
    caption: '幽荧洞天　御剑取宝',
    prepare: async ({ key, click }) => {
      await key('y')
      for (const k of ['rb-1', 'rmark-' + canopy.id, 'rgo-' + canopy.id]) await click(k)
    },
    events: [[2.5, 'e']],
    check: s => assert(s.world.flying && s.world.near?.id !== 'site' + canopy.id),
    mark: 2,
  })
  const mixAt = report.frames / fps + 1.4
  await take('06-lightning', 4, at(0, 9, 0, 0, false, 1, 2, true), {
    caption: '镜月灵狐　冰封群妖',
    prepare: ({ tick }) => tick(2500),
    events: [[2, 'r']],
    check: s => assert(s.kills === 30 && !s.world.combat),
    mark: 2.5,
  })
  await take('07-citadel', 3, at(5, 0, -32, 5, true, -1, 0), {
    caption: '魔界　天魔皇城',
    events: move('d', 2.5),
    check: alive,
  })
  await take('08-tide', 4.5, at(4, 8, 0, 1, false, 2, 2, true), {
    caption: '万骸深渊　百魔潮',
    events: duel,
    check: s => {
      alive(s)
      assert(s.kills > 0)
    },
  })
  await take('09-current', 3.5, at(6, 0, 205, 0, true, 1, 3), {
    caption: '仙界　御风过万剑天域',
    events: move('d', 3),
    check: s => assert(s.world.flying && s.world.zone === 7),
  })
  await take(
    '10-sky',
    4.5,
    { ...at(8, 1, 0, 1), spellbook: [16, 2, 19, 18, 22] },
    {
      caption: '风雷天海　御剑破阵',
      events: [
        [0, 'e'],
        [0.5, '3'],
        [1, '+a'],
        [1.5, 'Space'],
        [2, '-a'],
        [2, '4'],
        [2.5, '2'],
        [3.5, '1'],
      ],
      check: alive,
    }
  )
  await take('11-vault', 3.5, snapshot(setup(13, 384, 1, 86, 7, 4)), {
    caption: '独立副本　九霄雷狱',
    events: [
      [0, '+w'],
      [0.5, '-w'],
      [0.5, '1'],
      [1.5, '2'],
      [2.5, 'r'],
    ],
    check: alive,
  })
  await take('12-stars', 4.5, at(9, 3, 0, 1), {
    caption: '神界　吞星神鲲',
    events: duel,
    check: alive,
  })
  await take(
    '13-armor',
    4.5,
    { ...at(10, 3, 0, 1), spellbook: [5, 15, 1, 3, 12] },
    {
      caption: '太古神墟　迎战太古战神',
      events: [
        [0, 'e'],
        [0.5, '+j'],
        [1, '+a'],
        [1.5, '2'],
        [2, '-a'],
        [2, '1'],
        [2.5, '3'],
        [3, '-j'],
        [3.5, 'r'],
      ],
      check: alive,
    }
  )
  await take(
    '14-void',
    4.5,
    { ...at(11, 3, 0, 1, false, -1, 2, true), spellbook: [10, 14, 11, 15, 22] },
    {
      caption: '混沌天境　混沌天尊',
      events: [
        [0, 'e'],
        [0.5, '1'],
        [1, '+s'],
        [1.5, 'Space'],
        [2, '-s'],
        [2, '3'],
        [2.5, '2'],
        [3.5, 'r'],
      ],
      check: alive,
    }
  )
  const keeper = setup(17, 168, 0, 99, 10, 4)
  play(keeper, 1200)
  assert(keeper.voyage.finished && keeper.voyage.exit())
  await take('15-fate', 3.5, snapshot(keeper), {
    prepare: async ({ key, tick }) => {
      await key('v')
      assert.equal((await tick(45000)).world.near.id, 'fate')
    },
    events: [
      [0.5, 'e'],
      [1, 'Escape'],
    ],
    check: s => assert.equal(s.story.scene?.choices?.length, 3),
    mark: 2.5,
  })
  assert.deepEqual(report.errors, [])
  await writerVideo.finish()
  const sound = dir + '/effects.f32'
  writeFileSync(sound, Buffer.concat(audio))
  muxGameAudio(silent, sound, report.frames / fps, mixAt, dest)
  console.log('Recorded', dest, report.frames, 'frames', report.frames / fps, 'seconds')
} finally {
  writerVideo.close()
  await browser.close()
}
