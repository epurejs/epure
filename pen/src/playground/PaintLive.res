// A brush that paints, live on the phone page: a first try (Anna,
// 2026-12-23). The pad keeps the lines as dry ink and draws none of them
// (`pad.hostLayer`): this layer, over the paper, paints them with the brush.
// It is clear where it has no paint. It follows the list of the pad's
// strokes: a new point of the line in hand goes on the paint that is there,
// and any other change (undo, redo, the eraser, a new page) paints all the
// lines again. At a switch of brushes, the page soaks the lines into the
// pad's paper as their picture, and the layer starts empty.
//
// With `levels`, the brush has the level of the pad's brush: a line starts
// with its load, and the layer gives the pad the level at the end of the
// line. A tip that goes on from that level keeps the paint it took.

type known = {
  x: float,
  y: float,
  stroke: PaintBrush.stroke,
  mutable done: bool,
  mutable raws: int,
}

/** The brush at the start of a line: its paint, none for the pen's own,
 * its load, whether the tip keeps its paint from the line before, and its
 * mixing mode. */
type start = {color: option<Color.t>, load: float, keeps: bool, mode: int}

type t = {
  brush: PaintBrush.t,
  /** The start of each line, by its id: all the lines painted again start
   * as they did. */
  starts: Dict.t<start>,
  /** The level that the layer gave the pad at the end of the last line. */
  mutable left: option<float>,
  mutable kind: option<PaintBrush.kind>,
  mutable painting: option<PaintBrush.painting>,
  /** The strokes of the painting, which reads them at each step. */
  mutable strokes: array<PaintBrush.stroke>,
  mutable known: array<known>,
  mutable box: EpureSurface.Model.rect,
  /** What the last frame saw: the list of the pad, the length of the line in
   * hand, and the view. */
  mutable list: array<Pad.stroke>,
  mutable hand: int,
  mutable view: string,
}

/** Puts the canvas over the paper, under the tray, once the surface is
 * there. */
let puts: Dom.element => unit = %raw(`canvas => {
  if (canvas.parentNode) return
  Object.assign(canvas.style, { position: "absolute", left: "0", top: "0", transformOrigin: "0 0", pointerEvents: "none", display: "none" })
  document.querySelector(".scribble__surface")?.append(canvas)
}`)

let places: (Dom.element, float, float, float, float) => unit = %raw(`(canvas, x, y, width, height) => {
  canvas.style.display = "block"
  canvas.style.width = width + "px"
  canvas.style.height = height + "px"
  canvas.style.transform = "translate(" + x + "px, " + y + "px)"
}`)

let hides: Dom.element => unit = %raw(`canvas => { canvas.style.display = "none" }`)

let ratio: unit => float = %raw(`() => window.devicePixelRatio || 1`)

let make = () =>
  PaintBrush.make(true)->Option.map(brush => {
    brush,
    starts: Dict.make(),
    left: None,
    kind: None,
    painting: None,
    strokes: [],
    known: [],
    box: {x: 0., y: 0., width: 1., height: 1.},
    list: [],
    hand: -1,
    view: "",
  })

/** The layer goes away, and forgets its paint. */
let stops = (layer: t) => {
  if layer.painting != None {
    hides(layer.brush.canvas)
  }
  layer.painting = None
  layer.kind = None
  layer.left = None
  layer.starts->Dict.keysToArray->Array.forEach(id => layer.starts->Dict.delete(id))
}

/** The picture of the layer, drawn now, for the pad. */
let pictures = (layer: t): option<Pad.hostPicture> =>
  layer.painting->Option.map(painting => {
    painting.shows()
    let {x, y, width, height} = layer.box
    ({canvas: layer.brush.canvas, x, y, width, height}: Pad.hostPicture)
  })

/** A rectangle that holds the screen and the lines, in whole units. */
let boxOf = (pad: Pad.t, all: array<Pad.stroke>): EpureSurface.Model.rect => {
  let screen = Pad.screenOf(pad)
  let box = all->Array.reduce(
    (
      {
        left: screen.x,
        top: screen.y,
        right: screen.x +. screen.width,
        bottom: screen.y +. screen.height,
      }: Ink.bounds
    ),
    (box, stroke) => {
      let one = Pad.widthBox(pad, stroke)
      {
        left: Math.min(box.left, one.left -. 4.),
        top: Math.min(box.top, one.top -. 4.),
        right: Math.max(box.right, one.right +. 4.),
        bottom: Math.max(box.bottom, one.bottom +. 4.),
      }
    },
  )
  let x = Math.floor(box.left)
  let y = Math.floor(box.top)
  {x, y, width: Math.ceil(box.right) -. x, height: Math.ceil(box.bottom) -. y}
}

let holds = (box: EpureSurface.Model.rect, screen: EpureSurface.Model.rect) =>
  screen.x >= box.x -. 1. &&
  screen.y >= box.y -. 1. &&
  screen.x +. screen.width <= box.x +. box.width +. 1. &&
  screen.y +. screen.height <= box.y +. box.height +. 1.

/** The known lines are still the first lines of the pad. */
let follows = (layer: t, all: array<Pad.stroke>) =>
  layer.known->Array.length <= all->Array.length &&
    layer.known->Array.everyWithIndex((one, index) => {
      let stroke = all->Array.getUnsafe(index)
      switch stroke.raw[0] {
      | Some(first) =>
        first.x == one.x && first.y == one.y && (!one.done || stroke.raw->Array.length == one.raws)
      | None => false
      }
    })

