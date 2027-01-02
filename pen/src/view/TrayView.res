open TiliaReact

// The tray in HTML, fixed in the window. A drag changes only the transform
// of its frame. Every cell lies at the place that `Tray` gives it, so the
// view and the machine agree. Each well is a leaf that reads only its own
// well, so a new color draws one well again. The board of paint is a canvas
// of its own under the rows: a stroke on it draws no well, and a drag does
// not draw it. The ring is an SVG layer of its own over the window. The tray
// takes its own pointers: the surface never sees them.

let number = Ink.number

let drop = "M0 -8C7 0 6 7 0 7C-6 7 -7 0 0 -8Z"

let hole = (x, y, r) =>
  `M${number(x -. r)} ${number(y)}a${number(r)} ${number(r)} 0 1 0 ${number(2. *. r)} 0a${number(
      r,
    )} ${number(r)} 0 1 0 ${number(-2. *. r)} 0Z`

/** A painter's palette: a plate with a hole for the thumb and four spots of
 * paint. */
let palette =
  "M0 -9C6.5 -9 10.5 -5 10.5 -0.5C10.5 3.5 8 5 5.5 4.5C3 4 2 5.5 2.8 7.5C3.5 9.3 2 10 0 10C-6 10 -10.5 5.5 -10.5 0C-10.5 -5.5 -6 -9 0 -9Z" ++
  hole(-3.8, 5., 1.9) ++
  hole(-5.5, -1.5, 1.7) ++
  hole(-1.5, -5.3, 1.7) ++
  hole(3.5, -5., 1.7) ++
  hole(6.5, -1., 1.5)

/** The pressure: a line of the pen, thin then thick as the hand presses
 * harder (Anna, 2026-12-26). In 24 units. Refused: a wedge, too clean for the
 * complex shapes that the pressure gives; one swell; a loop; thick lines down
 * and thin lines up. */
let pressurePath = "M3.6 12.3L4 11.7L4.3 11.1L4.7 10.5L5 10.1L5.2 10L5.2 10L5.1 10L5.1 10.1L5.3 10.4L5.6 10.9L5.9 11.6L6.2 12.4L6.5 13.3L6.8 14.1L7.2 14.9L7.6 15.7L8.1 16.3L9 16.8L10.1 16.6L10.9 16L11.3 15.3L11.8 14.4L12.2 13.5L12.5 12.4L12.9 11.4L13.3 10.4L13.6 9.6L13.9 9L14 8.9L13.6 9.1L12.8 9L12.7 8.9L12.9 9.4L13.2 10.2L13.5 11.3L13.8 12.4L14.1 13.7L14.4 14.9L14.8 16.1L15.1 17.1L15.7 18.1L17.1 18.9L19 18.4L19.8 17.4L20.3 16.4L20.7 15.2L21.1 13.9L21.4 12.5A2 2 0 0 0 17.6 11.5L17.2 12.9L16.9 14.1L16.7 15.1L16.5 15.6L16.6 15.6L17.8 15.3L18.5 15.7L18.4 15.6L18.1 14.9L17.7 13.9L17.4 12.8L17 11.6L16.6 10.3L16.2 9.2L15.8 8.1L15.3 7.3L14.5 6.5L13 6.1L11.9 6.8L11.4 7.6L11 8.5L10.6 9.5L10.3 10.5L10 11.6L9.7 12.6L9.4 13.5L9.1 14.1L8.9 14.5L8.9 14.5L9.4 14.5L9.6 14.6L9.4 14.4L9.1 13.9L8.8 13.3L8.4 12.5L8.1 11.6L7.7 10.8L7.3 10L6.9 9.3L6.4 8.7L5.7 8.3L4.9 8.3L4.2 8.6L3.8 9.1L3.4 9.7L3 10.3L2.7 11L2.4 11.7A0.7 0.7 0 0 0 3.6 12.3Z"

/** The signs of the hexagons and of the phone view, 24 px wide unless
 * `size` says otherwise, in the current color. */
let sign = (~size=24, name: string) => {
  let body = switch name {
  | "undo" | "redo" =>
    <g transform={name == "redo" ? "scale(-1 1)" : ""}>
      <path
        d="M-5.7 -0.85A6 6 0 1 1 -2 6.2"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
      <path d="M-9.5 -3.5L-2.5 -4L-6 2.5Z" fill="currentColor" />
    </g>
  | "eraser" =>
    <g transform="rotate(-45)">
      <rect x="-7" y="-4" width="7" height="8" fill="currentColor" />
      <rect
        x="-7" y="-4" width="14" height="8" fill="none" stroke="currentColor" strokeWidth="1.5"
      />
    </g>
  | "paint" =>
    <g transform="rotate(-45)">
      <rect x="-9" y="-1.25" width="9" height="2.5" fill="currentColor" />
      <circle cx="4" cy="0" r="5" fill="currentColor" />
    </g>
  | "pressure" =>
    <path d=pressurePath transform="scale(0.9) translate(-12 -12)" fill="currentColor" />
  | "clear" =>
    <path
      d="M-5.5 -5.5L5.5 5.5M5.5 -5.5L-5.5 5.5"
      fill="none"
      stroke="currentColor"
      strokeWidth="1.5"
      strokeLinecap="round"
    />
  | "wider" =>
    <path d="M-6 0H6" fill="none" stroke="currentColor" strokeWidth="7" strokeLinecap="round" />
  | "thinner" =>
    <path d="M-7 0H7" fill="none" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" />
  | "more" => <circle cx="0" cy="0" r="6" fill="currentColor" />
  | "less" => <circle cx="0" cy="0" r="6" fill="currentColor" fillOpacity="0.3" />
  | "dots" =>
    <g>
      {Array.fromInitializer(~length=6, index => {
        let a = Int.toFloat(index) *. 2. *. Math.Constants.pi /. 6.
        <circle
          key={index->Int.toString}
          cx={number(Math.sin(a) *. 7.)}
          cy={number(-.Math.cos(a) *. 7.)}
          r="2.1"
          fill="currentColor"
        />
      })->React.array}
    </g>
  | "ring" => <circle cx="0" cy="0" r="6.5" fill="none" stroke="currentColor" strokeWidth="3" />
  | "eyedropper" =>
    <g transform="rotate(45)">
      <rect x="-3.5" y="-10" width="7" height="6" rx="3" fill="currentColor" />
      <rect x="-4.5" y="-4.5" width="9" height="2" fill="currentColor" />
      <path
        d="M-2 -2.5V5L0 9L2 5V-2.5"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinejoin="round"
      />
    </g>
  | "square" =>
    <rect x="-6" y="-6" width="12" height="12" fill="none" stroke="currentColor" strokeWidth="3" />
  | "hexagon" => <polygon points={RingsView.hexPoints({x: 0., y: 0.}, 8.)} fill="currentColor" />
  | "palette" => <path d=palette fill="currentColor" fillRule="evenodd" />
  | "teacher" =>
    <g>
      <path d="M-10 -3L0 -7.5L10 -3L0 1.5Z" fill="currentColor" />
      <path d="M-6 0V4.5C-6 7 6 7 6 4.5V0" fill="none" stroke="currentColor" strokeWidth="1.5" />
      <path d="M9 -3V5" fill="none" stroke="currentColor" strokeWidth="1.2" strokeLinecap="round" />
      <circle cx="9" cy="6" r="1.3" fill="currentColor" />
    </g>
  // A magnifier: a line that keeps its width on the screen at any zoom.
  | "zoom" =>
    <g fill="none" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round">
      <circle cx="-2" cy="-2" r="6" />
      <path d="M2.5 2.5L8 8" strokeWidth="2.5" />
      <path d="M-5 -2H1" />
    </g>
  | "theme" =>
    <g>
      <circle cx="0" cy="0" r="7" fill="none" stroke="currentColor" strokeWidth="1.5" />
      <path d="M0 -7A7 7 0 0 1 0 7Z" fill="currentColor" />
    </g>
  | "strokes" =>
    <path
      d="M-8 2C-4 -8 2 8 8 -2"
      fill="none"
      stroke="currentColor"
      strokeWidth="1.5"
      strokeLinecap="round"
    />
  | "page" =>
    <rect
      x="-6" y="-8" width="12" height="16" fill="none" stroke="currentColor" strokeWidth="1.5"
    />
  | "pages" =>
    <g fill="none" stroke="currentColor" strokeWidth="1.5">
      <path d="M-3 -9H8V5" />
      <rect x="-7" y="-6" width="11" height="15" />
    </g>
  | "no guides" | "lines" | "squares" =>
    <g fill="none" stroke="currentColor">
      <rect x="-6" y="-8" width="12" height="16" strokeWidth="1.5" />
      {name == "no guides"
        ? React.null
        : <path
            strokeWidth="1"
            d={name == "lines" ? "M-6 -4H6M-6 0H6M-6 4H6" : "M-6 -4H6M-6 0H6M-6 4H6M-2 -8V8M2 -8V8"}
          />}
    </g>
  | "margin" | "margin normal" | "margin wide" => {
      let inset = name == "margin wide" ? 3.6 : 4.8
      <g fill="none" stroke="currentColor">
        <rect x="-6" y="-8" width="12" height="16" strokeWidth="1.5" />
        <path strokeWidth="1" d={`M${number(-.inset)} -8V8M${number(inset)} -8V8`} />
      </g>
    }
  | "wet" | "full" | "drop" => <path d=drop fill="currentColor" />
  // Signs drawn as on the croquis.
  | "gravity" | "clean" | "close" | "check" | "home" =>
    <g
      transform="translate(-12 -12)"
      fill="none"
      stroke="currentColor"
      strokeWidth="1.5"
      strokeLinecap="round"
      strokeLinejoin="round"
    >
      {switch name {
      | "gravity" =>
        <>
          <rect x="8" y="3" width="8" height="15" rx="2" transform="rotate(25 12 10.5)" />
          <path d="M4 21H20" />
        </>
      | "clean" => <path d="M5 7H19M10 7V4.5H14V7M7 7L8 19.5H16L17 7M10.5 10.5V16M13.5 10.5V16" />
      | "close" => <path d="M5 9L12 16L19 9" />
      | "check" => <path d="M5 12.5L10 17.5L19 7" strokeWidth="2" />
      | _ => <path d="M4 9V4H9M15 4H20V9M20 15V20H15M9 20H4V15" />
      }}
    </g>
  | "empty" => <path d=drop fill="none" stroke="currentColor" strokeWidth="1.5" />
  | "half" =>
    <g>
      <path d=drop fill="none" stroke="currentColor" strokeWidth="1.5" />
      <path d="M-6 2H6V8H-6Z" fill="currentColor" />
    </g>
  | letter =>
    <text
      x="0"
      y="1"
      textAnchor="middle"
      dominantBaseline="middle"
      fontSize="15px"
      fontWeight="700"
      fontFamily="ui-monospace, monospace"
      fill="currentColor"
    >
      {React.string(letter)}
    </text>
  }
  let size = size->Int.toString
  <svg viewBox="-12 -12 24 24" width=size height=size ariaHidden=true> body </svg>
}

