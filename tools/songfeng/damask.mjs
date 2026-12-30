// Original embroidery masks. Red is metallic thread, green silk, blue contrast.
// Panel coordinates are authored at a square metre and remapped by the tailor.
import { mkdir } from 'node:fs/promises'
import { resolve } from 'node:path'
import sharp from 'sharp'

const dest = resolve('output/songfeng/damask')
await mkdir(dest, { recursive: true })
const gold = '#ff0000',
  light = '#00ff00',
  dye = '#0000ff',
  dim = '#710000'
const draw = (d, p = gold, w = 3, fill = 'none') =>
  '<path d="' + d + '" fill="' + fill + '" stroke="' + p + '" stroke-width="' + w + '"/>'
const dot = (x, y, r, p = gold) => '<circle cx="' + x + '" cy="' + y + '" r="' + r + '" fill="' + p + '"/>'
const at = (p, x, y, r = 0, scale = 1) =>
  '<g transform="translate(' + x + ' ' + y + ') rotate(' + r + ') scale(' + scale + ')">' + p + '</g>'
const repeat = (n, f) => Array.from({ length: n }, (_, i) => f(i)).join('')
const around = (n, p, spin = 0) => repeat(n, i => at(p, 0, 0, (360 * i) / n + spin))
const twin = p => p + '<g transform="scale(-1 1)">' + p + '</g>'
function petal(length, width, shade) {
  return (
    '<g transform="scale(' +
    width / 15 +
    ' ' +
    length / 63 +
    ')">' +
    draw('M0 0 Q-31 -35 0 -63 Q31 -35 0 0 Z', gold, 2.7, shade) +
    draw('M0 -5 Q-6 -31 0 -52', gold, 2.2) +
    '</g>'
  )
}
const rose =
  around(8, petal(92, 33, dye)) +
  around(8, petal(72, 23, light), 22.5) +
  around(7, petal(44, 17, dye)) +
  around(12, dot(0, -19, 3.8, light)) +
  dot(0, 0, 11)
const plum =
  around(
    5,
    draw('M0 0 Q-43 -28 -14 -48 Q-8 -52 0 -44 Q11 -55 21 -45 Q39 -21 0 0', gold, 3, light) +
      draw('M0 -6 L3 -32 M-8 -23 L0 -10', dye, 2.8) +
      dot(3, -31, 3.3, gold)
  ) +
  around(8, dot(0, -11, 3.7, gold)) +
  dot(0, 0, 7, dye)
const snow =
  around(
    6,
    twin(draw('M0 0 V-88 L-17 -57 L0 -33 L-18 -12 M0 -68 L-9 -42 M0 -24 L-23 -38 M0 -72 L-16 -90', light, 3.7)) +
      dot(0, -91, 5.3) +
      draw('M0 -70 L6 -54 L0 -42 L-6 -54Z', gold, 2, gold)
  ) + dot(0, 0, 12)
const seal =
  around(
    4,
    draw('M0 -113 L23 -77 L9 -56 L46 -56 L46 -84 L77 -84 L77 -73 L58 -73 L58 -46 L-26 -46 L5 -76Z', gold, 3, dye) +
      draw('M-29 -59 L-49 -79 M-37 -53 L-56 -71', light, 4)
  ) +
  around(4, draw('M0 -42 L18 -21 L-1 -12 L13 -6 L5 1 L-19 -16 L-2 -24 L-9 -30Z', gold, 1, light)) +
  dot(0, 0, 6)
const moon =
  draw('M18 -96 A99 99 0 1 0 84 42 A83 83 0 1 1 18 -96', gold, 3, light) +
  around(4, draw('M0 0 Q-1 -13 3 -47 Q7 -16 15 -8Z', gold, 2, gold), 5) +
  dot(55, -54, 6)
