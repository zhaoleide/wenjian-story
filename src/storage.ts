import { newSave, parseProgress } from './gear'
import type { Game } from './sim'

const root = 'wenjian.guideng.v2'
const lastSlot = root + '.current'
export const volumes = ['壹', '贰', '叁']
const keyAt = (i: number) => (i ? root + '.' + (i + 1) : root)
const latest = () => {
  try {
    const v = Number(localStorage.getItem(lastSlot))
    if (Number.isInteger(v) && v >= 0 && v < volumes.length && localStorage.getItem(keyAt(v))) return v
    const first = volumes.findIndex((_, i) => localStorage.getItem(keyAt(i)) !== null)
    return first < 0 ? 0 : first
  } catch {
    return 0
  }
}
export class LocalSave {
  readonly key: string
  constructor(readonly slot = latest()) {
    this.key = keyAt(slot)
  }
  static list() {
    return volumes.map((label, i) => {
      const candidate = new LocalSave(i)
      const data = candidate.load()
      return { label, data, active: candidate.active, locked: candidate.locked }
    })
  }
  remember() {
    // Track the slot only when play starts. Backing out of the picker creates no save.
    if (this.locked) return
    try {
      localStorage.setItem(lastSlot, String(this.slot))
    } catch {}
  }
  active = false
  message = ''
  locked = false
  private last: string | null = null
  load() {
    try {
      const raw = localStorage.getItem(this.key),
        data = parseProgress(raw)
      this.last = raw
      if (data) {
        this.active = true
        return data
      }
      if (raw) throw Error()
    } catch {
      this.locked = true
      this.message = '无法读取本地存档，不会覆盖原进度。请在暂停菜单导出存档。'
    }
    return newSave()
  }
  // An inactive tab may hold an earlier snapshot. Do not let it replace a save written elsewhere.
  private checkCurrent() {
    if (this.locked) return false
    try {
      if (localStorage.getItem(this.key) === this.last) return true
      this.message = '其他窗口已更改存档，本页已停止自动保存。请先导出本页进度，再刷新读取最新存档。'
    } catch {
      this.message = '无法访问本地存档，请导出进度。'
    }
    this.locked = true
    return false
  }
  changed(e: StorageEvent) {
    return !this.locked && (e.key === this.key || e.key === null) && !this.checkCurrent()
  }
  save(game: Game) {
    if (this.locked) return
    try {
      const data = JSON.stringify(game.snapshot())
      if (!this.checkCurrent()) {
        game.notice(this.message)
        return
      }
      if (this.last !== data) localStorage.setItem(this.key, data)
      this.last = data
      this.active = true
      game.dirty = false
    } catch {
      this.locked = true
      this.message = '浏览器无法保存进度。请在暂停菜单导出存档。'
      game.notice(this.message)
    }
  }
}

export function backup(game: Game) {
  const save = game.snapshot()
  const url = URL.createObjectURL(new Blob([JSON.stringify(save)], { type: 'application/json' }))
  const link = document.createElement('a')
  link.download = '问剑山海-归灯-' + save.level + '级-' + new Date().toISOString().slice(0, 10) + '.json'
  link.href = url
  document.body.append(link)
  link.click()
  link.remove()
  setTimeout(() => URL.revokeObjectURL(url), 10000)
}

export async function readBackup(file: File) {
  if (file.size > 12 * 1024 * 1024) throw new Error('文件超过 12 MB，请选择游戏导出的存档')
  try {
    const data = parseProgress(await file.text())
    if (data) return data
  } catch {}
  throw new Error('存档格式或进度有误，当前角色未变更')
}