/** What a hexagon around the pen shows: a color, or a sign in the one look
 * of the choices, or nothing in that look. */
type face = Paint(Color.t) | Sign(string) | Blank

/** The one form of every choice: a dark disc, the hexagon under the pen,
 * the hexagons glued around it, and the outline of the hexagon at `held`.
 * Hexagons of colors have no disc. */
module Hexagons = {
  @react.component
  let make = (
    ~form: Around.t<'a>,
    ~center: face,
    ~faceOf: 'a => face,
    ~held: option<Rings.spot>,
    ~testIdOf: option<'a => string>=?,
    ~disc=true,
  ) => {
    let hexagon = (key, at: Rings.spot, face, testId) => {
      let points = RingsView.hexPoints(at, Rings.cell +. 0.4)
      switch face {
      | Paint(color) => <polygon key dataTestId=?testId points fill={Color.css(color)} />
      | Sign(name) =>
        <g key dataTestId=?testId className={`tray__${Tray.look}${held == Some(at) ? " on" : ""}`}>
          <polygon points />
          <g transform={`translate(${number(at.x -. 12.)} ${number(at.y -. 12.)})`}>
            {sign(name)}
          </g>
        </g>
      | Blank =>
        <g key dataTestId=?testId className={`tray__${Tray.look} center`}>
          <polygon points />
        </g>
      }
    }
    <g>
      {disc
        ? <circle
            className="tray__isolation"
            cx={number(form.center.x)}
            cy={number(form.center.y)}
            r={number(Math.sqrt(3.) *. Rings.cell +. Rings.cell +. 10.)}
          />
        : React.null}
      {hexagon("center", form.center, center, None)}
      {Around.places(form)
      ->Array.mapWithIndex(((item, at), index) =>
        hexagon(
          index->Int.toString,
          at,
          faceOf(item),
          testIdOf->Option.map(testIdOf => testIdOf(item)),
        )
      )
      ->React.array}
      {switch held {
      | Some(at) =>
        <polygon className="tray__under" points={RingsView.hexPoints(at, Rings.cell -. 1.)} />
      | None => React.null
      }}
    </g>
  }
}

/** A color of the tray for CSS: the text color follows the page. */
let cssOf = (pad: Pad.t, color: string) =>
  color == Tray.text ? "var(--pen-text)" : Ink.opaque(Pad.shownColor(pad, color))

let px = value => `${number(value)}px`

/** A box of the tray, from the top left corner of its frame. */
let placeOf = ({x, y, w, h}: Tray.box): JsxDOM.style => {
  left: px(x),
  top: px(y),
  width: px(w),
  height: px(h),
}

/** A square of `size` around a middle. */
let around = (at: Tray.spot, size) =>
  placeOf({x: at.x -. size /. 2., y: at.y -. size /. 2., w: size, h: size})

/** The tray at the corner of its frame. The cells read no place, so a drag
 * draws none of them again. */
let framed = (pad: Pad.t): Tray.layout => {
  shape: Pad.trayShape(pad),
  place: {x: 0., y: 0.},
  width: Pad.trayWidth(pad),
  hand: pad.settings.hand,
}

/** The classes of a cell: on, idle, and blue while its help shows. In the
 * help mode, no toggle shows on or off. */
let classOf = (pad: Pad.t, base, cell: Tray.cell, ~on=false, ~idle=false) =>
  `${base}${on && !pad.help ? " on" : ""}${idle ? " idle" : ""}${pad.helped == Some(cell)
      ? " asked"
      : ""}`

// The icons of the croquis: 24 units, drawn with a thin line in the current
// color, as undo and the eraser.

let icon = (body: React.element) =>
  <svg className="tray__icon" viewBox="0 0 24 24" ariaHidden=true> body </svg>

let path = d => icon(<path d />)

/** An icon that draws small in its box: it takes more of it. */
let largeIcon = (body: React.element) =>
  <svg className="tray__icon large" viewBox="0 0 24 24" ariaHidden=true> body </svg>

let undoIcon = path("M8.5 5L4.5 9L8.5 13M4.5 9H14A5 5 0 0 1 14 19H8")
let redoIcon = path("M15.5 5L19.5 9L15.5 13M19.5 9H10A5 5 0 0 0 10 19H16")
let eraserIcon = path("M4 15L13.5 5.5L19.5 11.5L12.5 18.5H7.5ZM9 10L15 16M4.5 21H20")
/** The brush from above, as flat, as turned and as uneven as it paints. */
let shapeIcon = (~form, ~angle, ~outline) => {
  let points =
    Nib.make(~form, ~angle, ~time=Some(outline))
    ->Nib.drawn
    ->Array.map(((x, y)) => `${number(12. +. 8. *. x)},${number(12. +. 8. *. y)}`)
    ->Array.join(" ")
  icon(<polygon points fill="currentColor" stroke="none" />)
}
/** A quarter turn, left and right (Anna, 2026-12-28). The sign itself is in the
 * middle of its box, and not the center of the turn. Refused: one arrow, which looks
 * like undo or redo, an arc over the top, which looks like headphones, and a
 * page under the arrows, which is junk at this size: the paper button says
 * already that all this is the paper. */
let rotateIcon = path("M4 8H8.5A7.75 7.75 0 0 1 16.25 15.75V20.25M7.5 4.5L4 8L7.5 11.5M12.75 16.75L16.25 20.25L19.75 16.75")

let gravityIcon = icon(
  <>
    <rect x="8" y="3" width="8" height="15" rx="2" transform="rotate(25 12 10.5)" />
    <path d="M4 21H20" />
  </>,
)
let wetPath = "M12 3.5C15 8 17.5 11 17.5 14.5A5.5 5.5 0 0 1 6.5 14.5C6.5 11 9 8 12 3.5Z"
let pressureIcon = icon(<path d=pressurePath fill="currentColor" stroke="none" />)
/** The pipette of the hexagons, in the line of the croquis: its bulb, its
 * collar and its tube, tilted. */
let pipetteIcon = icon(
  <g transform="translate(12 12) rotate(45)">
    <rect x="-3" y="-10" width="6" height="5.5" rx="2.5" />
    <path d="M-4.5 -4.5H4.5M-2 -4.5V5L0 8.5L2 5V-4.5" />
  </g>,
)
/** A hand that points its finger up, as a finger on the glass. */
let fingerIcon = largeIcon(
  <path d="M9.5 13.5V5.5A1.5 1.5 0 0 1 12.5 5.5V11.5M12.5 10.5A1.5 1.5 0 0 1 15.5 10.5V12M15.5 11.5A1.5 1.5 0 0 1 18.5 11.5V16C18.5 19 16.5 21 13.5 21H12C10 21 9 20 7.8 18.5L5.6 15.6C5 14.8 5.8 13.6 6.8 14.1L9.5 15.8" />,
)
let paletteIcon = icon(
  <>
    <path
      d="M12 4A8 8 0 1 0 12 20C13.5 20 13.5 18 12.5 17C11.5 16 12.5 14 14 14H16A4 4 0 0 0 20 10C20 6.5 16.5 4 12 4Z"
    />
    <circle cx="8" cy="11" r="1" />
    <circle cx="11" cy="7.5" r="1" />
    <circle cx="15.5" cy="8" r="1" />
  </>,
)
let pageIcon = icon(
  <>
    <rect x="5" y="3.5" width="14" height="17" rx="1.5" />
    <path d="M8 8H16M8 11.5H16M8 15H13" />
  </>,
)
/** The paper: a sheet in the line of the page sign, filled with the paper
 * color, or only its outline while the paper has none. It has no `data-testid`:
 * the tray finds the cell of a touch by it, and a filled sheet took the tap of
 * its option (Anna, 2026-12-28). */
let paperIcon = (color: option<string>) =>
  <svg className="tray__icon tray__paper" viewBox="0 0 24 24" ariaHidden=true>
    <path
      d="M6.5 3.5H14L18.5 8V19A1.5 1.5 0 0 1 17 20.5H6.5A1.5 1.5 0 0 1 5 19V5A1.5 1.5 0 0 1 6.5 3.5ZM14 3.5V8H18.5"
      fill={color->Option.getOr("none")}
      className={color == None ? "paper-empty" : "paper-filled"}
    />
  </svg>
/** No color: a disc with a bar. Refused: a bin, which looks like it erases the
 * drawing (Anna, 2026-12-28). */
let clearPaperIcon = icon(
  <>
    <circle cx="12" cy="12" r="8" />
    <path d="M6.5 17.5L17.5 6.5" />
  </>,
)
/** The pages: one ends and the next one starts. Refused: two sheets, which look
 * like a copy (Anna, 2026-12-28). */
let pagesIcon = path(
  "M5.5 3V7.5A1.5 1.5 0 0 0 7 9H17A1.5 1.5 0 0 0 18.5 7.5V3M5.5 21V16.5A1.5 1.5 0 0 1 7 15H17A1.5 1.5 0 0 1 18.5 16.5V21",
)
let zoomIcon = icon(
  <>
    <circle cx="10.5" cy="10.5" r="5.5" />
    <path d="M15 15L20 20M8.5 10.5H12.5M10.5 8.5V12.5" />
  </>,
)
let handPath = "M8 13V6.5A1.5 1.5 0 0 1 11 6.5V12M11 11V5A1.5 1.5 0 0 1 14 5V11M14 11V6A1.5 1.5 0 0 1 17 6V14C17 18 14.5 20.5 11.5 20.5C9 20.5 7.5 19 6 16.5L4.5 13.5A1.4 1.4 0 0 1 7 12.3L8 13.5"
// The trash draws small in its box: it takes more of it (Anna, 2026-12-22).
let trashIcon = largeIcon(<path d="M5 7H19M10 7V4.5H14V7M7 7L8 19.5H16L17 7" />)
let themeIcon = icon(
  <>
    <circle cx="12" cy="12" r="7" />
    <path d="M12 5A7 7 0 0 1 12 19Z" fill="currentColor" />
  </>,
)
/** The fill: a wash brush, wide and flat (Anna, 2026-12-22, from the
 * proposals of the page "Pen icons"). Refused: a bucket of paint, which
 * nobody empties, and a shape filled inside, which is no outline. */
