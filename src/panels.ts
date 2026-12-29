import { saveDestination } from './pilgrimage'
import { RealmUI, inscription } from './realmUI'
import { $, fmt } from './common'
import { button, icon, tile } from './icons'
import { castKeys, regions, rank, skills, spellIds, slotNames, sets, rarity, rarityColor, bosses } from './data'
import {
  frontier,
  wishesDone,
  points,
  gearName,
  cost,
  price,
  describe,
  affixes,
  type Gear,
  type HeroSave,
} from './gear'
import { letters, readLines, headings } from './letters'
import { books, chapterLabel, endingTitles, names, finale, type Line } from './story'
import { roads, closestSite } from './route'
import { places } from './land'
import { StableUI } from './stableUI'
import { MirrorUI } from './mirrorUI'
import { stages, stageOf } from './regalia'
import { Chart } from './chart'
import { atlas } from './atlas'
import { isThunder, thunderNote, eraLevels, nextArt, threshold } from './data'
import type { Game } from './sim'
import { Hud } from './hud'
import { backup, readBackup, LocalSave, volumes } from './storage'
export type Menu =
  | 'stable'
  | 'realm'
  | 'mirror'
  | 'world'
  | 'local'
  | 'bag'
  | 'arts'
  | 'map'
  | 'pause'
  | 'help'
  | 'journal'
  | 'volumes'
  | 'result'
  | ''
const btn = (k: string, s: string, primary = false, disabled = false) =>
  `<button class="${primary ? 'primary' : 'minor'}" data-do="${k}" ${disabled ? 'disabled' : ''}>${s}</button>`
