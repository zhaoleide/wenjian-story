const line: Record<string, string> = {
  camera: '<path d="M3 6h4l2-3h6l2 3h4v14H3Z"/><circle cx="12" cy="13" r="4.3"/>',
  orbit: '<path d="M5 9q-4 1-4 4c0 5 22 5 22 0q0-3-4-4M6 14l-3 2 1 4"/><circle cx="12" cy="9" r="4"/>',
  mirror:
    '<path d="M12 2l7 3 2 7-3 6-6 3-6-3-3-6 2-7zM12 5a6 7 0 1 0 0 14 6 7 0 0 0 0-14M4 22h16M10 12l3-4m-2 7 4-5"/>',
  horse: '<path d="M3 20Q3 10 10 6L9 2l4 2 4-2v5l5 7-2 4-4-1-3-3q1 5-2 8H2m7-12-5 4m11-5 1 .4M17 12l-3 3"/>',
  deer: '<path d="M9 11Q3 9 4 2m3 7L2 7m6 2V4m7 7q6-2 5-9m-3 7 5-2m-6 2V4m-8 9q4-4 8 0l-2 7-2 2-2-2Zm0 0-6-1 4 4h3m7-3 6-1-4 4h-3M11 18h2"/>',
  tiger:
    '<path d="M4 10 2 4q3-2 6 2a9 9 0 0 1 8 0q3-4 6-2l-2 6 1 5-4 4-5 3-5-3-4-4Zm8-4v6m-3-4h6m-6 3h6m-9 2 3 1m9-1-3 1m-5 2h4l-2 2Zm-4 0 2 1m10-1-2 1"/>',
  bird: '<path d="M2 21Q15 10 18 5M7 17C5 7 15 2 22 2l-2 8-5 2 4 1-4 4Zm-1 2q7 3 11 1"/>',
  dragon:
    '<path d="m9 6-4-4 1 5-4 5 4-1-2 5q8-5 11 2l-1 3q-3 2-6-1H5l4-2 2 1q-1-4-9 0m10-9 6 5 4-2-1-4-6-2-3-5v4l-3 .5m6 3 1 .5m0 5q4 4 6 1"/>',
  sound: '<path d="M3 9h4l6-5v16l-6-5H3Z M16 8q4 4 0 8 M19 5q7 7 0 14"/>',
  mute: '<path d="M3 9h4l6-5v16l-6-5H3Z M17 9l5 6m0-6-5 6"/>',
  full: '<path d="M3 9V3h6m6 0h6v6M3 15v6h6m6 0h6v-6"/>',
  exit: '<path d="M9 3v6H3m12-6v6h6M9 21v-6H3m12 6v-6h6"/>',
  close: '<path d="m5 5 14 14 M5 19 19 5"/>',
  pause: '<path stroke-width="3" d="M8 5v14m8-14v14"/>',
  help: '<path d="M2 5q5-2 10 1 5-3 10-1v14q-5-2-10 1-5-3-10-1ZM12 6v14M5 9h4M5 12h4m6-3h4m-4 3h4"/>',
  blade: '<path d="M8 13 17 4l5-2-2 5-9 9m-6-5 8 8M3 21l6-6m-7 4 3 3"/>',
  hunt: '<path d="M3 12A9 9 0 0 1 18.4 5.6L20 7m0-5v5h-5M21 12a9 9 0 0 1-15.4 6.4L4 17m0 5v-5h5"/><path fill="currentColor" d="m12 6 1.5 4.5L17 12l-3.5 1.5L12 18l-1.5-4.5L7 12l3.5-1.5Z"/>',
  bag: '<path d="M9 6 7 2l5 1 5-1-2 4m-7 1h8m-7 1c-7 4-10 14 3 14S22 12 15 8M7 11l-3-2M8 7 4 6M10 15l2-2 2 2-2 2Z"/>',
  arts: '<path d="M4 20V5a2 2 0 0 1 2-2h13v15H6a2 2 0 0 0 0 4h13M7 3v15m6-12-2 4 2 4 2-4Z"/>',
  map: '<path d="M2 6l6-3 8 3 6-3v15l-6 3-8-3-6 3ZM8 3v15m8-12v15M4 14l2-4 4 3 3-5 5 6 2-2"/>',
  lock: '<path d="M5 10h14v11H5Zm3 0V7a4 4 0 0 1 8 0v3m-4 4v3"/>',
  right: '<path d="M3 12h18m-7-7 7 7-7 7"/>',
  coin: '<circle cx="12" cy="12" r="9"/><path d="M12 6l5 6-5 6-5-6Z"/>',
  check: '<path d="M4 12l5 5L20 6"/>',
  gear: '<path d="M9 4l1-2h4l1 2 3 1 2 3-1 2v4l1 2-2 3-3 1-1 2h-4l-1-2-3-1-2-3 1-2v-4L4 8l2-3Z"/><circle cx="12" cy="12" r="3"/>',
  target:
    '<path d="m12 1 2.5 5L21 12l-6.5 6-2.5 5-2.5-5L3 12l6.5-6Z"/><path fill="currentColor" d="m12 9 2 3-2 3-2-3Z"/>',
  arrow: '<path d="M5 12 12 5l7 7m-7-7v15"/>',
  retry: '<path d="M3 5v6h6m-6 0a9 9 0 1 1 2 7"/>',
  town: '<path d="m2 9 5-2 5-5 5 5 5 2-3 1v10H5V10Zm2 1h16M9 20v-6h6v6M2 21h20"/>',
  beacon: '<path d="m12 2 5 7-5 7-5-7zM3 14l9 8 9-8M12 6v6"/>',
  crown: '<path d="M10 12 3 5l2 10 4 4h6l4-4 2-10-7 7-2-8Zm-2 3h1m6 0h1M10 19l-1 3m5-3 1 3"/>',
  chest: '<path d="M2 10V8q0-4 4-4h12q4 0 4 4v12H2V10h20M6 4v16m12-16v16m-8-10v4h4v-4"/>',
  star: '<path d="M12 1 Q13 11 22 12 Q13 13 12 23 Q11 13 2 12 Q11 11 12 1" fill="currentColor"/>',
}
export function icon(key: string, size = 20) {
  return `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${line[key] || ''}</svg>`
}
export function tile(id: number, gear = false) {
  if (gear && id >= 16)
    return `<i class="atlas relic" style="background-image:var(--tempest);background-size:202% 202%;background-position:${(id % 2) * 100}% ${Math.floor((id - 16) / 2) * 100}%"></i>`
  if (!gear && id >= 16) {
    const x = (id - 16) % 3,
      y = Math.floor((id - 16) / 3)
    return `<i class="atlas thunder" style="background-image:var(--thunder);background-size:309% 334%;background-position:${x * 50}% ${[0, 43, 97][y]}%"></i>`
  }
  return `<i class="atlas ${gear ? 'relic' : ''}" style="background-position:${((id % 4) * 100) / 3}% ${(Math.floor(id / 4) * 100) / 3}%"></i>`
}
export const button = (action: string, label: string, content: string, cls = '') =>
  `<button class="${cls}" title="${label}" aria-label="${label}" data-do="${action}">${content}</button>`