let fillIcon = icon(
  <>
    <path d="M12 2.5V8.5" />
    <path d="M7 8.5H17V12H7Z" />
    <path d="M7 12C6.5 15 6 18 6.5 21.5H17.5C18 18 17.5 15 17 12" />
    <path d="M10 15V19M14 15V19" />
  </>,
)

/** The style of the paint button (Anna, 2026-12-29): a nib for the vector
 * lines, a filled shape, a pencil, a pointed brush for ink or a flat brush (Anna, 2026-12-30). The tip has the color of the
 * pen. With no `tip`, the brush only smudges: its tip is empty, over a smear.
 * Refused: a curve with its two handles, which looks like an editor of curves, a bottle, a
 * drop or a brush line for ink, a drop for the refill, and a toggle for wet paper. */
let styleIcon = (style: string, ~tip: option<string>) => {
  let fill: JsxDOMStyle.t = {fill: tip->Option.getOr("none")}
  let hollow: JsxDOMStyle.t = tip == None ? {} : {stroke: "var(--pen-tray-panel)"}
  <svg className="tray__icon tray__style" viewBox="0 0 24 24" ariaHidden=true>
    <g transform={tip == None ? "translate(12 9.5)" : "translate(12 12)"}>
      {switch style {
      | "vector" =>
        <>
          <path d="M-3.5 -5V-9.5H3.5V-5" />
          <path d="M0 10L-6 0L-3.5 -5H3.5L6 0Z" style=fill />
          <path d="M0 8.5V2.5M0 -.5A1.5 1.5 0 1 0 .01 -.5" style=hollow />
        </>
      | "fill" => <path d="M-8 2C-9 -5 -3 -9 2 -7C5 -6 9 -5 8.5 0C8 4 5 4 3 7C0 10 -7 8 -8 2Z" style=fill />
      | "pencil" =>
        <>
          <path d="M-9 9L-7 3L4.5 -8.5L8.5 -4.5L-3 7ZM2 -6L6 -2" />
          <path d="M-9 9L-7 3L-3 7Z" style=fill />
        </>
      | "ink" =>
        <>
          <path d="M-1.3 -3.5V-10.5H1.3V-3.5M-2.8 -.5L-2.3 -3.5H2.3L2.8 -.5Z" />
          <path d="M-2.8 -.5C-5.2 3 -3.4 6.5 0 10.5C3.4 6.5 5.2 3 2.8 -.5Z" style=fill />
        </>
      | _ =>
        <>
          <path d="M-1.5 -2V-10H1.5V-2M-5.5 2V-2H5.5V2" />
          <path d="M-5.5 2H5.5V9C3.5 7.5 2 10.5 0 9C-2 7.5 -3.5 10.5 -5.5 9Z" style=fill />
        </>
      }}
      {tip == None ? <path d="M-9 13C-6 11 -3 15 0 13S6 11 9 13" /> : React.null}
    </g>
  </svg>
}

/** Wet paper: a large drop with the sign of the mixing mode inside (Anna,
 * 2026-12-22). */
let mixDropIcon = (sign: string) =>
  <svg className="tray__icon tray__mixdrop" viewBox="0 0 24 24" ariaHidden=true>
    <path d="M12 1.5C16.2 7.2 20 11 20 15.2A8 8 0 0 1 4 15.2C4 11 7.8 7.2 12 1.5Z" />
    <text className="tray__sign" x="12" y="19.4" textAnchor="middle"> {React.string(sign)} </text>
  </svg>

/** Lines become pixels: a stroke, smooth in its lower half, and in its upper half the pixels of a
 * grid of 6 by 6, each with the shade of what the stroke covers (Anna, 2027-01-01).
 * `.maia/drawings/lines-to-pixels.py` computes it. */
let pixelsIcon = {
  let side = 20. /. 6.
  let pixels = [
    (3., 0., "0.17"),
    (4., 0., "0.58"),
    (5., 0., "0.3"),
    (2., 1., "0.19"),
    (3., 1., "0.95"),
    (4., 1., "0.56"),
    (2., 2., "0.75"),
    (3., 2., "1"),
    (4., 2., "0.19"),
  ]
  <svg className="tray__icon tray__pixels" viewBox="0 0 24 24" ariaHidden=true>
    <path
      d="M3.2 20.7L4.2 20.9L5.2 20.9L6.1 20.8L7.1 20.7L8 20.4L9 20L9.8 19.5L10.7 18.9L11.4 18.2L12.1 17.5L12.8 16.7L13.4 15.8L13.9 15L14.4 14.1L14.8 13.3L15.1 12.4L15.3 12H8.7L8.5 12.4L8.2 13.3L8 14L7.7 14.8L7.5 15.5L7.3 16.2L7 16.9L6.8 17.5L6.4 18L6 18.5L5.5 19L4.9 19.3L4.1 19.6L3.2 19.7Z"
    />
    {pixels
    ->Array.map(((column, row, shade)) =>
      <rect
        key={`${number(column)} ${number(row)}`}
        x={number(2. +. column *. side)}
        y={number(2. +. row *. side)}
        width={number(side)}
        height={number(side)}
        fillOpacity=shade
        shapeRendering="crispEdges"
      />
    )
    ->React.array}
  </svg>
}

/** The rows of wells: two lines, one, or a dotted line for none. */
let rowsIcon = (rows: int) =>
  switch rows {
  | 2 => path("M5 9H19M5 15H19")
  | 1 => path("M5 12H19")
  | _ => icon(<path d="M5 12H19" strokeDasharray="1 3" />)
  }

/** The guides of the pages, with no page around them: lines, closed squares, or
 * a bar for none. The squares are 16 wide and the lines 14, since a closed shape
 * looks smaller (Anna, 2026-12-28). */
let guidesIcon = (guides: string) =>
  switch guides {
  | "lines" => path("M5 5H19M5 12H19M5 19H19")
  | "squares" => path("M4 4H20V20H4ZM4 12H20M12 4V20")
  | _ => path("M6 18L18 6")
  }

/** The margin: the top and the left side of the page, with the margin line
 * near the side or far from it, or with no line (Anna, 2026-12-28). */
let marginIcon = (margin: string) => {
  let corner = "M19 4H6.5A1.5 1.5 0 0 0 5 5.5V20.5"
  switch margin {
  | "normal" => path(`${corner}M9.5 4V20.5`)
  | "wide" => path(`${corner}M15 4V20.5`)
  | _ => path(corner)
  }
}

/** The paste: a sheet on a clipboard. */
let pasteIcon = path("M9 6H6V20H18V6H15M9 4H15V8H9ZM9 12.5H15M9 16H13")
/** The copy: a sheet over another. */
let copyIcon = path("M9 9H19V19H9ZM15 5H5V15")
/** The reset: the wells of a new tray, a full row over a row of lines. Refused
 * (Anna, 2026-12-28): an arrow that turns back, which looked like undo. */
let resetIcon = icon(
  <>
    {[6., 12., 18.]
    ->Array.map(x => <circle key={number(x)} cx={number(x)} cy="8.5" r="2.4" fill="currentColor" stroke="none" />)
    ->React.array}
    {[6., 12., 18.]
    ->Array.map(x => <circle key={number(x)} cx={number(x)} cy="15.5" r="1.9" />)
    ->React.array}
  </>,
)

/** The help: a question mark. Refused: a circle around it (Anna, 2026-12-27). */
let helpIcon = largeIcon(<path d="M8 8.6A4 4 0 1 1 13.6 12.3C12.4 12.9 12 13.6 12 15M12 18.9V19" />)

let handIcon = (~left) =>
  largeIcon(left ? <path d=handPath transform="matrix(-1 0 0 1 24 0)" /> : <path d=handPath />)

/** The opacity: a circle half filled at that opacity. */
let opacityIcon = (opacity: float) =>
  icon(
    <>
      <circle cx="12" cy="12" r="7" />
      <path d="M12 5A7 7 0 0 1 12 19Z" fill="currentColor" fillOpacity={number(opacity)} />
    </>,
  )

/** The name of a cell of the tray, as its pointers read it. */
let toolName = (tool: Tray.tool) =>
  switch tool {
  | Undo => "undo"
  | Redo => "redo"
  | Eraser => "eraser"
  | Paint => "paint"
  | PressureTool => "pressure"
  | Picker => "picker"
  }

let extraName = (extra: Tray.extra) =>
  switch extra {
  | Rows => "rows"
  | Pick => "pick"
  | Hand => "hand"
  | Zoom => "zoom"
  | Theme => "theme"
  | Paper => "paper"
  | Palettes => "palettes"
  | ClearPaper => "clear-paper"
  | Sheets => "pages"
  | Rotate => "rotate"
  | Gravity => "gravity"
  | Shape => "shape"
  | Blend => "mix"
  | Style => "style"
  | Fingers => "finger"
  | Help => "help"
  | Numbers => "numbers"
  | CopyPalette => "copy"
  | ResetPalette => "reset"
  | EmptyPalette => "clear"
  | CopyBoard => "copy-board"
  | PasteBoard => "paste-board"
  }

let extras: array<Tray.extra> = [
  Rows,
  Pick,
  Hand,
  Zoom,
  Theme,
  Paper,
  Palettes,
  ClearPaper,
  Sheets,
  Rotate,
  Gravity,
  Shape,
  Blend,
  Style,
  Fingers,
  Help,
  Numbers,
  CopyPalette,
  ResetPalette,
  EmptyPalette,
  CopyBoard,
  PasteBoard,
]

let tools: array<Tray.tool> = [Undo, Redo, Eraser, Paint, PressureTool, Picker]

let keepName = (keep: Tray.keep) =>
  switch keep {
  | KeepColor => "color"
  | KeepLine => "line"
  | KeepOpacity => "opacity"
  | KeepPressure => "pressure"
  | KeepBrush => "brush"
  | KeepTeacher => "teacher"
  | KeepZoom => "zoom"
  | Clears => "empty"
  }

let keeps: array<Tray.keep> = [KeepColor, KeepLine, KeepOpacity, KeepPressure, KeepBrush, KeepTeacher, KeepZoom, Clears]

let ruleName = (rule: Tray.rule) =>
  switch rule {
  | Guide(kind) => `guides-${kind}`
  | Edge(kind) => `margin-${kind}`
  | Every(mm) => `every-${number(mm)}`
  }

