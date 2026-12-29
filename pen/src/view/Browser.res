// The few browser calls the view needs, typed.

type pointerEvent = {
  pointerId: int,
  pointerType: string,
  /** The first pointer of its type: no other one of this type is down. */
  isPrimary: bool,
  clientX: float,
  clientY: float,
  pressure: float,
  /** The buttons that are down: not 0 while a mouse or a pen touches. */
  buttons: int,
  /** Milliseconds since the page loaded, when the event happened. */
  timeStamp: float,
  /** The pen's tilt in radians, where the browser gives it. */
  altitudeAngle?: float,
  azimuthAngle?: float,
  /** The rotation of the pen around itself, in degrees: 0 where nothing gives it. */
  twist?: float,
}

type rect = {left: float, top: float, width: float, height: float}

@send external rect: Dom.element => rect = "getBoundingClientRect"

@send
external listen: (Dom.element, string, pointerEvent => unit, {"passive": bool}) => unit =
  "addEventListener"
@send
external unlisten: (Dom.element, string, pointerEvent => unit) => unit = "removeEventListener"

@send external preventDefault: pointerEvent => unit = "preventDefault"

/** Safari starts its own gestures (double tap, loupe, scroll) from touch
 * events: preventDefault on pointer events does not stop them. These
 * listeners, not passive, stop them on the element. Answers a function
 * that removes them. */
let blocksGestures: Dom.element => unit => unit = %raw(`element => {
  // A control over the surface (the delete sign, a note's word) keeps its
  // own touches, so its tap becomes a click.
  const block = event => {
    if (!(event.target && event.target.closest && event.target.closest("button, a, input, [data-control]"))) event.preventDefault()
  }
  // No touchmove and no gesture here: a listener that Safari must wait for
  // at each move freezes every touch of the page after a rest of the pencil.
  const kinds = ["touchstart", "touchend", "dblclick"]
  for (const kind of kinds) element.addEventListener(kind, block, { passive: false })
  return () => { for (const kind of kinds) element.removeEventListener(kind, block) }
}`)

/** The size of the window, or the given one where there is no window. */
let windowOr: Pad.size => Pad.size = %raw(`given =>
  typeof window === "undefined" ? given : {width: window.innerWidth, height: window.innerHeight}`)

/** The trackpad and the wheel over the surface: `hears` gets the place of the pointer
 * on it, the way that two fingers slide the paper, and the factor of a pinch, 1 for
 * none. A pinch never zooms the page, over the tray too.
 * Chrome and Firefox give a pinch as a wheel with "ctrlKey". Safari on a Mac has
 * events of its own: they are heard only with no touch screen, since on an iPad such
 * a listener freezes the touches of the page. */
let rolls: (Dom.element, (float, float, float, float, float) => unit) => unit => unit = %raw(`(surface, hears) => {
  const root = surface.closest(".scribble") ?? surface
  const over = event => surface.contains(event.target)
  const says = (event, dx, dy, by) => {
    const {left, top} = surface.getBoundingClientRect()
    hears(event.clientX - left, event.clientY - top, dx, dy, by)
  }
  const wheel = event => {
    const pinch = event.ctrlKey || event.metaKey
    if (!pinch && !over(event)) return
    event.preventDefault()
    if (!over(event)) return
    // A mouse can count in lines, or in pages.
    const unit = event.deltaMode === 1 ? 16 : event.deltaMode === 2 ? surface.clientHeight : 1
    const dy = event.deltaY * unit
    // A notch of a mouse is large, and a pinch gives small steps.
    if (pinch) says(event, 0, 0, Math.exp(-Math.max(-25, Math.min(25, dy)) / 100))
    else says(event, -event.deltaX * unit, -dy, 1)
  }
  let last = 1
  const start = event => { event.preventDefault(); last = 1 }
  const change = event => {
    event.preventDefault()
    const by = event.scale / last
    last = event.scale
    if (over(event)) says(event, 0, 0, by)
  }
  const all = {wheel}
  if (!navigator.maxTouchPoints && "GestureEvent" in window) Object.assign(all, {gesturestart: start, gesturechange: change})
  for (const name in all) root.addEventListener(name, all[name], {passive: false})
  return () => { for (const name in all) root.removeEventListener(name, all[name]) }
}`)