const tint = (g: Gear) => rarityColor[g.quality]
const label = (g: Gear) => `<span style="color:${tint(g)}">${gearName(g)}</span>`
const currency = (n: number) => `<span class="currency">${icon('coin', 17)} ${n}</span>`
const plus = (n: number) => (n > 0 ? '+' + n : String(n))
const glyph = (g: Gear) => tile(g.slot + 4 * g.set, true)
const time = (s: number) => Math.floor(s / 60) + ' 分 ' + Math.floor(s % 60) + ' 秒'
export interface PanelRouter {
  redraw: () => void
  reset: (i: number, c: number) => void
  home: () => void
  release: () => void
  warning: () => string
  slot: () => number
  restore: (data: HeroSave) => void
}
export class Panels {
  menu: Menu = ''
  realmUI=new RealmUI(this)
  chart = new Chart()
  stable = new StableUI()
  mirror = new MirrorUI()
  item = 0
  spell = 1
  thunderOnly = false
  filter = -1
  from: Menu = ''
  page = 0
  chapter = 0
  site = 0
  confirm = ''
  cycle = 0
  pending?: HeroSave
  constructor(
    public game: Game,
    public hud: Hud,
    public router: PanelRouter
  ) {}
  open(menu: Menu) {
    const g = this.game
    if (['world', 'local', 'map', 'realm', 'journal', 'stable'].includes(menu)) g.autoHunt.stop()
    if (menu === 'journal') {
      this.chapter = g.index
      this.cycle = 0
    }
    if (menu === 'stable') this.stable.reset(g)
    if (menu === 'mirror') this.mirror.reset(g, this.mirrorSubject())
    if (menu === 'world') this.chart.reset()
    if (menu === 'local') this.site = closestSite(g.journey.route, g.journey.target).id
    if (menu === 'map') this.cycle = g.save.cycle
    if (menu === 'arts') {
      this.spell = g.save.spellbook[0] ?? 1
      this.thunderOnly = false
    }
    if (menu === 'help') this.from = this.menu
    if (menu === 'bag') {
      if (!g.inCombat) g.collect()
      this.filter = -1
      this.page = 0
      this.item = g.save.stash[0]?.uid || g.save.items.find(Boolean)?.uid || 0
    }
    this.hud.dismissToast()
    this.pending = undefined
    this.confirm = ''
    this.menu = menu
    this.router.release()
    this.render()
  }
  close() {
    if(this.menu==='realm'&&this.realmUI.ritual){this.realmUI.ritual='';this.render();return}
    if(this.menu==='realm'&&this.realmUI.back){this.realmUI.back=false;this.menu='bag';this.render();return}
    if (this.menu === 'mirror') {
      this.menu = 'bag'
      this.render()
      return
    }
    if (this.confirm) {
      this.pending = undefined
      this.confirm = ''
      this.render()
      return
    }
    if (this.menu === 'help' && this.from === 'pause') {
      this.open('pause')
      return
    }
    if (this.menu === 'volumes' || (this.menu === 'help' && !$('cover').hidden)) {
      this.open('')
      return
    }
    if (this.game.mode === 'clear' || this.game.mode === 'fallen') {
      this.open('result')
      return
    }
    this.open('')
  }
  show(title: string, body: string, info = '', wide = false, back = true) {
    $('screen').hidden = false
    $('screen').innerHTML =
      `<section aria-label="${title}" class="panel ${wide ? 'wide' : ''}" role="dialog" aria-modal="true">
      <header><h2>${title}</h2>${info ? '<div>' + info + '</div>' : ''}
      ${back ? button('close', '关闭', icon('close', 23), 'close') : ''}</header>
      <div class="sheet">${body}</div>
    </section>`
  }
  render() {
    $('tip').hidden = true
    if (!this.menu) {
      $('screen').hidden = true
      $('screen').replaceChildren()
      return
    }
    const g = this.game,
      s = g.save
    if(this.menu==='realm')this.realmUI.render()
    if (this.menu === 'stable') this.stable.render(g, this.router.redraw)
    if (this.menu === 'mirror') this.mirror.render(g, this.mirrorSubject(), this.router.redraw)
    if (this.menu === 'bag') this.bag()
    if (this.menu === 'arts') this.arts()
    if (this.menu === 'map') this.map()
    if (this.menu === 'world') {
      this.show(
        '九域舆图',
        this.chart.html(g),
        '行迹　' + g.wild.visits.filter(Boolean).length + ' / ' + g.wild.visits.length,
        true
      )
      this.chart.draw(g, () => this.render())
    }
    if (this.menu === 'local') this.show('游历图', atlas(g, this.site), g.journey.short, true)
    if (this.menu === 'journal') this.journal()
    if (this.menu === 'result') this.result()
    if (this.menu === 'volumes') {
      if (this.confirm.startsWith('volume-')) {
        const target = volumes[Number(this.confirm.slice(7))]
        this.show(
          '本次进度尚未保存',
          `
        <p class="story">卷${volumes[this.router.slot()]} · ${saveDestination(g.snapshot()) ?? books[g.snapshot().stage].title} · ${s.level} 级</p>
        <p class="explain">进度仅留在当前页面。切换到卷${target}会丢失未保存的进度，请先导出备份。</p>
        <div class="action-list">${btn('export', '导出存档', true)}${btn('cancel', '取消')}${btn('drop-progress', '放弃本次进度并切换')}</div>`
        )
        return
      }
      const entries = LocalSave.list()
        .map(({ data: v, active, locked, label }, i) => {
          const ch = v.stage
          const subject = locked
            ? '无法读取'
            : !active
              ? '新的旅程'
              : (saveDestination(v) ?? books[ch].title) + ' · ' + rank(v.level) + ' ' + v.level + ' 级'
          const hint = locked
            ? '此存档不会被覆盖'
            : !active
              ? '从照水镇起步'
              : '第 ' +
                (v.cycle + 1) +
                ' 重天　灯愿 ' +
                wishesDone(v) +
                ' / 8　' +
                (v.ending ? endingTitles[v.ending - 1] : '主线 ' + (frontier(v) + 1) + ' / 8 章')
          return `<button class="volume ${i === this.router.slot() ? 'selected' : ''}" data-do="volume-${i}" ${locked ? 'disabled' : ''}>
          <i class="landscape loc${ch}"></i><div><b>卷${label}　${subject}</b><small>${hint}</small></div>${i === this.router.slot() ? icon('check') : icon('right')}</button>`
        })
        .join('')
      this.show(
        '选择存档',
        '<div class="volumes">' +
          entries +
          '</div><p class="explain">每卷独立保存。选择空白卷后点击「初入灯市」，即可另开一段旅程。</p>'
      )
    }
    if (this.menu === 'pause') {
      const data = this.pending,
        warning = this.router.warning()
      this.show(
        '稍歇片刻 · 卷' + volumes[this.router.slot()],
        `
        <p class="story">${saveDestination(g.snapshot()) ?? books[g.index].title}　·　${rank(s.level)} ${s.level} 级　·　斩妖 ${s.kills}</p>
        <div class="action-list">${btn('close', '继续旅程', true)}${btn('help', '操作指南')}${btn('realm', '五界图 · 副本')}${btn('home', warning ? '返回山门' : '存档并返回山门')}</div>
        <div class="actions backups">${btn('export', '导出存档')}${btn('import', '导入存档')}</div>
        <p class="explain">${warning ? '自动存档不可用。' + warning : '角色、装备、灯愿与任务自动保存。未完成的战斗或对话从这一小段开头继续。'}</p>
        ${
          data
            ? `<div class="ask"><section><h3>读入这份存档？</h3>
          <p>${rank(data.level)} ${data.level} 级　·　第 ${data.cycle + 1} 重天　·　${saveDestination(data) ?? regions[data.stage].name}</p>
          <p>装备 ${data.stash.length + data.items.filter(Boolean).length} 件　·　灵石 ${data.stones}</p>
          <p class="explain">${warning ? '仅替换本次游戏进度。自动存档仍不可用。' : '将替换当前角色进度和本地存档。若要保留，请先取消并导出当前存档。'}</p>
          <div class="actions">${btn('cancel', '取消')}${btn('agree', '确认读入', true)}</div>
        </section></div>`
            : ''
        }`
      )
    }
    if (this.menu === 'help') {
      const keys = [
        ['W A S D', '移动，或按住鼠标右键前往指向位置'],
        ['左键 / J', '按住连斩，优先攻击鼠标附近的妖兽'],
        ['1 2 3 4 R', '释放法术，指向敌人可优先锁定'],
        ['U', '自动挂机 · 在附近轮流刷怪、放技能、服丹和拾取装备。再按一次、移动或手动出招即可停止'],
        ['空格 / Q', '向前闪避 / 服用还灵丹'],
        ['E / 回车', '靠近后互动、继续对话。按 1–3 选择回应'],
        ['C', '坐骑谱 · 拖动旋转，按 1–5 预览，回车骑乘。战斗时下骑，保留出战天赋'],
        ['X / Z', '上骑或下骑 / 换下一只坐骑。空中也能换乘'],
        ['Shift', '骑乘升空、御剑或落地。仙界可在空中作战，其余地界出招时落地'],
        ['Y', '五界图 · 查地图、挑战副本、传承神通。完成人间八章后可拆信飞升'],
        ['G', '九域舆图 · 设路标自己走，或御剑前往。点亮驿镇和石碑后可传送'],
        ['V / L', '开启或停止引路 / 行记、灯愿与风雷试炼'],
        ['B K M', '行囊换装 / 修炼功法 / 山海图'],
        ['N', '游历图 · 点选地点引路或乘风返回'],
        ['O', '切换第三人称与俯视。近景拖动可转镜，手机用右半屏，左半屏控制移动'],
        ['T', '空闲时近看正脸，拖动环视、双指缩放，再按返回。领悟或查看功法时试招'],
        ['[  ]', '绕角色旋转镜头，也可用鼠标中键拖动。按 − 或 ＋ 调距离'],
        ['滚轮', '调整镜头远近，按 E 拾取战利品'],
        ['Esc / F', '暂停或返回 / 切换全屏'],
      ]
      this.show(
        '操作指南',
        `
        <div class="guide">${keys.map(([key, desc]) => `<div><kbd>${key}</kbd><span>${desc}</span></div>`).join('')}</div>
        <p class="explain">在五界野外点「自动挂机」，会御剑寻找附近的巡逻妖群，清空后等它们陆续刷新。新装备只补空位，其余收入行囊。挂机期间不会推进剧情或进入副本。暂停菜单会暂停挂机，阵亡、返回山门或读档会结束挂机。</p>
        <p class="explain">在人间大地图选「推荐历练」，先清门外妖群，战后打开行囊换装。再攻妖寨夺地品装备，挑战妖王夺天品。怪群、妖寨、妖王分别在 36、75、150 秒后重聚。</p><p class="explain">八只以上群妖近身，1、2 级可按 2 或点「借雷破围」削弱群妖，长按普攻收尾。3 级领悟完整的紫霄神雷，可在功法中修炼。打不过可拉远脱战。</p>
        <div class="actions">${btn('close', '知道了', true)}</div>`
      )
    }
  }
  result() {
    const g = this.game,
      s = g.save,
      win = g.mode === 'clear',
      all = g.index === 7 && win
    const warning = this.router.warning()
    if(g.voyage.active){
       const v=g.voyage
       this.show('暂且休整',`<p class="story">${v.place} · ${v.badge}</p>
         <p class="explain">${v.run?'已清房间和奖励保留。再次挑战从本层起点开始。':'已获装备和修为都已保留。'}　${v.details}</p>
         <div class="actions">${btn('bag','整备')}${btn('arts','功法')}${btn('retry',v.run?'本层再战':'返回驿站',true)}${v.run?btn('abandon','离开副本'):''}</div>`, '',false,false)
       return
    }
    const story = win && g.journey.wasClear
    const title = story
      ? all
        ? endingTitles[s.ending - 1]
        : books[g.index].title + ' · 章终'
      : win
        ? '试炼告捷'
        : '暂且休整'
    const unbroken = new Set([...s.stash, ...s.items])
    const best = g.rewards
      .filter(it => unbroken.has(it))
      .sort((a, b) => b.quality - a.quality)
      .slice(0, 4)
    const danger = !win && g.wild.threat()
    const tip = danger
      ? '战力 ' +
        g.stat.power +
        '，此战建议 ' +
        danger.rating +
        '。' +
        (g.box.bestGain() > 0
          ? '行囊有更强的装备。'
          : danger.rating > g.stat.power || danger.level > s.level
            ? '先在人间大地图选「推荐历练」。'
            : '闪出红圈，气血低时服丹。')
      : ''
    const label = story
      ? all
        ? '归灯 · 终章　　灯愿 ' + wishesDone(s) + ' / 8'
        : books[g.index].recap
      : win
        ? g.bossData.name + ' 已平息'
        : !g.journey.encounter
          ? tip + '修为与战利品均已保留。'
          : '修为、装备和已完成的任务都已保留。整备后再战。'
    const more = g.unlocked((g.index + 1) % 8, s.cycle + (all ? 1 : 0))
    this.show(
      title,
      `
      <div class="chapter-print loc${g.index} landscape" ${story && all ? 'style="--view:var(--end' + s.ending + ')"' : ''}></div><p class="story">${label}</p>
      <div class="results">
        <strong>修为 <b>${s.level} 级</b></strong><strong>灵石 <b>+${g.earnedStones}</b></strong><strong>战利品 <b>${g.rewards.length}</b></strong>
      </div>
      <div class="spoils">${best.map(t => `<button data-do="show-${t.uid}" style="color:${tint(t)}"><span>${glyph(t)}</span>${gearName(t)}</button>`).join('')}</div>
      <div class="actions">${btn('bag', '行囊')}${btn('arts', '功法')}${btn('journal', '行记')}${btn('map', '山海图')}</div>
      <div class="actions">${win && more ? btn('next', all ? '挑战下一重天' : story ? '下一章 · ' + books[g.index + 1].title + '　→' : '前往' + regions[g.index + 1].name, true) : btn('retry', win ? '重返此地' : g.journey.encounter ? '从任务点再战' : '回到' + places[g.wild.save.home].name, true)}
      ${all?btn('new-scroll','五界续篇 · 江小弦的信',true):''}
      ${win || warning ? btn('home', warning ? '返回山门' : '存档返回') : ''}</div>
      ${warning ? '<p class="explain">自动存档不可用。进度仅留在当前页面，退出前请导出。</p><div class="actions">' + btn('export', '导出存档', true) + '</div>' : ''}
    `,
      time(g.time),
      false,
      false
    )
  }
  bag() {
    const g = this.game,
      s = g.save,
      box = g.box
    const all = this.visibleItems()
    const pageSize = 20,
      pages = Math.max(1, Math.ceil(all.length / pageSize))
    this.page = Math.min(pages - 1, this.page)
    const visible = all.slice(this.page * pageSize, (this.page + 1) * pageSize)
    const selected = this.selected()
    const stat = g.stat,
      gain = box.bestGain()
    const worn = (it: Gear) => s.items[it.slot] === it
    const grid = (
      it: Gear,
      sl = false
    ) => `<button data-do="inspect-${it.uid}" aria-label="${gearName(it)}　${it.level} 级" title="${gearName(it)}　${it.level} 级 · ${rarity[it.quality]} · ${stages[stageOf(it.level)].name}" class="item ${it.uid === this.item ? 'active' : ''}" style="--color:${tint(it)};--light:#${stages[stageOf(it.level)].glow.toString(16).padStart(6, '0')};--gleam:${Math.min(1, 0.19 + 0.114 * stageOf(it.level) + it.quality * 0.051 + it.plus * 0.017)}">
      ${glyph(it)}${it.lock ? '<i class="lock">' + icon('lock', 12) + '</i>' : ''}
      ${!sl && box.compare(it) > 0 ? '<em>' + icon('arrow', 16) + '</em>' : ''}
      <small>${sl ? slotNames[it.slot] + ' ' + it.level : it.plus ? it.level + '<span>级 </span><b>+' + it.plus + '</b>' : it.level + '级'}</small>
    </button>`
    let detail =
      this.filter === 4
        ? '<div class="empty">行囊中暂无震泽装备<br>到惊雷荒野寻宝，或 3 级后挑战风雷试炼</div>'
        : '<div class="empty">暂无此类装备<br>入境斩妖，收集仙家法器</div>'
    if (selected) {
      const it = selected,
        change = box.compare(it),
        set = sets[it.set],
        count = stat.count[it.set]
      const compare = s.items[it.slot]
      detail = `<div class="info-main">
        <div class="item-title"><button class="item fit-item" data-do="mirror" style="--color:${tint(it)}">${glyph(it)}<small>${worn(it) ? '查看' : '试穿'}</small></button>
          <div><h3>${label(it)}</h3><small>${it.level} 级 · ${rarity[it.quality]} · ${slotNames[it.slot]} · ${stages[stageOf(it.level)].name}</small></div>
        </div>
        <p class="impact ${change < 0 ? 'loss' : ''}">${worn(it) ? '已穿戴' : '战力 ' + plus(change)}　${it.quality > 0 ? '词缀 · ' + affixes[it.affix] : ''}</p>
        <p class="attributes">${describe(it)}</p>
        ${inscription(it,g)}
        <div class="bonus"><b>${set.name}套装　${count} / 4</b><p class="${count >= 2 ? 'on' : ''}">二件 · ${set.two}</p><p class="${count >= 4 ? 'on' : ''}">四件 · ${set.four}</p></div>
        ${!worn(it) && compare ? `<div class="compare">当前　${label(compare)}<p>${describe(compare)}</p></div>` : ''}
        </div>
        <div class="tools">
          ${!worn(it) ? btn('equip', '穿戴', true) : ''}
          ${btn('refine', it.plus >= 10 ? '强化已满' : '强化 ' + currency(cost(it)), worn(it), it.plus >= 10 || s.stones < cost(it))}
          ${btn('lock', it.lock ? '解锁' : '锁定')}
          ${!worn(it) ? btn('salvage', '分解 +' + price(it), false, it.lock) : ''}
        </div>`
    }
    const low = this.low()
    const ask =
      this.confirm === 'salvage'
        ? selected && '分解「' + gearName(selected) + '」可得 ' + price(selected) + ' 灵石。'
        : this.confirm === 'batch'
          ? '分解 ' +
            low.length +
            ' 件未锁定、未强化且不能提升战力的凡品和灵品，获得 ' +
            low.reduce((sum, t) => sum + price(t), 0) +
            ' 灵石。'
          : ''
    this.show(
      '行囊',
      `
      <div class="statline"><strong>战力 ${stat.power}</strong><span>攻击 ${stat.atk}</span><span>防御 ${fmt(stat.def)}</span><span>气血 ${stat.life}</span><span>暴击 ${stat.crit}%</span><span>灵力 ${stat.mp}</span><span>减冷却 ${Math.round((1 - stat.cd) * 100)}%</span></div>
      <div class="columns">
      <div class="storage">
        <div class="equipped">${s.items.map((it, i) => (it ? grid(it, true) : `<span class="vacant">${slotNames[i]}</span>`)).join('')}</div>
        <div class="filters">${['全部', ...slotNames, '震泽'].map((t, i) => `<button data-do="sort-${i}" class="${i - 1 === this.filter ? 'selected' : ''}">${t}</button>`).join('')}</div>
        <div class="squares">${visible.map(it => grid(it)).join('')}${'<span></span>'.repeat(pageSize - visible.length)}</div>
        <div class="pages">${btn('prev-page', '‹', false, this.page === 0)} ${this.page + 1} / ${pages}　共 ${all.length} 件 ${btn('next-page', '›', false, this.page + 1 === pages)}</div>
      </div>
      <div class="detail">${detail}</div>
      </div>
      <div class="actions">${btn('batch', '批量分解', false, !low.length)}${btn('best', '一键换装' + (gain ? ' +' + gain : ''), true, !s.stash.length)}</div>
      ${ask ? `<div class="ask"><section><h3>确认分解</h3><p>${ask}</p><div class="actions">${btn('cancel', '取消')}${btn('agree', '确认分解', true)}</div></section></div>` : ''}
    `,
      `<span class="fit-tools"><button class="minor" data-do="mirror">${icon('mirror', 18)} 试衣镜</button>${currency(s.stones)}</span>`,
      true
    )
  }
  low() {
    return this.game.save.stash.filter(it => !it.lock && it.quality < 2 && !it.plus && this.game.box.compare(it) <= 0)
  }
  visibleItems() {
    return this.game.save.stash.filter(
      it => this.filter === -1 || (this.filter === 4 ? it.set === 4 : it.slot === this.filter)
    )
  }
  // A filter can leave no bag selection while the hero is still wearing gear.
  private mirrorSubject() {
    return this.selected() ?? this.game.save.items.find(Boolean) ?? null
  }
  selected() {
    return [...this.game.save.stash, ...this.game.save.items].find(it => it?.uid === this.item) || null
  }
  arts() {
    const g = this.game,
      s = g.save,
      id = this.spell,
      skill = skills[id],
      level = s.talents[id]
    const ready = skill.lv <= s.level
    const ids = this.thunderOnly ? spellIds.filter(isThunder) : spellIds
    this.show(
      '功法',
      `
      <div class="columns codex">
        <div class="scrolls">
          <nav class="element-tabs">
            <button data-do="elements" class="${this.thunderOnly ? '' : 'chosen'}">全部 · 20</button>
            <button data-do="electric" class="${this.thunderOnly ? 'chosen' : ''}">雷法 · 8</button>
            <button data-do="stormset" title="优先装上当前选中的雷法，再补齐已领悟的雷法" ${s.level < 3 ? 'disabled' : ''}>雷法配装</button>
          </nav>
        <div class="spells">${ids
          .map(k => {
            const n = s.spellbook.indexOf(k),
              locked = s.level < skills[k].lv
            return `<button class="spell ${k === id ? 'active' : ''} ${locked ? 'locked' : ''}" data-do="read-${k}">
            ${tile(k)}<span>${skills[k].name}<small>${locked ? skills[k].lv + ' 级领悟' : s.talents[k] + ' / 5 重'}</small></span>
            ${locked ? icon('lock', 15) : n >= 0 ? '<kbd>' + castKeys[n] + '</kbd>' : ''}</button>`
          })
          .join('')}</div></div>
        <div class="detail spell-info">
          <div class="info-main"><div class="item-title">${tile(id)}<div><h3>${skill.name}</h3><small>${ready ? '修炼 ' + level + ' 重' : skill.lv + ' 级领悟'}</small></div></div>
          <p class="impact">灵力 ${skill.cost}　冷却 ${fmt(g.cooldown(id))} 秒</p>
          <p class="attributes">${skill.desc}</p>
          ${isThunder(id) ? '<p class="marks-note">' + (g.stat.count[4] === 4 ? thunderNote.replace('三道', '两道') : thunderNote) + '</p>' : ''}
          <p class="bonus">${id === 9 ? '护盾与伤害' : '伤害'}加成 +${level * 16}%　每重提升 16%</p>
          <div class="study-actions">${btn('train', level === 5 ? '已至圆满' : '修炼 · 1 悟性', true, !ready || level === 5 || points(s) === 0)}
          ${ready ? btn('preview', g.inCombat ? '战后试招' : '试招　T', false, g.inCombat) : ''}</div>
          </div>
          <p class="assign">${!ready ? '升至 ' + skill.lv + ' 级后领悟' : s.spellbook.length < 5 ? '前五门法术自动装配，可交换位置' : '选择下方键位装配'}</p>
          <div class="slots">${s.spellbook.map((it, i) => `<button class="${it === id ? 'active' : ''}" title="${skills[it].name}" data-do="bind-${i}" ${ready ? '' : 'disabled'}>${tile(it)}<kbd>${castKeys[i]}</kbd></button>`).join('')}</div>
        </div>
      </div>
      <p class="explain">${s.level < 99 ? '修为 ' + s.exp + ' / ' + threshold(s.level) + '　' : ''}${nextArt(s.level) ? '下一招 · ' + skills[nextArt(s.level)!].name + '（' + skills[nextArt(s.level)!].lv + ' 级）' : '功法已尽数领悟'}　升级获得 1 点悟性。</p>`,
      `可用悟性　${points(s)}`,
      true
    )
    const list = $('screen').querySelector<HTMLElement>('.spells')!
    const sel = list.querySelector<HTMLElement>('.active')
    if (sel && sel.offsetTop + sel.offsetHeight > list.clientHeight)
      list.scrollTop = sel.offsetTop - list.clientHeight + sel.offsetHeight + 4
  }
  journal() {
    const g = this.game,
      s = g.save,
      j = g.journey,
      i = this.chapter,
      story = books[i],
      f = frontier(s)
    const done = i < f,
      here = i === g.index && s.cycle === 0,
      now = story.steps[s.step]
    const index = books
      .map(
        (b, k) =>
          `<button data-do="chapter-${k}" class="${i === k ? 'selected' : ''}" ${k > f ? 'disabled' : ''}><i>${regions[k].chapter}</i>${k > f ? '尚未抵达' : b.title}<span>${k > f ? icon('lock', 14) : s.wishes[k] === 2 ? icon('star', 16) : k < f ? icon('check', 17) : '今'}</span></button>`
      )
      .join('')
    const lines = (ls: Line[]) => ls.map(([n, t]) => `<p><b>${names[n]}</b>${j.dialogueText(t)}</p>`).join('')
    const moments = story.steps
      .slice(0, done ? story.steps.length : s.step)
      .map(q => {
        const letter = letters[i].indexOf(q)
        if (letter >= 0 && (s.retell[i] ? letter >= s.retell[i] - 1 : !s.oaths[i] && (done || now.at[0] === 3)))
          return ''
        const reply =
          q.type === 'riddle'
            ? q.choices?.find(r => !r.retry)
            : q.choices?.[(q.type === 'oath' ? s.oaths[i] : s.choices[i]) - 1]
        return `<details><summary>${q.action}</summary>${lines(readLines(q, i, s.oaths))}${reply ? '<p class="selected-reply">' + reply.text + ' · ' + reply.note + '</p>' + lines(reply.response) : ''}</details>`
      })
      .filter((_, k) => story.steps[k].lines.length)
      .join('')
    const progress = done ? story.recap : story.intro
    const current = done ? '本章已完结' : now.action
    const task = done
      ? ''
      : now.type === 'hunt'
        ? '到达后准备战斗'
        : now.type === 'boss'
          ? '靠近试炼入口迎战'
          : now.label
    const recall = i === 7 && s.ending && !j.escort && !j.encounter && g.mode !== 'fallen'
    const guide = here && j.ready
    const willing = j.sideOpen && !j.escort
    const wish = s.wishes[i]
    const lights =
      wish === 2
        ? '信物 · ' + story.wish.gift
        : !done && s.step === 0
          ? '先和镇上的人交谈'
          : '去' + roads[i].sites[4].name + '，替故人完成心愿。'
    const returnTo = f < 8 && f !== i ? btn('enter-' + f, '回主线') : ''
    this.show(
      '行记',
      `
      <div class="journal">
        <aside>${index}</aside>
        <div class="pagesheet">
          <div class="chapter-print landscape loc${i}"><h3>${chapterLabel(i)}</h3></div>
          <p>${progress}</p>
          <section class="entry">
            <header><b>${current}</b><small>${done ? '已完成' : s.step + 1 + ' / ' + story.steps.length}</small></header>
            <div>${done ? regions[i].name + ' · 可回访试剑石挑战首领' : roads[i].sites[now.at[0]].name + ' · ' + (here && (j.encounter || j.escort || s.seals) ? j.instruction : task)}</div>
            ${guide ? btn('track', j.retelling ? '继续雷笺' : done ? '前往试剑石' : '主线引路', true) : ''}
            ${recall ? btn('recall', '终章回想 · 重选结局') : ''}
          </section>
          ${
            done || letters[i].includes(now) || s.oaths[i]
              ? `<section class="entry optional">
            <header><b>雷笺 · ${headings[i]}</b><small>${s.retell[i] ? '补走中' : s.oaths[i] ? (s.oaths[i] === 1 ? '鸣弦' : '护弦') : done ? '可补走' : '途中'}</small></header>
            <div>${s.retell[i] ? letters[i][s.retell[i] - 1].action : s.oaths[i] ? letters[i].find(q => q.type === 'oath')!.choices![s.oaths[i] - 1].note : done ? '回访本章，可补走江小弦的驿路。' : '与江小弦追查十年前的急信。'}</div>
            ${here && j.canRetell ? btn('retell', '补走雷笺') : ''}
          </section>`
              : ''
          }
          <section class="entry optional">
            <header><b>灯愿 · ${story.wish.title}</b><small>${wish === 2 ? '已完成' : wish === 1 ? '可领取' : '支线'}</small></header>
            <div>${lights}</div>
            ${guide && willing ? btn('side', wish === 1 ? '拾回灯愿' : '支线引路') : ''}
            ${wish === 2 ? '<details><summary>回看这份灯愿</summary>' + lines([...story.wish.request, ...story.wish.reply]) + '</details>' : ''}
          </section>
          ${
            i === g.index
              ? `<section class="entry tempest-entry">
            <header><b>${j.tempest.title}</b><small>${j.escort ? '护送结束后开放' : j.tempest.open ? j.tempest.pactName : '3 级开启'}</small></header>
            <div>${j.tempest.forecast}　·　必得 ${j.tempest.reward}</div>
            ${j.ready && j.tempest.open ? btn('challenge', j.tempest.pact ? '前往雷阵' : '前往风雷台') : ''}
          </section>`
              : ''
          }
          ${!here || !j.ready ? '<div class="actions">' + (!here ? btn('enter-' + i, done ? '回访此章' : '继续主线', true) : '') + returnTo + '</div>' : ''}
          ${i === g.index && j.roaming.length ? `<section class="entry optional"><header><b>游猎 · 四方妖踪</b><small>尚余 ${j.roaming.length} 队</small></header><div>到游历图红剑处出招，每队掉指定部位，最后一队必掉天品。跨区保留进度。换章、换重天、力竭重来或读档后，四队重聚。</div>${btn('local', '查看游历图')}</section>` : ''}
          ${moments ? '<h4>沿途旧事</h4>' + moments : ''}
          ${i === 7 && s.ending ? '<details><summary>终章 · ' + endingTitles[s.ending - 1] + '</summary>' + lines(finale(s.ending, s.choices, s.wishes, s.oaths)) + '</details>' : ''}
        </div>
      </div>
      <p class="explain">灯愿可以回头补寻。集齐四份，终章会多一个选择。点击旧事可重读对白。</p>`,
      `灯愿　${wishesDone(s)} / 8`,
      true
    )
    // Rebuilding the panel resets horizontal scroll. Keep the selected chapter in view.
    const rail = $('screen').querySelector<HTMLElement>('.journal aside')!
    const selected = rail.querySelector<HTMLElement>('.selected')!
    if (rail.scrollWidth > rail.clientWidth)
      rail.scrollLeft =
        selected.getBoundingClientRect().left -
        rail.getBoundingClientRect().left -
        (rail.clientWidth - selected.offsetWidth) / 2
  }
  map() {
    const g = this.game,
      cycle = this.cycle,
      s = g.save
    const list = regions
      .map((r, i) => {
        const open = g.unlocked(i, cycle),
          cur = g.index === i && cycle === s.cycle
        const info = cur ? '所在' : s.clears[i] > cycle ? '已破' : open ? '已解锁' : '未解锁'
        return `<button data-do="enter-${i}" class="region ${cur ? 'current' : ''} ${open ? '' : 'locked'}" ${open ? '' : 'disabled'}>
        <span class="landscape loc${i}"></span>
        <span class="place"><small>第${r.chapter}章 · ${r.level + cycle * eraLevels} 级</small>
        <strong>${i <= frontier(s) ? books[i].title : r.name}</strong><span>${i <= frontier(s) ? r.name : bosses[i].name} <b class="set-tag">${sets[r.relic].name}</b></span></span>
        <em>${!open ? icon('lock', 12) : ''}${info}</em></button>`
      })
      .join('')
    this.show(
      '山海图',
      `<div class="locations">${list}</div>
      <div class="map-footer"><span>${g.journey.short}　·　${g.journey.instruction}</span>${btn('world', '九域舆图　G')}${btn('local', '游历图　N')}</div>
      <p class="explain">已完成章节可回去寻灯或再战。主线进度保留，未完成的战斗会重置。首领必掉标注套装的天品装备。</p>
      ${this.confirm.startsWith('enter') ? `<div class="ask"><section><h3>前往${regions[+this.confirm.split('-')[1]].name}</h3><p>${g.journey.escort ? '本段护送需从头开始。' : '本场战斗需从头开始。'}保留已获修为和装备，确认前往？</p><div class="actions">${btn('cancel', '取消')}${btn('agree', '前往', true)}</div></section></div>` : ''}`,
      `<div class="pages">${btn('prev-cycle', '‹', false, cycle === 0)}第 ${cycle + 1} 重天${btn('next-cycle', '›', false, !g.unlocked(0, cycle + 1))}</div>`,
      true
    )
  }
  handle(action: string) {
    const g = this.game,
      box = g.box,
      s = g.save,
      sel = this.selected()
    const parts = action.split('-'),
      n = +parts[1]
    if (action === 'close' || action === 'cancel') {
      this.close()
      return
    }
    if(this.menu==='realm'&&this.realmUI.handle(action))return
    if(this.menu==='bag'&&parts[0]==='inscribe'&&sel){this.realmUI.open(3,undefined,sel);return}
    if(action==='new-scroll'&&g.save.ending&&g.mode==='clear'){
      this.router.reset(g.index,s.cycle)
      g.voyage.travel(1)
      return
    }
    if(this.menu==='result'&&g.voyage.active&&['retry','abandon'].includes(action)){
      if(action==='retry')g.voyage.retry()
      else g.voyage.exit()
      this.open('')
      return
    }
    if(action==='realm'||(g.voyage.active&&['world','map','local','journal'].includes(action))){
      if(this.confirm)return
      if(this.menu==='realm'&&action==='realm')this.close()
      else this.realmUI.open(action==='world'?1:action==='journal'?4:undefined)
      return
    }
    if (this.confirm && action !== 'agree' && action !== 'export') return
    if (this.menu === 'bag' && action === 'mirror') {
      this.open('mirror')
      return
    }
    if (this.menu === 'mirror') {
      if (action === 'bag') {
        this.close()
        return
      }
      if (action === 'mirrorwear' && this.mirror.mode === 1 && this.mirror.tryable(g, sel)) {
        this.menu = 'bag'
        this.handle('equip')
        return
      }
      this.mirror.handle(g, sel, action)
      this.render()
      return
    }
    if (action === 'volumes' && !$('cover').hidden) {
      this.open('volumes')
      return
    }
    if (['place', 'walk', 'return'].includes(parts[0]) && this.menu === 'local' && g.journey.route.sites[n]) {
      if (parts[0] === 'place') {
        this.site = n
        this.render()
      } else if (g.journey.travel(n, parts[0] === 'return')) this.close()
      return
    }
    if (
      this.menu === 'world' &&
      this.chart.handle(
        g,
        action,
        () => this.render(),
        () => this.close()
      )
    )
      return
    if (
      this.menu === 'stable' &&
      this.stable.handle(
        g,
        action,
        () => this.render(),
        () => this.close()
      )
    )
      return
    if (['stable', 'world', 'local', 'bag', 'arts', 'map', 'journal', 'pause', 'help'].includes(action)) {
      if (action === this.menu) this.close()
      else this.open(action as Menu)
      return
    }
    if (parts[0] === 'chapter' && n >= 0 && n < 8 && n <= frontier(s)) {
      this.chapter = n
      this.render()
      return
    }
    if (action === 'challenge' && g.journey.tempest.open && g.journey.ready) {
      this.close()
      g.journey.tempest.guide()
      return
    }
    if (action === 'retell') {
      if (g.journey.retell()) this.close()
      return
    }
    if (action === 'recall') {
      g.journey.recall()
      if (g.journey.scene) this.open('')
      return
    }
    if (action === 'track' || action === 'side') {
      if (!g.journey.ready || (action === 'side' && !g.journey.sideOpen)) return
      this.close()
      g.journey.guide(action === 'side')
      return
    }
    if (action === 'home') {
      this.router.home()
      return
    }
    if (action === 'export') {
      backup(g)
      return
    }
    if (action === 'import') {
      const input = document.createElement('input')
      input.type = 'file'
      input.accept = '.json,application/json'
      input.onchange = async () => {
        const file = input.files?.[0]
        if (!file) return
        try {
          const data = await readBackup(file)
          if (this.menu !== 'pause') return
          this.hud.dismissToast()
          this.pending = data
          this.confirm = 'import'
          this.render()
        } catch (e) {
          this.hud.toast(e instanceof Error ? e.message : '无法读入存档')
        }
      }
      input.click()
      return
    }
    if (action === 'agree' && this.confirm === 'import' && this.pending) {
      this.router.restore(this.pending)
      return
    }
    if (action === 'retry') {
      this.router.reset(g.index, s.cycle)
      return
    }
    if (action === 'next') {
      this.router.reset((g.index + 1) % 8, s.cycle + (g.index === 7 ? 1 : 0))
      return
    }
    if (parts[0] === 'enter') {
      if (!g.unlocked(n, this.cycle)) return
      if (n === g.index && this.cycle === s.cycle && g.mode === 'ready') {
        this.close()
        return
      }
      if (g.inCombat || !!g.journey.escort) {
        this.menu = 'map'
        this.confirm = action
        this.render()
        return
      }
      this.router.reset(n, this.cycle)
      return
    }
    if (action === 'prev-cycle') this.cycle = Math.max(0, this.cycle - 1)
    if (action === 'next-cycle' && g.unlocked(0, this.cycle + 1)) this.cycle++
    if (parts[0] === 'show') {
      this.open('bag')
      this.item = n
    }
    if (action === 'elements' || action === 'electric') {
      this.thunderOnly = action === 'electric'
      if (this.thunderOnly && !isThunder(this.spell)) this.spell = 2
    }
    if (action === 'stormset' && g.equipThunder(this.spell)) {
      if (!s.spellbook.includes(this.spell) || !isThunder(this.spell)) this.spell = s.spellbook[0]
      this.thunderOnly = true
      this.hud.belt()
      this.hud.toast('雷法已装配 · ' + s.spellbook.filter(isThunder).length + ' 招')
    }
    if (parts[0] === 'read') {
      if (this.menu !== 'arts') this.open('arts')
      this.spell = n
    }
    if (parts[0] === 'bind' && g.bind(this.spell, n)) {
      this.hud.belt()
      this.hud.toast(skills[this.spell].name + ' 已装配至 ' + castKeys[n])
    }
    if (action === 'train' && g.train(this.spell)) this.hud.toast('修炼成功 · ' + skills[this.spell].name)
    if (parts[0] === 'inspect') this.item = n
    if (parts[0] === 'sort') {
      this.filter = n - 1
      this.page = 0
      this.item = this.visibleItems()[0]?.uid ?? 0
    }
    if (action === 'prev-page') this.page = Math.max(0, this.page - 1)
    if (action === 'next-page') this.page++
    const previous = g.stat.power
    if (action === 'best') {
      const n = box.best()
      g.refresh()
      this.hud.toast(n ? '换装完成 · 战力 ' + previous + ' → ' + g.stat.power : '当前没有更高战力的装备')
    }
    if (sel) {
      if (action === 'equip' && box.equip(sel.uid)) {
        g.refresh()
        this.hud.toast('已穿戴 ' + gearName(sel) + ' · 战力 ' + plus(g.stat.power - previous))
      }
      if (action === 'refine' && box.refine(sel)) {
        g.refresh()
        this.hud.toast(
          '强化成功 · ' +
            gearName(sel) +
            (previous === g.stat.power ? '' : ' · 战力 ' + plus(g.stat.power - previous))
        )
      }
      if (action === 'lock') {
        sel.lock = !sel.lock
        g.dirty = true
      }
      if (action === 'salvage' && !sel.lock && s.stash.includes(sel)) this.confirm = 'salvage'
    }
    if (action === 'batch' && this.low().length) this.confirm = action
    if (action === 'agree' && this.confirm) {
      if (this.confirm.startsWith('enter')) {
        this.router.reset(+this.confirm.split('-')[1], this.cycle)
        return
      }
      const gain = box.salvage(this.confirm === 'batch' ? this.low().map(t => t.uid) : [this.item])
      if (gain) {
        g.dirty = true
        this.hud.toast('分解成功 · 灵石 +' + gain)
        if (!this.selected()) this.item = s.stash[0]?.uid || s.items.find(Boolean)?.uid || 0
      }
      this.confirm = ''
    }
    this.render()
  }
}