let rules: array<Tray.rule> = [
  ...Pages.guideKinds->Array.map(kind => Tray.Guide(kind)),
  ...["none", ...Pages.marginWidths]->Array.map(kind => Tray.Edge(kind)),
  ...Pages.spacings->Array.map(mm => Tray.Every(mm)),
]

let testIdOf = (cell: Tray.cell) =>
  switch cell {
  | PenCell => "pen"
  | LineButton => "line"
  | Board => "board"
  | Grip => "grip"
  | Bar => "bar"
  | Page => "ring"
  | Well(index) => `w${index->Int.toString}`
  | Tool(tool) => `t:${toolName(tool)}`
  | Extra(extra) => `x:${extraName(extra)}`
  | Keep(keep) => `k:${keepName(keep)}`
  | Palette(picker) => `p:${picker}`
  | Mixer(mode) => `m:${mode->Int.toString}`
  | Brusher(brush) => `b:${brush->Int.toString}`
  | Numbered(number) => `n:${number->Int.toString}`
  | Tuner(knob) => `u:${Tune.nameOf(knob)}`
  | Rule(rule) => `r:${ruleName(rule)}`
  | Unit => "unit"
  | Gap => "gap"
  | AllPixels => "all-pixels"
  | DryInk => "dry-ink"
  }

/** Undo, or the eraser: a round button of the bar. */
module Round = {
  @react.component
  let make = leaf((~pad: Pad.t, ~tool: Tray.tool) => {
    let layout = framed(pad)
    let cell = Tray.Tool(tool)
    let on = tool == Eraser && pad.settings.tool == "eraser"
    <div
      className={classOf(pad, "tray__round tray__tool", cell, ~on, ~idle=tool == Undo && !Pad.undoes(pad))}
      dataTestId={testIdOf(cell)}
      style={around(Tray.barMiddle(layout, cell), Tray.sideButton(layout.shape))}
    >
      {tool == Eraser ? eraserIcon : undoIcon}
    </div>
  })
}

/** The color button: a disc of the pen's color, with a thick edge. While
 * the paint shows, it fills up to the load of the brush. While the ring of
 * the pen moves, it shows the color the ring reaches. It is on while the
 * paint options show. */
module ColorButton = {
  @react.component
  let make = leaf((~pad: Pad.t) => {
    let layout = framed(pad)
    let pen = Pad.penCell(pad)
    let load = useComputed(() => Pad.penLoad(pad))
    let reached = useComputed(() =>
      switch Tray.menuOf(pad.tray) {
      | Some({well}) if well == Tray.penWell =>
        Tray.shownWell(pad.tray, Tray.penWell, None)->Option.flatMap(well => well.color)
      | _ => None
      }
    )
    let paint = useComputed(() => Pad.paintShown(pad))
    let color = switch (reached, paint) {
    | (Some(color), _) => Ink.opaque(color)
    | (None, Some(paint)) => Ink.opaque(paint)
    | (None, None) => cssOf(pad, pen.color)
    }
    let background = switch (load, reached) {
    | (Some(load), None) => {
        let level = `${number(Math.round(load *. 100.))}%`
        `linear-gradient(to top, ${color} ${level}, var(--pen-tray-panel) ${level})`
      }
    | _ => color
    }
    let on = pad.paintRow != None
    <div
      className={classOf(pad, "tray__round tray__color", PenCell, ~on)}
      dataTestId="pen"
      style={{...around(Tray.barMiddle(layout, PenCell), Tray.metricsOf(layout.shape).button), background}}
    />
  })
}

/** The line button: a dot as wide as the pen's line writes now, in its
 * color at its opacity, and while it turns, as the dial gives it. The dot
 * stops at its button. With the eraser on, it is the round of the eraser. It is on while the brush options show. */
module LineButton = {
  @react.component
  let make = leaf((~pad: Pad.t) => {
    let layout = framed(pad)
    let size = Tray.metricsOf(layout.shape).line
    let pen = Pad.ownPen(pad)
    let erases = pad.settings.tool == "eraser"
    let (shown, opacity) = switch pad.tray {
    | Dialing({line, well}) if well == Tray.eraserWell => (Pad.dialShown(pad, line, Pen), line.opacity)
    | Dialing({line, kind, well}) if well == Tray.penWell => (Pad.dialShown(pad, line, kind), line.opacity)
    | _ if erases => (Pad.eraserDot(pad), pad.settings.eraserOpacity)
    | _ => (Pad.lineDot(pad), pen.opacity)
    }
    let dot = Rings.clamp(shown, 1., size -. 8.)
    <div
      className={classOf(pad, "tray__round tray__line", LineButton, ~on=pad.brushRow)}
      dataTestId="line"
      style={around(Tray.barMiddle(layout, LineButton), size)}
    >
      <i
        className={erases ? "tray__nib eraser" : "tray__nib"}
        style={{
          width: px(dot),
          height: px(dot),
          backgroundColor: erases ? `rgba(255, 255, 255, ${number(opacity)})` : Pad.paintShown(pad)->Option.mapOr(cssOf(pad, pen.color), Ink.opaque),
          opacity: number(erases ? 1. : opacity),
        }}
      />
    </div>
  })
}

/** A cell of the grid under the bar: a well or an option, all of one size
 * at one pitch (Anna, 2026-12-22). `base` and `look` give its kind and its
 * look, `style` adds to its place, and `children` is its face. */
module Cell = {
  @react.component
  let make = (
    ~pad: Pad.t,
    ~cell: Tray.cell,
    ~at: Tray.spot,
    ~base: string,
    ~on=false,
    ~idle=false,
    ~selected=false,
    ~style: JsxDOM.style={},
    ~children=React.null,
  ) => {
    let size = Tray.metricsOf(Pad.trayShape(pad)).well
    <div
      className={`${classOf(pad, base, cell, ~on, ~idle)}${selected ? " selected" : ""}`}
      dataTestId={testIdOf(cell)}
      style={{
        ...style,
        left: px(at.x -. size /. 2.),
        top: px(at.y -. size /. 2.),
        width: px(size),
        height: px(size),
      }}
    >
      children
    </div>
  }
}

/** A well: a disc of its color, a dot of its line on white, its opacity as a
 * sign, or a dashed circle when it is empty. A ring around it while the
 * eyedropper picks for it. */
module Well = {
  @react.component
  let make = leaf((~pad: Pad.t, ~index: int) => {
    let layout = framed(pad)
    let size = Tray.metricsOf(layout.shape).well
    // The circle of its link marks the well whose options show. Refused (Anna,
    // 2026-12-28): a thin ring with a white gap on it.
    let selected = useComputed(() => Pad.outlines(pad, index))
    // The selected well shows at once what the ring or the line button give
    // it.
    let well = useComputed(() =>
      pad.wellRow == Some(index) && !Pad.selects(pad)
        ? Pad.liveWell(pad, index)
        : Tray.shownWell(
            pad.tray,
            index,
            pad.wells[index]->Option.flatMap(well => well),
            ~selected=Pad.selects(pad),
          )
    )
    // Docked, the handle takes the place of the last well that shows.
    switch Tray.handleWell(layout.shape) == Some(index) ? None : Tray.wellMiddle(layout, index) {
    | None => React.null
    | Some(at) => {
        let place: JsxDOM.style = {}
        let dot = (color, opacity) =>
          <i
            className="tray__dot"
            style={{
              width: px(Pad.dotOf(pad, well->Option.flatMap(well => well.width)->Option.getOr(1.)) *. size),
              height: px(Pad.dotOf(pad, well->Option.flatMap(well => well.width)->Option.getOr(1.)) *. size),
              background: color,
              opacity: number(opacity),
            }}
          />
        let opacity = well->Option.flatMap(well => well.opacity)->Option.getOr(1.)
        let (look, style, content) = switch Tray.lookOf(well) {
        | Filled(color) => (
            "filled",
            {...place, background: cssOf(pad, color), opacity: number(opacity)},
            React.null,
          )
        | Dotted(color) => ("dotted", place, dot(cssOf(pad, color), opacity))
        | Lined => ("dotted", place, dot("#111", opacity))
        | Shaded(opacity) => ("dotted", place, opacityIcon(opacity))
        | Signed(mix) => ("dotted", place, mixDropIcon(Mix.modeOf(mix).sign))
        | Dashed => ("empty", place, React.null)
        }
        // A well that keeps its brush shows its mixing mode in the corner.
        let badge = Tray.badgeOf(well)
        <Cell pad cell=Well(index) at base={`tray__well tray__well--${look}`} selected style>
          content
          {badge->Option.mapOr(React.null, mix =>
            <b className="tray__badge"> {React.string(Mix.modeOf(mix).sign)} </b>
          )}
        </Cell>
      }
    }
  })
}

/** The curve of a value of the brush's curves, from 0 to 1 left to right,
 * from 0 to 1 up (Anna, 2026-12-22). The shape is the underside of the
 * brush, from its center to its edge: its height over the paper, d^p, as a
 * pointy brush points down. The fill and the pickup go along a stroke, from
 * a full brush at the left to an empty one at the right, after 1500 px. */
let curveIcon = (pad: Pad.t, knob: Tune.knob, value: float) => {
  let at = (x: float) =>
    switch knob {
    | Shape => Math.pow(x, ~exp=value)
    | Fill => Tune.lays(~shape=1., ~fill=value, ~load=1. -. x, ~d=0.)
    | Pick => Tune.picks(~fill=pad.settings.brushFill, ~pick=value, ~load=1. -. x)
    }
  let d =
    Array.fromInitializer(~length=17, index => Int.toFloat(index) /. 16.)
    ->Array.mapWithIndex((x, index) =>
      `${index == 0 ? "M" : "L"}${number(4. +. 16. *. x)} ${number(20. -. 16. *. Math.min(at(x), 1.))}`
    )
    ->Array.join(" ")
  <svg className="tray__curve" viewBox="0 0 24 24" ariaHidden=true>
    <path className="tray__axes" d="M4 4V20H20" />
    <path d />
  </svg>
}

/** What an option shows: its icon, or for a swatch and a toggle of color,
 * the color itself. */
