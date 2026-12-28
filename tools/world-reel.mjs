// Keyboard and mouse capture from the offline build. Both sessions use the same game clock.
import { chromium } from 'playwright'
import { spawnSync } from 'node:child_process'
import { advance, prepareSound, rate, soundtrack, writer } from './movie.mjs'
import { strict as assert } from 'node:assert'
import { mkdirSync, writeFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'
import { trial } from './balance.mjs'
import { parseProgress, places, stages } from './logic.mjs'

const url = pathToFileURL('dist/问剑山海-归灯.html').href
const dry = !!process.env.DRY
const swarm = process.argv.includes('--swarm')
const growth = process.argv.includes('--growth')
const riding = process.argv.includes('--mounts')
const dressing = process.argv.includes('--regalia')
const take = dressing ? 'regalia' : riding ? 'mounts' : growth ? 'growth' : swarm ? 'swarm' : 'world'
const title = dressing ? '装备流光' : riding ? '灵骑巡游' : growth ? '猎妖成长' : swarm ? '雷法清群' : '九域自由探索'
const home = dry ? 'output/' + take + '-rushes' : 'preview'
const dir = 'output/' + take + '-reel'
const stills = riding || dressing ? dir : (growth || swarm) && !dry ? home + '/' + title : home
for (const path of [stills, dir]) mkdirSync(path, { recursive: true })
const fps = 30
const path = home + '/归灯-' + title + '-实机演示.mp4'
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const page = await browser.newPage({ viewport: { width: 1440, height: 810 }, offline: true })
page.setDefaultTimeout(7000)
const errors = []
page
  .on('pageerror', e => errors.push(e.message.slice(0, 160)))
  .on('console', m => {
    if (m.type() === 'error') errors.push(m.text().slice(0, 150))
  })
  .on('request', r => {
    if (/^https?:/.test(r.url())) errors.push(r.url().slice(0, 150))
  })
let frame = 0,
  section = 0,
  st,
  current = '',
  mixAt
const silent = dir + '/video.mp4'
const ff = dry ? null : writer(silent, fps)
const segmentFiles = []
const key = async (k, n = 1) => {
  while (n-- > 0) await page.keyboard.press(k)
}
const act = k =>
  page
    .locator('[data-do="' + k + '"]:visible')
    .last()
    .click()
const clock = async (ms = 0, sfx = false) => {
  st = await advance(page, ms, sfx ? (frame - section) / fps : -1)
  return st
}
async function recordSfx() {
  if (dry || section === frame) return
  segmentFiles.push(await soundtrack(page, (frame - section) / fps, 1))
  section = frame
}
const shot = () => page.screenshot({ type: 'jpeg', quality: 95, timeout: 10000 })
async function send(photo, n = 1) {
  if (!dry)
    for (let k = 0; k < n; k++) {
      await ff.write(photo)
    }
  frame += n
}
function mark(name) {
  current = name
  console.log(
    (frame / fps).toFixed(2),
    name,
    'Lv',
    st?.hero?.level,
    st?.world?.name,
    st?.world?.x,
    st?.world?.z,
    '战斗',
    st?.world?.threat?.count ?? 0,
    '气血',
    st?.hero?.hp,
    '战力',
    st?.hero?.power
  )
}
async function film(name, seconds, play = async () => {}, markAt = 0.49) {
  mark(name)
  const n = Math.round(seconds * fps),
    still = Math.round(n * markAt)
  for (let k = 0; k < n; k++) {
    await play(k)
    await clock(1000 / fps, true)
    if (dry && k !== still) {
      frame++
      continue
    }
    const photo = await shot()
    if (k === still) writeFileSync(stills + '/' + name + '.jpg', photo)
    await send(photo)
  }
  // Continuous takes include the key presses between shots, when each sound starts.
  await clock(0, riding || dressing)
}
async function pause(name, seconds) {
  mark(name)
  await clock(380, true)
  await page.waitForTimeout(300)
  const photo = await shot()
  writeFileSync(stills + '/' + name + '.jpg', photo)
  await send(photo, Math.round(seconds * fps))
  await clock(0, riding || dressing)
}
const down = k => page.keyboard.down(k)
const up = k => page.keyboard.up(k)
const aside = () => page.mouse.move(1200, 375)
async function enter(save) {
  if (save) {
    await recordSfx()
    await page.goto('about:blank')
    await page.addInitScript(raw => {
      if (location.protocol === 'file:') localStorage.setItem('wenjian.guideng.v2', raw)
    }, JSON.stringify(save))
  }
  await page.goto(url)
  await page.waitForSelector('#start-btn')
  await clock()
  await act('play')
  await page.waitForSelector('#app.playing')
  await clock(180)
  if (st.story.scene) await key('e', st.story.scene.pages)
  await aside()
  await clock(120)
}
async function select(id) {
  await key('g')
  await act('province-' + places[id].zone)
  await act('spot-' + id)
  await aside()
}
async function soar(id, last = 0) {
  await act('soar')
  await aside()
  await clock(0, true)
  assert(st.world.flying && st.story.guide)
  if (last) {
    const pt = places[id]
    const d = Math.hypot(st.world.x - pt.x, st.world.z - pt.z)
    await clock(Math.max(0, (d / 21 - last) * 1000))
    // Settle the camera after the cut, without losing the actual approach.
    for (let i = 0; i < 12; i++) await clock(1000 / fps)
  }
}
const saved = () => page.evaluate(() => JSON.parse(localStorage.getItem('wenjian.guideng.v2')))
async function finishFight(name, seconds = 15) {
  const keys = ['1', '2', '3', '4', 'r']
  for (let n = 0; n < seconds && st.world.combat && st.mode === 'ready'; n++) {
    await down('j')
    await film(name + (n + 1), 1, async k => {
      if (!st.world.combat || st.mode === 'fallen') return
      if (k % 14 === 0) {
        const can = id => st.spells.some(s => s.id === id && !s.cd && s.cost <= st.hero.mp)
        if (st.hero.hp < st.hero.max * 0.56 && st.hero.potions && can(7)) await key('q')
        const idx = st.book.findIndex(can)
        if (st.world.borrowed && can(2)) await key('2')
        else if (idx >= 0) await key(keys[idx])
      }
    })
    await up('j')
  }
}
async function exploration() {
  assert.equal(st.hero.level, 1)
  await film(
    '走出照水镇',
    3.17,
    async k => {
      if (k === 25) await down('d')
      if (k === 91) await up('d')
    },
    0.69
  )
  assert(st.world.combat && st.world.borrowed)
  await key('2')
  await down('j')
  await film('镇外遇妖', 3.5, async () => {}, 0.26)
  if (st.world.combat) await film('追斩', 1.8)
  if (st.world.combat) {
    await key('q')
    await film('镇外收招', 1.45)
  }
  if (st.world.combat) await film('剑气破围', 3.85)
  await up('j')
  await film('拾取战利品', 1.35, async () => {}, 0.32)
  assert(!st.world.combat && st.bag > 0)
  await key('b')
  await act('best')
  await key('Escape')
  await key('g')
  await aside()
  await pause('九域舆图', 2.25)
  await act('province-0')
  await act('spot-1')
  await aside()
  await pause('标记青梧坡', 1.8)
  await act('pin')
  await aside()
  await film('青梧路标', 1.95, async k => {
    if (k === 26) await down('a')
    if (k === 54) await up('a')
  })
  assert(st.world.pin && !st.story.guide)
  await act('fly-pin')
  await aside()
  await film('御剑过林', 2.63)
  await film('点亮青梧坡', 1.68, async () => {}, 0.21)
  assert.equal(st.world.home, 1)
  await select(9)
  await pause('寻找秘藏', 1.35)
  await soar(9)
  await film('丹枫古道', 4.16, async () => {}, 0.61)
  await film('荒野秘藏', 1.78, async () => {}, 0.36)
  assert(st.world.sites[9])
  if (st.world.combat) {
    if (st.world.borrowed) await key('2')
    await down('j')
    await film('守宝妖狐', 2.7, async () => {}, 0.13)
    if (st.world.combat) {
      await film('力斩赤尾', 4.3, async k => {
        if (!st.world.combat) return
        if (k % 30 === 1 && st.hero.level >= 2) await key('1')
        if (k === 68 && st.hero.hp < st.hero.max * 0.6) await key('q')
      })
    }
    await up('j')
    await finishFight('收剑')
  }
  assert(!st.world.combat && st.mode === 'ready')
  if (st.story.newSkill) {
    await key('e')
    await film('秘藏归途', 1.4)
  }
  await select(0)
  await act('warp')
  await aside()
  await film('乘风回镇', 1.1, async () => {}, 0.32)
  await key('Shift')
  await down('d')
  await film('向东出发', 2.72, async () => {}, 0.75)
  await clock(6220)
  await film('穿越千篁海', 4.65, async () => {}, 0.64)
  await up('d')
  assert.equal(st.world.zone, 1)
  assert.equal(st.story.step, 0)
  await select(30)
  await soar(30, 3.9)
  await film('到达白鹿雪岭', 4.9, async () => {}, 0.39)
  assert.equal(st.world.home, 30)

  // Cut to the character earned by the existing full campaign simulator.
  const late = trial(17, { side: true, thunder: true }).game
  const save = parseProgress(JSON.stringify(late.snapshot()))
  assert(save && save.level >= 23)
  await enter(save)
  await select(125)
  await pause('前往震雷谷', 1.85)
  mixAt = frame / fps + 1.4
  await soar(125, 2.85)
  await film('飞越惊雷荒野', 2.74, async () => {}, 0.54)
  assert(st.world.combat)
  await film(
    '雷环聚群妖',
    1.75,
    async k => {
      if (k === 6) await key('1')
      if (k === 36) await key('2')
    },
    0.59
  )
  await film(
    '踏破震雷谷',
    3.45,
    async k => {
      if (k === 12) await key('4')
      if (k === 33 && st.world.combat) await down('j')
    },
    0.4
  )
  await up('j')
  if (st.world.combat) {
    await key('3')
    await down('j')
    await film('清扫营地', 3.8)
    await up('j')
  }
  await finishFight('守寨精英')
  assert(st.world.sites[125] && !st.world.combat)
  await select(124)
  await pause('追寻紫霄雷龙', 1.64)
  const start = (await saved()).next
  await soar(124, 3.6)
  await film('降临龙台', 3.65, async () => {}, 0.8)
  assert(st.world.combat)
  await film(
    '雷龙现身',
    2.7,
    async k => {
      if (k === 8) await key('2')
      if (k === 39) await key('r')
      if (k === 69) await key('3')
    },
    0.25
  )
  await film(
    '荒野九天雷劫',
    3.23,
    async k => {
      if (k === 12) await key('4')
      if (k === 14) await down('j')
      if (k === 43) await key('1')
    },
    0.88
  )
  for (let n = 0; n < 6 && st.world.combat; n++) {
    if (n === 1) await key('2')
    if (n === 3) await key('3')
    if (st.hero.hp < st.hero.max * 0.59) await key('q')
    await film('雷龙决战' + (n + 1), 1.15)
  }
  await up('j')
  await finishFight('斩龙')
  assert(st.world.sites[124] && !st.world.combat)
  await film('斩获天品', 1.95, async () => {}, 0.26)
  const item = (await saved()).stash.find(it => it.uid >= start && it.quality === 4 && it.set === 4)
  assert(item, 'missing lord drop')
  await key('b')
  await act('sort-5')
  await act('inspect-' + item.uid)
  await aside()
  await pause('震泽天品', 2.55)
}

async function lens(delta) {
  await page.mouse.move(780, 476)
  await page.mouse.wheel(0, delta)
  await page.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))))
}

