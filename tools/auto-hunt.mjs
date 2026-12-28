import assert from 'node:assert/strict'
import { mkdirSync, writeFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'
import { chromium } from 'playwright'
import { parseProgress } from './logic.mjs'

const dir = 'output/' + (process.env.HUNT_OUTPUT || 'auto-hunt')
mkdirSync(dir, { recursive: true })
const url = pathToFileURL('dist/问剑山海-归灯.html').href
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const report = { results: [], network: [], errors: [] }
async function check(width, height, touch) {
  const page = await browser.newPage({ viewport: { width, height }, offline: true, hasTouch: touch })
  page.on('pageerror', err => report.errors.push(err.message))
  page.on('console', msg => {
    if (msg.type() === 'error') report.errors.push(msg.text())
  })
  page.on('request', req => {
    if (/^https?:/.test(req.url())) report.network.push(req.url())
  })
  const button = page.locator('#auto-hunt')
  const ledger = page.locator('#hunt-ledger')
  const snap = label => page.screenshot({ path: dir + '/' + width + '-' + label + '.jpg', quality: 90 })
  const key = name => page.keyboard.press(name)
  const click = selector => (touch ? page.locator(selector).tap() : page.locator(selector).click())
  const toggle = () => (touch ? button.tap() : key('u'))
  const tick = (ms = 0) =>
    page.evaluate(time => {
      window.advanceTime(time)
      return JSON.parse(window.render_game_to_text())
    }, ms)
  const stored = async () => parseProgress(await page.evaluate(() => localStorage.getItem('wenjian.guideng.v2')))
  try {
    if (!touch) await page.clock.install({ time: new Date(1800000000523) })
    await page.clock.setFixedTime(new Date(1800000000523))
    await page.goto(url)
    await page.waitForSelector('#start-btn')
    const start = async () => {
      await tick()
      await click('#start-btn')
      await page.waitForSelector('#app.playing')
      return tick()
    }
    const intro = await start()
    assert(intro.story.scene)
    await key('u')
    assert(!(await tick()).autoHunt.active)
    for (let i = 0; i < intro.story.scene.pages; i++) await click('#script [data-do=continue]')
    await tick(100)
    assert(await button.isVisible(), '自动挂机开关不可见')
    assert.equal(await button.getAttribute('aria-pressed'), 'false')
    assert.equal(await button.getAttribute('aria-keyshortcuts'), 'U')
    assert.match(await button.getAttribute('title'), /自动挂机 U/)
    await snap('off')
    if (touch && height > width) {
      assert(
        await page.evaluate(() => {
          const tools = document.querySelector('.sky-tools').getBoundingClientRect()
          return [...document.querySelectorAll('#landmarks .pin.main')].every(el => {
            const r = el.getBoundingClientRect()
            return r.right <= tools.left || r.bottom <= tools.top || r.top >= tools.bottom
          })
        }),
        '右侧工具遮挡初始人物名'
      )
    }
    await toggle()
    let s = await tick(350)
    assert(s.autoHunt.active && (await ledger.isVisible()))
    assert.equal(await button.getAttribute('aria-pressed'), 'true')
    assert.match(await button.getAttribute('title'), /停止挂机 U/)
    assert(
      await button.evaluate(el => {
        const r = el.getBoundingClientRect()
        return (
          r.x >= 0 &&
          r.right <= innerWidth &&
          r.bottom < innerHeight &&
          el.contains(document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2))
        )
      })
    )
    assert(
      await ledger.evaluate(
        el =>
          el.scrollWidth <= el.clientWidth + 1 &&
          el.getBoundingClientRect().right <= document.querySelector('#auto-hunt').getBoundingClientRect().left
      )
    )
    await tick(1150)
    await snap('action')
    assert(
      await button.evaluate(el => {
        const b = el.getBoundingClientRect()
        const message = document.querySelector('#message').getBoundingClientRect()
        return message.bottom <= b.top || message.top >= b.bottom || message.right <= b.left
      }),
      '挂机提示遮挡停止按钮'
    )
    await page.evaluate(() => window.dispatchEvent(new Event('blur')))
    assert.equal((await tick()).panel, '')
    await click('[data-do=pause]')
    const paused = await tick()
    assert.equal(paused.panel, 'pause')
    assert.equal((await tick(4500)).elapsed, paused.elapsed)
    await click('#screen .primary[data-do=close]')
    const duration = touch ? 27 : 86
    for (let i = 0; i < duration; i += 3) {
      s = await tick(3000)
      assert(s.autoHunt.active && !s.story.newSkill && !s.panel)
    }
    await snap('rewards')
    const a = s.autoHunt
    assert(a.kills >= (touch ? 36 : 160) && a.gear > 0 && a.xp && a.stones && a.levels)
    assert.equal((await stored()).kills, a.kills)
    assert.equal(s.story.step, 0)
    assert((await ledger.innerText()).includes(String(a.kills)))
    assert.equal(s.bag + s.items.filter(Boolean).length + s.drops.length, a.gear)
    await toggle()
    assert(!(await tick()).autoHunt.active && !(await ledger.isVisible()))
    assert(!(await tick()).story.guide)
    await toggle()
    if (touch) await click('#belt [data-do=cast-0]')
    else {
      await page.keyboard.down('d')
      await tick(120)
      await page.keyboard.up('d')
    }
    assert(!(await tick()).autoHunt.active)
    await toggle()
    assert((await tick(700)).autoHunt.active)
    const save = await stored()
    await page.reload()
    const again = await start()
    assert(!again.autoHunt.active)
    assert.equal(again.hero.level, save.level)
    assert.equal(again.bag, save.stash.length)
    assert.equal((await stored()).kills, save.kills)
    if (!touch) {
      // Simulate a throttled tab. With no foreground frames, the visibility
      // handler must run the same battle and persist pickups before returning.
      const hide = () =>
        page.evaluate(() => {
          window.resumeTime()
          Object.defineProperty(document, 'hidden', { configurable: true, value: true })
          document.dispatchEvent(new Event('visibilitychange'))
        })
      const show = () =>
        page.evaluate(() => {
          delete document.hidden
          document.dispatchEvent(new Event('visibilitychange'))
          window.advanceTime(0)
        })
      await toggle()
      await hide()
      await page.clock.fastForward(45000)
      const background = await stored()
      assert(background.kills > save.kills)
      await show()
      const returned = await tick()
      assert(!returned.panel && returned.autoHunt.active && returned.autoHunt.seconds >= 45)
      assert.equal(returned.autoHunt.kills, background.kills - save.kills)
      report.background = returned.autoHunt
      for (const failure of ['full', 'conflict']) {
        if (failure === 'conflict') {
          await page.reload()
          await start()
          await toggle()
        }
        await hide()
        const protectedData = await page.evaluate(failure => {
          const key = 'wenjian.guideng.v2'
          if (failure === 'full') {
            const write = Storage.prototype.setItem
            Storage.prototype.setItem = function (k, v) {
              if (k === key) throw new DOMException('no space', 'QuotaExceededError')
              return write.call(this, k, v)
            }
          } else {
            // Another tab's update can be observed before its storage event arrives.
            const data = JSON.parse(localStorage.getItem(key))
            data.stones++
            localStorage.setItem(key, JSON.stringify(data))
          }
          return localStorage.getItem(key)
        }, failure)
        await page.clock.fastForward(18000)
        await page.clock.fastForward(9000)
        await show()
        const protectedState = await tick()
        assert.equal(protectedState.panel, 'pause', '后台存档异常时应暂停 · ' + failure)
        assert(!protectedState.autoHunt.active)
        assert.match(await page.locator('#screen').innerText(), failure === 'full' ? /浏览器无法保存/ : /其他窗口/)
        assert.equal(await page.evaluate(() => localStorage.getItem('wenjian.guideng.v2')), protectedData)
        assert(await page.locator('#screen [data-do=export]').isVisible())
      }
    }
    report.results.push({ width, height, touch, ...a })
    console.log('PASS', width, a.kills, 'kills,', a.gear, 'drops')
  } catch (err) {
    await snap('fail').catch(() => {})
    throw err
  } finally {
    await page.close()
  }
}
try {
  for (const args of [
    [1366, 768, false],
    [390, 844, true],
    [320, 568, true],
    [568, 320, true],
    [844, 390, true],
  ]) {
    if (!process.env.HUNT_WIDTH || Number(process.env.HUNT_WIDTH) === args[0]) await check(...args)
  }
  assert(report.results.length)
  assert.deepEqual(report.network, [])
  assert.deepEqual(report.errors, [])
} finally {
  writeFileSync(dir + '/report.json', JSON.stringify(report, null, 2))
  await browser.close()
}