let optionFace = (pad: Pad.t, cell: Tray.cell) =>
  switch cell {
  | Tool(Redo) => redoIcon
  | Tool(PressureTool) => pressureIcon
  | Tool(Paint) => fillIcon
  | Tool(Picker) => paletteIcon
  | Well(index) => {
      let color =
        Tray.shownWell(pad.tray, index, Pad.wellOf(pad, index))->Option.flatMap(well => well.color)
      // A color is a disc, as in the options of a well.
      <i className="tray__chip" style={{background: color->Option.mapOr("var(--bg, #fff)", Ink.opaque)}} />
    }
  | Extra(extra) =>
    switch extra {
    | Rows => rowsIcon(pad.wellRows)
    | Pick => pipetteIcon
    | Hand => handIcon(~left=pad.settings.hand == "left")
    | Zoom => zoomIcon
    | Theme => themeIcon
    | Paper => paperIcon(Pad.wellOf(pad, Tray.deskSwatch)->Option.flatMap(well => well.color)->Option.map(Ink.opaque))
    // The palette shows its kind: the ring or the hexagons.
    | Palettes =>
      <span className="tray__kind">
        {sign(
          ~size=18,
          Tray.palettes
          ->Array.find(palette => palette.picker == pad.settings.picker)
          ->Option.mapOr("ring", palette => palette.sign),
        )}
      </span>

    | ClearPaper => clearPaperIcon
    | Sheets => pagesIcon
    | Rotate => rotateIcon
    | Gravity => gravityIcon
    | Shape => shapeIcon(~form=pad.settings.brushForm, ~angle=pad.settings.brushAngle, ~outline=pad.outline)
    | Blend =>
      <span className="tray__mode"> {React.string(Mix.modeOf(Pad.mixShown(pad)).sign)} </span>
    | Style => styleIcon(Pad.styleShown(pad), ~tip=Pad.smudges(pad) ? None : Some(cssOf(pad, pad.settings.color)))
    | Fingers => fingerIcon
    | Help => helpIcon
    | Numbers =>
      <b className="tray__number boxed"> {React.string((pad.settings.palette + 1)->Int.toString)} </b>
    | CopyPalette => copyIcon
    | ResetPalette => resetIcon
    | EmptyPalette => trashIcon
    | CopyBoard => copyIcon
    | PasteBoard => pasteIcon
    }
  | Rule(Guide(kind)) => guidesIcon(kind)
  | Rule(Edge(kind)) => marginIcon(kind)
  | Rule(Every(mm)) => <b className="tray__number"> {React.string(number(mm))} </b>
  | Unit => <span className="tray__unit"> {React.string("mm")} </span>
  // A copy that waits for a second tap asks on the number.
  | Numbered(number) =>
    <b className="tray__number">
      {React.string(`${(number + 1)->Int.toString}${pad.copying == CopyAsks(number) ? "?" : ""}`)}
    </b>
  | Keep(keep) => {
      let held = pad.wellRow->Option.flatMap(index => Pad.wellOf(pad, index))
      let kept = Pad.wellKeeps(pad, keep)
      let {color, width, opacity} = pad.settings
      switch keep {
      | KeepColor => {
          let color = kept ? held->Option.flatMap(well => well.color)->Option.getOr(color) : Pad.keptColor(pad)
          <i className="tray__chip" style={{background: cssOf(pad, color)}} />
        }
      | KeepLine => {
          let width = kept ? held->Option.flatMap(well => well.width)->Option.getOr(width) : width
          <i className="tray__bar" style={{height: px(Rings.clamp(Pad.dotOf(pad, width) *. 10., 1.5, 6.))}} />
        }
      | KeepOpacity =>
        opacityIcon(kept ? held->Option.flatMap(well => well.opacity)->Option.getOr(opacity) : opacity)
      | KeepPressure => pressureIcon
      | KeepBrush => {
          let mix = kept ? held->Option.flatMap(well => well.mix)->Option.getOr(pad.settings.mix) : pad.settings.mix
          let brush = kept ? held->Option.flatMap(well => well.brush) : Some(Pad.styleOf(pad))
          let {sign} = Mix.modeOf(mix)
          switch brush {
          | None => mixDropIcon(sign)
          | Some(brush) =>
            <>
              {styleIcon(brush, ~tip=Some("currentColor"))}
              <b className="tray__badge"> {React.string(sign)} </b>
            </>
          }
        }
      | KeepTeacher => <span className="tray__kind"> {sign(~size=18, "teacher")} </span>
      | KeepZoom => zoomIcon
      | Clears => trashIcon
      }
    }
  | _ => React.null
  }

/** A toggle is on while what it turns on is: a thin circle shows it. */
let optionOn = (pad: Pad.t, cell: Tray.cell) =>
  switch cell {
  | Tool(PressureTool) => pad.settings.pressure
  | Tool(Paint) => pad.settings.tool == "paint"
  | Tool(Picker) => Tray.palettesOf(pad.tray, ~hand=pad.settings.hand) != None
  | Well(index) => Tray.picksFor(pad.tray, index) || pad.wellRow == Some(index)
  // The disc of its link says that it is open.
  | Extra(Paper) => false
  | Extra(extra) => Pad.extraSign(pad, extra)->Pair.second
  | Keep(keep) => Pad.wellKeeps(pad, keep)
  | Numbered(number) => number == pad.settings.palette
  | Rule(rule) => Pad.ruled(pad, rule)
  | _ => false
  }

/** While the paper soaks, a ring turns around the wet option and fills
 * with the share done. */
let soakingRing = (pad: Pad.t, cell: Tray.cell) =>
  switch (cell, pad.soaking) {
  | (Extra(Blend), Some(done)) =>
    <svg className="tray__soaking" viewBox="0 0 40 40">
      <circle cx="20" cy="20" r="18" pathLength="100" strokeDasharray={`${number(Math.max(5., done *. 100.))} 100`} />
    </svg>
  | _ => React.null
  }

/** An option of the row that shows, at its place: a cell of the grid. */
module Choice = {
  @react.component
  let make = leaf((~pad: Pad.t, ~cell: Tray.cell, ~index: int) => {
    let layout = framed(pad)
    switch Tray.optionMiddle(layout, index) {
    | None => React.null
    | Some(at) =>
      <Cell pad cell at base="tray__option" on={optionOn(pad, cell)} idle={switch cell {
        | Tool(Redo) => !Pad.redoes(pad)
        | Numbered(number) => Pad.isBare(pad, number) && Pad.isUnpainted(pad, number)
        | Rule(rule) => Pad.distanceAlone(pad, rule)
        | _ => false
        }}>
        {optionFace(pad, cell)}
        {soakingRing(pad, cell)}
        // The finger hides the button: the shape shows above it.
        {switch (cell, pad.tray) {
        | (Extra(Shape), Shaping(_)) => <span className="tray__shaping"> {optionFace(pad, cell)} </span>
        | _ => React.null
        }}
      </Cell>
    }
  })
}

/** The fill or the drop in the bar of the floating tray: a round button
 * with the face of its option, on while its option is. */
module BarOption = {
  @react.component
  let make = leaf((~pad: Pad.t, ~cell: Tray.cell) => {
    let layout = framed(pad)
    <div
      className={classOf(pad, "tray__round tray__tool", cell, ~on=optionOn(pad, cell))}
      dataTestId={testIdOf(cell)}
      style={around(Tray.barMiddle(layout, cell), Tray.sideButton(layout.shape))}
    >
      {optionFace(pad, cell)}
      {soakingRing(pad, cell)}
    </div>
  })
}

/** A row of a curve of the brush: its curve in the first column, then its
 * title with its value, and its slider (Anna, 2026-12-22). */
module TuneRow = {
  @react.component
  let make = leaf((~pad: Pad.t, ~knob: Tune.knob, ~index: int) => {
    let layout = framed(pad)
    switch Tray.optionMiddle(layout, index) {
    | None => React.null
    | Some(at) => {
        let size = Tray.metricsOf(layout.shape).well
        let (left, right) = Tray.tuneTrackOf(layout)
        let x0 = Math.min(at.x -. size /. 2., left)
        let x1 = Math.max(at.x +. size /. 2., right)
        let value = Pad.tuned(pad, knob)
        let place = Math.max(0., Math.min(1., Tune.placeOf(knob, value)))
        <div
          className={classOf(pad, "tray__tune", Tuner(knob), ~on=false, ~idle=false)}
          dataTestId={testIdOf(Tuner(knob))}
          style={{left: px(x0), top: px(at.y -. size /. 2.), width: px(x1 -. x0), height: px(size)}}
        >
          <div className="tray__tune-curve" style={{left: px(at.x -. size /. 2. -. x0), width: px(size), height: px(size)}}>
            {curveIcon(pad, knob, value)}
          </div>
          <div className="tray__tune-slider" style={{left: px(left -. x0), width: px(right -. left)}}>
            <div className="tray__tune-title">
              <span> {React.string(Tune.titleOf(knob))} </span>
              <b> {React.string(Tune.labelOf(knob, value))} </b>
            </div>
            <div className="tray__tune-track">
              {knob == Fill
                ? <i className="tray__tune-board" style={{width: `${number(Tune.board *. 100.)}%`}} />
                : React.null}
              <i className="tray__tune-knob" style={{left: `${number(place *. 100.)}%`}} />
            </div>
          </div>
        </div>
      }
    }
  })
}

/** The help line: the title of the cell chosen, and what it does. */
module HelpLine = {
  @react.component
  let make = leaf((~pad: Pad.t) =>
    switch (Tray.helpBox(framed(pad)), pad.helped) {
    | (Some(box), Some(cell)) => {
        let (title, text) = Tray.helpOf(cell)
        let shape = Pad.trayShape(pad)
        let style = placeOf(box)
        // Docked, the help follows the size unit, as the croquis.
        let style = shape.docked ? {...style, fontSize: px(14. *. shape.unit)} : style
        <div className="tray__help" style>
          <b> {React.string(title)} </b>
          {React.string(text)}
        </div>
      }
    | (Some(box), None) => <div className="tray__help" style={placeOf(box)} />
    | _ => React.null
    }
  )
}

/** The board of paint under the rows: one pixel of its canvas for each
 * cell, and only the rows that show. It reads the paint and its count of
 * changes, and no place. */
module Paint = {
  @react.component
  let make = leaf((~pad: Pad.t) => {
    let canvas = React.useRef(Nullable.null)
    let board = pad.board
    let painted = pad.painted
    let rows = Pad.boardRows(pad)
    React.useEffect3(() => {
      canvas.current
      ->Nullable.toOption
      ->Option.forEach(element => Browser.putsPixels(element, board.rgba, Board.cols, Board.rows))
      None
    }, (board, painted, rows))
    <canvas
      ref={ReactDOM.Ref.domRef(canvas)}
      className={classOf(pad, "tray__board", Board)}
      width={Board.cols->Int.toString}
      height={rows->Int.toString}
      dataTestId="board"
      style={placeOf(Tray.boardOf(framed(pad)))}
    />
  })
}

