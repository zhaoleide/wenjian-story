// Prepare the authored textures and two in-game image sizes from the source paintings.
import { mkdirSync } from 'node:fs'
import sharp from 'sharp'

const dir = 'output/jianxian/'
mkdirSync(dir, { recursive: true })
const source = 'art/jianxian/'
await sharp(source + 'portrait.png')
  .resize(512)
  .webp({ quality: 92 })
  .toFile('assets/jianxian.webp')
await sharp(source + 'cover.png')
  .webp({ quality: 92 })
  .toFile('assets/river-jianxian.webp')
// Face vertices in figure.py reference the portrait's original pixel landmarks.
await sharp(source + 'portrait.png')
  .extract({ left: 410, top: 310, width: 454, height: 534 })
  .jpeg({ quality: 96, chromaSubsampling: '4:4:4' })
  .toFile(dir + 'face.jpg')
await sharp('tools/jianxian/crane.svg')
  .png()
  .toFile(dir + 'crane.png')

// Keep the five scenes that show the protagonist in sync with the title.
// Exclude the boundary pixels between full-bleed panels in each source sheet.
for (const [name, targets] of [
  ['chapters', ['ink-2', 'ink-7']],
  ['epilogues', ['end-1', 'end-2', 'end-3']],
]) {
  const page = sharp(source + name + '.png')
  const { width, height } = await page.metadata()
  const h = Math.floor(height / targets.length)
  for (const [i, id] of targets.entries()) {
    await page
      .clone()
      .extract({ left: 3, top: i * h + 3, width: width - 6, height: h - 6 })
      .resize(name === 'chapters' ? 830 : 965, name === 'chapters' ? 464 : 533)
      .webp({ quality: 93, effort: 6 })
      .toFile('assets/' + id + '-jianxian.webp')
  }
}
