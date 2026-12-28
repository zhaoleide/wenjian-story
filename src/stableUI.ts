import { $, fmt, TAU } from './common'
import { button, icon } from './icons'
import { mounts, tint } from './mounts'
import type { Game } from './sim'

const poses = ['驻足', '疾行', '腾空']
const status = ['赤焰', '灵花', '雷爪', '流羽', '紫电']
export class StableUI {
  id = 0
  pose = 0
  angle = 1
  rider = false
  reset(g: Game) {
    this.id = g.save.mount?.id ?? 0
    this.pose = g.wild.flying ? 2 : 0
    this.rider = false
    this.angle = mounts[this.id].kind === 'bird' ? 0.47 : 1.01
  }
  state() {
    return {
      id: this.id,
      name: mounts[this.id].name,
      pose: poses[this.pose],
      rider: this.rider,
      angle: fmt(this.angle),
    }
  }
  handle(g: Game, key: string, render: () => void, close: () => void) {
    const parts = key.split('-'),
      n = Number(parts[1])
    if (parts[0] === 'look' && mounts[n]) {
      this.id = n
      this.angle = mounts[n].kind === 'bird' ? 0.47 : 1.01
    } else if (parts[0] === 'pose' && poses[n]) this.pose = n
    else if (key === 'rider') this.rider = !this.rider
    else if (key === 'saddle' || key === 'retire') {
      if (
        g.stable.canChange &&
        (key === 'retire'
          ? g.stable.select(null)
          : g.save.mount?.id === this.id
            ? g.stable.toggle()
            : g.stable.select(this.id))
      )
        close()
      return true
    } else return false
    render()
    return true
  }
  html(g: Game) {
    const m = mounts[this.id],
      active = g.stable.active
    const chosen = active === m,
      locked = g.save.level < m.level
    const disabled = !g.stable.canChange || locked
    const equipped = chosen && g.save.mount?.riding
    const state = g.stable.riding ? '骑乘中' : g.wild.flying ? '御剑中' : equipped ? '暂时下骑' : '已下骑'
    const care = !g.stable.canChange
      ? '交战、护送或出招时仅可预览'
      : equipped
        ? '下骑后天赋保留，休息时天赋失效'
        : chosen
          ? '天赋保留，再次骑乘后恢复自动复骑'
          : '遇敌自动下骑，天赋保留。脱战后复骑。'
    const label = locked
      ? m.level + ' 级解锁'
      : !g.stable.canChange
        ? '暂不可换乘'
        : equipped
          ? '下骑'
          : active && !chosen
            ? '换乘'
            : '骑乘'
    const stat = (key: string, n: number, ref: number) => {
      const v = fmt(n - ref)
      return `<div><span>${key}</span><strong>${n}</strong> 丈/秒 ${v ? `<b class="${v < 0 ? 'slower' : ''}">${v < 0 ? '↓' : '↑'} ${Math.abs(v)}</b>` : ''}</div>`
    }
    const tiles = mounts
      .map((b, i) => {
        const known = b.level <= g.save.level
        return `<button data-do="look-${i}" aria-pressed="${this.id === i}" style="--hue:${tint(b.tint)};--pale:${tint(b.light)}">
        <i>${icon(b.kind, 30)}</i><span>${b.name}<small>${!known ? icon('lock', 12) + b.level + ' 级' : active === b ? icon('check', 14) + '出战' : b.gift}</small></span>
      </button>`
      })
      .join('')
    return `<section class="stable" aria-label="坐骑谱" role="dialog" aria-modal="true" style="--hue:${tint(m.tint)};--pale:${tint(m.light)}">
      <header>${icon('horse', 26)}<h2>坐骑谱</h2><span>已结缘　${g.stable.available.length} / ${mounts.length}</span>
        <aside><kbd>← →</kbd> 选择　 <kbd>X</kbd> 上下骑　 <kbd>Z</kbd> 快速换乘　 <kbd>Shift</kbd> 升空</aside>
        ${button('close', '关闭坐骑谱', icon('close', 21), 'close')}</header>
      <div id="paddock">
        <span class="rotate">↔　拖动旋转</span>
        <div class="motions">${poses.map((s, i) => `<button data-do="pose-${i}" aria-pressed="${this.pose === i}">${s}</button>`).join('')}
        <button data-do="rider" aria-pressed="${this.rider}">${this.rider ? '隐去骑手' : '试骑'}</button></div>
      </div>
      <article>
        <div class="steed-name"><h3>${m.name}</h3><em>${chosen ? '出战中' : locked ? '未结缘' : status[this.id]}</em></div>
        <p class="verse">${m.verse}</p>
        <div class="paces">${stat('陆行', m.run, active?.run ?? 6.33)}${stat('飞行', m.fly, active?.fly ?? 21)}</div>
        <p class="compare">${chosen ? '已出战 · ' + state : active ? '对比 ' + active.name : '对比 步行 / 御剑'}</p>
        <div class="gift"><b>${icon(m.kind, 21)}${m.gift}</b><span>${m.effect}</span></div>
        <div class="care">${care}</div>
        <div class="adopt">
        ${chosen ? `<button class="minor" data-do="retire" ${disabled ? 'disabled' : ''}>休息</button>` : ''}
        <button class="primary" data-do="saddle" ${disabled ? 'disabled' : ''}>${locked ? icon('lock', 16) : icon(m.kind, 19)} ${label}</button></div>
      </article>
      <nav aria-label="选择坐骑">${tiles}</nav>
    </section>`
  }
  render(g: Game, draw: () => void) {
    $('screen').hidden = false
    $('screen').innerHTML = this.html(g)
    rotateModel(this, $('paddock'), draw)
  }
}

export function rotateModel(pose: { angle: number }, view: HTMLElement, draw: () => void) {
  let finger = -1,
    start = 0,
    yaw = 0
  view.onpointerdown = e => {
    if (finger !== -1 || e.button !== 0 || (e.target as Element).closest('button')) return
    finger = e.pointerId
    start = e.clientX
    yaw = pose.angle
    view.setPointerCapture(finger)
  }
  view.onlostpointercapture = () => {
    finger = -1
  }
  view.onpointermove = e => {
    if (e.pointerId !== finger) return
    pose.angle = (yaw + ((e.clientX - start) / view.clientWidth) * TAU) % TAU
    draw()
  }
}