const leaf = draw('M0 0 Q-25 -72 26 -140 Q10 -57 0 0Z', gold, 1.8, light) + draw('M0 -7 Q1 -76 21 -124', dye, 2)
const bamboo =
  draw('M-25 85 Q-68 -29 22 -144 M-47 -22 Q-15 -69 58 -43 M-32 40 Q15 -1 94 4', gold, 4) +
  at(leaf, -43, -28, -58, 0.88) +
  at(leaf, -44, -23, -24, 0.78) +
  at(leaf, -21, -40, 13, 0.71) +
  at(leaf, 12, -49, 47, 0.9) +
  at(leaf, 46, -46, 96, 0.83) +
  at(leaf, 24, 10, 76, 0.67) +
  at(leaf, 51, 5, 114, 0.55) +
  at(leaf, -30, 30, -126, 0.8) +
  at(leaf, -30, 25, -86, 0.7)
const cloud =
  draw(
    'M-86 11 C-45 4 -61 -38 -24 -35 C-8 -79 60 -63 49 -19 C81 -46 110 17 76 28 C46 39 45 7 64 7 Q76 6 70 17 M-114 39 C-77 35 -61 17 -20 22 C35 29 21 -23 0 -10 C-10 -4 -5 4 2 3 M-56 44 C-22 24 -9 56 38 31',
    gold,
    4.7
  ) + draw('M-74 19 Q-58 11 -55 -8 Q-48 -25 -15 -21 Q-2 -58 27 -37 C42 -30 34 5 30 13', light, 2.9)
const wave = repeat(4, i => draw('M-80 0 Q0 -' + (112 - i * 23) + ' 80 0', i == 2 ? gold : light, 3.84))
const stars = at(snow, 0, 0, 0, 0.32) + dot(47, 25, 3.5) + dot(-38, -10, 6, light) + dot(26, -54, 4, dye)
const rabbit =
  draw(
    'M41 -8 C22 -85 18 -113 2 -115 C-13 -115 -8 -85 -4 -69 C-43 -135 -65 -112 -45 -77 Q-31 -58 -21 -46 C-75 -46 -94 -3 -43 2 L-15 10 C-77 18 -78 69 -45 89 L59 89 Q94 64 84 28 Q78 1 41 -8Z',
    gold,
    4,
    light
  ) +
  draw(
    'M69 79 Q114 65 98 48 Q89 39 84 52 M-19 60 Q9 27 40 45 Q67 60 42 88 M-57 72 H-82 Q-102 90 -73 90 H-14',
    gold,
    4,
    dye
  ) +
  draw('M-33 -20 Q9 28 48 -12', dye, 6) +
  dot(-39, -25, 6, dye) +
  dot(4, 16, 11)
const festival =
  draw('M-51 -84 C-147 -42 -109 68 -52 80 L52 80 C109 68 147 -42 51 -84Z', gold, 5, dye) +
  repeat(5, i => draw('M' + (i - 2) * 19 + ' -83 q' + (i - 2) * 48 + ' 85 0 161', gold, 3)) +
  draw('M-53 -96 H53 V-80 H-53Z M-53 77 H53 V95 H-53Z', gold, 4, light) +
  draw('M-54 -96 L0 -126 L54 -96 M0 95 v39 m-9 -33 v28 m18 -28 v28', gold, 4) +
  at(rabbit, 0, 3, 0, 0.585)
const north =
  around(4, draw('M-17 -17 Q-9 -23 0 -115 Q9 -23 17 -17 Z', gold, 2, light)) +
  around(4, draw('M-13 -16 Q0 -92 13 -16 L0 -25Z', gold, 2, dye), 45) +
  around(8, dot(0, -79, 4), 22.5) +
  dot(0, 0, 20, gold) +
  dot(0, 0, 12, dye)
const galaxy =
  draw('M-443 -214 L-360 -193 L-283 -112 L-195 -84 L-165 0 L-79 8 L-68 -97 L-195 -84', gold, 3.8) +
  [
    [-443, -214],
    [-360, -193],
    [-283, -112],
    [-195, -84],
    [-165, 0],
    [-79, 8],
    [-68, -97],
  ]
    .map(([x, y], i) => at(north, x, y, i * 13, 0.32 + (i % 3) * 0.13))
    .join('')
