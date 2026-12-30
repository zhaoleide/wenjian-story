// A three-channel embroidery mask for each ascension robe. UVs run from
// the front edge around the sleeve and skirt to the back of each panel.
import { mkdir } from 'node:fs/promises'
import { resolve } from 'node:path'
import sharp from 'sharp'

const dest = resolve('output/songfeng/damask')
await mkdir(dest, { recursive: true })
const T = '#ff0000',
  J = '#00ff00',
  C = '#0000ff',
  S = '#840000',
  B = '#000000'
const path = (p, w = 3, t = T, fill = 'none') =>
  '<path d="' + p + '" stroke="' + t + '" stroke-width="' + w + '" fill="' + fill + '"/>'
const place = (p, x, y, a = 0, s = 1) =>
  '<g transform="translate(' + x + ',' + y + ') rotate(' + a + ') scale(' + s + ')">' + p + '</g>'
const dots = (x, y, r, c = T) => '<circle cx="' + x + '" cy="' + y + '" r="' + r + '" fill="' + c + '"/>'
const rim = (r, w, c) => '<circle r="' + r + '" fill="none" stroke="' + c + '" stroke-width="' + w + '"/>'
const loop = (n, fn) => Array.from({ length: n }, (_, i) => fn(i)).join('')
const mirror = p => p + '<g transform="scale(-1,1)">' + p + '</g>'
const rosette = (n, p) => loop(n, i => place(p, 0, 0, (360 * i) / n))
const almond = path('M0 0 Q-18 -19 0 -51 Q19 -18 0 0Z', 2.7, T, C) + path('M0 -6 V-33', 2, J)
const bloom = rosette(6, almond) + dots(0, 0, 14, T) + dots(0, 0, 9, J)
const tide =
  path(
    'M-98 9 Q-45 -28 -6 5 C17 22 48 7 31 -16 C17 -34 -8 -13 8 -5 Q17 -1 16 -12 M-82 17 Q-54 -5 -21 9 C5 26 35 39 62 11 Q80 -6 98 0',
    3.7
  ) + path('M-73 -14 Q-46 -27 -24 -18 M-29 21 Q-5 38 16 39 M44 -12 Q47 5 60 2', 3.2, J)
const feather =
  path('M0 0 C-16 -33 17 -70 51 -88 C41 -27 33 -8 0 0Z', 3, T, C) +
  path('M-7 22 Q2 -34 40 -72 M12 -32 L30 -40 M20 -43 L35 -56', 2.4, J)
const fire =
  path('M0 8 C-54 -36 15 -56 -7 -111 C53 -62 14 -44 34 -14 Q7 -25 14 -55 Q-4 -35 0 8Z', 3.7, T, C) +
  path('M-25 -21 Q-49 -46 -16 -65 M12 -113 Q41 -100 34 -62', 3.6, J)
const crane =
  path('M-46 31 Q-8 -4 21 -1 C68 4 31 -81 67 -65 L92 -58 L67 -56 C55 -56 75 -9 49 7 Q22 35 -46 31Z', 3, T, J) +
  place(
    loop(8, j => place(feather, 13, 7, -132 + j * 11, 1.13 - 0.064 * j)),
    0,
    0
  ) +
  path('M-18 25 L-64 62 M-24 19 L-89 47', 3, T) +
  dots(66, -61, 3, C)
const star =
  path('M0 -82 L13 -16 L67 0 L12 17 L0 77 L-13 16 L-69 0 L-12 -13 Z', 3, T, C) +
  path('M0 -51 L5 -6 L33 0 L4 6 L0 45 L-5 6 L-32 0 L-6 -7Z', 2, J, J)
const bolt = path(
  'M-2 -104 L-31 -39 L-10 -43 L-27 -3 L-10 -8 L-30 38 L16 -19 L-3 -15 L24 -59 L-4 -51 L12 -94Z',
  3,
  T,
  J
)
const swirl =
  path(
    'M-1 -18 C-161 -58 -189 -226 -305 -176 C-368 -149 -328 -62 -284 -102 C-253 -134 -291 -155 -303 -136 Q-308 -113 -286 -124 M-124 -126 Q-239 -252 -381 -210',
    4,
    T
  ) + path('M-22 -43 Q-155 -218 -295 -201 M-331 -84 Q-270 -44 -242 -123', 2.7, J)
