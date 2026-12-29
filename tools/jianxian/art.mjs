// Prepare the authored textures and two in-game image sizes from the source paintings.
import { mkdirSync } from 'node:fs'
import sharp from 'sharp'

const dir = 'output/jianxian/'
mkdirSync(dir, { recursive: true })
const source = 'art/jianxian/'
await sharp(source + 'lumen.png')
  .resize(512)
  .webp({ quality: 92 })
  .toFile('assets/jianxian.webp')
await sharp(source + 'cover.png')
  .webp({ quality: 92 })
  .toFile('assets/river-jianxian.webp')
await sharp(source + 'ranges.png')
  .webp({ quality: 94, effort: 6 })
  .toFile('assets/ranges.webp')
// Both UV layouts use pixel coordinates on the 1254² source atlases.
for (const [input, target] of [
  ['lumen', 'face'],
  ['brocade', 'brocade'],
]) {
  const atlas = sharp(source + input + '.png')
  const { width, height } = await atlas.metadata()
  if (width !== 1254 || height !== 1254) throw Error(input + ' 贴图尺寸与 UV 不符')
  if (target === 'face')
    await atlas.jpeg({ mozjpeg: true, quality: 91, chromaSubsampling: '4:4:4' }).toFile(dir + target + '.jpg')
  else
    await atlas
      .resize(1024)
      .jpeg({ mozjpeg: true, quality: 88 })
      .toFile(dir + target + '.jpg')
}

// The combed locks and tapered, overlapping hair cards use the same brush.
// An interrupted ink highlight bends across each group of parallel strokes.
let seed = 711
const random = () => (seed = (Math.imul(1664525, seed) + 1013904223) >>> 0) / 4294967296
const w = 384,
  h = 512,
  image = Buffer.alloc(w * h * 4)
const strokes = Array.from({ length: 94 }, () => ({
  x: random(),
  bend: (random() - 0.5) * 0.068,
  width: 0.0019 + random() ** 2 * 0.023,
  shade: (random() ** 2 - 0.28) * 27,
  end: random() * 0.62 + 0.38,
}))
for (let y = 0; y < h; y++) {
  const v = y / h
  const centers = strokes.map(f => f.x + f.bend * Math.sin(v * Math.PI))
  for (let x = 0; x < w; x++) {
    const u = x / w,
      i = (y * w + x) * 4
    const s = u + 0.008 * Math.cos(v * 6 + u * 13) + 0.014 * Math.sin(v * 4 + u * 15)
    const body = Math.max(0, Math.sin(Math.PI * u))
    let ink = 0,
      alpha = 0
    for (const [n, f] of strokes.entries()) {
      const width = 1 - Math.abs(u - centers[n]) / f.width
      if (width > 0) {
        ink += f.shade * width
        alpha = Math.max(alpha, Math.min(1, width * 2.21) * Math.min(1, Math.max(0, (f.end - v) * 10)))
      }
    }
    const gleam = 0.35 + 0.022 * Math.sin(s * 8) + 0.008 * Math.sin(s * 32) + 0.011 * Math.sin(s * 83)
    const trail = Math.abs(v - gleam)
    const shine = Math.exp(-(((v - 0.32) / 0.094) ** 2)) * 10 + (trail < 0.026 + 0.013 * Math.cos(s * 72) ? 11 : 0)
    const streak = 3.6 * Math.cos(s * 32) + 3.4 * Math.sin(21 * s) - 4 * Math.sin(56 * s)
    const lit = body ** 0.72 * (11 + ink + streak + shine)
    const a = 12 + lit + 5 * body
    image[i] = Math.max(8, a + 1)
    image[i + 1] = Math.max(7, a * 0.987)
    image[i + 2] = Math.max(14, 1.23 * a + 6)
    image[i + 3] = Math.round(
      Math.max(alpha, 0.87 * Math.min(1, body * 3) * (1 - v ** 1.6)) * 255 * Math.min(1, body * 3.6)
    )
  }
}
await sharp(image, { raw: { width: w, height: h, channels: 4 } })
  .png({ palette: true, colours: 192, dither: 0 })
  .toFile(dir + 'fibres.png')
await sharp(image, { raw: { width: w, height: h, channels: 4 } })
  .removeAlpha()
  .jpeg({ quality: 92 })
  .toFile(dir + 'comb.jpg')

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