// One isolated save. Compare equipment levels with the same wearer, quality and set.
async function dressingRun() {
  const { game } = trial(17, { side: true, thunder: true, stop: 3 })
  assert(game.enter(0) && game.wild.warp(places[0]) && game.bind(2, 1))
  const s = parseProgress(JSON.stringify(game.snapshot()))
  assert(s && s.level === 10 && s.items.every(Boolean))
  s.items = s.items.map(it => ({ ...it, set: 4, level: 1, quality: 2, plus: 0 }))
  s.stash = s.items.map(it => ({ ...it, uid: s.next++, level: 20, quality: 4, plus: 10 }))
  assert(parseProgress(JSON.stringify(s)))
  await enter(s)
  const power = st.hero.power
  await lens(-710)
  await down('s')
  await clock(90, true)
  await up('s')
  await aside()
  await film('初装入镇', 1.63)
  await key('b')
  await page.locator('.fit-tools button').click()
  await act('tab-0')
  await aside()
  await film('身上银霜', 1.48)
  await act('tab-2')
  await act('grade-2')
  await act('shine-0')
  await page.mouse.move(1395, 750)
  for (const [i, v] of stages.entries()) {
    await act('tier-' + i)
    await film(v.level + '级-' + v.name, i === 9 ? 1.9 : 1.5, undefined, 0.72)
    assert(st.mirror.gear.every(g => g.level === v.level && g.quality === 2 && g.plus === 0 && g.set === 4))
  }
  await act('grade-4')
  await act('shine-10')
  const r = await page.locator('#paddock').boundingBox()
  const x = r.x + r.width * 0.21,
    y = r.y + r.height * 0.45
  await page.mouse.move(x, y)
  await page.mouse.down()
  await film(
    '天品日冕',
    3,
    async k => {
      const dx = 0.48 * Math.sin((k * Math.PI) / 89) ** 2
      await page.mouse.move(x + dx * r.width, y)
    },
    0.49
  )
  await page.mouse.up()
  await act('stance-2')
  await page.mouse.move(1395, 750)
  await film('引剑成虹', 2.48, undefined, 0.51)
  assert(st.hero.power === power && st.glory.every(g => g.level === 1))
  await act('stance-0')
  await act('tab-1')
  await aside()
  await film('单件试穿', 1.7)
  await key('Escape')
  await act('best')
  await aside()
  await pause('一键穿戴', 1.27)
  await key('Escape')
  await film('照水镇金乌', 2.29, undefined, 0.61)
  assert(st.glory.every(g => g.level === 20 && g.plus === 10) && st.hero.power > power)
  await lens(589)
  await down('s')
  await film('出镇', 0.47)
  await down('d')
  await film('踏光疾行', 3, undefined, 0.54)
  await up('d')
  await up('s')
  await film('羽翼迎敌', 1.9, undefined, 0.85)
  assert.equal(st.world.crowd, 58)
  const kills = st.kills
  mixAt = frame / fps - 2.14
  await page.mouse.move(712, 418)
  await key('2')
  await film('金羽落雷', 3.1, undefined, 0.21)
  assert.equal(st.kills - kills, 58)
  await key('c')
  await key('5')
  await act('rider')
  await act('pose-2')
  await aside()
  await film('雷龙试骑', 1.87)
  await key('Enter')
  await film('收翼骑乘', 1.23)
  await key('Shift')
  await down('a')
  await film('乘龙归去', 2.54)
  await up('a')
  assert(st.mount.id === 4 && st.mount.riding && st.world.flying)
}