/** The pointer went down on a control over the surface: the surface lets it
 * be, and the control gets its click, from a pen too. */
let onControl: pointerEvent => bool = %raw(`event => {
  const target = event.target
  return Boolean(target && target.closest && target.closest("button, a, input, [data-control]"))
}`)

/** Milliseconds since the page loaded. */
let now: unit => float = %raw(`() => performance.now()`)
/** Calls back before the next repaint, with the time in ms. */
@val external frame: (float => unit) => unit = "requestAnimationFrame"
@send external capture: (Dom.element, int) => unit = "setPointerCapture"

/** The events the browser merged into this one, for a smooth line: Safari
 * on the iPad gives them; elsewhere, the event alone. */
let coalesced: pointerEvent => array<pointerEvent> = %raw(`
  event => {
    const merged = event.getCoalescedEvents ? event.getCoalescedEvents() : []
    return merged.length > 0 ? merged : [event]
  }
`)

/** The browser's storage, or nothing in a private window. */
let stored: string => option<
  string,
> = %raw(`key => { try { return localStorage.getItem(key) ?? undefined } catch { return undefined } }`)
let stores: (
  string,
  string,
) => unit = %raw(`(key, value) => { try { localStorage.setItem(key, value) } catch {} }`)

let setTheme: string => unit = %raw(`name => { document.documentElement.dataset.theme = name }`)

/** Opens the browser's color picker of an `<input type="color">`. Safari
 * opens it only from a touch's lift or a click. */
let opensPicker: Dom.element => unit = %raw(`element => {
  try { if (element.showPicker) element.showPicker(); else element.click() } catch { element.click() }
}`)

/** The cell of the tray that the pointer went down on: the `data-testid` of
 * the nearest element that has one. ReScript's JSX types no other data
 * attribute. */
let cellOf: pointerEvent => option<string> = %raw(`event => {
  const target = event.target
  const cell = target && target.closest ? target.closest("[data-testid]") : null
  return cell ? cell.dataset.testid : undefined
}`)

/** Puts the bytes of an RGBA picture of this size into a canvas, one byte
 * for each channel of each pixel. */
let putsPixels: (
  Dom.element,
  Uint8ClampedArray.t,
  int,
  int,
) => unit = %raw(`(canvas, rgba, width, height) => {
  const context = canvas.getContext("2d")
  if (context) context.putImageData(new ImageData(rgba, width, height), 0, 0)
}`)

/** A square picture of n by n pixels as a data URL, from its RGBA bytes.
 * Off the browser, it is empty. */
let pictureOf: (array<int>, int) => string = %raw(`(bytes, n) => {
  if (typeof document === "undefined") return ""
  const canvas = document.createElement("canvas")
  canvas.width = n
  canvas.height = n
  canvas.getContext("2d").putImageData(new ImageData(Uint8ClampedArray.from(bytes), n, n), 0, 0)
  return canvas.toDataURL()
}`)

type windowSize = {width: float, height: float}

/** The safe area's insets of the window: CSS gives them only through
 * `env()`, so a hidden element reads them as its padding. They are 0 until
 * the page asks for them with `viewport-fit=cover`. */
let insets: unit => Tray.insets = %raw(`() => {
  const probe = document.createElement("div")
  probe.style.cssText = "position:fixed;visibility:hidden;pointer-events:none;padding:env(safe-area-inset-top,0px) env(safe-area-inset-right,0px) env(safe-area-inset-bottom,0px) env(safe-area-inset-left,0px)"
  document.body.appendChild(probe)
  const style = getComputedStyle(probe)
  const read = value => parseFloat(value) || 0
  const insets = {top: read(style.paddingTop), right: read(style.paddingRight), bottom: read(style.paddingBottom), left: read(style.paddingLeft)}
  probe.remove()
  return insets
}`)

let windowSize: unit => windowSize = %raw(`() => ({width: window.innerWidth, height: window.innerHeight})`)

/** What the size unit reads: the layout of the page, the screen, and
 * whether it has touch. */
type layout = {width: float, height: float, screen: windowSize, touch: bool}

/** The size of one unit of the tray and the ring, in CSS pixels. It is 1,
 * but a phone that asks for the desktop site lays the page out at 980 px
 * and shrinks it: there the unit is the layout's width over the glass's,
 * so each thing keeps its size on the glass. Safari gives the screen of an
 * upright phone also on its side, so there the glass is its longer side. */
