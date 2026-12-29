import { chromium } from 'playwright'
import { strict as assert } from 'node:assert'
import { mkdirSync, readFileSync } from 'node:fs'

const file = process.argv[2] || 'preview/松风台-五境衣录.html'
const folder = 'output/songfeng/catalogue-test'
mkdirSync(folder, { recursive: true })
const errors = []
const browser = await chromium.launch(
  process.env.CHROMIUM
    ? { executablePath: process.env.CHROMIUM, headless: true }
    : { channel: 'chrome', headless: true }
)
try {
  const page = await browser.newPage({ offline: true, locale: 'zh-CN', viewport: { width: 1440, height: 900 } })
  page.on('pageerror', error => errors.push(error.message))
  page.on('request', req => {
    if (req.url().startsWith('http')) errors.push(req.url())
  })
  await page.setContent(readFileSync(file, 'utf8'), { timeout: 60000 })
  const pose = page.locator('#look')
  const decode = () => pose.evaluate(img => img.decode())
  const title = () => page.locator('#robe').innerText()
  const shot = async name => {
    await decode()
    await page.screenshot({ path: folder + '/' + name + '.png', fullPage: true })
    assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth))
  }
  assert.equal(await title(), '金乌临世')
  await shot('all')
  const watch = page.locator('#watch')
  const cinema = page.locator('#cinema')
  const video = page.locator('#clip')
  const chapters = page.locator('#chapters button')
  const movies = await watch.isVisible()
  if (process.argv.includes('--movies')) assert.ok(movies, 'missing embedded performances')
  const playing = async () => {
    await page.waitForFunction(() => {
      const v = document.getElementById('clip')
      return !v.paused && v.readyState >= 2 && v.currentTime > 0 && !v.error
    })
    const info = await video.evaluate(v => [v.duration, v.videoWidth, v.videoHeight, v.muted, v.loop])
    assert.ok(info[0] > 2.8 && info[0] < 2.9)
    assert.deepEqual(info.slice(1), [1024, 640, true, true])
  }
  if (movies) {
    await watch.click()
    await playing()
    assert.equal(await page.locator('#subtitle').innerText(), '化神 · 金乌临世')
    assert.equal(await chapters.count(), 4)
    const sources = new Set()
    for (const chapter of await chapters.all()) {
      await chapter.click()
      await playing()
      const clip = await video.evaluate(v => v.currentSrc.slice(6400, 7300))
      assert.ok(!sources.has(clip))
      sources.add(clip)
      assert.equal(await chapter.getAttribute('aria-pressed'), 'true')
      assert.ok((await page.locator('#subtitle').innerText()).startsWith(await chapter.innerText()))
    }
    await video.evaluate(v => {
      v.pause()
      v.currentTime = 1.1
    })
    await page.waitForFunction(() => !document.getElementById('clip').seeking)
    await cinema.screenshot({ path: folder + '/video.png' })
    await page.keyboard.press('Escape')
    await page.waitForFunction(() => !document.getElementById('clip').getAttribute('src'))
    assert.ok(await video.evaluate(v => v.paused))
    assert.equal(await title(), '金乌临世')
  }
  await page.locator('#compare').hover()
  await page.mouse.down()
  assert.equal(await title(), '青玉行舟')
  await page.mouse.up()
  assert.equal(await title(), '金乌临世')
  const gallery = page.locator('#gallery')
  const board = page.locator('#lineup img')
  const line = async name => {
    await board.evaluateAll(images => Promise.all(images.map(img => img.decode())))
    assert.equal(await board.count(), 5)
    assert.ok(await gallery.evaluate(el => el.scrollWidth <= el.clientWidth))
    await gallery.screenshot({ path: folder + '/' + name + '.png' })
  }
  await page.locator('#showall').click()
  await line('lineup')
  await page.locator('#flip').click()
  await page.selectOption('#scheme', '-1')
  await line('rear')
  assert.match(await board.first().getAttribute('alt'), /凡品.*背面/)
  assert.match(await board.last().getAttribute('alt'), /仙品.*背面/)
  await page.keyboard.press('Escape')
  assert.equal(await title(), '金乌临世')
  assert.ok(!(await gallery.isVisible()))
  await page.locator('#showall').click()
  await page.selectOption('#scheme', '3')
  await page.locator('#lineup button').nth(1).click()
  assert.match(await page.locator('#tone').innerText(), /筑基.*玄品.*正面/)
  for (const side of ['正面', '背面']) {
    for (const rank of await page.locator('#realms button').all()) {
      await rank.click()
      const name = await rank.locator('b').innerText()
      for (const set of await page.locator('#grades button').all()) {
        await set.click()
        await decode()
        const note = await page.locator('#tone').innerText()
        assert.ok([side, name, await set.innerText()].every(str => note.includes(str)))
      }
    }
    await page.locator('#swap').click()
  }
  await page.keyboard.press('ArrowLeft')
  await page.keyboard.press('ArrowDown')
  await page.keyboard.press('f')
  assert.match(await page.locator('#tone').innerText(), /元婴.*绝品.*背面/)
  await page.setViewportSize({ width: 1024, height: 768 })
  await shot('small')
  await page.setViewportSize({ width: 390, height: 844 })
  await page.locator('#look').click()
  await shot('phone')
  await page.locator('#next').click()
  assert.equal(await title(), '金乌临世')
  await page.setViewportSize({ width: 320, height: 590 })
  await shot('compact')
  if (movies) {
    await watch.click()
    await playing()
    assert.equal(await cinema.evaluate(el => el.clientWidth >= el.scrollWidth), true)
    await cinema.screenshot({ path: folder + '/clip-phone.png' })
    await page.locator('#leave').click()
    assert.ok(!(await cinema.isVisible()))
  }
  await page.locator('#showall').click()
  await line('narrow')
  assert.ok(
    await page.evaluate(() => {
      const top = id => document.getElementById(id).getBoundingClientRect().y
      return top('flip') === top('dismiss')
    })
  )
  await page.locator('#dismiss').click()
  assert.ok(!(await gallery.isVisible()))
  assert.deepEqual(errors, [])
  console.log(
    'CATALOGUE · 60 decoded poses, 4 sizes, lineup, keys, pointer comparison and zero external requests ·',
    movies ? '4 clips' : 'stills'
  )
} finally {
  await browser.close()
}