const arc = path('M-434 41 Q-313 8 -254 -69 C-197 -147 -115 2 0 -75 M-424 61 Q-293 38 -229 -59 Q-110 47 0 -38', 4, T)
for (let i = 0; i < 4; i++) {
  const main = [bloom, fire, crane, star][i],
    flourish = [tide, fire, feather, bolt][i]
  let svg = mirror(
    arc + swirl + loop(4, j => place(flourish, -124 - 72 * j, -43 - 17 * j, 12 - 9 * j, 0.61 - 0.07 * j))
  )
  if (i === 0) svg += mirror(place(tide, -264, -3, 0, 1.3) + place(feather, -125, 5, 24, 0.812))
  if (i === 1) svg += rosette(10, place(fire, 0, -76, 17, 0.937))
  if (i === 2) svg += mirror(place(crane, -181, -210, -11, 1.21))
  if (i === 3) svg += rosette(8, place(bolt, 0, -77, 20, 0.91)) + rim(176, 2, S)
  svg +=
    rim(109, 3, T) +
    rim(99, 1.86, J) +
    loop(24, j => place(dots(0, -119, j % 2 ? 3 : 5, j % 2 ? J : T), 0, 0, j * 15))
  svg += place(main, 0, 0, 0, [1.66, 1.24, 0.869, 1.127][i])
  let pattern = place(svg, 512, 758)
  pattern += loop(4, j =>
    loop(5, m =>
      place(
        (j + m) % 2 ? main : flourish,
        118 + 185 * m + 42 * (j % 2),
        94 + 132 * j,
        -21 + 11 * j,
        0.276 + 0.073 * Math.cos(j + 3 * m)
      )
    )
  )
  pattern += path('M32 933 H992 M32 999 H992 M18 39 V998 M1006 39 V998', 5, T)
  pattern += path('M32 925 H992 M32 1007 H992 M30 44 V909 M994 44 V909', 2.7, J)
  pattern += loop(16, j => place([tide, fire, bloom, star][i], 60 + j * 60, 967, 0, [0.279, 0.25, 0.536, 0.383][i]))
  pattern += loop(16, j => place(dots(0, 0, 4, T) + dots(0, 0, 2, B), 88 + j * 60, 966))
  const source =
    '<svg width="1536" height="1536" viewBox="0 0 1024 1024" xmlns="http://www.w3.org/2000/svg"><rect width="1024" height="1024" fill="black"/><g stroke-linejoin="round" stroke-linecap="round">' +
    pattern +
    '</g></svg>'
  await sharp(Buffer.from(source))
    .resize(1024, 1024)
    .removeAlpha()
    .png({ palette: true, colours: 256 })
    .toFile(dest + '/Beyond' + (i + 5) + '.png')
}

