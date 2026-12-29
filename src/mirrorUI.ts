import { $, fmt } from './common'
import { sets, rarity, rarityColor, slotNames } from './data'
import { gearName, describe, type Gear } from './gear'
import { tile, button, icon } from './icons'
import { rotateModel } from './stableUI'
import { stages, stageOf, displayGear, type Ornament } from './regalia'
import { tint } from './mounts'
import type { Game } from './sim'

const motions = ['驻足', '疾行', '挥剑']
const tabs = ['身上', '试穿', '图鉴']
const hints = [
  '剑锋流光随剑势划出轨迹',
  '装备升级后，冠饰、肩甲与翎羽逐渐展开',
  '腕间灵光与绕身星芒',
  '腰间佩玉与脚下阵纹',
]
const pick = (id: string, text: string, chosen: boolean, disabled = false) =>
  `<button data-do="${id}" aria-pressed="${chosen}" ${disabled ? 'disabled' : ''}>${text}</button>`
export class MirrorUI {
  mode = 0
  pose = 0
  closeUp = false
  angle = 0.19
  tier = 5
  set = 4
  quality = 4
  plus = 0
  items: (Ornament | null)[] = []
  reset(g: Game, it: Gear | null) {
    this.mode = this.tryable(g, it) ? 1 : g.save.items.some(Boolean) ? 0 : 2
    this.pose = 0
    this.closeUp = false
    this.angle = 0.19
    this.set = it?.set ?? 4
    this.tier = it ? stageOf(it.level) : 5
    this.quality = it?.quality ?? 4
    // The catalog uses milestone samples. "身上" and "试穿" always use the exact item.
    this.plus = it ? Math.round(it.plus / 5) * 5 : 0
  }
  tryable(g: Game, it: Gear | null) {
    return !!it && g.save.stash.includes(it)
  }
  state() {
    return {
      view: tabs[this.mode],
      closeUp: this.closeUp,
      pose: motions[this.pose],
      angle: fmt(this.angle),
      gear: displayGear(this.items),
    }
  }
  handle(g: Game, it: Gear | null, key: string) {
    const [action, id] = key.split('-')
    const n = Number(id)
    if (action === 'tab' && tabs[n] && (n !== 1 || this.tryable(g, it))) this.mode = n
    else if (action === 'stance' && motions[n]) this.pose = n
    else if (action === 'closeup') this.closeUp = !this.closeUp
    else if (action === 'reverse') this.angle = (this.angle + Math.PI) % (2 * Math.PI)
    else if (this.mode === 2) {
      if (action === 'tier' && stages[n]) this.tier = n
      if (action === 'collection' && sets[n]) this.set = n
      if (action === 'grade' && rarity[n]) this.quality = n
      if (action === 'shine' && [0, 5, 10].includes(n)) this.plus = n
    }
  }
  private catalog() {
    const stage = stages[this.tier]
    const { set, quality, plus } = this
    this.items = slotNames.map((_, slot) => ({ set, quality, level: stage.level, plus, slot }))
    const values = (name: string, prefix: string, rows: string[], active: number) =>
      `<div class="swatches ${prefix}"><b>${name}</b><div>${rows.map((r, i) => pick(prefix + '-' + i, r, i === active)).join('')}</div></div>`
    const info = `<div class="costume-name"><h3>${sets[set].name} · ${stage.name}</h3><em>仅预览</em></div>
      ${values(
        '装备等级',
        'tier',
        stages.map(x => x.level + ' 级'),
        this.tier
      )}
      ${values(
        '品质',
        'grade',
        rarity.map((r, i) => '<span style="color:' + rarityColor[i] + '">' + r + '</span>'),
        quality
      )}
      <div class="swatches shine"><b>强化</b><div>${[0, 5, 10].map(n => pick('shine-' + n, '+' + n, n === plus)).join('')}</div></div>
      <p class="mirror-tip">图鉴展示四件同级装备。装备可从妖寨、秘藏和首领处获得。</p>`
    const lineup = `<nav aria-label="预览套装">${sets.map((s, i) => pick('collection-' + i, `<span class="item">${tile(4 * i, true)}</span><span>${s.name}<small>${s.gear[0]}</small></span>`, i === set)).join('')}</nav>`
    return { info, lineup }
  }
  private compare(g: Game, selected: Gear | null) {
    const worn = g.save.items,
      trial = this.mode === 1
    const items = worn.slice()
    if (trial && selected) items[selected.slot] = selected
    this.items = items
    const current = selected ? worn[selected.slot] : null
    const focus = trial ? selected : current
    const gain = trial && selected ? g.box.compare(selected) : 0
    const level = focus ? stages[stageOf(focus.level)] : null
    const info = `<div class="costume-name"><h3>${focus ? gearName(focus) : '尚未穿戴'}</h3></div>
      ${focus ? `<p class="garment-grade"><span style="color:${rarityColor[focus.quality]}">${focus.level} 级 · ${rarity[focus.quality]}</span>　${slotNames[focus.slot]} · ${level!.name}</p><p class="garment-attrs">${describe(focus)}</p>` : `<p class="garment-grade">${selected ? slotNames[selected.slot] + ' · 空位' : '可到图鉴预览五种套装'}</p>`}
      <div class="strength">战力 <strong>${g.stat.power}</strong> ${trial ? `<b class="${gain < 0 ? 'loss' : ''}">→ ${g.stat.power + gain}</b>` : ''}</div>
      ${focus ? `<p class="mirror-trait">${hints[focus.slot]}</p>` : ''}
      <p class="mirror-tip"> ${trial ? '试穿只展示外观，确认穿戴后才生效。' : '点击图鉴，可查看同套装备的不同等级。'}</p>
      <div class="adopt">${trial ? `<button class="primary" data-do="mirrorwear">${icon('check', 17)} 穿戴此件</button>` : '<button class="minor" data-do="close">返回行囊</button>'}</div>`
    const lineup = `<footer class="wearing">${items
      .map(
        (it, i) => `<div class="${selected?.slot === i ? 'studied' : ''}">
      ${it ? `<span class="item">${tile(4 * it.set + i, true)}</span><span>${slotNames[i]}<small style="color:${rarityColor[it.quality]}">${it.level} 级 · ${stages[stageOf(it.level)].name}</small></span>` : `<span>${slotNames[i]}<small>空位</small></span>`}</div>`
      )
      .join('')}</footer>`
    return { info, lineup }
  }
  render(g: Game, it: Gear | null, draw: () => void) {
    const { info, lineup } = this.mode === 2 ? this.catalog() : this.compare(g, it)
    const gear = (it ? this.items[it.slot] : null) ?? this.items.find(Boolean)
    const tone = stages[gear ? stageOf(gear.level) : 0]
    $('screen').hidden = false
    $('screen').innerHTML =
      `<section class="stable mirror" role="dialog" aria-modal="true" aria-label="试衣镜" style="--hue:${tint(tone.glow)};--pale:${tint(tone.edge)}">
      <header>${icon('mirror', 25)}<h2>试衣镜</h2>
        <div class="fitting-tabs">${tabs.map((name, i) => pick('tab-' + i, name, this.mode === i, i === 1 && !this.tryable(g, it))).join('')}</div>
        <aside>${this.mode === 2 || this.tryable(g, it) ? '<kbd>← →</kbd> ' + (this.mode === 2 ? '切换等级' : '对比穿戴') + '　' : ''}<kbd>Esc</kbd> 返回行囊</aside>
        ${button('close', '返回行囊', icon('close', 21), 'close')}</header>
      <div id="paddock"><span class="rotate">↔　拖动旋转</span>
        <button class="close-up" data-do="closeup" aria-pressed="${this.closeUp}">${this.closeUp ? '全身' : '近看'}</button>
        <div class="motions">${motions.map((name, i) => pick('stance-' + i, name, i === this.pose)).join('')}<button data-do="reverse">转身</button></div>
      </div><article>${info}</article>${lineup}</section>`
    rotateModel(this, $('paddock'), draw)
  }
}
