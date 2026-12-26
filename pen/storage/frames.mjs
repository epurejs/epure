// The rules that choose the frame of a preview: a trial for the pen file. The
// drawing is first a small map: for each spot, how much paint it has and how
// much happens there. Each rule then tries every frame and keeps the best.

/** The longest side of the map, in spots. */
export const LONG = 128

/** The shapes that a frame may take, wide over high. */
export const shapes = [3 / 4, 1, 4 / 3, 3 / 2, 16 / 9]

/** A frame is never narrower than this, in pad units: 780 pixels at 2
 * pixels for a unit, so a preview is never blurred. */
export const NARROW = 390

/** A patch of paint with less than this share of the drawing is a stray
 * touch: the frame does not count it. */
const STRAY = 0.01

const linear = Float64Array.from({ length: 256 }, (_, i) => (i <= 10 ? i / 255 / 12.92 : ((i / 255 + 0.055) / 1.055) ** 2.4))
const lightAt = (d, i) => Math.cbrt(0.2126 * linear[d[i]] + 0.7152 * linear[d[i + 1]] + 0.0722 * linear[d[i + 2]])

/** Sums over any rectangle in four reads. */
const sums = (map, w, h) => {
  const s = new Float64Array((w + 1) * (h + 1))
  for (let y = 0; y < h; y++) for (let x = 0, row = 0; x < w; x++) {
    row += map[y * w + x]
    s[(y + 1) * (w + 1) + x + 1] = s[y * (w + 1) + x + 1] + row
  }
  const at = (x, y) => s[Math.max(0, Math.min(h, y)) * (w + 1) + Math.max(0, Math.min(w, x))]
  return (x, y, a, b) => at(x + a, y + b) - at(x, y + b) - at(x + a, y) + at(x, y)
}

/** The map of a picture: RGBA bytes, with `per` pixels on a side of a spot. */
export const mapOf = (data, width, height, per, paper) => {
  const w = Math.ceil(width / per), h = Math.ceil(height / per)
  const cover = new Float32Array(w * h), detail = new Float32Array(w * h)
  for (let y = 0; y < height; y++) for (let x = 0; x < width; x++) {
    const i = (y * width + x) * 4, k = Math.floor(y / per) * w + Math.floor(x / per)
    if (Math.abs(data[i] - paper[0]) + Math.abs(data[i + 1] - paper[1]) + Math.abs(data[i + 2] - paper[2]) > 24) cover[k] += 1 / (per * per)
    if (x && y) {
      let d = Math.abs(lightAt(data, i) - lightAt(data, i - 4)) + Math.abs(lightAt(data, i) - lightAt(data, i - width * 4))
      for (let c = 0; c < 3; c++) d += Math.abs(data[i + c] - data[i - 4 + c]) / 1530
      detail[k] += Math.min(0.5, d) / (per * per)
    }
  }
  // The busiest spots count as one: a scribble does not hide the rest.
  const busy = [...detail].filter((v) => v > 0.002).sort((a, b) => a - b)
  const top = busy[Math.floor(busy.length * 0.85)] ?? 1
  const interest = cover.map((v, k) => Math.min(1, v * 2) * (0.3 + 0.7 * Math.min(1, detail[k] / top)))
  // Patches of paint, with small gaps closed; the stray ones go.
  const all = interest.reduce((a, b) => a + b, 0)
  const seen = new Int32Array(w * h), kept = new Float32Array(w * h)
  let island = null
  for (let start = 0; start < w * h; start++) if (cover[start] > 0.02 && !seen[start]) {
    const patch = [start]
    seen[start] = 1
    let weight = 0
    for (let n = 0; n < patch.length; n++) {
      const x = patch[n] % w, y = (patch[n] - x) / w
      weight += interest[patch[n]]
      for (let v = Math.max(0, y - 2); v <= Math.min(h - 1, y + 2); v++) for (let u = Math.max(0, x - 2); u <= Math.min(w - 1, x + 2); u++) {
        const k = v * w + u
        if (cover[k] > 0.02 && !seen[k]) { seen[k] = 1; patch.push(k) }
      }
    }
    if (weight < STRAY * all) continue
    for (const k of patch) kept[k] = interest[k]
    if (weight > (island?.weight ?? 0)) island = { weight, patch }
  }
  // The room that the drawing takes: the paint and the gaps of a hand of
  // spots between its lines.
  const near = sums(cover, w, h)
  const room = cover.map((v, k) => Math.min(1, Math.max(v, near((k % w) - 2, Math.floor(k / w) - 2, 5, 5) / 5)))
  const alone = new Float32Array(w * h)
  for (const k of island?.patch ?? []) alone[k] = kept[k]
  return { w, h, per, interest: kept, alone, room }
}

/** Each rule is a score of a frame: `kept` is the share of the drawing in it,
 * `full` the share of the frame with paint, `dense` how much happens in it
 * against the busiest frame of the drawing, `cut` the share of its border
 * that crosses paint, `size` its area against the drawing. */
export const rules = {
  whole: ({ kept, full }) => (kept < 0.985 ? kept - 2 : full),
  fill: ({ kept, full, cut }) => kept * full * (1 - 0.15 * cut),
  focus: ({ kept, full, dense }) => dense * Math.sqrt(kept) * full,
}

/** With less paint than this in its best frame, a drawing is several small
 * ones: `fill` then frames the one where the most happens. */
const LOOSE = 0.6

export const frameOf = (map, rule, narrow) => {
  const best = search(map, rule, narrow)
  if (rule !== 'fill' || !best || best.full >= LOOSE) return best
  return { ...search({ ...map, interest: map.alone }, rule, narrow), island: true }
}

const search = (map, rule, narrow) => {
  const { w, h } = map
  const kept = sums(map.interest, w, h), room = sums(map.room, w, h)
  const all = kept(0, 0, w, h) || 1
  let best = null
  const pad = 6
  for (const shape of shapes) for (let wide = Math.max(w, h * shape) * 1.05; wide >= Math.min(narrow, w); wide /= 1.07) {
    const a = Math.round(wide), b = Math.round(wide / shape)
    const step = Math.max(1, Math.round(a / 40))
    const xs = a >= w ? [Math.round((w - a) / 2)] : [], ys = b >= h ? [Math.round((h - b) / 2)] : []
    if (a < w) for (let x = -pad; x <= w - a + pad; x += step) xs.push(x)
    if (b < h) for (let y = -pad; y <= h - b + pad; y += step) ys.push(y)
    for (const y of ys) for (const x of xs) {
      const k = kept(x, y, a, b)
      if (!k) continue
      const cut = (room(x, y, a, 1) + room(x, y + b - 1, a, 1) + room(x, y, 1, b) + room(x + a - 1, y, 1, b)) / (2 * (a + b))
      const score = rules[rule]({ kept: k / all, full: room(x, y, a, b) / (a * b), dense: k / (a * b), cut })
      if (!best || score > best.score) best = { x, y, w: a, h: b, score, kept: k / all, full: room(x, y, a, b) / (a * b) }
    }
  }
  // In pixels of the picture.
  const p = map.per
  return best && { ...best, x: best.x * p, y: best.y * p, w: best.w * p, h: best.h * p }
}