// The stance page and the four small combat cooldowns share an icon atlas.
// Work at triple size so the fine outlines remain distinct on a Mac display.
const palettes = [
  ['#030b1e', '#075e7d', '#13f4df', '#baffff'],
  ['#190720', '#a60c37', '#ff5b23', '#fff0a6'],
  ['#070e27', '#803e0f', '#ffbf4e', '#fffae6'],
  ['#070829', '#3b1495', '#cd6bff', '#98e6ff'],
]
function portrait(i) {
  const [ink, shade, light, pale] = palettes[i]
  const silk = 'url(#silk)'
  const ivory = '#ffffec'
  const spark = path('M0 -20L3 -3L16 0L3 3L0 20L-3 3L-16 0L-3 -3Z', 1, ivory, ivory)
  const sky =
    '<defs><radialGradient id="sky" cx="50%" cy="45%" r="58%"><stop stop-color="' +
    light +
    '"/><stop stop-color="' +
    shade +
    '" offset=".29"/><stop stop-color="' +
    ink +
    '" offset=".73"/><stop stop-color="' +
    shade +
    '" offset=".88"/><stop stop-color="' +
    ink +
    '" offset="1"/></radialGradient><linearGradient id="silk" x1=".16" y1="0" x2=".74" y2="1"><stop stop-color="' +
    ivory +
    '"/><stop stop-color="' +
    pale +
    '" offset=".32"/><stop stop-color="' +
    light +
    '" offset=".65"/><stop stop-color="' +
    shade +
    '" offset=".95"/></linearGradient><filter id="light" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="5.81"/></filter></defs>'
  const sword =
    path(
      'M0 -107L8 -77L6 38L18 34L27 25L22 44L6 52L2 82L-4 81L-7 52L-24 44L-28 25L-18 34L-6 38L-8 -77Z',
      3.8,
      ivory,
      silk
    ) +
    path('M0 -80L0 34L7 41L0 49L-7 41L0 34', 2, shade) +
    dots(0, 73, 5, pale)
  const fan = loop(7, n =>
    place(
      path('M-5 14Q-9 -18 -27 -72Q-4 -69 18 -5L9 0Z', 2.7, pale, silk) + path('M-18 -60L11 1', 1.8, ivory),
      -9,
      0,
      -69 + 16 * n,
      1.1 - 0.05 * n
    )
  )
  const wave = path('M-116 14Q-43 99 100 -11Q55 69 -104 96Q-72 81 -53 73Q-101 62 -116 14Z', 2, light, silk)
  const art = [
    place(wave, 0, 11, 4) +
      place(sword, 20, -2, 37, 1.09) +
      place(sword, -23, 0, -37, 0.96) +
      path('M-103 -44Q-62 76 88 59 M-94 -62Q-52 63 91 44', 2, pale),
    loop(7, n =>
      place(
        path('M0 14Q-28 -27 -4 -87Q6 -55 14 -44Q23 -15 0 14Z', 2.2, pale, silk) +
          path('M-4 -61Q-7 -26 1 -11', 2.4, light),
        0,
        31,
        (n - 3) * 24,
        1.34 - 0.088 * Math.abs(n - 3)
      )
    ) +
      mirror(path('M0 54Q-70 82 -109 22Q-69 41 -38 27L0 37Z', 2.8, pale, silk)) +
      place(spark, 0, 9, 0, 1.87) +
      path('M-62 67Q-2 92 62 66', 4.6, pale),
    place(wave, 0, 26, 0, 0.87) +
      place(fan, -12, 9, -5, 1.193) +
      path(
        'M-79 47Q-37 0 24 -6C55 -12 20 -56 43 -62L72 -64L99 -53L62 -51C49 -46 77 2 39 22Q19 45 -79 47Z',
        3,
        pale,
        silk
      ) +
      path('M-28 41L-61 78M-33 41L-89 58M15 5Q-20 38 -56 39', 3.7, ivory) +
      dots(58, -58, 4, ink) +
      path('M36 -61Q41 -77 65 -66Z', 2.1, '#fd5a38', '#f44934'),
    loop(3, n =>
      place(
        path('M24 -82L-28 -4L-3 -9L-43 64L36 -23L7 -15Z', 2.3, ivory, silk),
        (n - 1) * 49,
        n == 1 ? 10 : 15,
        n == 1 ? 1 : (n - 1) * 15,
        n == 1 ? 1.4 : 0.89
      )
    ) +
      path('M-92 73L-52 13L-77 21L-59 -14L-73 -22L-51 -63 M91 -58L61 -2L82 -19L50 25L65 26L27 73', 2.4, pale) +
      place(spark, 17, 3, 0, 1.26) +
      place(spark, -41, 51, 0, 1.06),
  ][i]
  const ring =
    rosette(24, path('M0 -98V-112L2 -109L0 -95Z', 1.1, light, light)) + rim(108, 1.59, light) + rim(91, 1.4, pale)
  const motes = loop(50, n => place(dots(0, -47 - ((n * 7 + 21) % 63), 0.7 + (n % 5) * 0.29, pale), 0, 0, n * 137.5))
  const flashes = place(spark, -62, -55, 17, 0.75) + place(spark, 61, 53, 13, 0.74) + place(spark, 84, -30, 0, 0.49)
  return Buffer.from(
    '<svg xmlns="http://www.w3.org/2000/svg" width="768" height="768" viewBox="-128 -128 256 256" stroke-linejoin="round" stroke-linecap="round">' +
      sky +
      '<rect x="-128" y="-128" width="256" height="256" fill="url(#sky)"/><g opacity=".45">' +
      ring +
      '</g>' +
      motes +
      '<g filter="url(#light)">' +
      art +
      flashes +
      '</g>' +
      art +
      flashes +
      '</svg>'
  )
}
const arts = []
for (let i = 0; i < 4; i++) {
  const input = await sharp(portrait(i)).resize(256).png().toBuffer()
  arts.push({ input, left: (i % 2) * 256, top: Math.floor(i / 2) * 256 })
}
await sharp({ create: { width: 512, height: 512, channels: 3, background: '#10171e' } })
  .composite(arts)
  .png()
  .toFile(dest + '/Lineage.png')