let unitOf = ({width, height, screen, touch}: layout) =>
  if !touch {
    1.
  } else {
    let glass =
      width > height ? Math.max(screen.width, screen.height) : Math.min(screen.width, screen.height)
    let unit = width /. glass
    unit > 1.15 ? unit : 1.
  }

/** The size unit of this window: the docked tray of a mobile pad grows with
 * it, as the croquis's rem. The floating tray and the rings do not yet. */
let unit = () =>
  unitOf(
    %raw(`{width: window.innerWidth, height: window.innerHeight, screen: {width: screen.width, height: screen.height}, touch: navigator.maxTouchPoints > 0}`),
  )

/** Calls back with the tilt of the phone, in degrees, at each change: above
 * 0 when its top is up (the `beta` of `deviceorientation`). A browser gives
 * it only to a page on https. Answers a stop. */
let tilts: (float => unit) => unit => unit = %raw(`callback => {
  const heard = event => { if (typeof event.beta === "number") callback(event.beta) }
  window.addEventListener("deviceorientation", heard)
  return () => window.removeEventListener("deviceorientation", heard)
}`)

/** Safari gives the tilt only once the person allows it, and it asks only
 * from a tap. Elsewhere this does nothing. */
let asksTilt: unit => unit = %raw(`(() => {
  let asked = false
  return () => {
    const Orientation = typeof window === "undefined" ? undefined : window.DeviceOrientationEvent
    if (!asked && Orientation && Orientation.requestPermission) {
      asked = true
      Orientation.requestPermission().catch(() => { asked = false })
    }
  }
})()`)

/** Calls back when the window's size changes. Answers a stop. */
let windowResizes: (unit => unit) => unit => unit = %raw(`callback => {
  window.addEventListener("resize", callback)
  return () => window.removeEventListener("resize", callback)
}`)

/** Calls back when the page shows again. Answers a stop. */
let pageShows: (unit => unit) => unit => unit = %raw(`callback => {
  const visible = () => {
    if (document.visibilityState === "visible") callback()
  }
  document.addEventListener("visibilitychange", visible)
  window.addEventListener("pageshow", callback)
  return () => {
    document.removeEventListener("visibilitychange", visible)
    window.removeEventListener("pageshow", callback)
  }
}`)

/** The rem of the page: 16 px of the design, times the unit, as on the
 * croquis. `heard` gets the unit at each change. Answers a stop that gives
 * the page its own rem back. */
let followsUnit = (heard: float => unit) => {
  let root: {"style": {"fontSize": string}} = %raw(`document.documentElement`)
  let before = root["style"]["fontSize"]
  let set: string => unit = %raw(`size => { document.documentElement.style.fontSize = size }`)
  let follows = () => {
    let unit = unit()
    set(`${Float.toString(16. *. unit)}px`)
    heard(unit)
  }
  follows()
  let stops = windowResizes(follows)
  () => {
    stops()
    set(before)
  }
}

/** The element's parent. */
@get external parent: Dom.element => Dom.element = "parentElement"

/** The swipe from the edge of an Android phone goes back, and no page can
 * stop the gesture itself. So while a drawing is open, the page puts one
 * more step in the history, and puts it again each time a swipe takes it.
 * The browser also asks before it leaves the page while `keeps` answers
 * true. Off by default: a library that pushes steps breaks a host that
 * routes, as lea in its pane. */
let back: {"holds": (unit => bool) => unit, "frees": unit => unit} = %raw(`(() => {
  let holds = false
  let keeping = () => false
  const step = () => history.pushState({drawing: true}, "")
  if (typeof window !== "undefined") {
    window.addEventListener("popstate", () => { if (holds) step() })
    window.addEventListener("beforeunload", event => { if (holds && keeping()) event.preventDefault() })
  }
  return {
    holds: keeps => {
      keeping = keeps
      if (holds) return
      holds = true
      step()
    },
    frees: () => {
      if (!holds) return
      holds = false
      history.back()
    },
  }
})()`)

/** Call it from a tap: the browser skips a step that no tap made. */
let holdsBack = (~keeps) => back["holds"](keeps)

/** The drawing closed: the step that `holdsBack` put goes. */
let freesBack = () => back["frees"]()
