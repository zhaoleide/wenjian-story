import { chromium } from 'playwright'
const url = process.env.URL || 'http://127.0.0.1:5327/'
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const [file = 'screen', w = 1440, h = 900, ...actions] = process.argv.slice(2)
const page = await browser.newPage({ viewport: { width: +w, height: +h } })
page.on('pageerror', e => console.error(e))
page.on('console', m => {
  if (m.type() === 'error' || m.type() === 'warning') console.log(m.text().slice(0, 400))
})
await page.goto(url)
await page.waitForSelector('#start-btn', { timeout: 8000 })
await page.waitForTimeout(250)
for (const a of actions) {
  if (a.startsWith('@')) await page.evaluate(t => window.advanceTime(+t), a.slice(1))
  else if (a.startsWith('#') || a.startsWith('[')) await page.click(a)
  else if (+a >= 10) await page.waitForTimeout(+a)
  else await page.keyboard.press(a)
}
await page.screenshot({ path: 'output/' + file + '.jpg', quality: 92 })
console.log((await page.evaluate(() => window.render_game_to_text())).slice(0, 600))
await browser.close()
