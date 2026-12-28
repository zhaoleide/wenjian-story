import { chromium } from 'playwright'
import sharp from 'sharp'
import { mkdirSync } from 'node:fs'
mkdirSync('output/maps', { recursive: true })
const browser = await chromium.launch({ channel: 'chrome' })
const page = await browser.newPage({ viewport: { width: 960, height: 760 } })
for (let i = 0; i < 8; i++) {
  await page.goto('http://127.0.0.1:5327/tools/stage.html?step&z=1.27&id=' + i)
  await page.waitForFunction(() => !!window.cast)
  const png = Buffer.from(await page.locator('#game').evaluate(el => el.toDataURL().split(',')[1]), 'base64')
  await sharp(png)
    .resize(516, 408)
    .webp({ quality: 86 })
    .toFile('output/maps/map-' + i + '.webp')
}
await browser.close()