async function mountRun() {
  const { game } = trial(17, { side: true, thunder: true, stop: 3 })
  assert(game.enter(0) && game.wild.warp(places[0]) && game.bind(2, 1))
  const save = parseProgress(JSON.stringify(game.snapshot()))
  assert(save && save.level >= 8)
  await enter(save)
  await lens(-777)
  await clock(0, true)
  await key('c')
  for (const [i, name] of ['踏焰赤骓', '瑶光灵鹿', '霆纹白虎', '流云青鸾', '紫霄雷龙'].entries()) {
    if (i) await key('ArrowRight')
    if (i === 2) await act('pose-1')
    if (i === 3) await act('pose-2')
    if (i === 4) await act('rider')
    const r = await page.locator('#paddock').boundingBox()
    const x = r.x + r.width * 0.5,
      y = r.y + r.height * 0.43
    await page.mouse.move(x, y)
    await page.mouse.down()
    const frames = i === 4 ? 96 : 78
    await film(
      name,
      frames / fps,
      async k => {
        const p = k / (frames - 1)
        const dx = (i === 3 ? 0.092 : i === 4 ? 0.107 : -0.114) * Math.sin(p * Math.PI)
        await page.mouse.move(x + dx * r.width, y)
      },
      0.78
    )
    await page.mouse.up()
    assert.equal(st.stable.name, name)
  }
  await key('1')
  await act('pose-0')
  await aside()
  await film('赤骓试骑', 1.51)
  await key('Enter')
  await aside()
  await film('照水镇上骑', 2.11)
  assert(st.mount.riding && st.mount.id === 0)
  await down('w')
  await film('火蹄踏石', 0.62)
  await key('Shift')
  await film('跃上长桥', 0.77)
  await up('w')
  await down('a')
  await key('z')
  await film('灵鹿踏花', 2.78)
  await up('a')
  await down('s')
  await key('z')
  await film('霆纹白虎凌空', 2.57, async k => {
    if (k === 27) await down('d')
  })
  await up('s')
  await key('z')
  await film('青鸾振羽', 2.6)
  await up('d')
  await down('w')
  await key('z')
  await film('龙游丹枫原', 2.82, async k => {
    if (k === 24) await down('a')
  })
  await up('a')
  await up('w')
  assert(st.mount.riding && st.mount.id === 4 && st.world.flying)
  await film('雷龙悬停', 1.35)
  await select(5)
  await pause('赤狐窟', 1.58)
  await soar(5)
  await lens(510)
  const distance = Math.hypot(st.world.x - places[5].x, st.world.z - places[5].z)
  mixAt = frame / fps + distance / st.mount.speed - 0.5
  await film('乘龙前往赤狐窟', distance / st.mount.speed + 0.57)
  assert(!st.mount.riding && st.world.combat && st.world.crowd >= 20)
  await page.mouse.move(712, 418)
  await key('2')
  await film('龙霆追击', 1.35, undefined, 0.32)
  assert(st.mount.boltCooldown > 0)
  if (st.world.combat) {
    await key('1')
    await film('回天收尾', 1.82)
    if (st.world.combat) await finishFight('追雷', 5)
  }
  await film('再度乘龙', 2.54)
  assert(st.kills >= 30 && st.mount.riding)
  await key('Shift')
  await down('d')
  await film('乘风再出发', 2.55)
  await up('d')
}