// The sky gates repeat these emblems on all three layers of the robe.
const dawn =
  around(16, draw('M0 -63 Q-20 -89 0 -146 Q23 -89 0 -63Z', gold, 2.6, dye) + dot(0, -101, 4, light)) +
  around(12, draw('M0 -26 Q-24 -45 0 -79 Q25 -47 0 -26Z', light, 3), 11.25) +
  dot(0, 0, 27, gold) +
  dot(0, 0, 21, dye)
const plume =
  draw('M0 42 C-75 -32 -33 -92 26 -158 C77 -67 15 -8 0 42Z', gold, 3, dye) +
  draw('M-18 72 Q5 -12 20 -137', light, 5) +
  repeat(6, i => at(draw('M-29 -17 Q-15 -13 0 0 Q20 -17 30 -20', gold, 2.9), 3 * i, 15 - i * 22, 8, 1 - i * 0.057))
const whiteCrane =
  twin(at(plume, -25, 4, -52, 0.92) + at(plume, -28, 16, -95, 0.73)) + at(plume, 6, -10, 7, 0.74) + dot(0, 12, 9)
const spike = draw('M-12 -9 L21 -76 L-1 -82 L39 -156 L-24 -69 L-5 -62 L-41 -4Z', gold, 3.4, light)
const flash = around(5, spike) + at(seal, 0, 0, 0, 0.42)
const waterLotus =
  around(8, draw('M0 -28 C-42 -52 -35 -94 0 -146 C35 -94 42 -52 0 -28Z', gold, 3.2, light)) +
  around(8, draw('M0 -14 Q-29 -46 0 -93 Q29 -46 0 -14Z', gold, 3.5, dye), 22.5) +
  around(12, dot(0, -34, 5)) +
  at(rose, 0, 0, 0, 0.24)
