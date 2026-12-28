// Record an unassisted attack chain followed by every drill, in unlock order.
// Optionally pass a previous offline build as argument to make a synchronized comparison.
import { strict as assert } from 'node:assert'
import { spawnSync } from 'node:child_process'
import { mkdirSync, writeFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'
import { chromium } from 'playwright'
import { trial } from './balance.mjs'
import { parseProgress, skills, spellIds } from './logic.mjs'
import { advance, prepareSound, rate, soundtrack, writer } from './movie.mjs'

const thunder = !!process.env.THUNDER
const dir = thunder ? 'output/techniques-storm' : 'output/techniques',
  dry = !!process.env.DRY,
  fps = 60
for (const p of [dir, 'preview']) mkdirSync(p, { recursive: true })
const outfit = thunder ? 'preview/归灯-七式雷法-实机演示.mp4' : 'preview/归灯-二十式-实机演示.mp4'
const split = 'preview/归灯-技能前后对照.mp4'
const selected = [1, 2, 4, 3, 5, 15]
const spans = {
  0: 4.2,
  1: 3.05,
  2: 2.31,
  8: 4.72,
  4: 3.32,
  9: 6.44,
  14: 2.36,
  3: 4.14,
  10: 4.69,
  13: 2.13,
  11: 3.96,
  12: 4.65,
  5: 3.22,
  15: 6.5,
  16: 2.68,
  17: 4.85,
  18: 2.94,
  19: 5.92,
  20: 5.31,
  21: 3.29,
  22: 5.72,
}
const sections = [],
  pcm = [],
  errors = []
let first
const complete = trial(19, {
  side: true,
  record(g) {
    if (!first && g.index === 0 && g.save.step === 2 && g.mode === 'ready') first = structuredClone(g.snapshot())
  },
}).game.snapshot()
complete.stage = 0
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const encode = args => {
  const r = spawnSync('ffmpeg', ['-y', '-v', 'error', ...args], { encoding: 'utf8' })
  if (r.status !== 0) throw Error(r.stderr)
}
async function record(file, ids, name) {
  const previous = name === 'old'
  const out = dir + '/' + name + '.mp4'
  const enc = dry ? null : writer(out, fps)
  let total = 0
  try {
    for (const group of [[0], spellIds]
      .map(list => list.filter(id => ids.includes(id)))
      .filter(group => group.length)) {
      const combat = group[0] === 0
      const save = structuredClone(combat ? first : complete)
      if (previous) {
        save.v = 2
        save.talents = save.talents.slice(0, 16)
        for (const key of ['oaths', 'retell', 'survey', 'storms']) delete save[key]
      }
      assert(parseProgress(JSON.stringify(save)))
      const page = await browser.newPage({ viewport: { width: 1920, height: 1080 }, offline: true })
      page.setDefaultTimeout(10000)
      page
        .on('pageerror', e => errors.push(e.message.slice(0, 120)))
        .on('console', m => {
          if (m.type() === 'error') errors.push(m.text().slice(0, 120))
        })
        .on('request', r => {
          if (/^https?:/.test(r.url())) errors.push(r.url().slice(0, 120))
        })
      if (!previous) await prepareSound(page)
      await page.addInitScript(s => localStorage.setItem('wenjian.guideng.v2', JSON.stringify(s)), save)
      const key = k => page.keyboard.press(k),
        click = k =>
          page
            .locator('[data-do="' + k + '"]:visible')
            .last()
            .click()
      await page.goto(pathToFileURL(file).href)
      await page.waitForSelector('#start-btn')
      await advance(page, 0)
      await click('play')
      await page.waitForSelector('#app.playing')
      let state = await advance(page, 0)
      for (let i = 0; i < (state.story.scene?.pages ?? 0); i++) await key('e')
      await advance(page, 180)
      if (combat) {
        await key('v')
        for (let step = 0; step < 60 && state.mode !== 'fight'; step++) state = await advance(page, 165)
        assert.equal(state.mode, 'fight')
        await advance(page, 550)
        await page.mouse.move(960, 260)
      } else await key('k')
      let frame = 0
      for (const id of group) {
        if (!combat) {
          await click('read-' + id)
          await click('preview')
          await page.mouse.move(7, 1066)
        }
        const n = Math.round(spans[id] * fps),
          start = total
        if (!previous) sections.push({ id, start, n, name: skills[id].name })
        console.log(name, (start / fps).toFixed(2), skills[id].name)
        for (let i = 0; i < n; i++) {
          if (combat) {
            if (i === 0) await page.keyboard.down('w')
            if (i === 8) await page.keyboard.down('j')
            if (i === 24) await page.keyboard.up('w')
            if (i === 87) await page.keyboard.down('d')
            if (i === 91) await key('Space')
            if (i === 103) await page.keyboard.up('d')
            if (i === 140) await page.keyboard.down('a')
            if (i === 172) await page.keyboard.up('a')
          }
          state = await advance(page, 1000 / fps, frame / fps)
          if (!dry || i === 33 || (combat && [9, 61, 100, 161, 223].includes(i))) {
            const img = await page.screenshot({ type: 'jpeg', quality: 96 })
            if (i === 33 || dry) writeFileSync(dir + '/' + name + '-' + id + '-' + i + '.jpg', img)
            await enc?.write(img)
          }
          frame++
          total++
        }
        if (combat) {
          await page.keyboard.up('j')
          console.log(
            'combo',
            state.hero.level,
            state.mode,
            state.hero.hp,
            state.spells.filter(s => s.cd)
          )
          assert.equal(state.mode, 'fight')
        } else {
          assert.equal(state.trial.skill, id)
          assert(state.trial.hits > 0)
          if (id === 15 || id === 1) assert.equal(state.trial.hits, id === 15 ? 24 : 7)
          await advance(page, 0)
          await key('e')
        }
      }
      if (!previous) pcm.push(await soundtrack(page, frame / fps))
      await page.close()
    }
    await enc?.finish()
  } catch (e) {
    enc?.close()
    throw e
  }
  assert.deepEqual(errors, [])
  console.log(name, total, 'frames', total / fps, 's')
  return out
}
async function comparison(oldFile, current) {
  const old = await record(oldFile, selected, 'old')
  const page = await browser.newPage({ viewport: { width: 1920, height: 64 }, offline: true })
  await page.setContent(`<meta charset="utf-8"><style>
    body{background:#0b191d;color:#efdbaf;display:flex;margin:0;text-align:center;font:600 25px/63px 'Songti SC',serif;letter-spacing:5px}
    div{width:50%;border-bottom:1px solid #8d7556}div+div{color:#7beddc;border-bottom-color:#56938a}
    small{font:15px 'PingFang SC',sans-serif;letter-spacing:2px;margin-left:20px;color:#b1c4bf}
  </style><div>原版<small>同一角色 · 同一组目标</small></div><div>新版<small>正常速度 · 新版音效</small></div>`)
  const header = dir + '/heads.png'
  await page.screenshot({ path: header })
  await page.close()
  if (dry) return
  const clips = sections.filter(s => selected.includes(s.id))
  const list = clips
    .map(
      ({ start, n }, i) =>
        '[1:v]trim=start_frame=' +
        start +
        ':end_frame=' +
        (start + n) +
        ',setpts=PTS-STARTPTS[v' +
        i +
        '];' +
        '[1:a]atrim=start_sample=' +
        start * (rate / fps) +
        ':end_sample=' +
        (start + n) * (rate / fps) +
        ',asetpts=PTS-STARTPTS[a' +
        i +
        '];'
    )
    .join('')
  // The concat filter returns microsecond timestamps. Align both columns to
  // the integer frame grid before stacking to avoid duplicate cut frames.
  const grid = 'settb=expr=1/' + fps + ',setpts=N'
  const filter =
    list +
    clips.map((s, i) => '[v' + i + '][a' + i + ']').join('') +
    'concat=n=' +
    clips.length +
    `:v=1:a=1[cut][audio];[0:v]scale=960:-2,${grid}[l];[cut]scale=960:-2,${grid}[r];[l][r]hstack=shortest=1[pair];[2:v]format=yuv420p,${grid}[banner];[banner][pair]vstack=shortest=1[out]`
  encode([
    '-i',
    old,
    '-i',
    current,
    '-loop',
    '1',
    '-framerate',
    String(fps),
    '-i',
    header,
    '-filter_complex',
    filter,
    '-map',
    '[out]',
    '-map',
    '[audio]',
    '-c:v',
    'libx264',
    '-crf',
    '17',
    '-preset',
    'fast',
    '-r',
    String(fps),
    '-c:a',
    'aac',
    '-b:a',
    '192k',
    '-movflags',
    '+faststart',
    split,
  ])
}
try {
  const video = await record(
    'dist/问剑山海-归灯.html',
    thunder ? spellIds.filter(n => n >= 16) : [0, ...spellIds],
    'live'
  )
  writeFileSync(dir + '/scenes.json', JSON.stringify(sections, null, 2))
  const sound = dir + '/sound.f32'
  writeFileSync(sound, Buffer.concat(pcm))
  if (!dry)
    encode([
      '-i',
      video,
      '-f',
      'f32le',
      '-ar',
      String(rate),
      '-ac',
      '2',
      '-i',
      sound,
      '-af',
      'volume=4.5dB,alimiter=limit=0.89:level=false:latency=true',
      '-c:v',
      'copy',
      '-c:a',
      'aac',
      '-b:a',
      '192k',
      '-movflags',
      '+faststart',
      outfit,
    ])
  if (!thunder && process.argv[2]) await comparison(process.argv[2], outfit)
} finally {
  await browser.close()
}