async function growthRun() {
  assert.equal(st.hero.level, 1)
  // Fight the same den twice on a single save. Only travel and idle time are cut.
  await select(5)
  await pause('一级越级挑战', 1.86)
  await soar(5, 2.25)
  await film('初入赤狐窟', 2.62, undefined, 0.9)
  assert(st.world.borrowed && st.world.threat.count === 30)
  await key('2')
  await down('j')
  await film('借雷难敌群妖', 2.4, undefined, 0.16)
  await up('j')
  await finishFight('力战', 6)
  assert.equal(st.mode, 'fallen')
  await pause('暂回照水镇', 1.82)
  await act('retry')
  await aside()
  // Let the den fully repopulate for a fair second attempt.
  await clock(77000)
  assert(st.world.shelter && st.hero.level === 1)
  const gates = new Set()
  for (let n = 0; n < 4; n++) {
    await key('g')
    if (!n) await pause('大地图推荐历练', 1.32)
    await act('recommend')
    const gate = await page.locator('.region-ink strong').innerText()
    assert(gate.startsWith('照水镇'))
    gates.add(gate)
    await aside()
    if (!n) await pause('门外历练', 1.44)
    await act('soar')
    await aside()
    await clock()
    if (!n) await film(gate + '落地', 1.44, undefined, 0.86)
    else {
      for (let t = 0; t < 20 && st.story.guide; t++) await clock(160)
      await clock(460)
      await film(gate + '群妖', 0.5)
    }
    assert.equal(st.world.crowd, 18)
    assert(st.world.borrowed)
    await key('2')
    await film(gate + '借雷', 0.62, undefined, 0.59)
    await finishFight(gate + '连斩')
    assert(!st.world.combat && st.mode === 'ready')
    await film(gate + '战利品', 1.54, undefined, 0.29)
    if (st.story.newSkill) {
      await pause('领悟' + st.story.newSkill, 1.63)
      await key('e')
      await film(gate + '拾取', 1.52, undefined, 0.58)
    }
    if (!n) await film('行囊可换装', 0.94)
    await key('b')
    if (!n) {
      const sword = (await saved()).stash.find(it => it.slot === 0 && it.quality === 2)
      assert(sword)
      await act('inspect-' + sword.uid)
      await aside()
      await pause('玄品仙剑', 1.64)
    }
    await act('best')
    await aside()
    if (n === 0 || n === 3) await pause(!n ? '首次换装' : '四门齐装', 1.73)
    await key('Escape')
    await clock(4100)
  }
  assert(gates.size === 4 && st.hero.level === 3 && st.items.every(Boolean))
  await key('k')
  await act('read-2')
  await act('train')
  await act('train')
  await aside()
  await pause('紫霄神雷二重', 1.67)
  await key('Escape')
  await select(5)
  await pause('再战赤狐窟', 1.67)
  const before = (await saved()).next
  mixAt = frame / fps + 1
  await soar(5, 2.54)
  await film('重入赤狐窟', 2.95, undefined, 0.8)
  assert(st.world.combat && !st.world.borrowed && st.world.threat.count === 30)
  await key('2')
  await film('紫霄破阵', 0.92, undefined, 0.4)
  await finishFight('力斩精英', 25)
  assert(st.mode === 'ready' && st.world.sites[5] && !st.world.combat)
  while (st.story.newSkill) {
    await pause('领悟' + st.story.newSkill, 1.2)
    await key('e')
    await clock(90)
  }
  await film('首破赤狐窟', 1.9, undefined, 0.34)
  const reward = (await saved()).stash.find(it => it.uid >= before && it.slot === 0 && it.quality >= 3)
  assert(reward)
  await key('b')
  await act('inspect-' + reward.uid)
  await aside()
  await pause('妖寨仙剑', 1.62)
  await act('equip')
  await act('refine')
  await aside()
  await pause('灵石强化', 1.68)
  await key('Escape')
  await select(0)
  await act('warp')
  await aside()
  await clock(39000)
  await down('s')
  await film('衣锦还乡', 0.55)
  await down('d')
  await film('一人引三群', 3, undefined, 0.87)
  await up('d')
  await up('s')
  await film('五十八妖合围', 1.9, undefined, 0.83)
  assert.equal(st.world.crowd, 58)
  const initial = st.kills
  await key('2')
  await film('一雷五十八斩', 0.65, undefined, 0.55)
  assert.equal(st.kills - initial, 58)
  assert.equal(st.world.surge.kills, 58)
  assert(!st.world.combat)
  await film('雷光散尽', 1.19, undefined, 0.08)
  console.log('One save', (await saved()).kills, 'kills, power', st.hero.power, 'end level', st.hero.level)
}

