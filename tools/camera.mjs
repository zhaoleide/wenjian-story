import assert from 'node:assert/strict'
import { mkdirSync } from 'node:fs'
import { pathToFileURL } from 'node:url'
import { chromium } from 'playwright'

const url = process.env.URL || pathToFileURL('dist/问剑山海-归灯.html').href
const dir = 'output/camera'
mkdirSync(dir, { recursive: true })
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const errors = []
const near = (a, b, eps = 0.001) => assert(Math.abs(a - b) < eps, a + ' ≠ ' + b)

async function check(touch) {
  const viewport = touch ? { width: 390, height: 844 } : { width: 1366, height: 812 }
  const context = await browser.newContext({ viewport, hasTouch: touch, offline: true })
  const p = await context.newPage()
  p.setDefaultTimeout(60000)
  p.on('pageerror', e => errors.push(e.message))
  p.on('console', e => {
    if (e.type() === 'error' || /GL_INVALID|WebGL:.*ERROR/i.test(e.text())) errors.push(e.text().slice(0, 290))
  })
  p.on('request', r => {
    if (/^https?:/.test(r.url())) errors.push(r.url().slice(0, 124))
  })
  const step = (ms = 16) =>
    p.evaluate(ms => {
      window.advanceTime(ms)
      return JSON.parse(window.render_game_to_text())
    }, ms)
  const action = name => p.locator('[data-do="' + name + '"]:visible').last()
  const click = async name => (touch ? action(name).tap() : action(name).click())
  const press = key => p.keyboard.press(key)
  const shot = name => p.screenshot({ path: dir + '/' + name + '.jpg', quality: 91 })
  const checkButtons = async selector => {
    const problems = await p.locator(selector + ' button:visible').evaluateAll(items =>
      items
        .filter(btn => {
          const { x, y, width, height } = btn.getBoundingClientRect()
          return (
            x < 0 ||
            y < 0 ||
            x + width > innerWidth + 1 ||
            y + height > innerHeight + 1 ||
            document.elementFromPoint(x + width / 2, y + height / 2)?.closest('button') !== btn
          )
        })
        .map(b => b.dataset.do)
    )
    assert.deepEqual(problems, [], selector + ' 按钮被遮挡或超出屏幕')
  }
  const begin = async () => {
    await p.waitForSelector('#start-btn')
    await step(0)
    await click('play')
    await p.waitForSelector('#app.playing')
    const start = await step(0)
    if (start.story.scene) for (let i = 0; i < start.story.scene.pages; i++) await click('continue')
    const ready = await step(540)
    assert.equal(ready.mode, 'ready')
    assert.equal(ready.appearance, 'jianxian')
    return ready
  }
  try {
    await p.goto(url)
    const base = await begin()
    assert.equal(base.camera.mode, 'follow')
    assert(base.camera.distance < 7.9)
    await shot('arrival-' + viewport.width)
    await checkButtons('#camera-tools')
    assert(await action('portrait').isVisible())
    if (!touch) {
      await press('t')
      const face = await step()
      assert.equal(face.camera.mode, 'portrait')
      assert(face.camera.fov < 26 && face.camera.distance < 3.2)
      assert(await action('full-body').isVisible())
      await checkButtons('#portrait-tools')
      assert(!(await action('camera').isVisible()))
      await shot('face')
      const drag = async () => {
        await p.mouse.move(794, 422)
        await p.mouse.down()
        await p.mouse.move(470, 403)
        await p.mouse.up()
      }
      await drag()
      const profile = await step()
      assert(Math.cos(profile.camera.yaw - face.camera.yaw) < 0.48)
      near(profile.hero.angle, face.hero.angle)
      assert.equal(profile.spells[0].cd, 0)
      await p.mouse.wheel(0, 401)
      await p.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))))
      const zoom = await step()
      assert(zoom.camera.distance > profile.camera.distance + 0.38)
      await click('full-body')
      const full = await step()
      assert(full.camera.distance > 5.78)
      near(full.camera.yaw, profile.camera.yaw)
      await shot('full-body')
      await click('recenter')
      near((await step()).camera.yaw, face.camera.yaw)
      await press('Escape')
      const back = await step()
      assert.equal(back.camera.mode, 'follow')
      near(back.camera.yaw, base.camera.yaw)
      near(back.camera.distance, base.camera.distance, 0.08)
      await drag()
      const turned = await step()
      assert(turned.camera.yaw > 1.12 && turned.spells[0].cd === 0)
      await p.keyboard.down('w')
      const walking = await step(368)
      await p.keyboard.up('w')
      assert(walking.hero.x < base.hero.x - 1.25 && walking.hero.move)
      // A held destination moves with the character across simulation steps
      // between frames, even when looking toward the edge of the map.
      await p.mouse.move(833, 407)
      await p.mouse.down({ button: 'right' })
      const right = await step(470)
      await p.mouse.up({ button: 'right' })
      assert(right.hero.z < walking.hero.z - 2.4)
      await press('o')
      assert.equal((await step()).camera.mode, 'wide')
      await p.reload()
      assert.equal((await begin()).camera.mode, 'wide')
      await click('camera')
      assert.equal((await step()).camera.mode, 'follow')
      await press('u')
      const hunt = await step(940)
      assert(hunt.autoHunt.active)
      await drag()
      const orbit = await step(220)
      assert(orbit.autoHunt.active && Math.cos(orbit.camera.yaw - hunt.camera.yaw) < 0.67)
      assert(!(await action('portrait').isVisible()))
      const later = await step(11000)
      assert(later.autoHunt.active && later.autoHunt.kills > 0)
      assert(later.camera.distance > 9.5)
      await shot('hunting')
      await p.mouse.click(696, 382)
      assert(!(await step()).autoHunt.active)
    } else {
      const device = await context.newCDPSession(p)
      const dispatch = (type, ...points) =>
        device.send('Input.dispatchTouchEvent', {
          type,
          touchPoints: points.map(([x, y], id) => ({ x, y, id: id + 3 })),
        })
      await click('portrait')
      await click('full-body')
      const full = await step()
      assert(full.camera.distance > 5.75)
      await checkButtons('#portrait-tools')
      await shot('phone-body')
      await dispatch('touchStart', [70, 398], [320, 398])
      await dispatch('touchMove', [157, 398], [228, 398])
      await dispatch('touchEnd')
      const sword = await step()
      assert(sword.camera.fov > 53 && sword.camera.distance > full.camera.distance)
      await shot('phone-sword')
      await click('full-body')
      const restored = await step()
      near(restored.camera.fov, full.camera.fov)
      near(restored.camera.distance, full.camera.distance, 0.04)
      await dispatch('touchStart', [164, 399], [236, 402])
      await dispatch('touchMove', [87, 403], [311, 407])
      await dispatch('touchEnd')
      const zoom = await step()
      assert(zoom.camera.distance < full.camera.distance - 1)
      await dispatch('touchStart', [305, 435])
      await dispatch('touchMove', [120, 452])
      await dispatch('touchEnd')
      const profile = await step()
      assert(Math.cos(profile.camera.yaw - zoom.camera.yaw) < 0.56 && profile.spells[0].cd === 0)
      await shot('phone-profile')
      await click('portrait')
      await step()
      await dispatch('touchStart', [276, 361])
      await dispatch('touchMove', [183, 354])
      await dispatch('touchEnd')
      const orbit = await step()
      assert(orbit.camera.yaw > 0.9 && orbit.spells[0].cd === 0)
      await dispatch('touchStart', [73, 531])
      await dispatch('touchMove', [73, 456])
      const moved = await step(395)
      await dispatch('touchEnd')
      assert(moved.hero.x < orbit.hero.x - 1)
      for (const [width, height] of [
        [320, 568],
        [667, 375],
        [844, 390],
      ]) {
        await p.setViewportSize({ width, height })
        await step(0)
        await shot('phone-' + width)
        await checkButtons('#camera-tools')
        await click('portrait')
        await click('full-body')
        await checkButtons('#portrait-tools')
        await shot('phone-' + width + '-body')
        await click('portrait')
      }
    }
    console.log('PASS', touch ? '触屏拖动、双指缩放、摇杆和横竖屏' : '键鼠转镜、近照、全身、方向、俯视记忆和挂机')
  } catch (error) {
    await shot('failure-' + viewport.width).catch(() => {})
    throw error
  } finally {
    await context.close()
  }
}
try {
  for (const touch of [true, false]) await check(touch)
  assert.deepEqual(errors, [])
} finally {
  await browser.close()
}
