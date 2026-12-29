import { $, clamp, dist, fmt, reduced } from './common'
import { tint } from './mounts'
import { icon, button, tile } from './icons'
import { placeName } from './route'
import { rank, skills, threshold, castKeys, rarityColor, spellIds, isThunder } from './data'
import { borrowedPower, crowd, crowdSize } from './surge'
import { Compass } from './relief'
import {radar} from './realmRadar'
import { lands, places, waystone } from './land'
import { points, gearName } from './gear'
import type { Game, Visual } from './sim'
import type { Stage } from './scene'
import { StoryUI } from './storyUI'
import { height } from './beasts'

export const castIds = (g: Game) => [
  0,
  ...Array.from({ length: 5 }, (_, i) => g.save.spellbook[i] ?? (i === 1 && g.wild.borrowed ? 2 : -i - 1)),
  6,
  7,
]
const keyCap = ['左键', ...castKeys, '空格', 'Q']
const line = (name: string, c = '') =>
  '<div class="meter ' + c + '"><i id="' + name + '"></i><span id="' + name + '-n"></span></div>'
const write = (id: string, v: string) => {
  if ($(id).textContent !== v) $(id).textContent = v
}
const meter = (id: string, v: number, total: number, label = true) => {
  $(id).style.width = (clamp(v / total) * 100).toFixed(2) + '%'
  if (label) write(id + '-n', Math.ceil(v) + ' / ' + total)
}
export class Hud {
  floats: {
    el: HTMLElement
    x: number
    z: number
    time: number
    life: number
    y: number
    dx: number
    uid?: number
  }[] = []
  chips = new Map<number, HTMLElement>()
  gems = new Map<number, HTMLElement>()
  checkedStats?: Game['stat']
  checkedStash = -1
  banner = 0
  pickups: { el: HTMLElement; life: number }[] = []
  message = 0
  compass = new Compass()
  story: StoryUI
  constructor(public game: Game) {
    this.story = new StoryUI(game)
    const hud = $('hud')
    hud.innerHTML = `
    <div class="vignette"></div><div id="damage"></div>
    <div id="heads"></div><div id="numbers"></div>
    <div class="corner">
      <button class="hero" data-do="bag" aria-label="查看修为与装备">
        <div class="identity">
          <div class="who"><strong>云行舟</strong><span id="rank"></span><span id="stones"></span></div>
          ${line('hp')}${line('mp')}${line('xp', 'slim')}
        </div>
        <div class="portrait"><i></i><b id="level">1</b></div>
      </button>
      <div id="next-xp"><span id="exp-n"></span><span id="ward"></span><span id="advance"></span></div>
      <section id="hunt-ledger" aria-label="本次挂机收益" hidden>
        <header><i></i>挂机中<time id="hunt-time"></time></header>
        <div id="hunt-phase"></div>
        <div class="hunt-totals">
          <span>斩妖<b id="hunt-kills"></b></span><span>装备<b id="hunt-gear"></b></span>
          <span>修为<b id="hunt-xp"></b></span><span>灵石<b id="hunt-stones"></b></span>
        </div>
      </section>
      <div class="quest" id="quest-line">
        <button data-do="journal" id="open-journal" aria-label="行记 L"><strong>${icon('target', 23)}<span id="act"></span></strong>${icon('help', 16)}</button>
        <div id="objective"></div>
        <div id="threat-line" hidden></div>
        <button id="lead" data-do="guide"><span id="lead-label">纸鹤引路</span><kbd>V</kbd></button>
      </div>
      <button id="gear-offer" data-do="bag" hidden>${icon('bag', 18)}换装 <b id="gear-gain"></b><kbd>B</kbd></button>
    </div>
    <div id="landmarks"></div><button data-do="guide" id="waypoint" hidden><i></i><span id="remaining"></span></button>
    <button data-do="interact" id="interact" hidden><kbd>E</kbd><span id="interact-action"></span>${icon('right', 18)}</button>
    <button class="radar" data-do="world" title="九域舆图 G" aria-label="打开九域舆图">
      <i class="north">北</i><div class="land"><canvas id="terrain-chart" width="176" height="176" aria-hidden="true"></canvas><div id="dots"></div></div>
      <span id="where"></span>
    </button>
    <nav class="sky-tools">
      <button data-do="world">${icon('map', 17)}大地图<kbd>G</kbd></button>
      <button data-do="realm" id="realm-btn">${icon('beacon',17)}五界图<kbd>Y</kbd></button>
      <button data-do="ride" id="fly-btn">${icon('blade', 17)}<span id="fly-label">御剑</span><kbd>Shift</kbd></button>
      <button data-do="stable" id="stable-btn" title="坐骑谱 C · 上下骑 X · 换乘 Z"><i id="steed-icon"></i><span id="steed-label">坐骑</span><kbd>C</kbd></button>
      <button data-do="auto-hunt" id="auto-hunt" aria-keyshortcuts="U">${icon('hunt', 19)}<span id="hunt-label">自动挂机</span><kbd>U</kbd></button>
    </nav>
    <div id="boss" hidden><span id="boss-name"></span>${line('boss-hp')}</div>
    <div id="banner"></div>
    <button id="lightning-call" hidden><span id="storm-op"></span><kbd id="storm-key"></kbd><strong id="storm-action"></strong></button>
    <div id="storm-count" hidden><span id="storm-name"></span><b id="storm-total"></b>斩</div>
    <div id="trail"></div>
    <div id="hint"></div>
    <nav id="belt" aria-label="快捷法术"></nav>
    <nav class="menu">${[
      ['journal', '行记', 'L'],
      ['bag', '行囊', 'B'],
      ['arts', '功法', 'K'],
      ['map', '山海', 'M'],
    ]
      .map(([k, s, key]) =>
        button(
          k,
          s + ' ' + key,
          `${icon(k === 'journal' ? 'help' : k, 25)}<b>${s}</b><kbd>${key}</kbd><em id="${k}-ping" hidden></em>`,
          'menu-button'
        )
      )
      .join('')}</nav>
    <nav id="camera-tools" aria-label="镜头">
      <button data-do="camera" aria-keyshortcuts="O" title="切换跟随与俯视 O">${icon('orbit', 17)}<span id="view-label">俯视</span><kbd>O</kbd></button>
      <button data-do="portrait" aria-keyshortcuts="T" id="portrait" title="近看角色 T">${icon('camera', 16)}正脸<kbd>T</kbd></button>
    </nav>
    <nav id="portrait-tools" aria-label="近看角色" hidden>
      <span id="photo-guide">拖动旋转 · 滚轮缩放</span>
      ${button('dolly-out', '拉远', '−')}${button('dolly-in', '拉近', '＋')}
      ${button('full-body', '查看全身', '全身')}
      ${button('recenter', '回到正脸', '正脸')}
      ${button('portrait', '退出近照 T', '返回 <kbd>T</kbd>')}
    </nav>
    <div id="stick"><i></i></div>
    `
    this.reset()
  }
  reset() {
    for (const f of this.floats) f.el.remove()
    this.floats = []
    this.chips.clear()
    this.gems.clear()
    this.pickups = []
    $('heads').replaceChildren()
    $('trail').replaceChildren()
    $('hint').textContent = ''
    $('lightning-call').hidden = $('storm-count').hidden = true
    this.belt()
    this.banner = 0
    this.message = 0
    for (const name of ['banner', 'message']) {
      $(name).classList.remove('show')
      $(name).textContent = ''
    }
    write('where', this.game.region.name)
    write('act', '第' + this.game.region.chapter + '境 · ' + this.game.region.theme)
  }
  belt() {
    $('belt').dataset.ids = castIds(this.game).join()
    $('belt').innerHTML = castIds(this.game)
      .map((id, k) =>
        id < 0
          ? `<button class="skill asleep key-${k}" aria-label="${skills[spellIds[k - 1]].lv}级领悟" data-do="read-${spellIds[k - 1]}"><span class="thumb">${icon('lock', 17)}<small>${skills[spellIds[k - 1]].lv}级</small></span><kbd>${keyCap[k]}</kbd></button>`
          : `<button class="skill key-${k}" aria-label="${skills[id].name} ${keyCap[k]}" data-key="${id}" data-do="cast-${id}">
      <span class="thumb">${tile(id)}<i class="sweep"></i><b></b></span><kbd>${keyCap[k]}</kbd>${id === 7 ? '<em id="potion-n"></em>' : ''}
    </button>`
      )
      .join('')
  }
  tip(id: number, el: HTMLElement) {
    const tip = $('tip'),
      skill = skills[id],
      s = this.game.save
    tip.innerHTML = `<h3>${skill.name}${s.talents[id] ? ' · ' + s.talents[id] + '重' : ''}</h3><div>灵力 ${skill.cost}　冷却 ${fmt(this.game.cooldown(id))} 秒</div><p>${skill.desc}</p>`
    if (id === 2 && this.game.wild.borrowed)
      tip.innerHTML += '<p>临时借雷 · 威力 ' + Math.round(100 * borrowedPower) + '%，3 级正式领悟。</p>'
    tip.hidden = false
    const box = el.getBoundingClientRect()
    tip.style.left =
      clamp(box.x + box.width * 0.5 - tip.clientWidth * 0.5, 7, innerWidth - tip.clientWidth - 7) + 'px'
    tip.style.bottom = innerHeight - box.y + 13 + 'px'
  }
  dismissToast() {
    this.message = 0
    $('message').classList.remove('show')
    $('message').textContent = ''
  }
  toast(text: string, accent?: string) {
    const el = $('message')
    el.textContent = text
    el.classList.toggle('mount-info', !!accent)
    if (accent) {
      el.style.setProperty('--pale', accent)
      this.message = 2.75
    } else this.message = 2.23
    $('message').classList.add('show')
  }
  showBanner(text: string) {
    $('banner').textContent = text
    $('banner').classList.add('show')
    this.banner = 2
  }
  pickup(name: string, color?: string) {
    const el = document.createElement('div')
    el.textContent = name
    el.style.color = color || ''
    $('trail').append(el)
    this.pickups.push({ el, life: 3.24 })
    if (this.pickups.length > 4) this.pickups.shift()!.el.remove()
  }
  onHit(v: Visual) {
    if (!v.val) return
    // Preserve the most useful individual numbers and leave the airborne bodies visible.
    if (v.uid && this.game.wild.aftermath && this.floats.filter(n => n.uid).length >= (innerWidth < 720 ? 3 : 6))
      return
    const target = v.uid ? this.game.mobs.find(e => e.uid === v.uid) : undefined
    if (v.uid) {
      const same = this.floats.find(n => n.uid === v.uid && n.time < 0.226)
      if (same) {
        same.el.textContent = String(Number(same.el.textContent) + Number(v.val))
        if (v.critical) {
          same.el.className = 'critical'
          same.life = 0.91
        }
        return
      }
    }
    if (this.floats.length >= 44) return
    const el = document.createElement('span')
    const taken = v.val.startsWith('−') || v.val === '抵御'
    el.className = taken ? 'taken' : v.critical ? 'critical' : 'dealt'
    el.textContent = v.val
    $('numbers').append(el)
    const life = v.critical ? 0.91 : 0.71,
      old = this.floats
        .slice()
        .reverse()
        .find(h => v.uid && h.uid === v.uid)
    const dx = (old ? (old.dx > 0 ? -1 : 1) : Math.random() < 0.5 ? 1 : -1) * (14 + Math.random() * 19)
    const y = taken ? 2.25 : target?.boss ? 2.75 : 1.66 + Math.random() * 0.43
    this.floats.push({ el, x: v.x, z: v.z, time: 0, life, y, dx, uid: v.uid })
  }
  private hunt() {
    const g = this.game,
      h = g.autoHunt,
      report = h.state()
    const toggle = $<HTMLButtonElement>('auto-hunt')
    const hide = !report.active && !h.available
    if (toggle.hidden !== hide) toggle.hidden = hide
    if (toggle.getAttribute('aria-pressed') !== String(report.active)) {
      toggle.setAttribute('aria-pressed', String(report.active))
      toggle.title = report.active ? '停止挂机 U · 移动或出招也能接管' : '自动挂机 U · 附近寻怪、出招、拾取'
      write('hunt-label', report.active ? '停止挂机' : '自动挂机')
      $('hunt-ledger').hidden = !report.active
      $('hud').classList.toggle('hunting', report.active)
    }
    if (!report.active) return
    const { seconds, phase, target } = report
    const two = (n: number) => String(n).padStart(2, '0')
    const hours = seconds >= 3600 ? Math.floor(seconds / 3600) + ':' : ''
    const time = hours + two(Math.floor(seconds / 60) % 60) + ':' + two(seconds % 60)
    write('hunt-time', time)
    const status = {
      search: '搜索附近妖群',
      travel: '御剑寻怪',
      fight: '自动战斗',
      loot: '收取战利品',
      rest: '调息回血',
      wait: '等待刷新 · ' + report.remaining + ' 秒',
    }[phase]
    const showTarget = target && (phase === 'fight' || phase === 'travel')
    write('hunt-phase', showTarget ? status + ' · ' + target.level + ' 级' + target.name : status)
    write('hunt-kills', String(report.kills))
    write('hunt-gear', report.gear + ' 件')
    write('hunt-xp', report.xp ? '+' + report.xp : g.save.level === 99 ? '已满' : '0')
    write('hunt-stones', '+' + report.stones)
  }
  update(stage: Stage, dt: number) {
    const g = this.game,
      p = g.player,
      s = g.save,
      t = g.stat
    const honor = g.voyage.honor, label = $('rank')
    write('rank', honor?.name ?? rank(s.level))
    const tooltip = honor ? rank(s.level) + ' · ' + honor.name + ' · 噩梦称号与坐骑灵焰' : ''
    if (label.title !== tooltip) {
      label.title = tooltip
      label.style.color = honor ? '#' + honor.hue.toString(16).padStart(6, '0') : ''
    }
    write('level', '' + s.level)
    if ($('stones').dataset.n !== String(s.stones)) {
      $('stones').innerHTML = icon('coin', 15) + s.stones
      $('stones').dataset.n = String(s.stones)
    }
    meter('hp', p.life, t.life)
    meter('mp', p.mp, t.mp)
    meter('xp', s.exp, threshold(s.level), false)
    $('xp').parentElement!.title = '修为 ' + s.exp + ' / ' + threshold(s.level)
    write('ward', p.shield ? '护盾 ' + p.shield : p.slow > 0 ? '迟缓' : '')
    $('damage').style.opacity = String(p.hit > 0 && !reduced ? p.hit * 1.93 : p.life / t.life < 0.25 ? 0.22 : 0)
    const w = g.wild,
      point = w.position
    const near = places.find(s => dist(s, point) < (s.kind === 'town' ? 11 : 9))
    write('where',g.voyage.active?g.voyage.place:near?.name ?? (w.home ? placeName(g.journey.route, p) : lands[w.region].name))
    const steed = g.stable.active,
      badge = $('steed-icon')
    const kind = steed?.kind ?? 'none'
    if (badge.dataset.kind !== kind) {
      badge.dataset.kind = kind
      badge.innerHTML = icon(steed?.kind ?? 'horse', 19)
      badge.style.color = steed ? tint(steed.light) : 'var(--gold)'
      $('stable-btn').style.setProperty('--hue', steed ? tint(steed.tint) : 'var(--edge)')
      $('stable-btn').title = '坐骑谱 C · 上下骑 X · 换乘 Z' + (steed ? '\n' + steed.name + ' · ' + steed.effect : '')
    }
    const talent = g.inCombat && steed
    const wait = talent && steed.kind === 'dragon' ? Math.ceil(g.stable.nextBolt - g.time) : 0
    write('steed-label', talent ? steed.gift + (wait > 0 ? ' ' + wait : '') : '坐骑')
    $('stable-btn').classList.toggle('saddled', !!talent || g.stable.riding)
    write('fly-label', w.flying ? '落地' : g.stable.riding ? '升空' : '御剑')
    $('fly-btn').classList.toggle('soaring', w.flying)
    $<HTMLButtonElement>('fly-btn').disabled = !w.canRide
    const portrait = stage.view.mode === 'portrait'
    const tools = $('portrait-tools')
    if (tools.hidden === portrait) {
      tools.hidden = !portrait
      $('hud').classList.toggle('inspecting', portrait)
      write('photo-guide', matchMedia('(pointer:coarse)').matches ? '拖动旋转 · 双指缩放' : '拖动旋转 · 滚轮缩放')
    }
    write('view-label', stage.view.mode === 'wide' ? '近景' : '俯视')
    $('portrait').hidden = g.inCombat || g.autoHunt.active || !!g.journey.guiding
    this.story.update(stage)
    this.hunt()
    const boss = g.bossAlive ?? w.lord
    $('boss').hidden = !boss
    if (boss) {
      write(
        'boss-name',
        (boss.wild ? '野外妖王 · ' + boss.wild.level + ' 级　' : '') +
          boss.species.name +
          (g.shielded ? ' · 护阵' : boss.phase ? ' · 狂怒' : '')
      )
      meter('boss-hp', boss.hp, boss.max)
    }
    const ids = castIds(g)
    const count = $('storm-count'),
      call = $('lightning-call')
    const burst = w.surge,
      age = burst ? g.time - burst.started : 0
    count.hidden = !burst || burst.kills < 3 || g.mode !== 'ready' || !!boss
    if (!count.hidden && burst) {
      write('storm-name', skills[burst.art].name)
      write('storm-total', String(burst.kills))
      count.style.opacity = String(clamp((2.4 - age) * 2.9))
      count.classList.toggle('struck', age > 0.44)
    }
    const ready = count.hidden && !boss && w.canConduct && p.dash <= 0 && crowd(g) >= crowdSize
    const prime = ready ? ids.find(id => isThunder(id) && g.cds[id] <= 0 && skills[id].cost <= p.mp) : undefined
    call.hidden = !prime
    if (prime) {
      const touch = matchMedia('(pointer:coarse)').matches || navigator.maxTouchPoints > 0
      write('storm-op', touch ? '点此' : '按')
      write('storm-key', keyCap[ids.indexOf(prime)])
      $('storm-key').hidden = touch
      write('storm-action', w.borrowed ? '借雷破围' : skills[prime].name + (touch ? '' : ' · 引雷'))
      call.dataset.do = 'cast-' + prime
    }
    if ($('belt').dataset.ids !== ids.join()) this.belt()
    ids.forEach((id, index) => {
      if (id < 0) return
      const b = $('belt').children[index] as HTMLElement
      const cd = g.cds[id]
      const pct = Math.round((360 * cd) / g.cooldown(id))
      const fill = b.querySelector<HTMLElement>('.sweep')!
      fill.style.background = cd > 0 ? 'conic-gradient(#030810d9 ' + pct + 'deg,transparent 0)' : 'none'
      const text = cd > 0 && id !== 0 ? (cd > 1 ? String(Math.ceil(cd)) : cd.toFixed(1)) : ''
      const num = b.querySelector('b')!
      if (num.textContent !== text) num.textContent = text
      b.classList.toggle('primed', prime === id)
      b.classList.toggle('drained', p.mp < skills[id].cost || (id === 7 && !p.bottles))
    })
    write('potion-n', String(p.bottles))
    $('journal-ping').hidden = g.voyage.active||!g.journey.sideOpen || !!g.journey.encounter
    const offer = $('gear-offer')
    // A pickup and a salvage during combat can leave the same number of items.
    if (g.autoHunt.active || g.inCombat || g.drops.length) this.checkedStash = -1
    else if (this.checkedStats !== t || this.checkedStash !== s.stash.length) {
      const gain = g.box.bestGain()
      $('bag-ping').hidden = gain <= 0
      write('gear-gain', '战力 +' + gain)
      this.checkedStats = t
      this.checkedStash = s.stash.length
    }
    offer.hidden =
      $('bag-ping').hidden ||
      !!g.drops.length ||
      g.inCombat ||
      g.mode !== 'ready' ||
      w.flying ||
      g.journey.guiding ||
      !!g.journey.escort
    $('arts-ping').hidden = points(s) < 1
    this.overWorld(stage, dt)
    if (!this.story.speaking && (this.banner -= dt) <= 0) $('banner').classList.remove('show')
    // During dialogue the HUD is hidden, so the player has not seen the notice yet.
    if (!this.story.speaking && (this.message -= dt) <= 0) $('message').classList.remove('show')
    for (const n of this.pickups) {
      n.life -= dt
      if (n.life < 0.62) n.el.style.opacity = String(n.life / 0.62)
      if (n.life <= 0) n.el.remove()
    }
    this.pickups = this.pickups.filter(f => f.life > 0)
  }
  overWorld(stage: Stage, dt: number) {
    const g = this.game,
      heads = $('heads'),
      hero = g.player
    for (const [id, el] of this.chips)
      if (!g.mobs.some(e => e.uid === id && e.hp > 0)) {
        el.remove()
        this.chips.delete(id)
      }
    const w = g.wild,
      at = w.position,
      lord = w.lord
    const r = g.voyage.run?21:g.voyage.battle?24:w.flying ? 45 : 31,
      half = (r * 50) / 43
    const canvas=$<HTMLCanvasElement>('terrain-chart')
    if(g.voyage.external)radar(canvas,g,half)
    else this.compass.draw(canvas,at,half)
    const dot = (x: number, z: number, k: string, rotate = 0) =>
      `<i class="${k}" style="left:${50 + ((x - hero.x) * 43) / r}%;top:${50 + ((z - hero.z) * 43) / r}%;transform:translate(-50%,-50%) rotate(${rotate}rad)"></i>`
    let map = g.voyage.active||g.chest.open ? '' : dot(g.chest.x, g.chest.z, 'treasure', Math.PI / 4)
    if (g.mode === 'ready'&&!g.voyage.active)
      for (const s of places) {
        if (dist(s, at) > half) continue
        const l = w.local(s)
        if (s.kind === 'cache' && w.visits[s.id]) continue
        const cls = waystone(s) ? 'haven' + (w.visits[s.id] ? ' lit' : '') : s.kind === 'cache' ? 'treasure' : s.kind
        map += dot(l.x, l.z, cls, Math.PI / 4)
      }
    if (w.pin) {
      const m = w.local(w.pin)
      map += dot(m.x, m.z, 'main', Math.PI / 4)
    }
    if (g.journey.course) map += dot(g.journey.course.x, g.journey.course.z, 'main', Math.PI / 4)
    if (g.journey.safe)
      for (const marker of g.journey.markers()) map += dot(marker.x, marker.z, marker.priority, Math.PI / 4)
    for (const e of g.mobs) {
      if (e.hp <= 0) continue
      map += dot(
        e.x,
        e.z,
        e.boss || e.wild?.lord ? 'giant' : e.elite ? 'champion' : e.wild?.state === 'chase'||e.away?.active ? 'aggro' : ''
      )
      if (e.boss) continue
      let el = this.chips.get(e.uid)
      if ((e.wild?.swarm|| (e.away&&!e.elite&&!e.guardian)) && e.hp === e.max && g.focus !== e.uid) {
        if (el) el.hidden = true
        continue
      }
      if (!el) {
        el = document.createElement('div')
        el.className = 'hp-chip' + (e.elite ? ' elite' : '')
        el.innerHTML =
          '<span>' +
          (e.wild ? e.wild.level + '级 · ' : e.away&&!e.pillar?e.away.level+'级 · ':'') +
          (e.guardian ? '护阵 · ' : e.wild?.lord ? '妖王 · ' : e.elite ? '精英 · ' : '') +
          e.species.name +
          '</span><i></i>'
        heads.append(el)
        this.chips.set(e.uid, el)
      }
      const { x, y } = stage.project(e, height(e.species) * (e.elite ? 1.22 : 1) + 0.19)
      el.hidden =
        y < 25 ||
        y > innerHeight ||
        x < 0 ||
        x > innerWidth ||
        (!!e.wild &&
          ((!e.elite && e.wild.state !== 'chase' && (w.flying || dist(hero, e) > 11)) ||
            e === lord ||
            dist(hero, e) > 31))
      el.style.transform = 'translate(' + Math.floor(x) + 'px,' + Math.floor(y) + 'px) translate(-50%,-50%)'
      const badge = el.querySelector('span')!
      badge.hidden = !e.guardian&&!e.elite && g.focus !== e.uid
      el.querySelector('i')!.style.width = (100 * e.hp) / e.max + '%'
    }
    $('dots').innerHTML = map + dot(hero.x, hero.z, 'you', -hero.a)
    for (const [id, el] of this.gems)
      if (!g.drops.some(e => e.item.uid === id)) {
        el.remove()
        this.gems.delete(id)
      }
    const labels: { x: number; y: number }[] = []
    for (const d of g.drops) {
      let el = this.gems.get(d.item.uid)
      if (!el) {
        el = document.createElement('div')
        el.className = 'loot-label'
        el.style.color = rarityColor[d.item.quality]
        el.textContent = gearName(d.item)
        heads.append(el)
        this.gems.set(d.item.uid, el)
      }
      el.hidden = !!w.surge && g.time - w.surge.started < 0.54
      if (el.hidden) continue
      const { x, y: ground } = stage.project(d, 0.24)
      let y = ground
      const gap = innerWidth < 600 ? 23 : 28
      while (labels.some(pt => Math.abs(pt.x - x) < 103 && Math.abs(pt.y - y) < gap - 0.1)) y += gap
      labels.push({ x, y })
      el.style.transform = 'translate(' + Math.round(x) + 'px,' + Math.round(y) + 'px) translate(-50%,0)'
    }
    for (const hit of this.floats) {
      hit.time += dt
      if (hit.time >= hit.life) {
        hit.el.remove()
        continue
      }
      const u = hit.time / hit.life
      const { x, y } = stage.project(hit, hit.y + u * 1.55)
      hit.el.style.transform =
        'translate(' +
        Math.floor(x + hit.dx * (0.59 + u)) +
        'px,' +
        Math.floor(y) +
        'px) translate(-50%,-50%) scale(' +
        (1 + 0.51 * Math.exp(-u * 7)) +
        ')'
      hit.el.style.opacity = String(clamp((1 - u) * 2.15))
    }
    this.floats = this.floats.filter(h => h.time < h.life)
  }
}
