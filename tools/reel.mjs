// Record the actual offline HTML. The first act is played from a new character.
// Use snapshots from the normal simulator to cut to later chapters without showing the ending.
import { chromium } from 'playwright'
import { spawnSync } from 'node:child_process'
import { advance, prepareSound, rate, soundtrack, writer } from './movie.mjs'
import { strict as assert } from 'node:assert'
import { mkdirSync, writeFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'
import { trial } from './balance.mjs'
import { parseProgress, books } from './logic.mjs'

const url = pathToFileURL('dist/问剑山海-归灯.html').href
const dry = !!process.env.DRY
const home = dry ? 'output/rushes' : 'preview',
  dir = 'output/reel'
for (const path of [home, dir]) mkdirSync(path, { recursive: true })
const fps = 30
const path = home + '/问剑山海-归灯-实机试玩.mp4'
const checkpoints = new Map()
trial(24, {
  side: true,
  record(g) {
    const s = g.save,
      key = [g.index, s.step].join('/')
    if (!checkpoints.has(key) && g.mode === 'ready' && !s.seals)
      checkpoints.set(key, parseProgress(JSON.stringify(g.snapshot())))
  },
})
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
async function enter(i, n) {
  if (i != null) {
    const save = checkpoints.get([i, n].join('/'))
    assert(save, 'missing cut ' + i + '/' + n)
    await recordSfx()
    // A new document is essential for the game's stale-tab protection.
    await page.goto('about:blank')
    await page.addInitScript(
      ({ key, snapshot }) => {
        if (location.protocol !== 'file:') return
        if (window.cutNumber > key) return
        window.cutNumber = key
        localStorage.setItem('wenjian.guideng.v2', snapshot)
      },
      { key: i * 20 + n, snapshot: JSON.stringify(save) }
    )
    await page.goto(url)
    await page.waitForSelector('#start-btn')
    await clock()
  }
  await act('play')
  await page.waitForSelector('#app.playing')
  await clock(150)
  assert.equal(st.stage, i || 0)
  assert.equal(st.story.step, n || 0)
  await page.mouse.move(1200, 375)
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
  console.log((frame / fps).toFixed(2), name, 'Lv', st?.hero?.level, 'step', st?.story?.step)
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
    if (k === still) writeFileSync(home + '/' + name + '.jpg', photo)
    await send(photo)
  }
  await clock()
}
async function pause(name, seconds) {
  mark(name)
  await clock(380, true)
  await page.waitForTimeout(300)
  const photo = await shot()
  writeFileSync(home + '/' + name + '.jpg', photo)
  await send(photo, Math.round(seconds * fps))
  await clock()
}
async function guide() {
  await key('v')
  await clock(13200)
  assert(st.story.point === st.story.target.id, JSON.stringify(st.story))
}
async function boss(i) {
  const n = books[i].steps.findIndex(m => m.type === 'boss')
  await enter(i, n)
  await guide()
  await key('e')
  const words = await clock()
  await key('e', words.story.scene?.pages || 1)
  await clock(970)
  assert(st.boss, 'expected boss at ' + i)
}
try {
  // Route only the game's short Web Audio effects to a timeline tied to capture frames.
  // The two original music tracks are crossfaded when the picture is complete.
  await prepareSound(page, 1)
  await page.goto(url)
  await page.waitForSelector('#start-btn')
  await clock()
  await film('山门', 2.1)
  await enter()
  await pause('旧约', 3.4)
  await key('e', 2)
  await film(
    '照水镇',
    1.65,
    async k => {
      if (k === 22) await key('v')
    },
    0.25
  )
  await key('e')
  await film('唐梨', 2.57, async () => {}, 0.55)
  await key('e', 4)
  await clock(650)
  await key('v')
  await film('上元灯市', 1.67)
  await key('e', 2)
  assert.equal((await clock()).story.scene.speaker, '沈照夜')
  await pause('灯上纸鹤', 3.8)
  await key('e', 2)
  await clock(640)
  await key('v')
  await film('听枫桥', 5.98)
  for (let t = 0; t < 20 && st.mode !== 'fight'; t++) await clock(120)
  assert.equal(st.mode, 'fight')
  mixAt = frame / fps
  await film(
    '初战',
    4.1,
    async k => {
      if (k === 5) await page.keyboard.down('j')
      if (k === 25) await page.keyboard.down('w')
      if (k === 43) await page.keyboard.up('w')
    },
    0.55
  )
  await clock(18000)
  await page.keyboard.up('j')
  assert.equal(st.story.step, 3)
  await guide()
  await key('e', 3)
  await pause('白芥', 3.35)
  await key('1')
  await clock(300, true)
  await key('e')
  await clock(80)
  assert.equal(st.story.newSkill, '流光剑雨')
  await pause('流光剑雨', 2.65)
  await key('t')
  await film('试招', 2.83, async () => {}, 0.25)
  assert.equal(st.trial.hits, 7)
  await key('e')
  await key('k')
  await act('train')
  await pause('悟性', 1.87)
  await key('Escape')
  await key('b')
  await act('best')
  await pause('战利品', 1.55)
  await key('Escape')
  await key('l')
  await pause('行记', 1.85)
  await enter(0, 6)
  await key('n')
  await pause('十景游历图', 2.12)
  await key('Escape')
  await guide()
  await key('e')
  assert.equal((await clock()).story.scene.speaker, '江小弦')
  await pause('江小弦', 3.2)
  await enter(1, 2)
  await guide()
  await key('e', 3)
  await clock(380)
  assert.equal(st.story.seals, 1)
  await film(
    '三才阵',
    2.17,
    async k => {
      if (k === 4) await key('v')
      if (k === 52) await key('e')
    },
    0.22
  )
  await enter(2, 2)
  await guide()
  await key('e', 2)
  await clock(970)
  assert.equal(st.mode, 'fight')
  await film(
    '寒镜湖',
    2.78,
    async k => {
      if (k === 7) await key('4')
      if (k === 33) await key('2')
      if (k === 56) await key('1')
    },
    0.23
  )
  await boss(3)
  await film(
    '凤火燎原',
    2.81,
    async k => {
      if (k === 7) await key('3')
      if (k === 32) await key('2')
      if (k === 52) await key('1')
    },
    0.21
  )
  await enter(5, 4)
  await guide()
  await key('e')
  await pause('落樱原', 2.7)
  await boss(6)
  await film(
    '游龙惊鸿',
    3.5,
    async k => {
      if (k === 6) await key('4')
      if (k === 36) await page.keyboard.down('a')
      if (k === 55) await page.keyboard.up('a')
      if (k === 61) await key('1')
      if (k === 82) await key('2')
    },
    0.32
  )
  await enter(7, 12)
  await key('k')
  await act('read-22')
  await act('stormset')
  await pause('八门雷法', 1.94)
  await key('Escape')
  await key('l')
  await act('challenge')
  await clock(30000)
  assert.equal(st.story.point, 'pact')
  await key('e', 2)
  await pause('风雷契', 2.21)
  await key('1')
  await key('e')
  await clock(29000)
  assert.equal(st.story.point, 'tempest')
  await key('e', 3)
  await clock(540)
  assert.equal(st.story.tempest.round, 1)
  await page.mouse.move(952, 321)
  await film(
    '九霆阵',
    7.56,
    async k => {
      if (k === 4) await key('4')
      if (k === 15) await page.keyboard.down('w')
      if (k === 26) await page.keyboard.up('w')
      if (k === 31) await key('1')
      if (k === 64) await key('2')
      if (k === 84) await key('r')
      if (k === 112) await page.keyboard.down('j')
      if (k === 133) await page.keyboard.down('d')
      if (k === 145) await page.keyboard.up('d')
      if (k === 165) await key('3')
      if (k === 181) await key('1')
    },
    0.204
  )
  await page.keyboard.up('j')
  assert(st.kills >= 1 && st.spells.some(v => v.id === 22 && v.cd > 0))
  await boss(7)
  await film(
    '万剑归宗',
    6.1,
    async k => {
      if (k === 20) await key('r')
      if (k === 45) await page.keyboard.down('j')
      if (k === 73) await key('1')
      if (k === 97) await key('3')
      if (k === 124) await key('2')
    },
    0.31
  )
  await page.keyboard.up('j')
  assert(st.spells.some(n => n.id === 15 && n.cd > 0))
  await key('m')
  await pause('山海图', 2.25)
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
