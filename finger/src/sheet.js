import { startPress } from './brush.js'
import { charge, load } from './paint.js'
import { ofBytes, ofHex, toHex } from './pen.js'
import { unit } from './unit.js'
import { frameOf, home, pinch, toPage, within } from './view.js'
import { makeWetPaper, weightOf } from './wetPaper.js'
import { byTilt, smooth } from './width.js'

/** The color of the paper before the person sets one. */
export const paper = '#fffdf7'

const desk = '#cfcac0'
/** The ms of a still finger on dry paper that picks the color under it. */
const hold = 330

/** The bytes that undo keeps, for a phone. The newest steps keep the paper as
 * it was before them. Undo of an older stroke of paint lays all the paint again,
 * from its points. The paper before an older switch to wet goes, with the steps
 * before it: undo stops there. */
const budget = 64e6
/** The widest brush on wet paper, in units of the page: each touch mixes all
 * the cells under it, and a wider one froze the phone. */
export const widestWet = 96

// The ink, on any canvas. The width goes from one point to the next in small
// steps of `fine`.
const segment = (context, from, to, stroke, fine) => {
  context.globalCompositeOperation = stroke.erase ? 'destination-out' : 'source-over'
  context.strokeStyle = stroke.color
  context.lineCap = 'round'
  const steps = Math.max(1, Math.ceil(Math.abs(to.w - from.w) / fine))
  const along = (key, i) => from[key] + ((to[key] - from[key]) * i) / steps
  for (let i = 1; i <= steps; i++) {
    context.lineWidth = along('w', i)
    context.beginPath()
    context.moveTo(along('x', i - 1), along('y', i - 1))
    context.lineTo(along('x', i), along('y', i))
    context.stroke()
  }
}

// A whole stroke: the segments of about the same width make one path, since
// each path is a call to the screen. A segment whose width changes more than
// `fine` goes in steps.
const runs = (context, stroke, fine) => {
  const { points } = stroke
  context.globalCompositeOperation = stroke.erase ? 'destination-out' : 'source-over'
  context.strokeStyle = stroke.color
  context.lineCap = 'round'
  context.lineJoin = 'round'
  let i = 1
  while (i < points.length) {
    const start = points[i - 1]
    if (Math.abs(points[i].w - start.w) > fine) {
      segment(context, start, points[i], stroke, fine)
      i++
      continue
    }
    context.lineWidth = start.w
    context.beginPath()
    context.moveTo(start.x, start.y)
    while (i < points.length && Math.abs(points[i].w - start.w) <= fine) context.lineTo(points[i].x, points[i++].y)
    context.stroke()
  }
}

const dot = (context, point, stroke) => {
  context.globalCompositeOperation = stroke.erase ? 'destination-out' : 'source-over'
  context.fillStyle = stroke.color
  context.beginPath()
  context.arc(point.x, point.y, point.w / 2, 0, Math.PI * 2)
  context.fill()
}

// The place of the last switch to wet that took ink, or -1.
const soakOf = strokes => strokes.findLastIndex(step => step.soaked)

const clipTo = (context, page) => {
  context.beginPath()
  context.rect(page.x, page.y, page.width, page.height)
  context.clip()
}

// All the ink, with the page point (x, y) at the top left. `scale` is in
// pixels of the canvas. A wet paper shows no ink outside its page.
const render = (context, strokes, { x, y, scale }, fine, page, skip = null) => {
  context.setTransform(1, 0, 0, 1, 0, 0)
  context.globalCompositeOperation = 'source-over'
  context.clearRect(0, 0, context.canvas.width, context.canvas.height)
  context.setTransform(scale, 0, 0, scale, -x * scale, -y * scale)
  // The clip ends here, and the scale stays for the live strokes.
  context.save()
  if (page) clipTo(context, page)
  const draws = (target, stroke) => {
    dot(target, stroke.points[0], stroke)
    runs(target, stroke, fine)
  }
  // The ink before a switch to wet is in the wet paper. The stroke in work is
  // on its own canvas.
  for (const stroke of strokes.slice(soakOf(strokes) + 1)) {
    if (stroke.background || stroke.wet || stroke === skip) continue
    if (stroke.erase || stroke.opacity === 1) draws(context, stroke)
    else {
      // A stroke is light as a whole: where it crosses itself it is no darker.
      const { width, height } = context.canvas
      if (scratch.width !== width || scratch.height !== height) Object.assign(scratch, { width, height })
      const light = scratch.getContext('2d')
      light.setTransform(1, 0, 0, 1, 0, 0)
      light.clearRect(0, 0, width, height)
      light.setTransform(context.getTransform())
      draws(light, stroke)
      context.save()
      context.setTransform(1, 0, 0, 1, 0, 0)
      context.globalAlpha = stroke.opacity
      context.globalCompositeOperation = 'source-over'
      context.drawImage(scratch, 0, 0)
      context.restore()
    }
  }
  context.restore()
}
const scratch = document.createElement('canvas')

