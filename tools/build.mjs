import { build } from 'esbuild'
import { readFileSync as read, writeFileSync, mkdirSync } from 'node:fs'
const js = (
  await build({
    entryPoints: ['src/main.ts'],
    bundle: true,
    minify: true,
    format: 'iife',
    target: 'es2020',
    write: false,
    legalComments: 'inline',
    loader: { '.glb': 'dataurl', '.mp3': 'dataurl', '.webp': 'dataurl', '.woff2': 'dataurl' },
  })
).outputFiles[0].text
const html = read('index.html', 'utf8')
  .replace('<link rel="stylesheet" href="./style.css">', () => '<style>' + read('style.css', 'utf8') + '</style>')
  .replace(
    '<script type="module" src="./src/main.ts"></script>',
    () => '<script>' + js.replaceAll('</script', '<\\/script') + '</script>'
  )
  .replace('</body>', () => '<!-- ' + read('node_modules/three/LICENSE', 'utf8') + ' -->\n</body>')
mkdirSync('dist', { recursive: true })
writeFileSync('dist/问剑山海-归灯.html', html)
console.log('dist/问剑山海-归灯.html', (Buffer.byteLength(html) / 1048576).toFixed(2), 'MiB')
