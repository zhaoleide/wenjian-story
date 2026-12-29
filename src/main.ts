import { saveDestination } from './pilgrimage'
import { finalCamp, placesAbove } from './otherworld'
import { startCover } from './cover'
import { Cast, preferredAppearance, rememberAppearance } from './appearance'
import { $, clamp, dist, reduced, type Pos } from './common'
import { icon, button } from './icons'
import { Game, idle } from './sim'
import { MountGallery } from './mountGallery'
import { stages } from './regalia'
import { mounts } from './mounts'
import { Stage } from './scene'
import { viewAxes } from './camera'
import { CameraPointer } from './cameraPointer'
import { loadFloors } from './world'
import {loadSurfaces} from './realmSurfaces'
import { AudioScene } from './audio'
import { castIds, Hud } from './hud'
import { Panels } from './panels'
import { LocalSave, volumes } from './storage'
import { Gearbox } from './gear'
import { Drill } from './drill'
import { books, lessons } from './story'
import { rank, skills, spellIds } from './data'

async function boot() {
  let store = new LocalSave()
  const g = new Game(store.load())
  g.appearance = preferredAppearance()
  const cover = startCover(g.appearance),
    characters = new Cast(),
    hud = new Hud(g),
    sound = new AudioScene()
  const floors = Promise.all([loadFloors(cover.renderer),loadSurfaces(cover.renderer)])
  let gallery: MountGallery | undefined
  let drill: Drill | undefined
  let stage: Stage | undefined,
    playing = false,
    temporary = false,
    ready = false,
    starting = false
  let mouse: { x: number; y: number } | null = null,
    destination: Pos | null = null,
    travel = false,
    travelTime = 0
  let joy: { id: number; x: number; y: number } | null = null,
    axis = { x: 0, y: 0 },
    press = -1
  const scales = () =>
    document.documentElement.style.setProperty(
      '--scale',
      String(clamp(Math.min(innerWidth / 1320, innerHeight / 823), 0.66, 1.29))
    )
  const keys = new Set<string>()
  const cameraPointer = new CameraPointer()
  const overheadKey = 'wenjian.guideng.overhead'
  const input = idle()
  const panels = new Panels(g, hud, {
    redraw: () => step(0, true),
    reset: enter,
    home,
    release,
    warning: () => store.message,
    slot: () => store.slot,
    restore(save) {
      // Never collect items left on the previous battlefield into a different character.
      g.drops = []
      g.save = save
      g.box = new Gearbox(save)
      enter(save.stage, save.cycle, true)
      if (!store.locked) hud.toast('已读入 ' + save.level + ' 级存档')
    },
  })
  function release() {
    keys.clear()
    cameraPointer.clear()
    joy = null
    axis.x = axis.y = 0
    press = -1
    destination = null
    travel = false
    input.dx = 0
    input.dz = 0
    input.attack = false
    input.aim = null
    $('stick').style.display = 'none'
    $('tip').hidden = true
  }
  function system() {
    $('system').innerHTML =
      button('mute', sound.muted ? '开启声音' : '静音', icon(sound.muted ? 'mute' : 'sound', 19), 'round') +
      button(
        'full',
        document.fullscreenElement ? '退出全屏' : '全屏 F',
        icon(document.fullscreenElement ? 'exit' : 'full', 17),
        'round'
      ) +
      (playing ? button('pause', '暂停 Esc', icon('pause', 16), 'round') : '')
  }
  function title() {
    $('start-btn').textContent = temporary ? '继续旅程' : store.active ? '续写仙途' : '初入灯市'
    const s = g.snapshot()
    const next = temporary
      ? '仅本页可用 · 未保存'
      : store.locked
        ? '存档保护中'
        : store.active
          ? (saveDestination(s) ?? books[s.stage].title) + '　' + rank(s.level) + ' ' + s.level + ' 级'
          : '空白存档'
    $('resume-info').innerHTML =
      '<span>卷' + volumes[store.slot] + ' · ' + next + '</span><b>切换存档</b>' + icon('right', 14)
    $('resume-info').hidden = !store.active && !store.locked && !LocalSave.list().some(v => v.active)
    $('manual').innerHTML = icon('help') + '操作指南'
    $('app').classList.remove('playing')
    $('hud').hidden = true
    system()
  }
  function protectHunt() {
    // Keep the warning and export controls visible even if a background save
    // detects a conflicting tab before its storage event has been delivered.
    if (!g.autoHunt.active) return
    g.autoHunt.stop(true)
    if (playing && !drill && !panels.menu) panels.open('pause')
  }
  function saveProgress() {
    if (store.locked) return
    store.save(g)
    if (store.locked) protectHunt()
  }
  function home() {
    g.autoHunt.stop(true)
    g.collect()
    // In-page continuation rebuilds the Game from memory, even when storage is locked.
    const saved = g.snapshot()
    g.save.wild = saved.wild
    if (saved.sky) g.save.sky = saved.sky
    saveProgress()
    // A failed write leaves the live character available on this tab until explicitly discarded.
    temporary = store.locked
    playing = false
    sound.mood(false)
    $('app').classList.remove('speaking')
    $('script').hidden = true
    hud.story.speaking = ''
    panels.open('')
    $('cover').hidden = false
    title()
    cover.render(coverTime)
  }
  function enter(i: number, c: number, resume = false) {
    if (!stage || !g.enter(i, c, resume)) return
    acc = 0
    playing = true
    panels.open('')
    hud.reset()
    stage.reset(i)
    stage.view.reset()
    $('app').classList.add('playing')
    $('cover').hidden = true
    $('hud').hidden = false
    system()
    mouse = null
    if (!g.voyage.active&&g.journey.active && g.save.step === 0 && !g.save.wild.pos) {
      const words = books[i].intro
      g.journey.show(
        i === 0
          ? [
              [2, '师弟，上元夜，桥头老地方。你要是再迟到，就罚你给我买碗面。'],
              [0, '灯市都快散了。师姐向来比我早到……先去问问唐梨。'],
            ]
          : [[7, words]],
        undefined,
        () => {},
        undefined,
        g.journey.short,
        i ? '踏入' + g.journey.route.sites[0].name : '去找唐梨',
        'map' + i
      )
    }
    if (store.message) hud.toast(store.message)
    step(0, true)
  }
  async function start() {
    if (starting || playing || panels.menu) return
    starting = true
    $('start-btn').textContent = '入境中…'
    sound.start()
    try {
      const [, hero] = await Promise.all([floors, characters.prepare(g.appearance)])
      if (!stage) {
        stage = new Stage(cover.renderer, g.index, hero)
        try {
          if (localStorage.getItem(overheadKey) === '1') stage.view.toggle()
        } catch {
          /* Camera preferences are optional for local files. */
        }
      } else stage.useHero(hero)
      if (gallery) gallery.useHero(characters.preview(g.appearance))
      enter(g.snapshot().stage, g.save.cycle, true)
      store.remember()
    } catch (err) {
      hud.toast('场景加载失败，请重新打开游戏')
      console.error(err)
      title()
    } finally {
      starting = false
    }
  }
  function tryArt(id: number, single = false) {
    if (!stage || !playing || g.inCombat || !spellIds.includes(id) || g.save.level < skills[id].lv) return
    release()
    sound.resetEffects()
    drill = new Drill(g, id, single)
    stage.reset(g.index)
    stage.pan.set(0, 0, drill.framing.z)
    $('app').classList.add('rehearsal')
    const ui = $('drill')
    ui.innerHTML = `<header><span>剑诀试演</span><h2>${skills[id].name}</h2><p id="stats"></p></header>
      <footer><p>「${lessons[id]}」</p>
      <div>${button('formation', '切换目标', single ? '换为群敌' : '换为单敌', 'minor')}${button('replay', '再试一次', '再试一次 <kbd>空格</kbd>', 'primary')}${button('finish-drill', '收剑返回', '收剑 <kbd>E</kbd>', 'minor')}</div>
      </footer>`
    ui.hidden = false
    ui.querySelector<HTMLButtonElement>('button[data-do=replay]')?.focus({ preventScroll: true })
    step(0)
  }
  function action(k: string) {
    if (drill && k !== 'full' && k !== 'mute') {
      if (k === 'replay' || k === 'formation') tryArt(drill.id, k === 'formation' ? !drill.single : drill.single)
      else if (k === 'finish-drill') {
        drill = undefined
        sound.resetEffects()
        $('app').classList.remove('rehearsal')
        $('drill').hidden = true
        $('drill').replaceChildren()
        stage?.reset(g.index)
        stage?.pan.set(g.player.x, 0, g.player.z)
        step(0, true)
      }
      return
    }
    if (k === 'jianxian' || k === 'swordsman') {
      if (!playing && !starting && !panels.menu) {
        g.appearance = k
        rememberAppearance(k)
        cover.choose(k)
      }
      return
    }
    if (k === 'preview') {
      const id = g.journey.newArt ?? (panels.menu === 'arts' ? panels.spell : undefined)
      if (id) tryArt(id)
      return
    }
    if (k === 'mute') {
      sound.toggle()
      system()
      return
    }
    if (k === 'full') {
      if (!document.fullscreenElement && !document.fullscreenEnabled) {
        hud.toast('此浏览器暂不支持全屏')
        return
      }
      const result = document.fullscreenElement
        ? document.exitFullscreen()
        : document.documentElement.requestFullscreen?.()
      result?.catch(() => hud.toast('此浏览器暂不支持全屏'))
      return
    }
    sound.start()
    const selection = k === 'drop-progress' ? panels.confirm : k
    if (!playing && !starting && panels.menu === 'volumes' && /^volume-[0-2]$/.test(selection)) {
      if (temporary && k !== 'drop-progress') {
        panels.confirm = selection
        panels.render()
        return
      }
      const slot = Number(selection.slice(7))
      const chosen = new LocalSave(slot),
        data = chosen.load()
      if (chosen.locked) {
        hud.toast(chosen.message)
        return
      }
      store = chosen
      temporary = false
      g.drops = []
      g.save = data
      g.box = new Gearbox(data)
      g.enter(data.stage, data.cycle, true)
      panels.open('')
      title()
      return
    }
    if (k === 'play') {
      void start()
      return
    }
    const j = g.journey
    if (playing && !panels.menu) {
      if (j.scene || j.newArt) {
        release()
        if (k === 'continue') j.interact()
        if (k === 'skip') j.advance(-1, true)
        if (k === 'back-line' && j.scene) j.scene.cursor = Math.max(0, j.scene.cursor - 1)
        if (k.startsWith('reply-')) j.advance(+k.slice(6))
        if (k === 'leave-dialog') j.scene = undefined
        if (j.newArt && j.unlocked.length === 1 && k === 'study-' + j.newArt) {
          const art = j.newArt
          j.dismissArt()
          panels.handle('read-' + art)
        }
        sound.sound('menu')
        step(0, true)
        return
      }
      if (stage && ['camera', 'portrait', 'recenter', 'full-body', 'dolly-in', 'dolly-out'].includes(k)) {
        const view = stage.view
        if (k === 'camera') {
          release()
          mouse = null
          view.toggle()
          try {
            localStorage.setItem(overheadKey, view.mode === 'wide' ? '1' : '0')
          } catch {
            /* Keep the choice in memory. */
          }
        } else if (k === 'portrait' || k === 'recenter') {
          if (g.inCombat || g.journey.guiding || g.autoHunt.active) {
            hud.toast('战斗、引路或挂机结束后可看正脸')
            return
          }
          release()
          mouse = null
          if (k === 'portrait' && view.mode === 'portrait') view.restore()
          else view.inspect(g.player.a)
        } else if (k === 'full-body') view.fullBody()
        else view.dolly(k === 'dolly-in' ? -0.205 : 0.205)
        step(0, true)
        return
      }
      if (stage?.view.mode === 'portrait') stage.view.restore()
      if (k === 'auto-hunt') {
        release()
        if (g.autoHunt.active) g.autoHunt.stop()
        else if (g.autoHunt.start() && store.locked) g.notice('本页进度无法自动保存，请在暂停菜单导出')
        step(0, true)
        return
      }
      if (k === 'ride' || k === 'mount' || k === 'exchange') {
        g.autoHunt.stop()
        if (k === 'exchange') g.stable.next()
        else if (k === 'mount') g.stable.toggle()
        else g.wild.toggle()
        step(0, true)
        return
      }
      if (k === 'interact' && g.inCombat) {
        g.autoHunt.stop()
        g.collect()
        return
      }
      if (['interact', 'guide', 'stop-guide', 'fly-pin'].includes(k) || k.startsWith('point-')) {
        g.autoHunt.stop()
        release()
        const v=g.voyage
        const near=k==='interact'?j.near:k.startsWith('point-')?j.markers().find(m=>m.id===k.slice(6)):undefined
        if(k==='interact'&&v.run)v.proceed()
        else if(near?.id.startsWith('gate')&&j.near?.id===near.id)panels.realmUI.open(2,+near.id.slice(4))
        else if(near?.id.startsWith('festival')&&j.near?.id===near.id)v.festival(+near.id.slice(8))
        else if(v.realm&&near&&j.near?.id===near.id){
          if(near.id==='travel'||near.atlas)panels.realmUI.open(0)
          else v.interact(near.id==='fate'?finalCamp:placesAbove[+near.id.slice(4)])
        }
        else if(k==='interact'&&v.realm&&g.wild.flying)g.wild.land()
        else if(k==='interact'&&v.realm&&v.target)v.guide(v.target,v.target.label)
        else if (k === 'interact') j.interact()
        else if (k === 'stop-guide') j.stop()
        else if (k === 'fly-pin') {
          const marker = g.wild.pin
          if (marker) g.wild.headFor(marker, marker.label)
        } else if (k === 'guide') {
          if (g.wild.pin) g.wild.pin = undefined
          else j.guide()
        } else {
          const m = j.markers().find(mark => mark.id === k.slice(6))
          if (m) {
            if (j.near?.id === m.id) j.interact()
            else if(v.realm||m.id.startsWith('gate')||m.id.startsWith('festival'))v.guide(m,m.label)
            else j.guide(m.id === 'wish', m.id === 'escort' ? undefined : m)
          }
        }
        step(0, true)
        return
      }
    }
    if (k.startsWith('cast-')) {
      if (playing && !panels.menu) cast(+k.slice(5))
      return
    }
    sound.sound('menu')
    if (k === 'pause' && panels.menu) {
      panels.close()
      if (playing) step(0, true)
      return
    }
    panels.handle(k)
    if (playing) step(0, true)
  }
  function controls() {
    input.dx =
      Number(keys.has('KeyD') || keys.has('ArrowRight')) - Number(keys.has('KeyA') || keys.has('ArrowLeft')) + axis.x
    input.dz =
      Number(keys.has('KeyS') || keys.has('ArrowDown')) - Number(keys.has('KeyW') || keys.has('ArrowUp')) + axis.y
    if (stage) {
      const view = stage.view
      if (input.dx || input.dz) view.restore()
      if (view.mode === 'follow') {
        const direction = viewAxes(view.yaw, input.dx, input.dz)
        input.dx = direction.x
        input.dz = direction.z
      }
    }
    input.attack = keys.has('KeyJ') || press !== -1
    input.aim = mouse && stage ? stage.aim(mouse.x, mouse.y, travel ? g.player : undefined) : null
    if (input.dx || input.dz) {
      destination = null
      travel = false
    }
    if (travel && input.aim) {
      destination = { x: input.aim.x, z: input.aim.z }
      travelTime = 0
    }
    if (destination) {
      const p = g.player
      if (dist(destination, p) < 0.14 || travelTime > 5) destination = null
      else {
        input.dx = destination.x - p.x
        input.dz = destination.z - p.z
      }
    }
  }
  function cast(id: number) {
    $('tip').hidden = true
    controls()
    if (id < 0) {
      const sk = skills[spellIds[-id - 1]]
      hud.toast(sk.lv + ' 级领悟 ' + sk.name)
      return
    }
    g.cast(id, input)
  }
  function resize() {
    scales()
    cover.resize()
    stage?.resize()
    if (playing && stage) step(0, true)
    else if ($('loading').hidden) cover.render(coverTime)
  }
  window.addEventListener('resize', resize)
  document.addEventListener('fullscreenchange', () => {
    system()
    resize()
  })
  window.addEventListener('blur', () => {
    release()
    if (playing && !panels.menu && g.inCombat && !g.autoHunt.active) panels.open('pause')
  })
  window.addEventListener('storage', e => {
    if (!store.changed(e)) return
    protectHunt()
    if (panels.menu === 'pause' || panels.menu === 'result') panels.render()
    if (!playing) title()
    if (playing) hud.toast(store.message)
  })
  // A hidden tab can lose all animation callbacks. Run the same fixed-step
  // battle without rendering until the tab becomes visible again.
  let hiddenTimer: number | undefined
  let hiddenAt = 0
  function hiddenHunt() {
    const now = performance.now()
    if (playing && !drill && !panels.menu && !manual && g.autoHunt.active) {
      g.autoHunt.advanceHidden((now - hiddenAt) / 1000)
      if (g.dirty) saveProgress()
    }
    hiddenAt = now
  }
  function endHiddenHunt() {
    if (hiddenTimer === undefined) return
    clearInterval(hiddenTimer)
    hiddenTimer = undefined
    hiddenHunt()
    last = performance.now()
  }
  window.addEventListener('pagehide', () => {
    endHiddenHunt()
    if (playing) saveProgress()
  })
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) {
      release()
      sound.pause()
      if (playing) saveProgress()
      if (playing && !panels.menu && !drill) {
        if (g.autoHunt.active && hiddenTimer === undefined) {
          hiddenAt = performance.now()
          hiddenTimer = window.setInterval(hiddenHunt, 1000)
        } else if (g.inCombat && !g.autoHunt.active) panels.open('pause')
      }
    } else {
      endHiddenHunt()
      if (playing) sound.start()
    }
  })
  document.addEventListener('contextmenu', e => e.preventDefault())
  const modes: Record<string, string> = {
    KeyY: 'realm',
    KeyC: 'stable',
    KeyL: 'journal',
    KeyB: 'bag',
    KeyI: 'bag',
    KeyK: 'arts',
    KeyG: 'world',
    KeyM: 'map',
    KeyN: 'local',
    KeyH: 'help',
    KeyP: 'pause',
  }
  const bindings = ['KeyJ', 'Digit1', 'Digit2', 'Digit3', 'Digit4', 'KeyR', 'Space', 'KeyQ']
  window.addEventListener('keydown', e => {
    if (e.ctrlKey || e.metaKey || e.altKey) return
    if (e.code === 'Space' || e.code.startsWith('Arrow')) e.preventDefault()
    if (e.repeat) return
    if (e.code === 'KeyF') {
      action('full')
      return
    }
    if (drill) {
      if (e.code === 'Tab') return
      if (
        e.code === 'Enter' &&
        document.activeElement instanceof HTMLButtonElement &&
        document.activeElement.closest('#drill') &&
        document.activeElement.matches(':focus-visible')
      )
        return
      e.preventDefault()
      if (['Enter', 'Escape', 'KeyE', 'KeyK'].includes(e.code)) action('finish-drill')
      else if (e.code === 'Space' || e.code === 'KeyT') action('replay')
      return
    }
    if (e.code === 'KeyT' && (g.journey.newArt || panels.menu === 'arts')) {
      action('preview')
      return
    }
    if (playing && !panels.menu && (g.journey.scene || g.journey.newArt)) {
      const j = g.journey
      if (
        e.code === 'Enter' &&
        document.activeElement instanceof HTMLButtonElement &&
        document.activeElement.matches(':focus-visible') &&
        document.activeElement.closest('#script')
      )
        return
      e.preventDefault()
      if (e.code === 'Escape')
        action(j.newArt ? 'continue' : j.scene?.marker || j.scene?.memory ? 'leave-dialog' : 'skip')
      else if (j.newArt && j.unlocked.length === 1 && e.code === 'KeyK') action('study-' + j.newArt)
      else if (['Enter', 'Space', 'KeyE'].includes(e.code)) action('continue')
      else if (j.asking && /^Digit[123]$/.test(e.code)) action('reply-' + (Number(e.code.slice(5)) - 1))
      else if (e.code === 'ArrowLeft') action('back-line')
      return
    }
    if (panels.menu === 'mirror' && (e.code === 'ArrowLeft' || e.code === 'ArrowRight')) {
      const m = panels.mirror,
        n = stages.length,
        right = e.code === 'ArrowRight'
      action(
        m.mode === 2
          ? 'tier-' + ((m.tier + (right ? 1 : -1) + n) % n)
          : 'tab-' + (right && m.tryable(g, panels.selected()) ? 1 : 0)
      )
      return
    }
    if (panels.menu === 'stable') {
      const n = mounts.length
      if (['ArrowLeft', 'ArrowRight'].includes(e.code)) {
        action('look-' + ((panels.stable.id + (e.code === 'ArrowRight' ? 1 : -1) + n) % n))
        return
      }
      if (/^Digit[1-5]$/.test(e.code)) {
        action('look-' + (Number(e.code.slice(5)) - 1))
        return
      }
      if (['KeyZ', 'KeyX', 'ShiftLeft', 'ShiftRight'].includes(e.code) && g.stable.canChange) {
        panels.close()
        action(e.code === 'KeyX' ? 'mount' : e.code === 'KeyZ' ? 'exchange' : 'ride')
        return
      }
    }
    if (playing && !panels.menu && stage) {
      if (e.code === 'KeyO' || e.code === 'KeyT' || (e.code === 'Escape' && stage.view.mode === 'portrait')) {
        action(e.code === 'KeyO' ? 'camera' : 'portrait')
        return
      }
      if (['Minus', 'Equal', 'BracketLeft', 'BracketRight'].includes(e.code)) {
        const view = stage.view
        if (e.code === 'Minus' || e.code === 'Equal') {
          const dz = e.code === 'Minus' ? 0.15 : -0.15
          if (view.mode === 'wide') stage.zoom = clamp(stage.zoom + dz, 0.82, 2.08)
          else view.dolly(dz)
        } else view.orbit(e.code === 'BracketLeft' ? -0.36 : 0.36, 0)
        step(0, true)
        return
      }
      if (stage.view.mode === 'portrait' && !e.code.startsWith('Shift')) stage.view.restore()
    }
    if (e.code === 'Escape') {
      if (panels.menu === 'stable' || panels.menu === 'mirror') action('close')
      else if (panels.menu) panels.close()
      else if (playing) panels.open('pause')
      return
    }
    if (e.code === 'Enter') {
      if (document.activeElement instanceof HTMLButtonElement && document.activeElement.matches(':focus-visible'))
        return
      e.preventDefault()
      if (!playing && panels.menu === 'volumes') action('close')
      else if (!playing && !panels.menu) action('play')
      else if (playing && !panels.menu) action('interact')
      else if (panels.menu === 'stable') action('saddle')
      else if (panels.menu === 'result') action(document.querySelector('#screen [data-do=next]') ? 'next' : 'retry')
      else if (panels.menu === 'pause' || panels.menu === 'help') action('close')
      return
    }
    if (!playing) {
      if (e.code === 'KeyH') action('help')
      return
    }
    if (modes[e.code]) {
      action(modes[e.code])
      return
    }
    if (panels.menu) return
    if (e.code === 'KeyU') {
      action('auto-hunt')
      return
    }
    if (e.code.startsWith('Arrow') || ['KeyW', 'KeyA', 'KeyS', 'KeyD'].includes(e.code)) g.autoHunt.stop()
    keys.add(e.code)
    sound.start()
    if (e.code === 'KeyE') {
      action('interact')
      return
    }
    if (e.code === 'ShiftLeft' || e.code === 'ShiftRight') {
      action('ride')
      return
    }
    if (e.code === 'KeyX' || e.code === 'KeyZ') {
      action(e.code === 'KeyX' ? 'mount' : 'exchange')
      return
    }
    if (e.code === 'KeyV') {
      action(g.journey.guiding ? 'stop-guide' : 'guide')
      return
    }
    const slot = bindings.indexOf(e.code)
    if (slot >= 0) cast(castIds(g)[slot])
  })
  document.addEventListener('click', e => {
    const el = (e.target as Element).closest<HTMLButtonElement>('button[data-do]')
    if (!el || el.disabled) return
    const k = el.dataset.do!
    if (k === 'cast-0' && e.detail !== 0) return
    if (e.detail !== 0) el.blur()
    action(k)
  })
  window.addEventListener('keyup', e => keys.delete(e.code))
  $('belt').addEventListener('pointerover', e => {
    const b = (e.target as Element).closest<HTMLElement>('[data-key]')
    if (!panels.menu && b && e.pointerType === 'mouse') hud.tip(+b.dataset.key!, b)
  })
  $('belt').addEventListener('pointerout', () => {
    $('tip').hidden = true
  })
  $('belt').addEventListener('pointerdown', e => {
    const el = (e.target as Element).closest<HTMLElement>('[data-key]')
    if (!panels.menu && el?.dataset.key === '0' && e.button === 0) {
      el.setPointerCapture(e.pointerId)
      press = e.pointerId
      cast(0)
    }
  })
  // Chorded buttons change the mouse pointer's bitmask without another pointerdown.
  function mouseButtons(e: PointerEvent) {
    travel = Boolean(e.buttons & 2)
    if (e.buttons & 1) {
      if (press !== e.pointerId) {
        press = e.pointerId
        cast(0)
      }
    } else if (press === e.pointerId) press = -1
    if (travel) controls()
  }
  $('game').addEventListener('pointerdown', e => {
    if (!playing || drill || panels.menu || g.journey.scene || g.journey.newArt) return
    $('game').setPointerCapture(e.pointerId)
    sound.start()
    if (stage && cameraPointer.begin(e, stage.view)) {
      mouse = null
      return
    }
    g.autoHunt.stop()
    if (e.pointerType === 'touch' && e.clientX < innerWidth * 0.46 && !joy) {
      joy = { id: e.pointerId, x: e.clientX, y: e.clientY }
      const node = $('stick')
      node.style.display = 'grid'
      node.style.left = joy.x + 'px'
      node.style.top = joy.y + 'px'
      node.firstElementChild!.setAttribute('style', '')
    } else {
      mouse = { x: e.clientX, y: e.clientY }
      if (e.pointerType === 'mouse') mouseButtons(e)
      else if (e.button === 0) {
        press = e.pointerId
        cast(0)
      }
    }
  })
  window.addEventListener('pointermove', e => {
    if (!playing || drill || panels.menu || g.journey.scene || g.journey.newArt) return
    if (stage && cameraPointer.move(e, stage.view)) return
    if (e.pointerId === joy?.id) {
      const vx = e.clientX - joy.x,
        vy = e.clientY - joy.y,
        d = Math.max(42, Math.hypot(vx, vy))
      axis = { x: vx / d, y: vy / d }
      $('stick').firstElementChild!.setAttribute(
        'style',
        'transform:translate(' + axis.x * 36 + 'px,' + axis.y * 36 + 'px)'
      )
    } else if (e.target === $('game')) {
      mouse = { x: e.clientX, y: e.clientY }
      if (e.pointerType === 'mouse' && $('game').hasPointerCapture(e.pointerId)) mouseButtons(e)
    }
  })
  function end(e: PointerEvent) {
    if (cameraPointer.end(e) && playing && !drill && !panels.menu && !g.journey.scene && !g.journey.newArt) {
      mouse = { x: e.clientX, y: e.clientY }
      cast(0)
    }
    if (press === e.pointerId) press = -1
    if (e.pointerId === joy?.id) {
      joy = null
      axis.x = axis.y = 0
      $('stick').style.display = 'none'
    }
    if (e.pointerType === 'touch') mouse = null
    if (e.pointerType === 'mouse' || e.type === 'pointercancel') travel = false
  }
  window.addEventListener('pointerup', end)
  window.addEventListener('pointercancel', end)
  $('game').addEventListener(
    'wheel',
    e => {
      if (playing && stage && !drill && !panels.menu && !g.journey.scene && !g.journey.newArt) {
        if (stage.view.mode === 'wide') stage.zoom = clamp(stage.zoom + e.deltaY * 0.00091, 0.82, 2.08)
        else stage.view.dolly(clamp(e.deltaY * 0.00134 * (e.deltaMode === 1 ? 16 : 1), -0.82, 0.82))
      }
    },
    { passive: true }
  )
  function processEvents() {
    if (!stage) return
    if(stage.switchTo(g)){hud.reset();release();mouse=null}
    sound.strike(g.events, g.player)
    for (const v of g.events) {
      stage.effects.add(v)
      if (v.kind === 'hit') hud.onHit(v)
    }
    g.events.length = 0
    for (const n of g.notices) {
      if (n.type === 'sound') sound.sound(n.text)
      if (n.type === 'toast') hud.toast(n.text, n.color)
      if (n.type === 'banner') hud.showBanner(n.text)
      if (n.type === 'pickup') hud.pickup(n.text, n.color)
    }
    g.notices.length = 0
  }
  let acc = 0,
    last = performance.now(),
    coverTime = 0,
    manual = false
  function step(dt: number, force = false) {
    if (!playing || !stage) {
      coverTime += dt
      cover.render(coverTime)
    } else if (drill) {
      drill.step(dt)
      const preview = drill.game
      sound.strike(preview.events, preview.player)
      for (const v of preview.events) stage.effects.add(v)
      preview.events.length = 0
      for (const n of preview.notices) if (n.type === 'sound') sound.sound(n.text)
      preview.notices.length = 0
      const info =
        (drill.single ? '单敌' : '群敌') +
        '　·　命中 ' +
        drill.victims.size +
        ' 个目标　·　' +
        drill.hits +
        ' 击　·　' +
        (preview.player.shield ? '护盾 ' + preview.player.shield : '伤害 ' + drill.damage)
      if ($('stats').textContent !== info) $('stats').textContent = info
      const zoom = stage.zoom
      stage.zoom = drill.framing.zoom
      stage.draw(preview, dt, null, drill.framing)
      stage.zoom = zoom
    } else if (panels.menu === 'mirror') {
      gallery ??= new MountGallery(characters.preview(g.appearance))
      gallery.dress(stage, panels.mirror, dt)
    } else if (panels.menu === 'stable') {
      gallery ??= new MountGallery(characters.preview(g.appearance))
      gallery.draw(stage, g, panels.stable, dt)
    } else {
      if (panels.menu && !force) {
        if ((hud.message -= dt) < 0) $('message').classList.remove('show')
        return
      }
      acc += dt
      while (acc >= 1 / 60 - 1e-9) {
        const held = cameraPointer.hold(1 / 60)
        if (held) {
          g.autoHunt.stop()
          press = held.id
          mouse = { x: held.x, y: held.y }
        }
        controls()
        travelTime += 1 / 60
        g.step(1 / 60, input)
        acc -= 1 / 60
      }
      if ((g.journey.scene || g.journey.newArt) && !hud.story.speaking) release()
      processEvents()
      sound.mood(g.inCombat)
      stage.draw(g, dt, destination)
      hud.update(stage, dt)
      if (g.dirty) saveProgress()
      if (!panels.menu && !g.journey.scene && !g.journey.newArt && (g.mode === 'fallen' || g.mode === 'clear'))
        panels.open('result')
    }
  }
  function frame(now: number) {
    const d = clamp((now - last) / 1000, 0, 0.06667)
    last = now
    if (hiddenTimer === undefined && !manual && (!reduced || playing || !ready)) step(d)
    ready = $('loading').hidden
    requestAnimationFrame(frame)
  }
  title()
  resize()
  requestAnimationFrame(frame)
  Object.assign(window, {
    render_game_to_text: () =>
      JSON.stringify({
        ...(playing
          ? g.state()
          : { mode: 'title', canResume: store.active || temporary, level: g.save.level, rank: rank(g.save.level) }),
        appearance: g.appearance,
        camera:
          playing && stage
            ? {
                mode: drill ? 'trial' : stage.view.mode,
                yaw: stage.view.yaw,
                pitch: stage.view.settings.pitch,
                distance: stage.camera.position.distanceTo(stage.hero.root.position),
                fov: stage.camera.fov,
              }
            : undefined,
        panel: drill ? 'preview' : panels.menu,
        trial: drill?.state(),
        realms:panels.menu==='realm'?panels.realmUI.describe():undefined,
        stable: panels.menu === 'stable' ? panels.stable.state() : undefined,
        mirror: panels.menu === 'mirror' ? panels.mirror.state() : undefined,
        slot: store.slot,
        muted: sound.muted,
        fullscreen: !!document.fullscreenElement,
        selected: panels.menu === 'arts' ? panels.spell : panels.menu === 'bag' ? panels.item : undefined,
      }),
    advanceTime: (ms: number) => {
      manual = true
      step(clamp(ms, 0, 300000) / 1000)
    },
    resumeTime: () => {
      last = performance.now()
      manual = false
    },
  })
}
boot().catch(e => {
  $('loading').hidden = false
  $('loading').textContent = String(e)
  console.error(e)
})