const all = [bamboo, plum, snow, seal, rose, moon, festival, north, dawn, whiteCrane, flash, waterLotus]
for (let k = 0; k < all.length; k++) {
  let stamp = all[k],
    tiny = [leaf, plum, snow, seal, rose, stars, plum, north, dawn, plume, spike, waterLotus][k]
  let garden = ''
  if (k === 0 || k === 1 || k === 4) {
    let branch = draw(
      'M-483 63 C-413 -2 -274 15 -250 -88 Q-247 -148 -311 -154 C-363 -168 -399 -207 -299 -271 M-420 32 Q-364 -12 -395 -117 M-265 -47 Q-254 -104 -148 -172 M-249 -117 Q-216 -184 -247 -288',
      gold,
      k === 0 ? 7 : 4.8
    )
    branch += draw(
      'M-396 -47 Q-390 -104 -444 -160 M-252 -91 Q-236 -64 -209 -79 M-215 -115 Q-154 -127 -111 -246 M-344 -174 Q-333 -237 -399 -274',
      light,
      2.7
    )
    for (let [x, y, r, s] of [
      [-392, -57, -65, 0.41],
      [-318, -23, -136, 0.49],
      [-170, -155, -87, 0.54],
      [-249, -116, 5, 0.5],
      [-243, -232, 80, 0.48],
      [-343, -205, -63, 0.65],
      [-126, -207, 42, 0.42],
      [-208, -96, 123, 0.42],
    ]) {
      branch += at(leaf, x, y, r, s)
    }
    for (let [x, y, r, s] of [
      [-238, -103, 22, 0.84],
      [-395, -106, -39, 0.58],
      [-238, -252, 17, 0.43],
      [-132, -202, 30, 0.51],
      [-344, -170, -18, 0.42],
      [-419, -173, -16, 0.28],
    ]) {
      branch += at(stamp, x, y, r, s * (k === 0 ? 0.61 : k === 1 ? 1.19 : 0.83))
    }
    garden = twin(branch)
  } else if (k === 6) {
    garden = twin(
      draw('M-512 -269 Q-248 -144 0 -356', gold, 5) +
        draw('M-407 -229 V-174 M-214 -231 V-104 M-64 -312 V-232', gold, 3.6) +
        at(festival, -407, -108, 0, 0.53) +
        at(festival, -214, -18, 0, 0.688) +
        at(plum, -64, -221, 18, 0.39) +
        at(cloud, -356, 27, 0, 0.74) +
        at(rabbit, -123, -148, 0, 0.478)
    )
  } else if (k === 7) {
    garden = twin(
      galaxy + at(cloud, -371, -38, 0, 0.822) + at(north, -243, -248, 19, 0.441) + at(stars, -139, -269, 0, 0.711)
    )
    garden += repeat(4, j =>
      draw(
        'M-497 ' + (-35 - 10 * j) + ' Q-283 ' + (104 - 10 * j) + ' 0 ' + (37 - 10 * j) + ' T497 ' + (-60 + 8 * j),
        j % 2 === 1 ? gold : light,
        2.8
      )
    )
  } else if (k === 9) {
    garden = twin(
      repeat(5, i => at(plume, -410 + 64 * i, -146 + 27 * i, -28 - 8 * i, 1.213 - 0.117 * i)) +
        at(cloud, -279, -173, -17, 1.27) +
        at(snow, -164, -289, 19, 0.423)
    )
  } else if (k === 10) {
    garden = twin(
      repeat(5, i => at(spike, -473 + i * 73, -17 - i * 25, 23, 1.43 - 0.13 * i)) +
        at(flash, -321, -173, 20, 0.686) +
        at(flash, -159, -279, -8, 0.333)
    )
  } else if (k === 3) {
    garden = twin(
      repeat(3, j =>
        at(
          draw(
            'M-492 13 L-335 -62 L-359 -71 L-203 -151 L-264 -143 L-97 -327 L-183 -175 L-156 -194 L-202 -130 L-294 -78 L-280 -63 Z',
            gold,
            3,
            j === 1 ? light : dye
          ),
          -4,
          -j * 68,
          0,
          1 - j * 0.047
        )
      ) +
        at(seal, -355, -210, 45, 0.74) +
        at(seal, -148, -71, 45, 0.36)
    )
  } else {
    garden = twin(
      at(cloud, -354, -40, -8, 1.04) +
        at(cloud, -208, -138, -8, 1.1) +
        at(cloud, -376, -240, 13, 0.55) +
        at(stamp, -178, -24, 13, 0.52) +
        at(stamp, -353, -168, 0, 0.54) +
        at(stars, -164, -261)
    )
    if (k === 5 || k === 11) garden += repeat(6, i => at(wave, -427 + i * 169, 35, 0, 1.2))
  }
  let main = ''
  main += repeat(5, j =>
    repeat(4, i =>
      at(
        k === 0 ? leaf : tiny,
        112 + i * 239 + (j % 2) * 96,
        78 + j * 121,
        i * 84 + j * 52,
        (k === 1 ? 0.25 : 0.147) + 0.053 * Math.cos(j + i)
      )
    )
  )
  main += at(garden, 512, 857)
  main += at(stamp, 512, 734, k === 3 ? 45 : 0, k === 0 ? 0.675 : 0.946)
  main += at(cloud, 512, 884, 0, 0.628)
  main += draw('M20 940 H1004 M20 989 H1004', gold, 4.3) + draw('M20 930 H1004 M20 999 H1004', light, 2.3)
  main += repeat(24, i =>
    at(
      draw('M-20 0 L0 -15 L20 0 L0 15 Z', gold, 2.8, i % 2 ? dye : '#000000') +
        dot(0, 0, i % 2 ? 3.2 : 4.1, i % 2 ? gold : light),
      52 + i * 40,
      964
    )
  )
  let svg =
    '<svg width="1536" height="1536" viewBox="0 0 1024 1024" xmlns="http://www.w3.org/2000/svg">' +
    '<rect width="1024" height="1024" fill="black"/><g stroke-linecap="round" stroke-linejoin="round">' +
    main +
    '</g></svg>'
  await sharp(Buffer.from(svg))
    .resize(1024, 1024)
    .removeAlpha()
    .png({ palette: true, colours: 256 })
    .toFile(dest + '/Pattern' + k + '.png')
}
