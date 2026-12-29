import { build } from 'esbuild'
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs'
const dir = 'tools/jianxian/viewer/'
const contents = p => readFileSync(dir + p, 'utf8')
const data = p => 'data:image/webp;base64,' + readFileSync('assets/' + p + '.webp').toString('base64')
const js = (
  await build({
    entryPoints: [dir + 'preview.ts'],
    bundle: true,
    format: 'iife',
    minify: true,
    write: false,
    legalComments: 'inline',
    target: 'es2020',
    loader: { '.glb': 'dataurl', '.webp': 'dataurl' },
  })
).outputFiles[0].text
const html = contents('index.html')
  .replace('__LOGO__', () => data('logo'))
  .replace('__STYLE__', () => contents('theme.css').replace('__LAKE__', () => data('ink-4')))
  .replace('__JS__', () => js.replaceAll('</script', '<\\/script'))
  .replace('</body>', () => '<!-- ' + readFileSync('node_modules/three/LICENSE', 'utf8') + ' -->\n</body>')
const dest = 'dist/heroine/index.html'
mkdirSync('dist/heroine', { recursive: true })
writeFileSync(dest, html)
console.log(dest, (Buffer.byteLength(html) / 1048576).toFixed(2) + ' MiB')
