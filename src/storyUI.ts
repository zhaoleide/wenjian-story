import { spiritTide } from './otherworld'
import { $, dist } from './common'
import { bearing } from './camera'
import { castKeys, skills, nextArt, threshold } from './data'
import { wishesDone } from './gear'
import { button, icon, tile } from './icons'
import { endings, names, roles, lessons } from './story'
import { routeTo } from './route'
import type { Game } from './sim'
import type { Stage } from './scene'

export const portrait = (n: number) =>
  n === 11
    ? '<i class="speaker-image courier"></i>'
    : n < 6
      ? '<i class="speaker-image' + (n === 0 ? ' hero-face' : '') + '" style="background-position:' +
        (n % 3) * 50 +
        '% ' +
        Math.floor(n / 3) * 100 +
        '%"></i>'
      : '<i class="speaker-symbol">' + (n === 9 ? '鹤' : n === 7 ? '灯' : n === 10 ? '天' : '笺') + '</i>'
const text = (id: string, s: string) => {
  if ($(id).textContent !== s) $(id).textContent = s
}
export class StoryUI {
  speaking = ''
  labels = new Map<string, HTMLElement>()
  constructor(public g: Game) {}
  render() {
    const g = this.g,
      j = g.journey,
      scene = j.scene,
      art = j.newArt
    const root = $('script')
    const key = scene
      ? [g.index, g.save.step, scene.title, scene.painting, scene.cursor, j.read?.[1], j.asking].join('-')
      : art
        ? 'art' + art
        : ''
    if (key === this.speaking) return
    this.speaking = key
    $('app').classList.toggle('speaking', !!key)
    $('hud').inert = !!key
    root.hidden = !key
    $('tip').hidden = true
    if (scene) {
      const [id, line] = j.read!
      const painting =
        scene.painting?.startsWith('end') && scene.cursor < 3 ? (scene.memory ? 'map7' : undefined) : scene.painting
      const options = j.asking ? scene.choices : undefined
      const final = scene.cursor === scene.lines.length - 1
      const reason = '需四份灯愿，已寻回 ' + wishesDone(g.save) + ' 份'
      const choices = options
        ?.map((r, i) => {
          const locked = options === endings && i === 2 && wishesDone(g.save) < 4
          return `<button data-do="reply-${i}" ${locked ? 'disabled' : ''}><kbd>${locked ? icon('lock', 15) : i + 1}</kbd><span><strong>${r.text}</strong><small>${locked ? reason : r.note}</small></span></button>`
        })
        .join('')
      root.innerHTML = `<section role="dialog" aria-label="${scene.title}" class="cinema ${options ? 'decide' : ''} ${painting ? 'illustrated' : ''}" ${painting ? 'style="--painting:var(--' + painting + ')"' : ''}>
      <div class="cine-top"><span>${scene.title}</span>${!final ? button('skip', '跳至本段末尾', '略过 ' + icon('right', 15)) : '<span></span>'}</div>
      ${options ? '<div class="answers">' + choices + (options === endings ? button('leave-dialog', '稍后决定', scene.memory ? '退出回想' : '暂不决定，继续寻找灯愿', 'later') : '') + '</div>' : ''}
      <div class="script-paper">
        <div class="script-portrait">${portrait(id)}</div>
        <div class="words"><header><b>${names[id]}</b><span>${roles[id] || scene.marker?.label || '山海旧事'}</span><i></i><small>${scene.cursor + 1} / ${scene.lines.length}</small></header>
        <p aria-live="polite">${line}</p>
        <footer>${scene.cursor > 0 ? button('back-line', '回看上一句', '‹ 上一句') : ''}
        ${options ? '<span>选择回应</span>' : button('continue', '继续对话', '<kbd>E</kbd> ' + (final ? scene.last || '收起' : '继续') + icon('right', 16), 'more')}</footer></div>
      </div>
      </section>`
    } else if (art) {
      const n = g.save.spellbook.indexOf(art),
        sk = skills[art]
      const more = j.unlocked.length > 1
      const proceed = more ? '查看下一招' : g.mode === 'ready' ? '继续历练' : '查看战果'
      const study = more ? '' : button('study-' + art, '查看功法', '功法 <kbd>K</kbd>', 'minor')
      root.innerHTML = `<section role="dialog" aria-label="领悟功法" class="discovery">
        <div class="aureole"><div>${tile(art)}</div></div>
        <p class="overline">第 ${sk.lv} 级　${icon('star', 16)}　领悟功法</p><h2>${sk.name}</h2>
        <blockquote class="old-note"><span>照夜手记</span>「${lessons[art]}」</blockquote><p>${sk.desc}</p>
        <p class="learn-key">${art === 2 ? '风雷台已开启 · 在行记中前往<br>' : ''}${n >= 0 ? '已装配到 <kbd>' + castKeys[n] + '</kbd> 键' : '快捷栏已满，可在功法中替换招式'}</p>
        <div class="new-actions">${button('continue', proceed, proceed + ' <kbd>E</kbd>', 'primary')}${study}${button('preview', '试招', '试招 <kbd>T</kbd>', 'minor')}</div>
      </section>`
    } else root.replaceChildren()
  }
  update(stage: Stage) {
    this.render()
    const g = this.g,
      p = g.player,
      s = g.save,
      j = g.journey
    const markers = j.markers(),
      target = j.target,
      near = j.near
    const guide = $('lead'),
      interact = $('interact'),
      way = $('waypoint')
    const combat = j.encounter,
      w = g.wild,
      free = w.flying || !w.home,
      pin = w.pin
    const active = g.inCombat
    const mounted = g.stable.riding,
      flight = mounted ? '骑乘' : '御剑'
    guide.hidden = active
    way.hidden = active
    const opt = j.targetWish && j.sideOpen
    text(
      'act',
      w.combat
        ? '野外遭遇 · ' + w.regionName
        : pin
          ? '自由探索 · ' + w.regionName
          : w.travel
            ? flight + '引路'
            : free && w.flying
              ? (mounted ? g.stable.active!.name : '御剑飞行') + ' · ' + w.regionName
              : combat?.pack
                ? combat.pack.label
                : combat?.run
                  ? '风雷 ' + combat.run.tier + '重 · ' + ['', '初阵', '再阵', '妖将'][combat.run.round]
                  : j.tempest.tracking
                    ? j.tempest.title
                    : opt
                      ? '灯愿 · ' + j.book.wish.title
                      : j.short
    )
    const threat = w.threat()
    const line = $('threat-line')
    line.hidden = !threat
    if (threat) {
      const risk = threat.level > s.level || threat.rating > g.stat.power
      line.classList.toggle('risk', risk)
      text('threat-line', (risk ? '险 · ' : '') + '战力 ' + g.stat.power + '　建议 ' + threat.rating)
    }
    text(
      'objective',
      w.combat
        ? w.lord
          ? '击败' + w.lord.species.name
          : threat
            ? threat.level + ' 级 · ' + threat.packs + ' 群 · ' + threat.count + ' 只妖兽'
            : '战斗中'
        : pin
          ? w.flying && dist(w.position, pin) < 2.35
            ? '已到路标上空 · 可落地'
            : '路标 · ' + pin.label
          : w.flying && !j.guiding
            ? '出招或按 Shift 落地'
            : j.instruction
    )
    $('quest-line').classList.toggle('secondary', opt)
    const next = nextArt(s.level)
    text('exp-n', s.level === 99 ? '修为已满' : s.exp + ' / ' + threshold(s.level))
    text(
      'advance',
      combat?.run
        ? '雷契 · ' + j.tempest.pactName
        : next
          ? skills[next].lv + ' 级 · ' + skills[next].name
          : '功法已尽数领悟'
    )
    const visible = new Set<string>()
    // Keep projected names and quest buttons from covering one another.
    // If a marker leaves the usable area, the compass and guide still lead to it.
    const reserved =
      stage.view.mode === 'follow' && markers.length && !active
        ? Array.from(
            document.querySelectorAll<HTMLElement>(
              '#hud .corner, #hud .radar, #hud .sky-tools, #camera-tools, #system'
            ),
            el => el.getBoundingClientRect()
          ).filter(box => box.width > 0)
        : []
    for (const m of markers) {
      if (dist(m, p) > 16 || m.prop === 'none') continue
      const pt = stage.project(
        m,
        g.voyage.markerHeight(m.high) + (m.prop === 'beast' ? 3.08 : m.prop === 'person' ? 2.57 : m.prop === 'gate' ? 3.02 : 2.32)
      )
      if (pt.x < 20 || pt.x > innerWidth - 20 || pt.y < 20 || pt.y > innerHeight - 18) continue
      const span = 37 + m.label.length * 8
      if (reserved.some(b => pt.x + span > b.left && pt.x - span < b.right && pt.y > b.top && pt.y - 39 < b.bottom))
        continue
      visible.add(m.id)
      let label = this.labels.get(m.id)
      if (!label) {
        label = document.createElement('button')
        label.dataset.do = 'point-' + m.id
        this.labels.set(m.id, label)
        $('landmarks').append(label)
      }
      const chosen = m.id === target.id,
        close = near?.id === m.id
      const key = [m.label, m.priority, chosen, close].join('-')
      if (label.dataset.label !== key) {
        label.dataset.label = key
        label.className = 'pin ' + m.priority + (chosen ? ' on' : '') + (close ? ' closeby' : '')
        label.innerHTML =
          (m.priority !== 'echo'
            ? icon(
                m.priority === 'trial' || m.priority === 'wild' ? 'blade' : m.priority === 'wish' ? 'star' : 'target',
                18
              )
            : '') + m.label
      }
      label.style.left = pt.x + 'px'
      label.style.top = pt.y + 'px'
    }
    for (const [k, el] of this.labels)
      if (!visible.has(k)) {
        el.remove()
        this.labels.delete(k)
      }
    interact.hidden = !near || active || w.flying
    text('interact-action', near?.action || '')
    if (!active) {
      const waypoint = pin ? w.local(pin) : j.path[0] || (free ? target : routeTo(j.route, p, target)[0]) || target
      const projected = stage.project(waypoint, 0.35),
        center = stage.project(p, 0.42)
      const orbit = stage.view.mode !== 'wide'
      const a = orbit
          ? bearing(stage.view.yaw, waypoint.x - p.x, waypoint.z - p.z)
          : free || pin
            ? Math.atan2((waypoint.z - p.z) * 0.75, waypoint.x - p.x)
            : Math.atan2(projected.y - center.y, projected.x - center.x),
        r = Math.min(150, innerHeight * 0.155, innerWidth * 0.24)
      // A close camera can put the distance label right across the rider's head or crown.
      const relics = stage.hero.relics
      const above = mounted ? 3.75 : relics.crest ? 4.57 : relics.wings.length ? 3.51 : 2.74
      const clearance = stage.project(p, stage.altitude + above)
      const reach = Math.sin(a) < -0.58 ? Math.min(center.y - 35, Math.max(r, center.y - clearance.y + 43)) : r
      if (orbit) {
        // Anchor the compass on screen when a shallow angle puts the player's
        // feet off-screen. Never project a target through the back of the lens.
        way.style.left = innerWidth * 0.5 + Math.cos(a) * Math.min(269, innerWidth * 0.22) + 'px'
        way.style.top = innerHeight * 0.445 + Math.sin(a) * innerHeight * 0.235 + 'px'
      } else {
        way.style.left = center.x + Math.cos(a) * r + 'px'
        way.style.top = center.y + Math.sin(a) * reach + 'px'
      }
      way.style.setProperty('--heading', a + 'rad')
      way.classList.toggle('aqua', !!(opt || pin))
      if (way.dataset.do !== (pin ? 'fly-pin' : 'guide')) {
        way.dataset.do = pin ? 'fly-pin' : 'guide'
        way.title = pin ? '飞往路标' : '跟随纸鹤'
      }
      const d = dist(p, pin ? waypoint : target)
      way.hidden = pin ? d < 2.35 : free || d < 4.8 || j.guiding || visible.has(target.id) || !!j.escort
      text('remaining', Math.ceil(d) + ' 丈')
      text(
        'lead-label',
        pin
          ? '取消路标'
          : j.guiding
            ? w.flying
              ? mounted
                ? '接手飞行'
                : '接手御剑'
              : '停止引路'
            : free
              ? mounted
                ? '飞回任务点'
                : '御剑回任务点'
              : near?.id === target.id
                ? '与目标互动'
                : j.escort
                  ? '陪纸鹤过桥'
                  : '纸鹤引路'
      )
      guide.dataset.do = pin
        ? 'guide'
        : j.guiding
          ? 'stop-guide'
          : !free && near?.id === target.id
            ? 'interact'
            : 'guide'
    }
    const v=g.voyage
    if(v.active){
      const wait=v.wait||v.finished
      text('act',v.badge)
      text('objective',v.details)
      text('advance',v.rage?'魔气 · 增伤 '+Math.round(v.rage*1.2)+'%':v.airborne?v.windFactor>1?'御风 · 加速':'御剑 · 凌空战':!v.run&&v.realm===1&&v.zone===2&&spiritTide(g.time)?'灵潮 · 快速回灵':v.realm&& !v.run?v.domain.weather:v.run?'第 '+(v.roomKey+1)+' 层 · '+(v.legKey+1)+'/'+v.route.length:'奇遇')
      const b=v.battle
      line.hidden=!b&&!v.goNext
      if(b){
        line.classList.remove('risk')
        text('threat-line',b.bossRoom?'首领 · 第 '+(b.phase+1)+' 阶段':b.direction.startsWith('第 ')?b.m.level+' 级　余敌 '+g.mobs.length:b.wave+'/'+b.waves+' 波 · 余敌 '+g.mobs.length)
      }
      if(v.goNext)text('threat-line','魔潮已结算 · Y → 修行可加码')
      if(!active){
        if(wait){
          interact.hidden=false
          text('interact-action',v.finished?'返回入口':v.needsChoice?'选择岔路':'前往'+v.nextRoom)
          way.hidden=true
          guide.hidden=true
        }else{
          const high=near?.high
          interact.hidden=!near||w.flying&&!high
          way.hidden=!v.target||dist(p,target)<5||j.guiding||visible.has(target.id)
          guide.hidden=false
          text('lead-label',j.guiding?'停止引路':near&&near.id===target.id?'与目标互动':'续篇引路')
          guide.dataset.do=j.guiding?'stop-guide':near&&near.id===target.id?'interact':'guide'
        }
      }
      $('hint').hidden=true
      return
    }
    const tip = $('hint')
    const first = !g.index && j.active && s.step < 4
    const show =
      g.mode !== 'fallen' &&
      !j.guiding &&
      !w.flying &&
      (threat ? s.level < 3 : !pin && !near && first && !free && g.kills < 3)
    const prompt = matchMedia('(pointer:coarse)').matches
      ? active
        ? '长按普攻，点踏云步闪避，伤重时服丹'
        : '左手移动，右手拖动转镜，点正脸近看角色'
      : active
        ? '按住 J 连斩　　空格闪避　　Q 服丹　　战后按 B 换装'
        : mounted
          ? 'WASD 移动　　X 下骑　　Z 换乘　　Shift 升空　　C 坐骑谱'
          : s.level < skills[2].lv
            ? stage.view.mode === 'follow'
              ? 'WASD 移动　　拖动转镜　　T 近看　　按住 J 连斩　　U 挂机　　V 引路'
              : 'WASD 移动　　C 坐骑　　G 推荐历练　　2 借雷　　按住 J 连斩　　V 主线引路'
            : 'WASD 移动　　K 装配雷法　　C 坐骑　　Shift 御剑　　G 大地图　　V 引路'
    tip.hidden = !show
    if (show) text('hint', prompt)
  }
}
