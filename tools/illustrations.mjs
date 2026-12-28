import sharp from 'sharp'
// The original sheets have flush edges. Ignore a three-pixel strip at each seam.
for (const [name, cols, rows, base, prefix] of [
  ['scrollA', 2, 2, 0, 'ink'],
  ['scrollB', 2, 2, 4, 'ink'],
  ['epilogues', 1, 3, 1, 'end'],
  ['five-realms',2,2,1,'beyond'],
]) {
  if(process.argv.includes('--realms') && prefix!=='beyond') continue
  const source = sharp('art/' + name + '.png')
  const { width, height } = await source.metadata()
  const w = Math.floor(width / cols),
    h = Math.floor(height / rows)
  for (let n = 0; n < rows * cols; n++) {
    const left = (n % cols) * w + 3,
      top = Math.floor(n / cols) * h + 3
    const out = 'assets/' + prefix + '-' + (base + n) + '.webp'
    const meta = await source
      .clone()
      .extract({ left, top, width: w - 6, height: h - 6 })
      .webp({ quality: 93, effort: 6 })
      .toFile(out)
    console.log(out, meta.width, meta.height)
  }
}
await sharp('art/realm-grounds.png').webp({quality:94,effort:6}).toFile('assets/realm-grounds.webp')
