import { dist, TAU, type Pos } from './common'
import { closestSite, reach, routeTo, type Site } from './route'
import type { Game } from './sim'
import { tile, icon } from './icons'

const regionType = ['集镇', '山径', '遗迹', '首领', '灯愿', '驿站', '旧事', '回音', '雷契', '试炼']
const text = [
  '人来人往的集镇，街巷里还能找故人闲聊。',
  '山中第一道关口。离开镇子后，桥边还有一条支路。',
  '此处四路相通，沿着石灯可以找到藏在一旁的宝匣。',
  '一境之主盘踞于此。主线完成后，可用试剑石再战。',
  '一盏灯，一桩未了的心愿。完成灯愿会留下故人的信物。',
  '十年前大雨封路，驿站最后送出了一封写给山下来客的信。',
  '寻访十年前的旧事。风中偶尔能听见急促的脚步声。',
  '高处有座旧钟台。这里离下一处山门只有一桥之遥。',
  '立下雷契，挑选一种祝福，再过桥挑战雷阵。',
  '雷云常年不散。击破雷阵，可取本境宝物，再战更高一重。',
]
const path = (s: Site, scale: number) =>
  Array.from({ length: 56 }, (_, j) => {
    const a = (j * TAU) / 56,
      dx = Math.sin(a),
      dz = Math.cos(a),
      r = reach(s, dx, dz) * scale
    return [(s.x + dx * r).toFixed(1), (s.z + dz * r).toFixed(1)].join(',')
  }).join(' ')

export function atlas(g: Game, id: number) {
  const j = g.journey,
    route = j.route,
    p = g.player,
    site = route.sites[id],
    active = closestSite(route, p)
  const marker = j.target,
    main = closestSite(route, marker).id
  const x = Math.min(...route.sites.map(s => s.x - s.rx)) - 8,
    y = -32
  const w = Math.max(...route.sites.map(s => s.x + s.rx)) - x + 8,
    h = route.sites[0].z + 22 - y
  const place = (v: Pos) => 'left:' + ((v.x - x) * 100) / w + '%;top:' + ((v.z - y) * 100) / h + '%'
  const points = (list: Pos[]) => list.map(pt => pt.x + ',' + pt.z).join(' ')
  const nodes = route.sites
    .map(s => {
      const pack = j.roaming.find(b => b.site === s.id)
      return `<button data-do="place-${s.id}" aria-label="${s.name}" class="map-pin ${pack ? 'wild' : ''} ${id === s.id ? 'picked' : ''} ${j.visited(s.id) ? 'known' : ''} ${main === s.id ? 'questing' : ''}" style="${place(s)}">
    <span>${icon(main === s.id ? 'target' : pack ? 'blade' : s.id === 4 ? 'star' : s.id === 9 ? 'blade' : j.visited(s.id) ? 'check' : 'gear', 16)}</span>${s.name}</button>`
    })
    .join('')
  const seen = j.visited(id),
    isHere = active.id === id && dist(site, p) < 7
  const target = j.escort && id === main ? marker : j.destination(id)
  const remote = !g.wild.home || g.wild.flying
  const way = remote ? [p, target] : [p, ...routeTo(route, p, target)]
  const length = way.slice(1).reduce((a, b, k) => a + dist(b, way[k]), 0)
  const action = j.ready && !j.escort && g.player.dash <= 0
  const hunt = j.roaming.find(m => m.site === id)
  const info =
    main === id
      ? j.instruction
      : hunt
        ? hunt.action + '，必得「' + hunt.reward + '」。本次回访最后一队必出天品。'
        : id >= 8
          ? g.save.level < 3
            ? '升到 3 级，在风雷台选雷契、闯雷阵。'
            : id === 8
              ? '雷契 · ' + j.tempest.pactName + '。向驿使借力，挑战守阵妖将。'
              : j.tempest.title + '，必得「' + j.tempest.reward + '」。'
          : id === 4 && j.s.wishes[j.i] === 2
            ? '已了灯愿 · ' + j.book.wish.title
            : id === 2 && g.chest.open
              ? '四方桥梁交汇，宝匣已开启。'
              : text[id]
  const cartography = `<svg viewBox="${x} ${y} ${w} ${h}" preserveAspectRatio="none" aria-hidden="true">
  <g fill="none" stroke="#bba778" stroke-width="2.5">${route.bridges.map(b => '<polyline points="' + points([b.from, b.to]) + '"/>').join('')}</g>
  ${route.sites
    .map(
      s => `<g stroke="${j.visited(s.id) ? '#74d7c8' : '#a69470'}" stroke-width=".41">
  <polygon fill="none" points="${path(s, 1.12)}" opacity=".43"/>
  <polygon fill="${j.visited(s.id) ? '#30645d' : '#283c40'}" points="${path(s, 1)}"/>
  <polygon fill="none" points="${path(s, 0.85)}" opacity=".45"/></g>`
    )
    .join('')}
  <polyline points="${remote ? '' : points(way)}" fill="none" stroke="#ffd078" stroke-dasharray="2 1" stroke-width=".94"/>
  </svg>`
  return `<div class="local-map loc${j.i}">
   <div class="chart" style="aspect-ratio:${w}/${h}">
     ${cartography}${nodes}
     ${remote ? '' : `<b class="my-pin ${dist(active, p) < 8 ? 'near' : ''}" style="${place(p)}" title="云行舟"></b>`}
     <i class="map-north">${tile(23)}<span>北</span></i>
   </div>
   <div class="atlas-key">
     <div class="atlas-land"><i class="landscape"></i><b>${site.name}</b><small>${hunt ? '游猎' : regionType[id]}</small></div>
     <p>${isHere ? '你在此地' : (seen ? '已到访' : '未到访') + (remote ? '　·　直线 ' : '　·　沿路 ') + Math.ceil(length) + ' 丈'}</p>
     <div class="site-intro">${info}</div>
     <div class="map-choices">
       <button class="primary" data-do="walk-${id}" ${action ? '' : 'disabled'}>${remote ? '御剑前往' : '纸鹤引路'}</button>
       <button class="minor" data-do="return-${id}" ${action && seen && !isHere ? '' : 'disabled'}>乘风返回</button>
     </div>
     <small>${!action ? '战斗、闪避或护送途中无法换路。' : !seen ? '到达此地后，可乘风直接返回。' : '点击图上地名可规划路线。'}</small>
     <div class="map-prize">${tile(24)}<span>踏遍十景　${j.discoveries} / 10<small>${j.discoveries < 10 ? '集齐本境十景，得天品装备' : '天品奖励已领取'}</small></span></div>
   </div>
  </div>
  <div class="map-footer"><span>${remote ? '正在九域游历' : '青点 · 你的位置'}　　金纹 · 目标${j.roaming.length ? '　　红剑 · 游猎' : ''}</span><button data-do="world" class="minor">九域舆图　G</button><button data-do="map" class="minor">山海图　M</button></div>`
}