async function lightning() {
  await growthRun()
  // Continue with a legal character earned by the campaign harness. Cut only
  // the long approaches. Every attack, hit, counter and reward is in real time.
  const save = parseProgress(JSON.stringify(trial(17, { side: true, thunder: true }).game.snapshot()))
  assert(save && save.level >= 23)
  await enter(save)
  for (const [id, binding, title, wait, peak] of [
    [35, '1', '雪岭回天雷环', 1.83, 0.42],
    [80, '4', '绯樱雷麟踏阵', 2.23, 0.77],
    [125, 'r', '震雷谷九天雷劫', 4.96, 0.74],
  ]) {
    await select(id)
    if (id === 35) await pause('霜狼坞猎妖', 1.46)
    await soar(id, 2.68)
    await page.mouse.move(26, 14)
    const site = places[id].name
    await film('御剑抵达' + site, 2.38, undefined, 0.63)
    await film(site + '合围', 1.32, undefined, 0.81)
    const total = st.kills
    const nearby = st.world.crowd
    assert(nearby >= 29)
    await key(binding)
    await film(title, 1.17, undefined, peak / 1.17)
    console.log(site, nearby, '围攻，一招击败', st.kills - total, '雷击', st.world.surge?.kills)
    assert(st.world.surge?.kills >= 27 && st.kills - total >= 27)
    await film(site + '余雷', wait - 1.17, undefined, id === 125 ? 0.84 : 0.31)
    if (st.world.combat) {
      await key('2')
      await down('j')
      for (let i = 0; i < 7 && st.world.combat; i++) {
        await film(site + '破阵' + (i + 1), 0.76, async () => {
          if (!st.world.combat) await up('j')
        })
      }
      await up('j')
    }
    assert(st.world.sites[id])
    await film(site + '得宝', id === 125 ? 2.41 : 1.06, undefined, 0.28)
    // A stray projectile can pull a neighbouring patrol. Finish the extra pack
    // with the orbiting thunder technique before trying to travel.
    if (st.world.combat) {
      await key('3')
      await film(site + '增援', 1.75)
      if (st.world.combat) {
        await down('j')
        await film(site + '追击', 2.46)
        await up('j')
      }
    }
    assert(!st.world.combat, '尚有追兵 ' + st.world.crowd)
  }
}

