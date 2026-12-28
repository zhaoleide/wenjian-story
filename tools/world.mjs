import { chromium } from 'playwright'
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const page = await browser.newPage({ viewport: { width: 1344, height: 800 } })
page.on('pageerror', e => console.error(e))
page.on('console', m => {
  if (m.type() !== 'debug') console.log(m.text().slice(0, 420))
})
for (const item of process.argv.slice(2)) {
  const [id, z, face] = item.split(',')
  await page.goto('http://127.0.0.1:5327/tools/stage.html?id=' + id + '&z=' + (z || 1) + '&face=' + (face || 0.55))
  await page.waitForFunction(() => !!window.render_game_to_text)
  await page.waitForTimeout(670)
  await page.screenshot({ path: 'output/stage-' + item + '.jpg', quality: 94 })
  console.log(await page.evaluate(() => window.render_game_to_text()))
}
await browser.close()