/** One frame: the layer paints what the pad got since the last one. */
let frames = (layer: t, pad: Pad.t, kind: PaintBrush.kind, ~levels) => {
  // With the pressure, a line waits until its first pressure is known, as on
  // the pad: Safari's first value is too hard, and paint that is laid does
  // not get thinner, so a gentle line started with a blob (Anna, 2026-12-24).
  let live = switch pad.live {
  | Some({pressure: true, raw}) if !Ink.settled(raw) => None
  | Some(live) if !Pad.hostPaints(pad, live) => None
  | live => live
  }
  // The vector lines are the painter's.
  let own = pad.strokes->Array.filter(stroke => Pad.hostPaints(pad, stroke))
  let all = live->Option.mapOr(own, live => [...own, live])
  let hand = live->Option.mapOr(-1, live => live.raw->Array.length)
  let view = `${pad.view.x->Float.toString} ${pad.view.y->Float.toString} ${pad.view.zoom->Float.toString} ${pad.pane.width->Float.toString} ${pad.pane.height->Float.toString}`
  let same =
    layer.painting != None &&
    layer.kind == Some(kind) &&
    layer.list === pad.strokes &&
    layer.hand == hand &&
    layer.view == view
  // Under vector lines, the painter draws the picture of the layer: a canvas
  // over the page would hide them.
  let over = Pad.vectorsOver(pad)
  if !same {
    let paints = layer.list !== pad.strokes || layer.hand != hand || layer.painting == None || layer.kind != Some(kind)
    puts(layer.brush.canvas)
    layer.list = pad.strokes
    layer.hand = hand
    layer.view = view
    // The first frame can come before the pad knows its window: with no line
    // yet, a paper much larger than the screen only takes memory.
    let screen = Pad.screenOf(pad)
    let loose = layer.known->Array.length == 0 && layer.box.width *. layer.box.height > 1.5 *. screen.width *. screen.height
    let fits = live != None || (holds(layer.box, screen) && !loose)
    let again = ref(false)
    let ended = ref(false)
    let painting = switch layer.painting {
    | Some(painting) if layer.kind == Some(kind) && fits && follows(layer, all) => painting
    | _ => {
        again := true
        let box = boxOf(pad, all)
        let side = Math.max(box.width, box.height)
        layer.box = box
        layer.strokes = []
        layer.known = []
        layer.kind = Some(kind)
        let rule = PaintBrush.ruleOf(kind)
        let scale = Math.min(ratio(), 4096. /. side)
        // The pencil draws details: one cell for each pixel of the screen.
        let cells = rule.tips == None ? Math.min(2., 4096. /. side) : scale
        let painting = layer.brush.starts(
          {box, cells, scale},
          rule,
          [],
          layer.strokes,
        )
        layer.painting = Some(painting)
        painting
      }
    }
    all->Array.forEachWithIndex((stroke, index) => {
      let isLive = live != None && index == all->Array.length - 1
      let one = switch layer.known[index] {
      | Some(one) => Some(one)
      | None =>
        stroke.raw[0]->Option.map(first => {
          let hex = PaintBrush.hexOf(stroke)
          let mode = Mix.indexOf(pad.settings.mix)
          let start = switch (layer.starts->Dict.get(stroke.id), levels) {
          | (Some(start), _) => start
          | (None, false) => {color: None, load: 1., keeps: false, mode}
          | (None, true) => {
              let brush = Pad.wetBrush(pad)
              {
                color: brush.color,
                load: brush.load,
                keeps: switch (layer.left, pad.brush) {
                | (Some(left), Some(_)) => Math.abs(brush.load -. left) < 1e-6
                | _ => false
                },
                mode,
              }
            }
          }
          layer.starts->Dict.set(stroke.id, start)
          let one = {
            x: first.x,
            y: first.y,
            stroke: {
              points: PaintBrush.packed([]),
              count: 0,
              live: true,
              density: PaintBrush.densityOf(start.color->Option.getOr(Color.ofHex(hex))),
              load: start.load,
              endless: false,
              keeps: start.keeps,
              opacity: PaintBrush.opacityOf(hex),
              mode: start.mode,
            },
            done: false,
            raws: 0,
          }
          layer.known->Array.push(one)
          layer.strokes->Array.push(one.stroke)
          one
        })
      }
      one->Option.forEach(one =>
        if !one.done {
          let (points, steady) = PaintBrush.pieces(PaintBrush.rawOf(pad, stroke, ~tips=?PaintBrush.ruleOf(kind).tips))
          let count = isLive ? steady : points->Array.length
          if count > one.stroke.count {
            one.stroke.points = PaintBrush.packed(points->Array.slice(~start=0, ~end=count))
            one.stroke.count = count
          }
          if !isLive {
            one.stroke.live = false
            one.done = true
            one.raws = stroke.raw->Array.length
            ended := index == all->Array.length - 1
          }
        }
      )
    })
    ignore(painting.goes(Float.Constants.positiveInfinity))
    painting.shows()
    if paints || again.contents {
      pad.hostDrawn = pad.hostDrawn + 1
    }
    // The pad shows the level along the line in hand. At its end, a brush
    // that the pad did not refill keeps the level.
    if levels && !again.contents {
      if live != None {
        pad.glimpse = Some({...Pad.wetBrush(pad), load: painting.level()})
      } else if ended.contents {
        pad.glimpse = None
        layer.left = pad.brush->Option.map(brush => {
          let load = Math.min(brush.load, painting.level())
          pad.brush = Some({...brush, load})
          load
        })
      }
    }
    let zoom = pad.view.zoom
    if over {
      hides(layer.brush.canvas)
    } else {
      places(
        layer.brush.canvas,
        (layer.box.x -. pad.view.x) *. zoom,
        (layer.box.y -. pad.view.y) *. zoom,
        layer.box.width *. zoom,
        layer.box.height *. zoom,
      )
    }
  }
}
