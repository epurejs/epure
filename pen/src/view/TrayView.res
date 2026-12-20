open TiliaReact

// The tray in HTML, fixed in the window. A drag changes only the transform
// of its frame. Each well is a leaf that reads only its own well, so a new
// color draws one well again. Under the Board, the board of paint is a
// canvas of its own above the wells: a stroke on it draws no well, and a
// drag does not draw it. The ring of a well is an SVG layer of its own over
// the window. The tray takes its own pointers: the surface never sees them.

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

/** The signs of the tray, 24 px wide unless `size` says otherwise, in the
 * current color. */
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
  | "pressure" => <path d="M-8 0Q0 -1 8 -4L8 4Q0 1 -8 0Z" fill="currentColor" />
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
      {Array.fromInitializer(~length=Tray.dots, index => {
        let a = Int.toFloat(index) *. 2. *. Math.Constants.pi /. Int.toFloat(Tray.dots)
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

/** A color over a width: the color at its opacity in the top half, and the
 * width written in the bottom half. With a `load`, the color fills its half
 * up to that level, inside an outline of the color. */
let split = (~color, ~width, ~opacity, ~load=?) =>
  <span className="tray__split">
    {switch load {
    | Some(load) => {
        let level = number(Math.round(load *. 100.))
        <i
          style={{
            backgroundImage: `linear-gradient(to top, ${color} ${level}%, transparent ${level}%)`,
            boxShadow: `inset 0 0 0 1px ${color}`,
            opacity: number(opacity),
          }}
        />
      }
    | None => <i style={{backgroundColor: color, opacity: number(opacity)}} />
    }}
    <b> {React.string(Tray.short(width))} </b>
  </span>

/** The signs in the corners of a well or of the pen cell. */
let marks = (marks: Tray.marks) => <>
  {switch marks.opacity {
  | Some(percent) => <b className="tray__opacity"> {React.string(percent)} </b>
  | None => React.null
  }}
  {switch marks.drop {
  | Some(drop) => <span className="tray__drop"> {sign(~size=12, drop)} </span>
  | None => React.null
  }}
  {marks.pressure ? <i className="tray__mark tray__mark--pressure" /> : React.null}
</>

module Well = {
  @react.component
  let make = leaf((~pad: Pad.t, ~index: int) => {
    let teacher = useComputed(() =>
      Pad.fixed(pad, index) ? Some(index < 5 ? Pad.shownColor(pad, Tray.teacher(index)) : "") : None
    )
    let on = useComputed(() => Pad.outlines(pad, index))
    let well = useComputed(() =>
      Tray.shownWell(
        pad.tray,
        index,
        pad.wells[index]->Option.flatMap(well => well),
        ~selected=Pad.selects(pad),
      )
    )
    let half = Tray.side /. 2.
    let content = switch teacher {
    | Some("") => React.null
    | Some(color) => <i className="tray__square" style={{backgroundColor: Ink.opaque(color)}} />
    | None =>
      switch (Tray.picture(well), well) {
      | (Square(color), Some(well)) =>
        <i
          className="tray__square"
          style={{backgroundColor: cssOf(pad, color), opacity: number(Tray.opacityOf(well))}}
        />
      | (Split(color), Some({width} as well)) =>
        split(~color=cssOf(pad, color), ~width, ~opacity=Tray.opacityOf(well))
      | (Horizontal, Some({width} as well)) => {
          let thick = Tray.thickness(width)
          let inset = 7. +. thick /. 2.
          <>
            <svg className="tray__line" viewBox="0 0 36 36" width="36" height="36" ariaHidden=true>
              <line
                x1={number(inset)}
                y1={number(half)}
                x2={number(Tray.side -. inset)}
                y2={number(half)}
                stroke="currentColor"
                strokeWidth={number(thick)}
                strokeOpacity={number(Tray.opacityOf(well))}
                strokeLinecap="round"
              />
            </svg>
            <b className="tray__number"> {React.string(Tray.short(width))} </b>
          </>
        }
      | (Percent(percent), _) => <b className="tray__percent"> {React.string(percent)} </b>
      | _ => <i className="tray__dot" />
      }
    }
    let signs = switch teacher {
    | None => marks(Tray.marksOf(well, ~wet=pad.wet))
    | Some(_) => React.null
    }
    <div className={on ? "tray__cell on" : "tray__cell"} dataTestId={`w${index->Int.toString}`}>
      content
      signs
    </div>
  })
}

let toolName = (tool: Tray.tool) =>
  switch tool {
  | Undo => "undo"
  | Redo => "redo"
  | Eraser => "eraser"
  | Paint => "paint"
  | PressureTool => "pressure"
  | Picker => "picker"
  | Settings => "settings"
  }

let extraName = (extra: Tray.extra) =>
  switch extra {
  | Hand => "hand"
  | Zoom => "zoom"
  | Theme => "theme"
  | Page => "page"
  | Sheets => "pages"
  | Guides => "guides"
  | Spacing => "spacing"
  | Margin => "margin"
  | MarginWidth => "margin-width"
  }

let extras: array<Tray.extra> = [Hand, Zoom, Theme, Page, Sheets, Guides, Spacing, Margin, MarginWidth]

module Tool = {
  @react.component
  let make = leaf((~pad: Pad.t, ~tool: Tray.tool) => {
    let picking = useComputed(() => Tray.palettesOf(pad.tray, ~hand=pad.settings.hand) != None)
    let (on, idle) = switch tool {
    | Undo => (false, !pad.undoable)
    | Redo => (false, !pad.redoable)
    | Eraser => (pad.settings.tool == "eraser", false)
    | Paint => (pad.settings.tool == "paint", false)
    | PressureTool => (pad.settings.pressure, false)
    | Picker => (picking, false)
    | Settings => (pad.panel, false)
    }
    <div
      className={`tray__cell tray__tool${on ? " on" : ""}${idle ? " idle" : ""}`}
      dataTestId={`t:${toolName(tool)}`}
    >
      {sign(Tray.signOf(tool, ~picker=pad.settings.picker))}
    </div>
  })
}

/** The pen cell, the color button: a circle of the pen's color, as on the
 * croquis. While the paint shows, it is filled up to the load of the
 * brush. The line button beside it shows the width and the opacity, so the
 * circle shows neither. It keeps the drop and the pressure of a well, and
 * is on while the eyedropper picks for the pen. */
module PenCell = {
  @react.component
  let make = leaf((~pad: Pad.t) => {
    let pen = Pad.penCell(pad)
    let on = useComputed(() => Tray.picksFor(pad.tray, Tray.penWell))
    let signs = useComputed(() => Pad.penMarks(pad))
    let load = useComputed(() => Pad.penLoad(pad))
    let color = cssOf(pad, pen.color)
    <div className={on ? "tray__cell tray__pen on" : "tray__cell tray__pen"} dataTestId="pen">
      {switch load {
      | Some(load) => {
          let level = number(Math.round(load *. 100.))
          <i
            className="tray__disc"
            style={{
              backgroundImage: `linear-gradient(to top, ${color} ${level}%, transparent ${level}%)`,
              boxShadow: `inset 0 0 0 1.5px ${color}`,
            }}
          />
        }
      | None => <i className="tray__disc" style={{backgroundColor: color}} />
      }}
      {marks({...signs, opacity: None})}
    </div>
  })
}

/** The line button, after the pen cell: a dot as wide as the pen's line
 * writes at the zoom of the page, in its color at its opacity. */
module LineButton = {
  @react.component
  let make = leaf((~pad: Pad.t) => {
    let pen = Pad.ownPen(pad)
    // The cell holds the dot up to its size.
    let shown = Rings.clamp(Pad.lineDot(pad), 1., Tray.side -. 8.)
    <div className="tray__cell tray__button" dataTestId="line">
      <i
        className="tray__nib"
        style={{
          width: `${number(shown)}px`,
          height: `${number(shown)}px`,
          backgroundColor: cssOf(pad, pen.color),
          opacity: number(pen.opacity),
        }}
      />
    </div>
  })
}

module Extra = {
  @react.component
  let make = leaf((~pad: Pad.t, ~extra: Tray.extra) => {
    let (name, on) = Pad.extraSign(pad, extra)
    <div
      className={on ? "tray__cell tray__tool on" : "tray__cell tray__tool"}
      dataTestId={`x:${extraName(extra)}`}
    >
      {sign(name)}
    </div>
  })
}

/** A swatch of the page row: the desk fills its square, and the page color
 * fills a small page. While the pen moves on its ring, it shows the color
 * under the pen. */
module Swatch = {
  @react.component
  let make = leaf((~pad: Pad.t, ~index: int) => {
    let color = useComputed(() =>
      Tray.shownWell(pad.tray, index, Pad.wellOf(pad, index))->Option.flatMap(well => well.color)
    )
    let fill = color->Option.mapOr("var(--bg, transparent)", Ink.opaque)
    let on = useComputed(() => Tray.picksFor(pad.tray, index))
    <div className={on ? "tray__cell on" : "tray__cell"} dataTestId={`w${index->Int.toString}`}>
      <i
        className={index == Tray.deskSwatch ? "tray__square tray__desk" : "tray__sheet"}
        style={{backgroundColor: fill}}
      />
    </div>
  })
}

/** The page row: the desk, the pages, their color, the guides, their
 * spacing, the margin and its width. */
module Pane = {
  @react.component
  let make = leaf((~pad: Pad.t) =>
    <div className="tray__row">
      {Tray.paneCells
      ->Array.map(cell =>
        switch cell {
        | Well(index) => <Swatch key={index->Int.toString} pad index />
        | Extra(extra) => <Extra key={extraName(extra)} pad extra />
        | _ => React.null
        }
      )
      ->React.array}
    </div>
  )
}

/** The board of paint: one pixel of its canvas for each cell. It reads the
 * paint and its count of changes, and no place. */
module Paint = {
  @react.component
  let make = leaf((~pad: Pad.t) => {
    let canvas = React.useRef(Nullable.null)
    let board = pad.board
    let painted = pad.painted
    React.useEffect2(() => {
      canvas.current
      ->Nullable.toOption
      ->Option.forEach(element => Browser.putsPixels(element, board.rgba, Board.cols, Board.rows))
      None
    }, (board, painted))
    <canvas
      ref={ReactDOM.Ref.domRef(canvas)}
      className="tray__board"
      width={Board.cols->Int.toString}
      height={Board.rows->Int.toString}
      dataTestId="board"
    />
  })
}

/** The cells of the tray. It reads no place, so a drag does not draw it again. */
module Body = {
  @react.component
  let make = leaf((~pad: Pad.t) => {
    let left = useComputed(() => pad.settings.hand == "left")
    let board = useComputed(() => Pad.boardOn(pad))
    let panel = pad.panel
    let pane = panel && pad.pageRow
    let grip =
      <div className="tray__grip" dataTestId="grip">
        <i />
        <i />
        <i />
      </div>
    <>
      {left ? grip : React.null}
      <div className="tray__rows">
        {board ? <Paint pad /> : React.null}
        <div className="tray__row">
          {Array.fromInitializer(~length=Tray.cols, index =>
            <Well key={index->Int.toString} pad index />
          )->React.array}
        </div>
        <div className="tray__row">
          <PenCell pad />
          <LineButton pad />
          {Array.fromInitializer(~length=Tray.shown - Tray.cols, index =>
            <Well key={index->Int.toString} pad index={index + Tray.cols} />
          )->React.array}
        </div>
        <div className="tray__row">
          {Array.fromInitializer(~length=Tray.cols, column =>
            switch Tray.tools->Array.find(tool => Tray.columnOf(tool) == column) {
            | Some(tool) => <Tool key={toolName(tool)} pad tool />
            | None => <div key={`free${column->Int.toString}`} className="tray__cell" />
            }
          )->React.array}
        </div>
        {panel
          ? <div className="tray__row">
              {Pad.extrasOf(pad)
              ->Array.map(extra => <Extra key={extraName(extra)} pad extra />)
              ->React.array}
            </div>
          : React.null}
        {pane ? <Pane pad /> : React.null}
      </div>
      {left ? React.null : grip}
    </>
  })
  let make = React.memo(make)
}

let cellOf = (name: string): option<Tray.cell> =>
  if name == "grip" {
    Some(Grip)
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
  } else if name->String.startsWith("t:") {
    Tray.tools
    ->Array.find(tool => toolName(tool) == name->String.slice(~start=2))
    ->Option.map(tool => Tray.Tool(tool))
  } else {
    extras
    ->Array.find(extra => extraName(extra) == name->String.slice(~start=2))
    ->Option.map(extra => Tray.Extra(extra))
  }

/** The hexagons of the palettes, in the tray so that its pointers reach
 * them. */
module Palettes = {
  @react.component
  let make = leaf((~pad: Pad.t) =>
    switch Tray.palettesOf(pad.tray, ~hand=pad.settings.hand) {
    | None => React.null
    | Some(form) => {
        let at = Pad.trayPlace(pad)
        let top = at.y -. (Pad.boardOn(pad) ? Board.height : 0.)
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

/** While the ring of the color button waits, the whole window is the
 * tray's: the next touch goes to the ring, and draws nothing. */
module Catch = {
  @react.component
  let make = leaf((~pad: Pad.t) =>
    switch pad.tray {
    | Ringing(_) => {
        let at = Pad.trayPlace(pad)
        let top = at.y -. (Pad.boardOn(pad) ? Board.height : 0.)
        <div
          className="tray__catch"
          dataTestId="ring"
          style={{
            left: `${number(-.at.x)}px`,
            top: `${number(-.top)}px`,
            width: `${number(pad.window.width)}px`,
            height: `${number(pad.window.height)}px`,
          }}
        />
      }
    | _ => React.null
    }
  )
}

/** The frame of the tray: its place, and its pointers. */
module Frame = {
  @react.component
  let make = leaf((~pad: Pad.t) => {
    let root = React.useRef(Nullable.null)
    // The window's size, and the first place: the top corner of the pad on
    // the side of the hand that writes.
    let fits = element => {
      let window = Browser.windowSize()
      let box = element->Browser.parent->Browser.rect
      let {width} = Tray.size(~panel=false)
      pad.home = {
        x: pad.settings.hand == "left" ? box.left +. 16. : box.left +. box.width -. width -. 16.,
        y: box.top +. 16.,
      }
      let insets = Browser.insets()
      if insets != pad.insets {
        pad.insets = insets
      }
      pad.fits({width: window.width, height: window.height})
    }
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
      ->Option.map(
        element => {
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
          }
          let down = (event: Browser.pointerEvent) =>
            switch Browser.cellOf(event)->Option.flatMap(cellOf) {
            | None => ()
            | Some(cell) => {
                event->Browser.preventDefault
                try element->Browser.capture(event.pointerId) catch {
                | _ => ()
                }
                fits(element)
                let at = pointer(event)
                let id = at.id
                stops(id)
                pad.trays(Down(at, cell))
                // The hold, then the repeats of undo while its cell is held.
                let held = setTimeout(
                  () => {
                    pad.trays(Held(id))
                    let repeat = setInterval(() => pad.trays(Again(id)), Tray.again)
                    timers->Dict.set(id->Int.toString, () => clearInterval(repeat))
                  },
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
            stops(event.pointerId)
            pad.trays(Up(pointer(event)))
          }
          let cancel = (event: Browser.pointerEvent) => {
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
        },
      )
    )
    // The place is the corner of the wells: the board of paint is above it.
    let at = Pad.trayPlace(pad)
    let top = at.y -. (Pad.boardOn(pad) ? Board.height : 0.)
    <div
      className="tray"
      ref={ReactDOM.Ref.domRef(root)}
      style={{
        transform: `translate3d(${number(at.x)}px, ${number(top)}px, 0)`,
        display: ?(Pad.trayShows(pad) ? None : Some("none")),
      }}
    >
      <Body pad />
      <Palettes pad />
      <Catch pad />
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
        `width ${Tray.short(width)}${opacity < 1.
            ? ` · ${Math.round(opacity *. 100.)->Float.toString}%`
            : ""}`,
      )}
    </text>
  </g>
}

/** The ring of a well, over the window: the ring of hues and its center,
 * the square, the hexagons of the palette or of a choice, and the line of a
 * width or an opacity. A hold on the eraser shows the line of its width. */
module Ring = {
  @react.component
  let make = leaf((~pad: Pad.t) =>
    switch (pad.tray, Tray.menuOf(pad.tray)) {
    | (Sizing({line}), _) =>
      <svg className="tray__ring"> {lining(pad, line, ~stroke="var(--pen-text)")} </svg>
    // The preview of the dial, at the top left of the pointer, in the color
    // of the well, or of the pen.
    | (Dialing({line, kind, well}), _) => {
        let shown = Pad.dialShown(pad, line, kind)
        let {x, y, w} = Tray.previewBox(line, ~shown, ~hand=pad.settings.hand, ~window=pad.window)
        let color = Pad.selects(pad)
          ? Pad.trayPen(pad).color
          : Pad.wellOf(pad, well)
            ->Option.flatMap(well => well.color)
            ->Option.getOr(Pad.trayPen(pad).color)
        <svg className="tray__ring">
          <circle
            className={Tray.refuses(line) ? "tray__preview refused" : "tray__preview"}
            cx={number(x +. w /. 2.)}
            cy={number(y +. w /. 2.)}
            r={number(Math.max(w, Tray.refuses(line) ? 4. : 1.) /. 2.)}
            fill={cssOf(pad, color)}
            fillOpacity={number(line.opacity)}
          />
        </svg>
      }
    | (_, None) => React.null
    | (_, Some(menu)) => {
        let hand = pad.settings.hand
        let well = Pad.wellOf(pad, menu.well)
        let swatch = (value: option<Color.t>) =>
          switch value {
          | Some(color) => {
              let x = Rings.clamp(
                menu.origin.x +. (hand == "left" ? 190. : -190.),
                30.,
                pad.window.width -. 30.,
              )
              let y = Rings.clamp(menu.origin.y -. menu.way *. 30., 30., pad.window.height -. 30.)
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
            line,
            ~stroke=Pad.selects(pad)
              ? cssOf(pad, Pad.trayPen(pad).color)
              : well
                ->Option.flatMap(well => well.color)
                ->Option.mapOr("var(--pen-text)", color => cssOf(pad, color)),
          )
        }
        <svg className="tray__ring"> body </svg>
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
  </div>
)
