import { chromium } from 'playwright'
import { pathToFileURL } from 'node:url'
const views = process.argv.length > 2 ? process.argv.slice(2) : ['1440x810']
const browser = await chromium.launch({ channel: 'chrome', headless: true })
try {
  for (const dim of views) {
    const [width, height] = dim.split('x').map(Number),
      page = await browser.newPage({ viewport: { width, height }, hasTouch: width < 950 })
    page.on('pageerror', e => console.log('error', e.message.slice(0, 250)))
    page.on('console', m => m.type() === 'error' && console.log(m.text().slice(0, 240)))
    page.setDefaultTimeout(4600)
    await page.goto(process.env.URL || pathToFileURL('dist/问剑山海-归灯.html').href)
    await page.waitForSelector('#start-btn')
    const step = t =>
      page.evaluate(t => {
        advanceTime(t)
        return JSON.parse(render_game_to_text())
      }, t)
    const key = async (k, n = 1) => {
      while (n--) await page.keyboard.press(k)
    }
    const snap = async (n, t = 0) => {
      const st = await step(t)
      console.log(
        dim,
        n,
        st.mode,
        st.story?.step,
        st.story?.scene?.speaker,
        st.story?.instruction,
        st.story?.point,
        st.hero?.hp
      )
      await page.waitForTimeout(255)
      await page.screenshot({ path: 'output/' + dim + '-' + n + '.jpg', quality: 92 })
      return st
    }
    await snap('title')
    await key('h')
    await snap('help')
    await key('Escape')
    await page.locator('#start-btn').click()
    await page.waitForSelector('#app.playing')
    await snap('letter', 140)
    await key('e', 2)
    await snap('start', 180)
    await key('v')
    await snap('walk', 228)
    await step(1000)
    await key('e')
    await snap('talk', 410)
    await key('e')
    await snap('talk2', 200)
    await key('e', 3)
    await key('v')
    await step(1900)
    await key('e')
    await snap('clue', 350)
    await key('e', 3)
    await key('v')
    await snap('bridge', 950)
    await snap('enemy', 3000)
    if (process.env.BRIEF) {
      await page.close()
      continue
    }
    await page.keyboard.down('j')
    await snap('slay', 2200)
    await step(23000)
    await page.keyboard.up('j')
    await snap('post', 1000)
    await key('v')
    await step(5300)
    await key('e', 3)
    await snap('choice', 530)
    await key('1')
    await key('e')
    await snap('learn', 600)
    await key('k')
    await snap('study')
    await key('t')
    await snap('drill', 900)
    await key('Escape')
    await key('Escape')
    for (const [keyName, label] of [
      ['l', 'journal'],
      ['m', 'map'],
      ['b', 'bag'],
      ['p', 'pause'],
    ]) {
      await key(keyName)
      await snap(label)
      await key('Escape')
    }
    await page.close()
  }
} finally {
  await browser.close()
}