// The paper and its paint, under the ink. The desk shows around a wet page.
const renderPaper = (context, color, wetPaper, { x, y, scale }, page) => {
  context.save()
  context.setTransform(1, 0, 0, 1, 0, 0)
  // A page as large as the screen has no edge to show.
  const { width, height } = context.canvas
  if (page && page.width * scale > width - 2 && page.height * scale > height - 2) page = null
  context.fillStyle = page ? desk : color
  context.fillRect(0, 0, context.canvas.width, context.canvas.height)
  context.setTransform(scale, 0, 0, scale, -x * scale, -y * scale)
  if (page) {
    clipTo(context, page)
    context.fillStyle = color
    context.fillRect(page.x, page.y, page.width, page.height)
  }
  wetPaper?.draw(context)
  context.restore()
}

// The drawing: strokes of points with a width. An eraser stroke cuts the others.
// A step with a `background` has no ink: the last one gives the color of the
// paper, so undo takes it back as a stroke.
// One finger draws. Two fingers move the page and zoom it.
// `tilt` reads the tilt of the phone, or null without gravity.
//
// On wet paper a stroke lays paint, not ink, and the page has a fixed size:
// the screen at that time, or all the ink when some is out of it. The paint is
// on the canvas `under`, below the ink. A finger has there the rules of the
// board: a drag spends the load of the brush, a tap paints a dot, and a long
// press loads the paint under it, or the color of the pen on a bare place.
export const makeSheet = (canvas, under, { tilt, brush, onPress, onPick }) => {
  const context = canvas.getContext('2d')
  // The stroke in work, at full opacity: the canvas itself has its opacity.
  const live = Object.assign(document.createElement('canvas'), { className: 'live' })
  canvas.after(live)
  const liveContext = live.getContext('2d')
  const underContext = under.getContext('2d')
  const strokes = []
  const state = { color: '#2f6fd0', base: 6, eraser: false, wet: false, opacity: 1 }
  const fingers = new Map()
  let view = home
  let current = null
  /** A finger on wet paper that did not move yet. */
  let rests = null
  let asked = false
  let page = null
  let wetPaper = null
  let size = { width: 0, height: 0 }
  let changed = () => {}
  let viewed = () => {}

  const background = () => strokes.findLast(step => step.background)?.background ?? paper

  // Each change of the steps.
  const settle = () => {
    redrawPaper()
    changed()
  }

  const ratio = () => (window.devicePixelRatio || 1) / unit()
  const fine = () => 0.5 / view.zoom

  const shown = () => ({ x: view.x, y: view.y, scale: ratio() * view.zoom })
  const redrawPaper = () => renderPaper(underContext, background(), wetPaper, shown(), page)
  const redraw = () => {
    redrawPaper()
    render(context, strokes, shown(), fine(), page, current?.live ? current : null)
  }

  // At most one drawing of the page for each frame of the screen.
  const redrawSoon = (what = redraw) => {
    if (asked === redraw) return
    if (!asked) {
      requestAnimationFrame(() => {
        const now = asked
        asked = false
        now()
      })
    }
    asked = what
  }

  // What the page shows becomes the pixels of a wet paper, with no change. It is
  // one step, so undo gives the ink back. It does nothing when the paper has no
  // new ink.
  const soak = () => {
    const ink = strokes.slice(soakOf(strokes) + 1).some(step => step.color && !step.wet)
    const same = wetPaper && ['x', 'y', 'width', 'height'].every(key => wetPaper.page[key] === page[key])
    if (same && !ink) return
    const before = wetPaper
    if (!before && !ink) {
      wetPaper = makeWetPaper(page, unit(), null)
      return
    }
    wetPaper = makeWetPaper(page, unit(), (target, place) => {
      const ink = Object.assign(document.createElement('canvas'), { width: target.width, height: target.height })
      render(ink.getContext('2d'), strokes, place, 0.5, page)
      const targetContext = target.getContext('2d', { willReadFrequently: true })
      targetContext.setTransform(place.scale, 0, 0, place.scale, -place.x * place.scale, -place.y * place.scale)
      before?.draw(targetContext)
      targetContext.setTransform(1, 0, 0, 1, 0, 0)
      targetContext.drawImage(ink, 0, 0)
    })
    strokes.push({ soaked: true, before, points: [] })
    trim()
  }

  // The ink that is not in the wet paper yet, and the page of that paper.
  const frame = () => frameOf(strokes.slice(soakOf(strokes) + 1).filter(step => !step.wet), size, wetPaper?.page)

  // Undo keeps at most `budget` bytes, for the newest steps.
  const trim = () => {
    let total = 0
    for (let index = strokes.length - 1; index >= 0; index--) {
      const step = strokes[index]
      if (step.patch && step !== current) {
        total += weightOf(step.patch)
        if (total > budget) step.patch = null
      }
      if (step.soaked && step.before) {
        total += step.before.weight()
        if (total <= budget) continue
        step.before = null
        step.fixed = true
        // The steps before are in the paper now, except the color of the paper.
        const kept = strokes.slice(0, index).filter(old => old.background).slice(-1)
        strokes.splice(0, index, ...kept)
        return
      }
    }
  }

  // The page of a wet paper starts when the canvas has its size.
  const settlePage = () => {
    if (!state.wet) page = null
    else if (!page && size.width > 0) {
      // Whole units: a part of a pixel at the edge would show the desk.
      const { x, y, width, height } = frame()
      page = { x, y, width: Math.ceil(width), height: Math.ceil(height) }
      soak()
    }
    if (page) view = within(view, page, size)
    viewed(view)
  }

  const fit = () => {
    const box = { width: canvas.clientWidth, height: canvas.clientHeight }
    size = { width: box.width, height: box.height }
    canvas.width = under.width = live.width = Math.round(box.width * ratio())
    canvas.height = under.height = live.height = Math.round(box.height * ratio())
    settlePage()
    redraw()
  }

  // During a pinch the canvases only move, as pictures: the page is drawn again
  // at the end. To draw all the ink at each move made the phone struggle.
  let pinched = null
  const moves = () => {
    const scale = view.zoom / pinched.zoom
    const x = (pinched.x - view.x) * view.zoom
    const y = (pinched.y - view.y) * view.zoom
    for (const element of [canvas, under, live]) element.style.transform = `translate(${x}px, ${y}px) scale(${scale})`
  }
  const looks = (next, pinching = false) => {
    view = page ? within(next, page, size) : next
    if (pinching) {
      moves()
    } else redrawSoon()
    viewed(view)
  }
  const endsPinch = () => {
    if (!pinched) return
    pinched = null
    for (const element of [canvas, under, live]) element.style.transform = ''
    redraw()
  }

  // The eraser is three times the line, and the gravity does not change it. The
  // size is on the screen.
  const widthNow = () => {
    const base = state.base * unit()
    if (state.eraser) return base * 3
    const now = tilt()
    const width = now === null ? base : byTilt(base, now)
    return state.wet ? Math.min(width, widestWet * unit() * view.zoom) : width
  }

  // On wet paper the line is never wider than the brush can be, so a drag of the
  // line button changes it at once.
  const widest = () => (state.wet ? widestWet * view.zoom : Infinity)
  const clips = () => {
    state.base = Math.min(state.base, widest())
  }

  // The place comes from the window: Safari gives no sure offset for the
  // events inside a move.
  // The box of the stage, not of the canvas, which moves during a pinch.
  const place = event => {
    const box = canvas.parentElement.getBoundingClientRect()
    return { x: event.clientX - box.left, y: event.clientY - box.top }
  }

  // A line has its width on the screen, at any zoom.
  const pointAt = event => ({ ...toPage(view, place(event)), t: event.timeStamp, w: widthNow() / view.zoom })

  // The color that the screen shows at a place of the canvas: the ink over the
  // paint. Null on the bare paper.
  const colorAt = ({ x, y }) => {
    const read = target => target.getContext('2d').getImageData(Math.floor(x * ratio()), Math.floor(y * ratio()), 1, 1).data
    const ink = read(canvas)
    const below = read(under)
    if (ink[3] < 128 && !wetPaper?.at(toPage(view, { x, y }))) return null
    const a = ink[3] / 255
    return toHex(ofBytes(...[0, 1, 2].map(k => Math.round(ink[k] * a + below[k] * (1 - a)))))
  }

  const endsLive = () => {
    liveContext.setTransform(1, 0, 0, 1, 0, 0)
    liveContext.clearRect(0, 0, live.width, live.height)
    redraw()
  }

  // A long press on dry paper picks the color under the finger. Its dot goes:
  // it was no stroke. The finger draws nothing more until it lifts.
  let picking = null
  const picks = (point, at, screen) => {
    const id = current.id
    strokes.splice(strokes.indexOf(current), 1)
    const ended = current
    current = null
    if (ended.live) endsLive()
    redraw()
    settle()
    const color = colorAt(at)
    if (!color) return
    picking = id
    onPick(color)
    onPress({ ...screen, color })
  }

  // A second finger ends the stroke of the first. A stroke that just began was
  // the start of the gesture, so it goes away.
  const interrupt = event => {
    if (rests) {
      rests.endPress()
      brush.set(rests.before)
      rests = null
    }
    if (current?.hold) clearTimeout(current.hold.timer)
    if (!current) return
    if (event.timeStamp - current.points[0].t < 250) {
      strokes.splice(strokes.indexOf(current), 1)
      if (current.patch) wetPaper.takesBack(current.patch)
      if (current.wet) brush.set(current.start)
      if (current.live) {
        current = null
        endsLive()
      }
      redraw()
      settle()
    }
    current = null
  }

  // All the paint again, from the points of the steps since the last switch.
  const replay = () => {
    const painted = strokes.slice(soakOf(strokes) + 1).filter(step => step.wet || step.erase)
    // The steps keep no patch: a replay is for steps that lost theirs.
    const lost = wetPaper.patch()
    wetPaper.replay(() =>
      painted.forEach(step => {
        const patch = lost
        step.patch = null
        let held = step.start
        step.points.forEach((to, i) => {
          if (i === 0 && step.wet && !step.tap) return
          const from = step.points[i - 1] ?? to
          if (step.wet) held = wetPaper.stroke(patch, held, from, to, step.opacity)
          else wetPaper.wipe(patch, from, to)
        })
      }),
    )
  }

  // Paint from one point to the next, or the eraser on the paint.
  const wets = (from, to) => {
    if (current.wet) brush.set(wetPaper.stroke(current.patch, brush.read(), from, to, current.opacity))
    else wetPaper.wipe(current.patch, from, to)
    redrawSoon(redrawPaper)
  }

  // The end of a rest on wet paper. A long press loaded the brush: its paint is
  // then the color of the pen. Answers whether there was one.
  const endsRest = () => {
    const { under, endPress } = rests
    rests = null
    const loaded = endPress()
    if (loaded && under) onPick(toHex(under))
    return loaded
  }

  // On wet paper only a `tap` lays a dot: a drag lays its paint as it moves.
  const begins = (event, point, tap = false) => {
    const wet = state.wet && !state.eraser
    const opacity = state.eraser ? 1 : state.opacity
    current = { id: event.pointerId, color: state.color, erase: state.eraser, wet, tap, opacity, points: [point] }
    strokes.push(current)
    // A light stroke of ink is drawn apart, then put on the ink at its lift.
    current.live = !wet && opacity < 1
    if (current.live) {
      liveContext.setTransform(context.getTransform())
      live.style.opacity = opacity
    }
    if (!wet) dot(current.live ? liveContext : context, point, current)
    if (wet || (state.eraser && wetPaper)) {
      current.patch = wetPaper.patch()
      if (wet) current.start = brush.read()
      if (!wet || tap) wets(point, point)
    }
  }

  canvas.style.touchAction = 'none'
  canvas.addEventListener('pointerdown', event => {
    if (fingers.size === 2) return
    canvas.setPointerCapture(event.pointerId)
    fingers.set(event.pointerId, place(event))
    if (fingers.size === 2) return interrupt(event)
    const point = pointAt(event)
    if (state.wet && !state.eraser) {
      const under = wetPaper.at(point)
      const endPress = startPress(brush, under ?? ofHex(state.color), event, onPress, load)
      rests = { id: event.pointerId, point, under, place: place(event), before: brush.read(), endPress }
      return
    }
    begins(event, point)
    changed()
    if (!state.eraser) {
      const at = place(event)
      const screen = { x: event.clientX, y: event.clientY }
      current.hold = { at, timer: setTimeout(() => picks(point, at, screen), hold) }
    }
  })
  canvas.addEventListener('pointermove', event => {
    if (!fingers.has(event.pointerId)) return
    const before = [...fingers.values()]
    fingers.set(event.pointerId, place(event))
    if (fingers.size === 2) {
      pinched ??= view
      return looks(pinch(view, before, [...fingers.values()]), true)
    }
    if (event.pointerId === rests?.id) {
      const now = place(event)
      if (Math.hypot(now.x - rests.place.x, now.y - rests.place.y) < 6 * unit()) return
      const { point } = rests
      endsRest()
      begins(event, point)
      changed()
    }
    if (event.pointerId !== current?.id) return
    if (current.hold) {
      const now = place(event)
      if (Math.hypot(now.x - current.hold.at.x, now.y - current.hold.at.y) < 6 * unit()) return
      clearTimeout(current.hold.timer)
      current.hold = null
    }
    const inside = event.getCoalescedEvents?.() ?? []
    for (const one of inside.length > 0 ? inside : [event]) {
      const points = current.points
      const from = points[points.length - 1]
      const next = pointAt(one)
      if (Math.hypot(next.x - from.x, next.y - from.y) < (1.5 * unit()) / view.zoom) continue
      next.w = smooth(from.w, next.w, next.t - from.t)
      points.push(next)
      if (!current.wet) segment(current.live ? liveContext : context, from, next, current, fine())
      if (current.patch) wets(from, next)
    }
  })
  // After a gesture, the finger that stays draws nothing until it lifts.
  const lift = event => {
    fingers.delete(event.pointerId)
    if (fingers.size < 2) endsPinch()
    if (event.pointerId === picking) {
      picking = null
      onPress(null)
    }
    if (current?.hold) clearTimeout(current.hold.timer)
    if (event.pointerId === rests?.id) {
      const { point } = rests
      // A tap paints a dot.
      if (!endsRest() && event.type === 'pointerup') begins(event, point, true)
    }
    if (event.pointerId === current?.id) {
      if (current.wet) {
        brush.lifts()
        // An empty brush on a bare place did nothing: no step for undo.
        if (Object.keys(current.patch?.tiles ?? {}).length === 0) {
          strokes.splice(strokes.indexOf(current), 1)
          wetPaper.takesBack(current.patch)
        }
        changed()
      }
      const ended = current
      current = null
      if (ended.live) endsLive()
      trim()
    }
  }
  canvas.addEventListener('pointerup', lift)
  canvas.addEventListener('pointercancel', lift)

  // The canvas follows its size on the screen, also when the phone turns.
  new ResizeObserver(fit).observe(canvas)

  return {
    state,
    /** The px of a line drawn now: the tilt and the eraser count. */
    width: widthNow,
    widest,
    onChange: handler => (changed = handler),
    onView: handler => (viewed = handler),
    goHome: () => looks(home),
    background,
    /** Changes in a row are one step for undo. */
    setBackground: color => {
      if (strokes.at(-1)?.background) strokes.pop()
      strokes.push({ background: color, points: [] })
      settle()
    },
    setWet: on => {
      state.wet = on
      // The first stroke has paint.
      if (on) brush.set(charge(ofHex(state.color)))
      settlePage()
      clips()
      redraw()
      changed()
    },
    undo: () => {
      // The paper before this switch is gone.
      if (strokes.at(-1)?.fixed) return
      const last = strokes.pop()
      if (last?.soaked) {
        wetPaper = last.before
        state.wet = false
        settlePage()
      } else if (last?.patch) wetPaper.takesBack(last.patch)
      else if (last?.patch === null) replay()
      redraw()
      settle()
    },
    isEmpty: () => strokes.every(stroke => stroke.erase),
    clear: () => {
      strokes.length = 0
      wetPaper = null
      page = null
      view = home
      settlePage()
      redraw()
      settle()
    },
    image: () => {
      const { x, y, width, height } = page ?? frame()
      const scale = Math.min(ratio(), 3000 / Math.max(width, height))
      const pixels = { width: Math.round(width * scale), height: Math.round(height * scale) }
      const ink = Object.assign(document.createElement('canvas'), pixels)
      render(ink.getContext('2d'), strokes, { x, y, scale }, 0.5, page)
      const flat = Object.assign(document.createElement('canvas'), pixels)
      const flatContext = flat.getContext('2d')
      renderPaper(flatContext, background(), wetPaper, { x, y, scale }, page)
      flatContext.drawImage(ink, 0, 0)
      return flat.toDataURL('image/png')
    },
  }
}
