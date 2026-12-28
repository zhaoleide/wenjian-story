import { $, dist, type Pos } from './common'
import { lands, biome, coast, district, places, placeGroup, span, siteKinds, waystone, type Place } from './land'
import { fieldLevel } from './wild'
import { groupAt, type Habitat } from './habitats'
import { gateName, huntLevel, recommend, suggested } from './hunt'
import { basemap, sector } from './relief'
import { sets, slotNames } from './data'
import { icon } from './icons'
import type { Game } from './sim'

const images = { town: 'town', beacon: 'beacon', den: 'blade', lord: 'crown', cache: 'chest' }
const byIcon = ['town', 'beacon', 'den', 'lord', 'cache'] as const
const summary = [
  '枫叶随水过镇。东边的赤狐窟，常有狐妖结群出没。',
  '顺着溪流听竹声。丝网与毒池间，藏着一条通向雪岭的路。',
  '雪狼远远就能嗅出人气。逆着风走，便能看见冰川巨灵的石像。',
  '黄沙下埋着旧炉的余烬。火蝠从天而降，蛇妖盘守着水源。',
  '浮灯夜里引路。不要久留在渡魂使的箭雨中。',
  '花落时，赤翼会遮住半边天。蛛群伏在樱林深处。',
  '飞剑的啸声遍布山道。废弃剑冢里，守剑的残魂仍未散去。',
  '向北御剑，便是云蛟盘踞的仙山。这里的天兵会在山门外巡逻。',
  '雷狼踏电而行。西南的妖寨与紫霄雷龙，守着震泽雷法套装。',
]
function button(id: string, name: string, disabled = false, main = false) {
  return `<button class="${main ? 'primary' : 'minor'}" data-do="${id}" ${disabled ? 'disabled' : ''}>${name}</button>`
}
export class Chart {
  area = -1
  selected?: Place
  custom?: Pos
  patrol?: Habitat
  private get label() {
    return this.selected?.name ?? (this.patrol && gateName(this.patrol))
  }
  reset() {
    this.area = -1
    this.selected = undefined
    this.custom = undefined
    this.patrol = undefined
  }
  private select(s: Place) {
    this.area = s.zone
    this.selected = s
    this.custom = undefined
    this.patrol = undefined
  }
  handle(g: Game, action: string, render: () => void, close: () => void) {
    const [verb, id] = action.split('-'),
      w = g.wild
    if (action === 'overview') this.reset()
    else if (action === 'recommend') {
      const h = recommend(g, this.patrol ?? (this.selected && groupAt(this.selected)))
      if (!h) return true
      if (h.site) this.select(h.site)
      else {
        this.reset()
        this.area = h.zone
        this.patrol = h
        this.custom = { x: h.x, z: h.z }
      }
    } else if (verb === 'province' && lands[+id]) {
      this.reset()
      this.area = +id
    } else if (verb === 'spot' && places[+id]) this.select(places[+id])
    else if (verb === 'find' && byIcon.includes(id as (typeof byIcon)[number])) {
      const i = this.area < 0 ? w.region : this.area
      const options = placeGroup[i].filter(s => s.kind === id)
      options.sort(
        (a, b) => Number(!!w.visits[a.id]) - Number(!!w.visits[b.id]) || dist(w.position, a) - dist(w.position, b)
      )
      this.select(options[((this.selected ? options.indexOf(this.selected) : -1) + 1) % options.length])
    } else if (action === 'pin') {
      const point = this.selected ?? this.custom
      if (point && w.mark(point, this.label ?? '自定落点')) close()
      return true
    } else if (action === 'soar') {
      const point = this.selected ?? this.custom
      if (point && w.headFor(point, this.label ?? '标记处')) close()
      return true
    } else if (action === 'warp') {
      if (this.selected && w.warp(this.selected)) close()
      return true
    } else return false
    render()
    return true
  }
  draw(g: Game, render: () => void) {
    const board = $<HTMLButtonElement>('wild-board')
    const tile = basemap(this.area)
    board.replaceChildren(tile)
    board.onclick = e => {
      const rect = board.getBoundingClientRect(),
        s = sector(this.area)
      const x = s.x + s.width * (e.detail ? (e.clientX - rect.left) / rect.width : 0.5)
      const z = s.z + s.width * (e.detail ? (e.clientY - rect.top) / rect.height : 0.5)
      const pt = { x, z }
      coast(pt, 1.6)
      this.selected = undefined
      this.patrol = undefined
      this.custom = pt
      this.area = district(pt.x, pt.z)
      const closest = placeGroup[this.area].find(a => dist(a, pt) < 6)
      if (closest) this.select(closest)
      render()
    }
    const here = $('here-now')
    if (here) here.title = '云行舟 · ' + lands[g.wild.region].name
  }
  html(g: Game) {
    const w = g.wild,
      where = w.position,
      i = this.area,
      wide = i < 0
    const s = this.selected,
      p = s ?? this.custom
    const zone = wide ? w.region : this.custom ? biome(this.custom.x, this.custom.z) : i,
      l = lands[zone]
    const layer = sector(i)
    const pct = (p: Pos) =>
      `left:${((p.x - layer.x) * 100) / layer.width}%;top:${((p.z - layer.z) * 100) / layer.width}%`
    const here = wide || district(where.x, where.z) === i
    // Clamp only the two free markers. They can land right on the cut between charts.
    const keepVisible = (p: Pos) => {
      const coordinate = (d: number) => `clamp(10px,${(d * 100) / layer.width}%,100% - 10px)`
      return `left:${coordinate(p.x - layer.x)};top:${coordinate(p.z - layer.z)}`
    }
    const mark = this.custom ?? (w.pin && (wide || district(w.pin.x, w.pin.z) === i) ? w.pin : undefined)
    const pin = (m: Place) => {
      const lit = w.visits[m.id],
        pick = this.selected === m
      const found = lit && m.kind === 'cache'
      return `<button style="${pct(m)}" aria-label="${m.name} · ${siteKinds[m.kind]}" title="${m.name}" data-do="spot-${m.id}" class="roam-pin ${m.kind} ${pick ? 'active' : ''} ${lit ? 'lit' : ''}">
      ${icon(found ? 'check' : images[m.kind], 20)}${lit && !found && !waystone(m) ? '<i></i>' : ''}</button>`
    }
    const provinces = lands
      .map(
        (
          a,
          id
        ) => `<button style="${pct({ x: a.x * span, z: a.z * span - 48 })}" data-do="province-${id}" class="kingdom ${w.region === id ? 'current' : ''}">
      <b>${a.name}</b><small>${fieldLevel(g, id)} 级</small></button>`
      )
      .join('')
    const info = `<div class="ink-map ${wide ? 'whole' : ''}">
       <button id="wild-board" aria-label="在地图空白处标记落点"></button>
       ${wide ? provinces : placeGroup[i].map(pin).join('')}
       ${here ? `<span id="here-now" style="${keepVisible(where)}"><i style="transform:rotate(${-g.player.a}rad)"></i></span>` : ''}
       ${mark ? `<span class="own-mark" style="${keepVisible(mark)}">${icon('target', 31)}</span>` : ''}
       <span class="north-seal">北</span><span class="ruler">${wide ? '240' : '80'} 丈</span>
     </div>`
    const group = placeGroup[wide ? zone : i]
    const legend = byIcon
      .map(kind => {
        const options = group.filter(m => m.kind === kind)
        return `<button class="symbol ${kind} ${s?.kind === kind ? 'chosen' : ''}" data-do="find-${kind}">
        ${icon(images[kind], 18)} <span>${siteKinds[kind]}</span>
        <small>${options.filter(m => w.visits[m.id]).length}/${options.length}</small></button>`
      })
      .join('')
    const hunt = this.patrol ?? (s && groupAt(s))
    const level = huntLevel(zone, g.save.cycle, hunt)
    const rating = suggested(level, hunt?.site)
    const power = g.stat.power
    const risk = (level > g.save.level || rating > power) && (!s || !waystone(s))
    const title = this.label ?? (p ? '自定落点' : l.name)
    let note = summary[zone]
    let tag = wide ? '所在地域' : '自由探索'
    const known = s && w.visits[s.id]
    if (s) {
      tag = siteKinds[s.kind]
      if (waystone(s))
        note = known
          ? '已点亮。可从九域任何地方传送至此，补满气血、灵力和丹药。'
          : '御剑抵达，落地后自动点亮。激活后可在此休整、传送与重生。'
      if (s.kind === 'cache')
        note = known
          ? '秘藏已收取。点击下方秘藏图标，可查看下一处。'
          : '靠近后获得灵石、修为和「' + sets[l.set].name + '」套装部件。'
      if (s.kind === 'den' || s.kind === 'lord') {
        const boss = s.kind === 'lord'
        note =
          (boss ? '妖王率两名近卫镇守，击败妖王必掉天品' : '清完全寨，必掉地品以上') +
          '「' +
          sets[l.set].name +
          '」' +
          (boss ? '装备。' : slotNames[s.slot] + '。')
      }
    } else if (this.patrol) {
      tag = '门外妖群'
      note = '清退整群可得额外修为，优先掉落缺少部位的装备。'
    } else if (p) {
      tag = l.name
      note = '设路标后可自己走。御剑前往会自动飞行，途中移动可接手操控。'
    }
    if (hunt) {
      const n = w.living(hunt),
        cd = w.remaining(hunt)
      if (cd > 0 && w.cleared(hunt)) tag += ' · ' + Math.ceil(cd) + ' 秒后刷新'
      else if (n) tag += (n < hunt.size ? ' · 剩 ' : ' · ') + n + ' 只'
    }
    const next = recommend(g, hunt)
    const alternative = next && next !== hunt
    const advice = button('recommend', hunt ? '换一处' : '推荐历练', !alternative, !p)
    const strength =
      !s || hunt
        ? `<div class="hunt-rating ${risk ? 'risk' : ''}">
    <span>战力 <b>${power}</b></span><i><em style="width:${Math.min(100, (power / rating) * 100)}%"></em></i>
    <span>${hunt ? '建议' : '本域起步'} <b>${rating}</b></span></div>`
        : ''
    const near = !!p && dist(where, p) < 1.7
    const limit = w.combat ? '拉开距离脱战后可御剑' : !w.canRide ? '战斗或护送结束后可出发' : ''
    const desc = p ? Math.ceil(dist(where, p)) + ' 丈' : sets[l.set].name + '套装'
    const action = p
      ? button('soar', near ? '已抵达' : '御剑前往', !w.canRide || near, true) +
        button('pin', '设路标', g.mode !== 'ready' || !!g.journey.escort || dist(where, p) < 2.35) +
        (s && waystone(s) && known ? button('warp', '立即传送', !w.canRide) : alternative ? advice : '')
      : advice +
        (wide
          ? button('province-' + zone, '查看本域') + button('find-den', '就近寻妖')
          : button('find-den', '就近寻妖') + button('find-lord', '寻找妖王'))
    return `<div class="roam-layout">${info}
    <aside class="roam-info">
      <div class="roam-actions">${button('overview', '九域全图', wide)}${button('province-' + district(where.x, where.z), '我的位置')}${button('local', '本章十景')}</div>
      <div class="region-ink loc${Math.min(7, zone)} ${zone === 8 ? 'lightning' : ''}"><i class="landscape"></i><div>
        <small>${tag}</small><strong>${title}</strong><p><b class="${risk ? 'danger-level' : ''}">${risk ? '险 · ' : ''}${level} 级</b>　·　${desc}</p>
      </div></div>
      <p class="field-lore">${note}</p>${strength}
      <div class="roam-actions go">${action}</div>
      <div class="map-legend">${legend}</div>
      <p class="map-tips">${limit || (!p && !next ? '暂无合适目标，先换装或等妖群重聚。' : '') || (risk && p ? '此行有险，力竭后仍保留修为和装备。' : '') || (s?.kind === 'lord' ? '留意剑阵预警，踏云步可躲开。' : '') || (wide ? '点地名放大，点空地自定落点。' : '点图标选目标，点图例可切换同类地点。')}</p>
      <div class="roam-location">${icon('target', 17)}${lands[w.region].name}　${Math.round(where.x)}，${Math.round(where.z)}${button('map', '章节 M')}</div>
    </aside></div>`
  }
}