/** The copy and the paste of the board, over a veil, while the palette options
 * show (Anna, 2026-12-28). */
module BoardMenu = {
  @react.component
  let make = leaf((~pad: Pad.t) =>
    if Pad.boardMenu(pad) {
      let layout = framed(pad)
      let button = (cell: Tray.cell, ~idle=false) =>
        <div
          className={classOf(pad, "tray__round tray__tool", cell, ~idle)}
          dataTestId={testIdOf(cell)}
          style={around(Tray.boardButtonAt(layout, cell), Tray.boardButton(layout))}
        >
          {optionFace(pad, cell)}
        </div>
      <>
        <div className="tray__veil" dataTestId="board" style={placeOf(Tray.boardOf(layout))} />
        {button(Extra(CopyBoard))}
        {button(Extra(PasteBoard), ~idle=pad.paintKept == None)}
      </>
    } else {
      React.null
    }
  )
}

/** The handle: a pill with three dots, in the zone that takes a touch:
 * under the floating board, or docked in the cell of the last well, where
 * the pill is as wide as the cell. */
module Handle = {
  @react.component
  let make = leaf((~pad: Pad.t) => {
    let layout = framed(pad)
    let base = Tray.handleWell(layout.shape) != None
      ? "tray__handle in-cell"
      : pad.settings.hand == "left"
      ? "tray__handle left"
      : "tray__handle"
    <div className={classOf(pad, base, Grip)} dataTestId="grip" style={placeOf(Tray.handleZone(layout))}>
      <span>
        <i />
        <i />
        <i />
      </span>
    </div>
  })
}

/** The links from a well, the color and the line buttons to their options, behind the
 * cells: see `Tray.linkOf`. */
module Links = {
  @react.component
  let make = leaf((~pad: Pad.t) => {
    let layout = framed(pad)
    let links =
      (pad.help ? [] : Pad.linkedOptions(pad))->Array.filterMap(((button, first, last)) =>
        Tray.linkOf(layout, button, ~at=?Pad.optionIndex(pad, button), ~first, ~last)->Option.map(link => (
          switch button {
          | LineButton => "ink"
          | Well(_) => "well"
          | Extra(_) => "paper"
          | _ => "paint"
          },
          link,
        ))
      )
    let part = (kind, name, style) =>
      <i key={`${kind} ${name}`} className={`tray__link tray__link--${name} tray__${kind}`} style />
    let halos = links->Array.map(((name, {ring, radius})) => part("halo", name, around(ring, 2. *. radius)))
    // From the last row to the first: the line of the paint goes under the lane
    // of the ink (Anna, 2026-12-26), and both under the lane of the well. Refused: over it, through its options.
    // The paper button lies in the lane of the paint: its line goes over it.
    let (paper, others) = (
      links->Array.filter(((name, _)) => name == "paper"),
      links->Array.filter(((name, _)) => name != "paper"),
    )
    let parts = [...others->Array.toReversed, ...paper]->Array.flatMap(((name, {lane, line})) => [
      part("lane", name, placeOf(lane)),
      part("stem", name, placeOf(line)),
    ])
    [...parts, ...halos]->React.array
  })
}

/** The cells of the tray. It reads no place, so a drag does not draw it again. */
module Body = {
  @react.component
  let make = leaf((~pad: Pad.t) => {
    let layout = framed(pad)
    let shape = layout.shape
    // Docked, the panel's veil goes on under the strip of the handle, over
    // the board.
    let panel = Tray.panelHeight(shape) +. (shape.docked ? Tray.handleStrip(shape) : 0.)
    <>
      <div
        className="tray__grab" dataTestId="bar" style={placeOf({x: 0., y: 0., w: layout.width, h: Tray.barHeight(shape)})}
      />
      {panel > 0.
        ? <div
            className={shape.board > 0 || shape.docked ? "tray__panel over" : "tray__panel"}
            dataTestId="panel"
            style={placeOf({x: 0., y: Tray.barHeight(shape), w: layout.width, h: panel})}
          />
        : React.null}
      <Links pad />
      <Round pad tool=Undo />
      <BarOption pad cell=Extra(Style) />
      <ColorButton pad />
      <LineButton pad />
      <BarOption pad cell=Extra(Blend) />
      <Round pad tool=Eraser />
      {Array.fromInitializer(~length=Tray.shown, index =>
        <Well key={index->Int.toString} pad index />
      )->React.array}
      {Pad.optionCells(pad)
      ->Array.mapWithIndex((cell, index) =>
        switch cell {
        | Gap => React.null
        | Tuner(knob) => <TuneRow key={testIdOf(cell)} pad knob index />
        | _ => <Choice key={testIdOf(cell)} pad cell index />
        }
      )
      ->React.array}
      <HelpLine pad />
      {shape.board > 0
        ? <>
            <Paint pad />
            <BoardMenu pad />
          </>
        : React.null}
      <Handle pad />
    </>
  })
  let make = React.memo(make)
}

let cellOf = (name: string): option<Tray.cell> =>
  if name == "grip" {
    Some(Grip)
  } else if name == "all-pixels" {
    Some(AllPixels)
  } else if name == "dry-ink" {
    Some(DryInk)
  } else if name == "bar" || name == "panel" || name == "menu" {
    Some(Bar)
  } else if name == "pen" {
    Some(PenCell)
  } else if name == "board" {
    Some(Board)
  } else if name == "line" {
    Some(LineButton)
  } else if name == "ring" {
    Some(Page)
  } else if name->String.startsWith("w") {
    name->String.slice(~start=1)->Int.fromString->Option.map(index => Tray.Well(index))
  } else if name->String.startsWith("p:") {
    Some(Palette(name->String.slice(~start=2)))
  } else if name->String.startsWith("u:") {
    Tune.knobs
    ->Array.find(knob => Tune.nameOf(knob) == name->String.slice(~start=2))
    ->Option.map(knob => Tray.Tuner(knob))
  } else if name->String.startsWith("m:") {
    name->String.slice(~start=2)->Int.fromString->Option.map(mode => Tray.Mixer(mode))
  } else if name->String.startsWith("b:") {
    name->String.slice(~start=2)->Int.fromString->Option.map(brush => Tray.Brusher(brush))
  } else if name->String.startsWith("n:") {
    name->String.slice(~start=2)->Int.fromString->Option.map(number => Tray.Numbered(number))
  } else if name == "unit" {
    Some(Unit)
  } else if name->String.startsWith("r:") {
    rules
    ->Array.find(rule => ruleName(rule) == name->String.slice(~start=2))
    ->Option.map(rule => Tray.Rule(rule))
  } else if name->String.startsWith("t:") {
    tools
    ->Array.find(tool => toolName(tool) == name->String.slice(~start=2))
    ->Option.map(tool => Tray.Tool(tool))
  } else if name->String.startsWith("k:") {
    keeps
    ->Array.find(keep => keepName(keep) == name->String.slice(~start=2))
    ->Option.map(keep => Tray.Keep(keep))
  } else {
    extras
    ->Array.find(extra => extraName(extra) == name->String.slice(~start=2))
    ->Option.map(extra => Tray.Extra(extra))
  }

/** The corner of the frame of the tray in the window. */
let frameCorner = (pad: Pad.t): Ink.place => Pad.trayPlace(pad)

/** The hexagons of the palettes, in the tray so that its pointers reach
 * them. */
module Palettes = {
  @react.component
  let make = leaf((~pad: Pad.t, ~corner: option<Ink.place>=?) =>
    switch Tray.palettesOf(pad.tray, ~hand=pad.settings.hand) {
    | None => React.null
    | Some(form) => {
        let {x, y: top}: Ink.place = corner->Option.getOr(frameCorner(pad))
        let at: Ink.place = {x, y: top}
        let on = Tray.paletteOn(pad.tray)
        <svg className="tray__palettes">
          <g transform={`translate(${number(-.at.x)} ${number(-.top)})`}>
            <Hexagons
              form
              center=Blank
              faceOf={(palette: Tray.palette) => Sign(palette.sign)}
              testIdOf={palette => `p:${palette.picker}`}
              held={Around.places(form)
              ->Array.find(((palette, _)) => on == Some(palette.picker))
              ->Option.map(Pair.second)}
            />
          </g>
        </svg>
      }
    }
  )
}


/** The options of the paint button or of the mix button: a rectangle of 2
 * columns over the page, the option in use with a ring, the one under the
 * pointer filled. Its places are the window's, as the pointers'. */
module Grid = {
  @react.component
  let make = (~pad: Pad.t, ~grid: Tray.grid, ~on: option<int>, ~current: int, ~titles, ~cellOf, ~faceOf) => {
    let corner = frameCorner(pad)
    let {x, y, w, h} = grid.box
    <>
      <div
        className="tray__menu"
        dataTestId="menu"
        style={placeOf({x: x -. corner.x, y: y -. corner.y, w, h})}
      />
      {grid.places
      ->Array.mapWithIndex((place, index) =>
        <div
          key={index->Int.toString}
          className={`tray__choice${index == current ? " on" : ""}${on == Some(index) ? " at" : ""}`}
          dataTestId={testIdOf(cellOf(index))}
          title={titles->Array.getUnsafe(index)}
          style={around({x: place.x -. corner.x, y: place.y -. corner.y}, grid.pitch)}
        >
          {faceOf(index)}
        </div>
      )
      ->React.array}
    </>
  }
}

/** The ink dries: the sun over a drop (Anna, 2027-01-02). */
let dryIcon =
  <svg className="tray__icon tray__dry" viewBox="0 0 24 24" ariaHidden=true>
    <circle cx="9" cy="9" r="3.6" />
    <path d="M9 1.6V3.4M3.8 3.8L5 5M1.6 9H3.4M3.8 14.2L5 13M14.2 3.8L13 5" />
    <path className="tray__drop" d="M16.6 10.2C18.9 13.3 21 15.4 21 17.8A4.4 4.4 0 0 1 12.2 17.8C12.2 15.4 14.3 13.3 16.6 10.2Z" />
  </svg>

/** The mixing modes, while the mix button has them open. Above them, the change of lines into
 * pixels: a small picture, and never a ring, since it is no mode (Anna, 2027-01-01). */