try {
  // Use the same wall-clock seed for each take. Loot still comes from the game.
  await page.clock.setFixedTime(1798330001440)
  await prepareSound(page, 1)
  if (!riding && !dressing) await enter()
  if (dressing) await dressingRun()
  else if (riding) await mountRun()
  else if (growth) await growthRun()
  else if (swarm) await lightning()
  else await exploration()
  await recordSfx()
  assert.deepEqual(errors, [])
  if (ff) {
    await ff.finish()
    const sound = dir + '/effects.f32'
    writeFileSync(sound, Buffer.concat(segmentFiles))
    const duration = frame / fps,
      fade = duration - 1.48
    const mix =
      '[1:a]atrim=start=8:duration=' +
      (mixAt + 1.2) +
      ',asetpts=PTS-STARTPTS,volume=0.74[travel];[2:a]atrim=start=6,asetpts=PTS-STARTPTS,volume=.71[combat];[travel][combat]acrossfade=d=2.35:c1=tri:c2=tri[music];[3:a]volume=.82,pan=stereo|c0=c0|c1=c0[fx];[music][fx]amix=inputs=2:normalize=0,volume=6.6dB,alimiter=limit=0.82:level=false:latency=true,afade=t=in:d=0.45,afade=t=out:st=' +
      fade +
      ':d=1.45[done]'
    const mux = spawnSync(
      'ffmpeg',
      [
        '-v',
        'error',
        '-y',
        '-i',
        silent,
        '-i',
        'assets/guideng.mp3',
        '-i',
        'assets/shanhai.mp3',
        '-f',
        'f32le',
        '-ar',
        String(rate),
        '-ac',
        '1',
        '-i',
        sound,
        '-filter_complex',
        mix,
        '-map',
        '0:v',
        '-map',
        '[done]',
        '-c:v',
        'copy',
        '-t',
        String(duration),
        '-c:a',
        'aac',
        '-b:a',
        '192k',
        '-movflags',
        '+faststart',
        path,
      ],
      { encoding: 'utf8' }
    )
    if (mux.status !== 0) throw Error(mux.stderr)
  }
  console.log('Recorded', frame, 'frames', frame / fps, 'seconds')
} catch (e) {
  console.error('Scene', current, frame, JSON.stringify(st?.story).slice(0, 360), errors)
  console.error(String(e.stack).slice(0, 500))
  process.exitCode = 1
  ff?.close()
} finally {
  await browser.close()
}
