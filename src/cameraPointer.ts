import type { CameraRig } from './camera'

type Contact = {
  x: number
  y: number
  originX: number
  originY: number
  dragging: boolean
  held: number
}

// In follow mode, distinguish a tap/held attack from a drag. No commands
// enter the simulation until that distinction is made, including during U.
export class CameraPointer {
  private points = new Map<number, Contact>()
  clear() {
    this.points.clear()
  }

  begin(e: PointerEvent, view: CameraRig) {
    const photo = view.mode === 'portrait'
    if (view.mode === 'wide' || (!photo && e.buttons & 2)) return false
    if (!photo && !this.points.size && e.pointerType === 'touch' && e.clientX < innerWidth * 0.46) return false
    for (const point of this.points.values()) point.dragging = true
    this.points.set(e.pointerId, {
      x: e.clientX,
      y: e.clientY,
      originX: e.clientX,
      originY: e.clientY,
      dragging: photo || e.button !== 0 || e.altKey || this.points.size > 0,
      held: 0,
    })
    return true
  }

  move(e: PointerEvent, view: CameraRig) {
    const p = this.points.get(e.pointerId)
    if (!p) return false
    // Pass mouse button chords straight through to movement + attack.
    if (e.pointerType === 'mouse' && e.buttons & 2 && view.mode !== 'portrait') {
      this.points.delete(e.pointerId)
      return false
    }
    const x = e.clientX,
      y = e.clientY
    if (!p.dragging && Math.hypot(x - p.originX, y - p.originY) < 6) return true
    p.dragging = true
    const other = [...this.points.values()].find(v => v !== p)
    if (other) {
      const before = Math.hypot(p.x - other.x, p.y - other.y)
      const after = Math.hypot(x - other.x, y - other.y)
      if (Math.min(before, after) > 10) view.dolly(Math.log(before / after))
    } else {
      const turn = Math.PI / Math.min(780, innerWidth * 0.67)
      view.orbit((x - p.x) * turn, ((y - p.y) * 1.47) / innerHeight)
    }
    p.x = x
    p.y = y
    return true
  }

  hold(dt: number) {
    for (const [id, p] of this.points)
      if (!p.dragging && (p.held += dt) >= 0.14) {
        this.points.delete(id)
        return { id, x: p.x, y: p.y }
      }
  }
  end(e: PointerEvent) {
    const p = this.points.get(e.pointerId)
    this.points.delete(e.pointerId)
    return !!p && !p.dragging && e.type === 'pointerup'
  }
}