module MixGrid = {
  @react.component
  let make = leaf((~pad: Pad.t) =>
    switch Tray.mixingOf(pad.tray) {
    | None => React.null
    | Some(on) => {
        let grid = Pad.mixGrid(pad)
        let corner = frameCorner(pad)
        <>
          <Grid
            pad
            grid
            on={switch on {
            | Some(Mixer(mode)) => Some(mode)
            | _ => None
            }}
            current={Mix.indexOf(Pad.mixShown(pad))}
            titles={Mix.modes->Array.map(mode => mode.title)}
            cellOf={index => Tray.Mixer(index)}
            faceOf={index => React.string((Mix.modes->Array.getUnsafe(index)).sign)}
          />
          {[(grid.beyond, Tray.AllPixels, pixelsIcon), (grid.drying, Tray.DryInk, dryIcon)]
          ->Array.map(((place, cell, icon)) =>
            place->Option.mapOr(React.null, ({x, y}) =>
              <div
                key={testIdOf(cell)}
                className={`tray__choice${on == Some(cell) ? " at" : ""}`}
                dataTestId={testIdOf(cell)}
                style={around({x: x -. corner.x, y: y -. corner.y}, grid.pitch)}
              >
                {icon}
              </div>
            )
          )
          ->React.array}
        </>
      }
    }
  )
}

/** Redo above undo, while a hold shows it: filled under the pointer,
 * and pale when it has nothing to do. */
module RedoAbove = {
  @react.component
  let make = leaf((~pad: Pad.t) =>
    switch Tray.redoing(pad.tray) {
    | None => React.null
    | Some(on) => {
        let layout = Pad.trayLayout(pad)
        let corner = frameCorner(pad)
        let {x, y} = Tray.redoPlace(layout)
        <div
          className={`tray__mixer tray__offer${on ? " at" : ""}${Pad.redoes(pad) ? "" : " idle"}`}
          dataTestId={testIdOf(Tool(Redo))}
          style={around({x: x -. corner.x, y: y -. corner.y}, Math.max(Tray.sideButton(layout.shape), 44.))}
        >
          {redoIcon}
        </div>
      }
    }
  )
}

/** The styles, while a drag from the paint button, or a hold on it, has them open. */
module BrushList = {
  @react.component
  let make = leaf((~pad: Pad.t) =>
    switch Tray.brushingOf(pad.tray) {
    | None => React.null
    | Some(on) => {
        let styles = Tray.styles
        <Grid
          pad
          grid={Tray.styleGridOf(Pad.trayLayout(pad), ~window=pad.window)}
          on
          current={styles->Array.indexOf(Pad.smudges(pad) ? "smudge" : Pad.styleOf(pad))}
          titles=styles
          cellOf={index => Tray.Brusher(index)}
          faceOf={index =>
            switch styles->Array.getUnsafe(index) {
            | "smudge" => styleIcon(Pad.smudgeBrush(pad), ~tip=None)
            | style => styleIcon(style, ~tip=Some(cssOf(pad, pad.settings.color)))
            }}
        />
      }
    }
  )
}

/** The menu of the palettes, while a hold on their number has it open. */
module NumberMenu = {
  @react.component
  let make = leaf((~pad: Pad.t) =>
    switch Tray.numberingOf(pad.tray) {
    | None => React.null
    | Some((at, on)) => {
        let corner = frameCorner(pad)
        Tray.numberPlaces(at, ~window=pad.window)
        ->Array.mapWithIndex((place, number) =>
          <div
            key={number->Int.toString}
            className={`tray__mixer tray__number${number == pad.settings.palette ? " on" : ""}${on == Some(number)
                ? " at"
                : ""}`}
            dataTestId={testIdOf(Numbered(number))}
            style={around({x: place.x -. corner.x, y: place.y -. corner.y}, Tray.numberSize)}
          >
            {React.string((number + 1)->Int.toString)}
          </div>
        )
        ->React.array
      }
    }
  )
}

/** The pointers of the tray, on its root: each goes to the pad with the cell
 * it started on, with the timers of the hold and of a
 * finger's rest on the board. `fits` reads the window's size again. Answers
 * a stop. */
let listens = (pad: Pad.t, element: Dom.element, ~fits: unit => unit) => {
  let timers = Dict.make()
  let stops = (id: int) => {
    let key = id->Int.toString
    timers->Dict.get(key)->Option.forEach(stop => stop())
    timers->Dict.delete(key)
  }
  let pointer = (event: Browser.pointerEvent): Tray.pointer => {
    id: event.pointerId,
    kind: event.pointerType == "touch" ? Touch : Pen,
    x: event.clientX,
    y: event.clientY,
    mouse: event.pointerType == "mouse",
  }
  // The pointers down on the tray, by their type. Safari may give no lift, as when
  // the tray hides under the finger. A first pointer of a type says that the ones
  // before it are gone: the tray lets them go, so it is never stuck.
  let live: Map.t<int, string> = Map.make()
  let frees = (event: Browser.pointerEvent) =>
    if event.isPrimary {
      live
      ->Map.entries
      ->Array.fromIterator
      ->Array.forEach(((id, kind)) =>
        if kind == event.pointerType {
          live->Map.delete(id)->ignore
          stops(id)
          pad.trays(Cancel({...pointer(event), id}))
        }
      )
    }
  let down = (event: Browser.pointerEvent) =>
    switch Browser.cellOf(event)->Option.flatMap(cellOf) {
    | None => ()
    | Some(cell) => {
        event->Browser.preventDefault
        frees(event)
        live->Map.set(event.pointerId, event.pointerType)
        try element->Browser.capture(event.pointerId) catch {
        | _ => ()
        }
        fits()
        let at = pointer(event)
        let id = at.id
        stops(id)
        pad.trays(Down(at, cell))
        let held = setTimeout(
          () => pad.trays(Held(id)),
          Tray.holdOf(cell, at.kind),
        )
        // With `finger`, a finger on the board: the view tells the
        // tray, frame by frame, how long it stays.
        let resting = ref(pad.finger && at.kind == Touch && cell == Board)
        if resting.contents {
          let start = Browser.now()
          let rec rests = () =>
            Browser.frame(
              now =>
                if resting.contents && now -. start < Gesture.restsFor {
                  pad.trays(Rests(id, now -. start))
                  rests()
                },
            )
          rests()
        }
        timers->Dict.set(
          id->Int.toString,
          () => {
            clearTimeout(held)
            resting := false
          },
        )
      }
    }
  let move = (event: Browser.pointerEvent) => {
    event->Browser.preventDefault
    pad.trays(Move(pointer(event)))
  }
  let up = (event: Browser.pointerEvent) => {
    live->Map.delete(event.pointerId)->ignore
    stops(event.pointerId)
    pad.trays(Up(pointer(event)))
  }
  let cancel = (event: Browser.pointerEvent) => {
    live->Map.delete(event.pointerId)->ignore
    stops(event.pointerId)
    pad.trays(Cancel(pointer(event)))
  }
  let unblocks = Browser.blocksGestures(element)
  element->Browser.listen("pointerdown", down, {"passive": false})
  element->Browser.listen("pointermove", move, {"passive": false})
  element->Browser.listen("pointerup", up, {"passive": false})
  element->Browser.listen("pointercancel", cancel, {"passive": false})
  () => {
    unblocks()
    element->Browser.unlisten("pointerdown", down)
    element->Browser.unlisten("pointermove", move)
    element->Browser.unlisten("pointerup", up)
    element->Browser.unlisten("pointercancel", cancel)
  }
}


let setsTransform: (Dom.element, string) => unit = %raw(`(element, value) => { element.style.transform = value }`)

/** The frame of the tray: its place, its size, and its pointers. Docked, it
 * lies at the bottom of the window. */
module Frame = {
  @react.component
  let make = leaf((~pad: Pad.t) => {
    let root = React.useRef(Nullable.null)
    // The window's size, and the first place: the top corner of the pad on
    // the side of the hand that writes.
    let fits = element => {
      let window = Browser.windowSize()
      let box = element->Browser.parent->Browser.rect
      // Each touch reads the size: only a change draws the tray again.
      let home: Ink.place = {
        x: pad.settings.hand == "left" ? box.left +. 16. : box.left +. box.width -. Tray.width -. 16.,
        y: box.top +. 16.,
      }
      if home != pad.home {
        pad.home = home
      }
      let insets = Browser.insets()
      if insets != pad.insets {
        pad.insets = insets
      }
      // The docked tray of a phone follows the size unit, as the croquis.
      let unit = pad.mobile ? Browser.unit() : 1.
      if unit != pad.unit {
        pad.unit = unit
      }
      if window.width != pad.window.width || window.height != pad.window.height {
        pad.fits({width: window.width, height: window.height})
      }
    }
    // The place is written as it changes, in the event of the finger. React
    // draws a move after the next frame: the tray was one frame behind the
    // finger (Anna, 2026-12-28).
    React.useLayoutEffect0(() =>
      root.current
      ->Nullable.toOption
      ->Option.map(element => {
        let places = ({x, y}: Ink.place) =>
          element->setsTransform(`translate3d(${number(x)}px, ${number(y)}px, 0)`)
        places(Pad.trayPlace(pad))
        Tilia.watch(() => Pad.trayPlace(pad), places)
      })
    )
    // iPadOS may give a small size once, in the app switcher or Split View,
    // and fire no resize after it: the size is read again when the page
    // shows and when a pointer goes down on the tray.
    React.useEffect0(() =>
      root.current
      ->Nullable.toOption
      ->Option.map(
        element => {
          let fits = () => fits(element)
          fits()
          let unresizes = Browser.windowResizes(fits)
          let unshows = Browser.pageShows(fits)
          () => {
            unresizes()
            unshows()
          }
        },
      )
    )
    React.useEffect0(() =>
      root.current
      ->Nullable.toOption
      ->Option.map(element => listens(pad, element, ~fits=() => fits(element)))
    )
    let shape = Pad.trayShape(pad)
    let width = Pad.trayWidth(pad)
    <div
      className={`tray${shape.docked ? " tray--docked" : ""}${pad.help ? " tray--help" : ""}`}
      ref={ReactDOM.Ref.domRef(root)}
      style={{
        width: px(width),
        height: px(Tray.heightOf(shape, ~width)),
        display: ?(Pad.trayShows(pad) ? None : Some("none")),
      }}
    >
      <Body pad />
      <Palettes pad />
      <MixGrid pad />
      <BrushList pad />
      <NumberMenu pad />
      <RedoAbove pad />
    </div>
  })
}

/** The line of a width in its box, with its width and its opacity, at the
 * zoom of the page, or on the screen with "screenWidth". A refused 0 shows in red: the line then shows at least
 * 1 px wide and opaque, so the red shows. */
