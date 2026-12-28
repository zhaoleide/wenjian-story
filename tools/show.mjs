import { chromium } from 'playwright'
const browser = await chromium.launch({ channel: 'chrome', headless: true })
const page = await browser.newPage({ viewport: { width: 1280, height: 764 } })
page.on('pageerror', e => console.error(e))
page.on('console', m => {
  if (m.type() !== 'debug') console.log(m.text().slice(0, 500))
})
for (const item of process.argv.slice(2)) {
  const [id = 0, t = 150, region = 0] = item.split(',')
  await page.goto('http://127.0.0.1:5327/tools/stage.html?step&id=' + region)
  await page.waitForFunction(() => !!window.cast)
  await page.evaluate(
    ([id, t]) => {
      window.cast(+id)
      window.advanceTime(+t)
    },
    [id, t]
  )
  await page.screenshot({ path: 'output/fx-' + item + '.jpg', quality: 95 })
  console.log(item, (await page.evaluate(() => window.render_game_to_text())).slice(0, 85))
}
await browser.close()