let lining = (pad: Pad.t, {width, opacity} as line: Tray.line, ~stroke) => {
  let zoom = Pad.shownZoom(pad)
  let {x, y: top, w, h} = Tray.lineBox(line, ~window=pad.window, ~hand=pad.settings.hand, ~zoom)
  let refused = Tray.refuses(line)
  let shown = refused ? Math.max(Tray.shownWidth(line, ~zoom), 1.) : Tray.shownWidth(line, ~zoom)
  let at: Tray.spot = {x: x +. w /. 2., y: top +. h /. 2. -. 7.}
  let inset = Math.min(22. +. shown /. 2., w /. 2.)
  <g className={refused ? "tray__lining refused" : "tray__lining"}>
    <rect x={number(x)} y={number(top)} width={number(w)} height={number(h)} rx="8" />
    <line
      x1={number(x +. inset)}
      y1={number(at.y)}
      x2={number(x +. w -. inset +. 0.01)}
      y2={number(at.y)}
      stroke
      strokeWidth={number(shown)}
      strokeOpacity={number(refused ? 1. : opacity)}
      strokeLinecap="round"
    />
    <text x={number(at.x)} y={number(top +. h -. 10.)} textAnchor="middle">
      {React.string(
        // On the screen, the number of a width says nothing. 100% does not show.
        [
          pad.settings.screenWidth ? None : Some(`width ${Tray.short(width)}`),
          opacity < 1. ? Some(`${Tray.percentOf(opacity)->Float.toString}%`) : None,
        ]
        ->Array.filterMap(text => text)
        ->Array.join(" · "),
      )}
    </text>
  </g>
}

/** The numbers of the dial beside its preview. */
let values = (pad: Pad.t, line: Tray.line, box: Tray.box) =>
  switch Tray.valuesOf(line, ~relative=pad.settings.screenWidth) {
  | None => React.null
  | Some(text) => {
      let at = Tray.valuesAt(box, ~window=pad.window)
      <text className="tray__values" x={number(at.x)} y={number(at.y)} textAnchor="middle" dominantBaseline="central">
        {React.string(text)}
      </text>
    }
  }

/** The ring of a well, over the window: the ring of hues and its center,
 * the square, the hexagons of the palette or of a choice, and the line of a
 * width or an opacity. */
module Ring = {
  @react.component
  let make = leaf((~pad: Pad.t) =>
    switch (pad.tray, Tray.menuOf(pad.tray)) {
    // The preview of the dial, at the top left of the pointer, in the color
    // of the well, or of the pen, or white for the eraser.
    | (Dialing({line, kind, well}), _) => {
        let erases = well == Tray.eraserWell
        let shown = Pad.dialShown(pad, line, erases ? Pen : kind)
        let {x, y, w} as box = Tray.previewBox(line, ~shown, ~hand=pad.settings.hand, ~window=pad.window)
        let color = Pad.selects(pad)
          ? Pad.trayPen(pad).color
          : Pad.wellOf(pad, well)
            ->Option.flatMap(well => well.color)
            ->Option.getOr(Pad.trayPen(pad).color)
        <svg className="tray__ring">
          <circle
            className={`tray__preview${erases ? " eraser" : ""}${Tray.refuses(line) ? " refused" : ""}`}
            cx={number(x +. w /. 2.)}
            cy={number(y +. w /. 2.)}
            r={number(Math.max(w, Tray.refuses(line) ? 4. : 1.) /. 2.)}
            fill={cssOf(pad, color)}
            fillOpacity={number(line.opacity)}
          />
          {values(pad, line, box)}
        </svg>
      }
    | (_, None) => React.null
    // A ring for a finger is larger: its places are the window's divided by
    // its scale. The line of a width shows at its real width.
    | (_, Some(menu)) => {
        let hand = pad.settings.hand
        let well = Pad.wellOf(pad, menu.well)
        let scale = Tray.scaleOf(menu)
        let window: Tray.size = {
          width: pad.window.width /. scale,
          height: pad.window.height /. scale,
        }
        let swatch = (value: option<Color.t>) =>
          switch value {
          | Some(color) => {
              let x = Rings.clamp(
                menu.origin.x +. (hand == "left" ? 190. : -190.),
                30.,
                window.width -. 30.,
              )
              let y = Rings.clamp(menu.origin.y -. menu.way *. 30., 30., window.height -. 30.)
              <circle
                className="tray__swatch"
                cx={number(x)}
                cy={number(y)}
                r="18"
                fill={Color.css(color)}
              />
            }
          | None => React.null
          }
        let body = switch menu.phase {
        | Coloring({ring}) =>
          <>
            <circle
              className="tray__isolation"
              cx={number(ring.center.x)}
              cy={number(ring.center.y)}
              r={number(Rings.outer)}
            />
            <RingsView.RingSlices ring gaps=pad.settings.gaps memoKey={RingsView.ringKey(ring)} />
            {switch Tray.swatch(menu) {
            | Some((at, before, selected)) => RingsView.center(at, ~before, ~selected)
            | None => React.null
            }}
          </>
        | Squaring({square}) =>
          <RingsView.Square
            square
            memoKey={`${number(square.corner.x)},${number(square.corner.y)}:${number(square.h)}`}
          />
        | Hexagons({groups, value}) => {
            let top = groups->Array.getUnsafe(groups->Array.length - 1)
            let form = Tray.colorsAround(top)
            <>
              <Hexagons
                form
                center={Paint(top.color)}
                faceOf={color => Paint(color)}
                disc=false
                held={Around.at(form, menu.at)->Option.map(Pair.second)}
              />
              {swatch(value)}
            </>
          }
        | Choosing({form}) =>
          <Hexagons
            form
            center={Tray.underPen(menu)->Option.mapOr(Blank, color => Paint(color))}
            faceOf={choice => Sign(Tray.choiceSign(choice))}
            held={Around.at(form, menu.at)->Option.map(Pair.second)}
          />
        | Lining(line) =>
          lining(
            pad,
            {...line, pen: Rings.scale(line.pen, scale)},
            ~stroke=Pad.selects(pad)
              ? cssOf(pad, Pad.trayPen(pad).color)
              : well
                ->Option.flatMap(well => well.color)
                ->Option.mapOr("var(--pen-text)", color => cssOf(pad, color)),
          )
        }
        switch menu.phase {
        | Lining(_) => <svg className="tray__ring"> body </svg>
        | _ if scale == 1. => <svg className="tray__ring"> body </svg>
        | _ =>
          <svg className="tray__ring">
            <g transform={`scale(${number(scale)})`}> body </g>
          </svg>
        }
      }
    }
  )
}

/** The drop of the chosen color, at the top left of a ring. */
let chosenDrop = (~chosen: Rings.spot, ~radius: float, ~color: string) =>
  <>
    <circle
      cx={number(chosen.x)}
      cy={number(chosen.y)}
      r={number(radius)}
      fill="#fff"
      stroke="#0003"
      strokeWidth="1"
    />
    <circle
      cx={number(chosen.x)}
      cy={number(chosen.y)}
      r={number(radius -. 3.)}
      fill={Ink.opaque(color)}
    />
  </>

/** The marks of a finger on a ring: the thin dot of the selector above the
 * finger, black or white on a dark color, and the drop of the chosen color
 * at the top left of the ring. */
let fingerMarks = (~dot: Rings.spot, ~chosen: Rings.spot, ~radius: float, ~color: string) => {
  let stroke = Tray.dotIsWhite(Color.ofHex(color)) ? "#fff" : "#000"
  <>
    {chosenDrop(~chosen, ~radius, ~color)}
    <circle
      cx={number(dot.x)}
      cy={number(dot.y)}
      r={number(Tray.dotRadius)}
      fill="none"
      stroke
      strokeWidth={number(Tray.dotStroke)}
    />
  </>
}

/** With `finger`, the drop above the finger: the color a still finger
 * picks, or the paint that a rest loads. A finger hides what it touches. On
 * a ring, a thin dot above the finger selects, and a drop at the top left
 * of the ring shows the chosen color. */
module Drop = {
  @react.component
  let make = leaf((~pad: Pad.t) =>
    switch (pad.fingerDrop, Tray.fingerMarks(pad.tray, ~window=pad.window)) {
    // With the pencil, the ring shows the drop and no dot.
    | (None, _) =>
      switch Tray.pencilDrop(pad.tray) {
      | None => React.null
      | Some((chosen, radius, color)) =>
        <svg className="tray__ring"> {chosenDrop(~chosen, ~radius, ~color=Color.hex(color))} </svg>
      }
    | (Some({at, color}), Some((dot, chosen, radius))) =>
      <svg className="tray__ring">
        {fingerMarks(~dot, ~chosen, ~radius, ~color)}
        <circle className="tray__drop-finger" cx={number(at.x)} cy={number(at.y)} r="8" />
      </svg>
    | (Some({at, color}), None) => {
        let above = Tray.dropAbove(at)
        <svg className="tray__ring">
          <circle className="tray__drop-edge" cx={number(above.x)} cy={number(above.y)} r="25" />
          <circle cx={number(above.x)} cy={number(above.y)} r="21" fill={Ink.opaque(color)} />
          <circle className="tray__drop-finger" cx={number(at.x)} cy={number(at.y)} r="8" />
        </svg>
      }
    }
  )
}

/** The disc of the eyedropper at the tip of the pen: a ring in the color
 * under the pen, so the pen does not hide it and the point stays seen. */
module Disc = {
  @react.component
  let make = leaf((~pad: Pad.t) =>
    switch Tray.discOf(pad.tray) {
    | None => React.null
    | Some(at) => {
        let (cx, cy) = (number(at.x), number(at.y))
        <svg className="tray__ring">
          <circle
            className="tray__disc"
            cx
            cy
            r="22"
            stroke={pad.under->Option.mapOr("var(--pen-tray-bg)", Ink.opaque)}
          />
          <circle className="tray__disc-edge" cx cy r="28" />
          <circle className="tray__disc-edge" cx cy r="16" />
        </svg>
      }
    }
  )
}

/** The tray, its rings and its hexagons, light or dark after the color
 * under them, or in the theme's colors. */
@react.component
let make = leaf((~pad: Pad.t) =>
  <div
    className={switch Pad.trayTheme(pad) {
    | Some(theme) => `tray-theme tray-theme--${theme}`
    | None => "tray-theme"
    }}
  >
    <Frame pad />
    <Ring pad />
    <Disc pad />
    <Drop pad />
  </div>
)
