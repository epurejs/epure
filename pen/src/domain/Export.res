// A picture of the ink as SVG, in pad units, over a background color. It
// draws what the painter draws: the paint areas behind every line, then the
// lines, each in the order of the strokes.

let number = Ink.number

/** The space around the ink, in pad units. */
let margin = 16.

let union = (a: Ink.bounds, b: Ink.bounds): Ink.bounds => {
  left: Math.min(a.left, b.left),
  top: Math.min(a.top, b.top),
  right: Math.max(a.right, b.right),
  bottom: Math.max(a.bottom, b.bottom),
}

/** A stroke's box with its width: a paint area's outline, or a line with its
 * widest half width. */
let boxOf = (stroke: Pad.stroke, ~settings: Ink.settings) =>
  switch stroke.area {
  | Some(_) => stroke.raw->Array.reduce(Ink.empty, Ink.spread)
  | None => {
      let (_, box) = Ribbons.inkBoxOf(stroke, Pad.lineOf(stroke, settings), ~settings)
      box
    }
  }

/** The box of the ink with the margin around it, or none when there is no
 * ink. */
let bounds = (strokes: array<Pad.stroke>, ~settings: Ink.settings, ~margin=margin) => {
  let box = strokes->Array.reduce(Ink.empty, (box, stroke) => union(box, boxOf(stroke, ~settings)))
  box.left <= box.right && box.top <= box.bottom ? Some(Ribbons.grown(box, margin)) : None
}

let attribute = (text: string) =>
  text
  ->String.replaceAll("&", "&amp;")
  ->String.replaceAll("\"", "&quot;")
  ->String.replaceAll("<", "&lt;")

let opacity = (name, value) => value < 1. ? ` ${name}="${number(value)}"` : ""

/** The blend mode of a mixing mode in SVG: `Mix.modes` in order. None for a mode that SVG
 * does not have: the line covers. The colors are near those of the painter, which mixes in
 * linear light. */
let svgBlend = (stroke: Pad.stroke) =>
  switch Pad.modeOf(stroke) {
  | 1 => Some("multiply")
  | 2 => Some("plus-lighter")
  | 4 => Some("lighten")
  | 5 => Some("darken")
  | 6 => Some("difference")
  | 8 => Some("hue")
  | _ => None
  }

/** The same in PDF, which has no mode that adds. */
let pdfBlend = (stroke: Pad.stroke) =>
  switch Pad.modeOf(stroke) {
  | 1 => "Multiply"
  | 4 => "Lighten"
  | 5 => "Darken"
  | 6 => "Difference"
  | 8 => "Hue"
  | _ => "Normal"
  }

/** The mask of the cuts of a stroke, and how the stroke takes it: nothing with no cut. */
let maskOf = (cuts: array<Ink.cut>, ~index, ~box: Ink.bounds) =>
  if cuts == [] {
    ("", "")
  } else {
    let id = `cuts-${index->Int.toString}`
    let frame = `x="${number(box.left)}" y="${number(box.top)}" width="${number(box.right -. box.left)}" height="${number(
        box.bottom -. box.top,
      )}"`
    (
      `<mask id="${id}" maskUnits="userSpaceOnUse" ${frame}><rect ${frame} fill="white"/>${cuts
        ->Array.map(cut =>
          `<path d="M${Ink.at(cut.a)}L${Ink.at(cut.b)}" stroke="black" stroke-width="${number(
              cut.width,
            )}" stroke-linecap="round"/>`
        )
        ->Array.join("")}</mask>`,
      ` mask="url(#${id})"`,
    )
  }

/** A paint area: its outline holds what an odd count of turns holds, less
 * its cuts. */
let area = (stroke: Pad.stroke, cuts: array<Ink.cut>, ~index, ~box: Ink.bounds, ~color, ~alpha) =>
  if stroke.raw->Array.length < 3 {
    ("", "")
  } else {
    let outline =
      stroke.raw->Array.mapWithIndex((point, at) => `${at == 0 ? "M" : "L"}${Ink.at(point)}`)->Array.join("")
    let (mask, masked) = maskOf(cuts, ~index, ~box)
    (
      mask,
      `<path d="${outline}Z" fill="${attribute(color)}" fill-rule="evenodd"${opacity("fill-opacity", alpha)}${masked}/>`,
    )
  }

/** The pixels for one pad unit in an export: they set the pieces of a line drawn with the
 * pressure. */
let fine = 8.

/** The outline of a straight piece whose half width goes from `ha` to `hb`: its round ends, and
 * the two sides that touch them, as the GPU draws it (see `Curve.lean`). A piece whose one
 * circle holds the other is that circle. It gives the first point, then the cubic curves. */
let taper = (a: Ink.point, b: Ink.point, ha, hb) => {
  let (dx, dy) = (b.x -. a.x, b.y -. a.y)
  let length = Math.hypot(dx, dy)
  let side = Math.acos(-.Curve.lean(~h0=ha, ~h1=hb, ~length))
  let way = length > 0. ? Math.atan2(~y=dy, ~x=dx) : 0.
  let turn = 2. *. Math.Constants.pi
  let on = (c: Ink.point, r, angle): Ink.point => {
    x: c.x +. r *. Math.cos(angle),
    y: c.y +. r *. Math.sin(angle),
    p: 1.,
  }
  // Each part of an arc turns a quarter at most.
  let arc = (c, r, from, to) => {
    let count = Math.Int.max(1, Math.ceil(Math.abs(to -. from) /. (turn /. 4.) -. 1e-6)->Float.toInt)
    let step = (to -. from) /. Int.toFloat(count)
    let pull = 4. /. 3. *. Math.tan(step /. 4.) *. r
    Array.fromInitializer(~length=count, k => {
      let (u, v) = (from +. step *. Int.toFloat(k), from +. step *. Int.toFloat(k + 1))
      let (p, q) = (on(c, r, u), on(c, r, v))
      let one: Ink.point = {...p, x: p.x -. pull *. Math.sin(u), y: p.y +. pull *. Math.cos(u)}
      let two: Ink.point = {...q, x: q.x +. pull *. Math.sin(v), y: q.y -. pull *. Math.cos(v)}
      (one, two, q)
    })
  }
  let straight = (p: Ink.point, q: Ink.point) => (p, q, q)
  (
    on(a, ha, way +. side),
    [
      straight(on(a, ha, way +. side), on(b, hb, way +. side)),
      ...arc(b, hb, way +. side, way -. side),
      straight(on(b, hb, way -. side), on(a, ha, way -. side)),
      ...arc(a, ha, way -. side, way +. side -. turn),
    ],
  )
}

/** The pieces of a line drawn with the pressure, each as its outline. None for a line of one
 * width. */
let piecesOf = (stroke: Pad.stroke, ~settings: Ink.settings) =>
  Ribbons.pressedOf(stroke, ~half=Pad.widthOf(stroke, settings) /. 2., ~normal=settings.normal)->Option.map(halfAt => {
    let along = ref(0.)
    Pad.drawnOf(Pad.lineOf(stroke, settings), Some(halfAt))->Array.flatMap(c => {
      let h0 = halfAt(along.contents)
      along := along.contents +. Curve.length(c)
      let h1 = halfAt(along.contents)
      let count = Curve.pieces(c, ~scale=fine)
      Array.fromInitializer(~length=count, k => {
        let t0 = Int.toFloat(k) /. Int.toFloat(count)
        let t1 = Int.toFloat(k + 1) /. Int.toFloat(count)
        taper(Curve.at(c, t0), Curve.at(c, t1), h0 +. (h1 -. h0) *. t0, h0 +. (h1 -. h0) *. t1)
      })
    })
  })

/** A line of one width is one path. A line drawn with the pressure is cut
 * into short pieces, each with its own outline, in a group that lays the
 * opacity once over them all. */
let line = (stroke: Pad.stroke, ~settings: Ink.settings, ~color, ~alpha) => {
  let color = attribute(color)
  switch piecesOf(stroke, ~settings) {
  | None =>
    `<path d="${Ink.pathOf(Pad.lineOf(stroke, settings))}" fill="none" stroke="${color}" stroke-width="${number(
        Pad.widthOf(stroke, settings),
      )}" stroke-linecap="round" stroke-linejoin="round"${opacity("stroke-opacity", alpha)}/>`
  | Some(parts) =>
    `<g fill="${color}"${opacity(
        "opacity",
        alpha,
      )}>${parts
      ->Array.map(((first, curves)) =>
        `<path d="M${Ink.at(first)}${curves
          ->Array.map(((one, two, last)) => `C${Ink.at(one)} ${Ink.at(two)} ${Ink.at(last)}`)
          ->Array.join("")}Z"/>`
      )
      ->Array.join("")}</g>`
  }
}

/** The ink as an SVG document over the background, cropped to the ink with
 * the margin around it, or none when there is no ink. One pad unit is one
 * pixel. */
let svg = (
  strokes: array<Pad.stroke>,
  ~settings: Ink.settings,
  ~theme: string,
  ~tokens=Ink.noTokens,
  ~background: string,
  ~margin=margin,
) =>
  bounds(strokes, ~settings, ~margin)->Option.map(box => {
    let colorOf = stroke => Look.colorOf(stroke, ~theme, ~tokens)
    let alphaOf = stroke => Look.opacityOf(stroke, ~theme)
    let blends = strokes->Array.some(stroke => svgBlend(stroke) != None)
    let blended = (stroke, drawn) =>
      svgBlend(stroke)->Option.mapOr(drawn, blend => `<g style="mix-blend-mode:${blend}">${drawn}</g>`)
    let areas = strokes->Array.filterMapWithIndex((stroke, index) =>
      stroke.area->Option.map(cuts =>
        {
          let (mask, path) = area(stroke, cuts, ~index, ~box, ~color=colorOf(stroke), ~alpha=alphaOf(stroke))
          (mask, blended(stroke, path))
        }
      )
    )
    let lines =
      strokes->Array.filterMapWithIndex((stroke, index) =>
        stroke.area != None
          ? None
          : {
              let (mask, masked) = maskOf(stroke.cuts->Option.getOr([]), ~index, ~box)
              let drawn = line(stroke, ~settings, ~color=colorOf(stroke), ~alpha=alphaOf(stroke))
              Some((mask, blended(stroke, masked == "" ? drawn : `<g${masked}>${drawn}</g>`)))
            }
      )
    let masks = [...areas, ...lines]->Array.map(((mask, _)) => mask)->Array.join("")
    let width = number(box.right -. box.left)
    let height = number(box.bottom -. box.top)
    let x = number(box.left)
    let y = number(box.top)
    [
      `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="${x} ${y} ${width} ${height}">`,
      masks == "" ? "" : `<defs>${masks}</defs>`,
      `<rect x="${x}" y="${y}" width="${width}" height="${height}" fill="${attribute(background)}"/>`,
      // A line does not mix with the background: the ink is a group of its own.
      blends ? `<g style="isolation:isolate">` : "",
      ...areas->Array.map(((_, path)) => path),
      ...lines->Array.map(((_, path)) => path),
      blends ? `</g>` : "",
      `</svg>`,
    ]->Array.join("")
  })

// The pages as a PDF: one A4 page for each page with ink, with the page
// color and the ink at its place, in vector. The writer knows only what the
// ink needs: paths, colors, an ExtGState for each opacity and blend mode, and a
// transparency group for a line of pieces that has one, and for ink that mixes.

/** A4 in points. */
let a4 = (595.28, 841.89)

/** Points for one pad unit. */
let scale = {
  let (width, _) = a4
  width /. Pages.width
}

/** The pages with ink, in order, each with its strokes. */
let inkedPages = (strokes: array<Pad.stroke>) => {
  let pages: Dict.t<array<Pad.stroke>> = Dict.make()
  strokes->Array.forEach(stroke => {
    let key = Pages.pageOf(stroke.raw)->Int.toString
    switch pages->Dict.get(key) {
    | Some(list) => list->Array.push(stroke)
    | None => pages->Dict.set(key, [stroke])
    }
  })
  pages
  ->Dict.toArray
  ->Array.map(((key, list)) => (Int.fromString(key)->Option.getOr(1), list))
  ->Array.toSorted(((a, _), (b, _)) => Int.toFloat(a - b))
}

/** "#rrggbb" as the three numbers of a PDF color. */
let rgb = (color: string) =>
  [1, 3, 5]
  ->Array.map(start => (Math.round(Int.toFloat(Color.channel(color, start)) /. 255. *. 1000.) /. 1000.)->Float.toString)
  ->Array.join(" ")

let at = (point: Ink.point) => `${number(point.x)} ${number(point.y)}`

/** A line's curves as a PDF path. A dot is a curve of no length: with round
 * caps, a stroke paints it as a disc. */
let curvesOf = (line: Ink.line) =>
  switch Curve.ofLine(line) {
  | [] => ""
  | curves =>
    `${at((curves->Array.getUnsafe(0)).p0)} m ${curves
      ->Array.map(c => `${at(c.c1)} ${at(c.c2)} ${at(c.p3)} c`)
      ->Array.join(" ")}`
  }

/** Four quarter arcs of a circle, or two around the end of a cut, as Bézier
 * curves. */
let kappa = 0.5522847498

/** The outline of a cut: the eraser's straight piece with a round end on
 * each side, as one closed path. */
let capsule = (cut: Ink.cut) => {
  let r = cut.width /. 2.
  let dx = cut.b.x -. cut.a.x
  let dy = cut.b.y -. cut.a.y
  let length = Math.hypot(dx, dy)
  let (ux, uy) = length > 0. ? (dx /. length, dy /. length) : (1., 0.)
  let (nx, ny) = (-.uy *. r, ux *. r)
  let (fx, fy) = (ux *. r, uy *. r)
  let p = (x, y) => `${number(x)} ${number(y)}`
  let a = cut.a
  let b = cut.b
  let half = (cx, cy, (sx, sy), (ex, ey), (ox, oy)) =>
    // From the start side, round the far end, to the end side.
    `${p(cx +. sx +. kappa *. ox, cy +. sy +. kappa *. oy)} ${p(cx +. ox +. kappa *. sx, cy +. oy +. kappa *. sy)} ${p(
        cx +. ox,
        cy +. oy,
      )} c ${p(cx +. ox +. kappa *. ex, cy +. oy +. kappa *. ey)} ${p(cx +. ex +. kappa *. ox, cy +. ey +. kappa *. oy)} ${p(
        cx +. ex,
        cy +. ey,
      )} c`
  `${p(a.x +. nx, a.y +. ny)} m ${p(b.x +. nx, b.y +. ny)} l ${half(b.x, b.y, (nx, ny), (-.nx, -.ny), (fx, fy))} ${p(
      a.x -. nx,
      a.y -. ny,
    )} l ${half(a.x, a.y, (-.nx, -.ny), (nx, ny), (-.fx, -.fy))} h`
}

/** What a page draws: its content, and the forms of its groups. */
/** A page, its groups, and, when a line mixes, the group of all its ink: the ink does not
 * mix with the paper. */
type drawn = {content: string, forms: array<(string, Ink.bounds)>, ink: option<string>}

let pdfPage = (
  ~size as (width, height): (float, float),
  ~corner as (left, top): (float, float),
  ~color: string,
  strokes: array<Pad.stroke>,
  ~settings: Ink.settings,
  ~themeOf: Pad.stroke => (string, Ink.tokens),
  ~stateName: (float, string) => string,
): drawn => {
  let forms = []
  let around = `${number(left -. 1000.)} ${number(top -. 1000.)} ${number(width /. scale +. 2000.)} ${number(
      height /. scale +. 2000.,
    )} re`
  let gs = (alpha, stroke) => {
    let blend = pdfBlend(stroke)
    alpha < 1. || blend != "Normal" ? `${stateName(alpha, blend)} gs ` : ""
  }
  // The cuts of the eraser: each keeps the ink out of its band.
  let clipsOf = cuts => cuts->Array.map(cut => `${around} ${capsule(cut)} W* n`)->Array.join(" ")
  let areas = strokes->Array.filterMap(stroke =>
    stroke.area->Option.flatMap(cuts =>
      stroke.raw->Array.length < 3
        ? None
        : {
            let outline =
              stroke.raw->Array.mapWithIndex((point, index) => `${at(point)} ${index == 0 ? "m" : "l"}`)->Array.join(" ")
            let clips = clipsOf(cuts)
            let (theme, tokens) = themeOf(stroke)
            Some(
              `q ${gs(Look.opacityOf(stroke, ~theme), stroke)}${clips == "" ? "" : clips ++ " "}${rgb(
                  Look.colorOf(stroke, ~theme, ~tokens),
                )} rg ${outline} h f* Q`,
            )
          }
    )
  )
  let lines = strokes->Array.filterMap(stroke =>
    stroke.area != None
      ? None
      : {
          let (theme, tokens) = themeOf(stroke)
          let color = rgb(Look.colorOf(stroke, ~theme, ~tokens))
          let alpha = Look.opacityOf(stroke, ~theme)
          let clips = stroke.cuts->Option.mapOr("", cuts => clipsOf(cuts) ++ " ")
          switch piecesOf(stroke, ~settings) {
          | None =>
            Some(
              `q ${gs(alpha, stroke)}${clips}${color} RG ${number(Pad.widthOf(stroke, settings))} w 1 J 1 j ${curvesOf(
                  Pad.lineOf(stroke, settings),
                )} S Q`,
            )
          | Some(parts) => {
              let drawn = 
                parts
                ->Array.map(((first, curves)) =>
                  `${at(first)} m ${curves
                    ->Array.map(((one, two, last)) => `${at(one)} ${at(two)} ${at(last)} c`)
                    ->Array.join(" ")} f`
                )
                ->Array.join(" ")
              let body = `${color} rg ${drawn}`
              if alpha < 1. || pdfBlend(stroke) != "Normal" {
                let name = `/G${forms->Array.length->Int.toString}`
                forms->Array.push((body, boxOf(stroke, ~settings)))
                Some(`q ${gs(alpha, stroke)}${clips}${name} Do Q`)
              } else {
                Some(`q ${clips}${body} Q`)
              }
            }
          }
        }
  )
  let mixes = strokes->Array.some(stroke => pdfBlend(stroke) != "Normal")
  let ink = [...areas, ...lines]
  let cm = `${scale->Float.toString} 0 0 ${(-.scale)->Float.toString} ${(-.left *. scale)->Float.toString} ${(height +. top *. scale)->Float.toString} cm`
  {
    content: [
      `${rgb(Ink.opaque(color))} rg 0 0 ${width->Float.toString} ${height->Float.toString} re f`,
      `q ${cm}`,
      ...(mixes ? ["/Ink Do"] : ink),
      "Q",
    ]->Array.join("\n"),
    forms,
    ink: mixes ? Some(ink->Array.join("\n")) : None,
  }
}

/** The pages with ink as a PDF document, or none when there is no ink.
 * `themeOf` gives each stroke the theme and the tokens it shows with, as the
 * painter colors it. With the `canvas` of the pad, the canvas is the one page, and a
 * sketch around it is not in the document. The text is ASCII, so a character is a byte. */
let pdf = (
  strokes: array<Pad.stroke>,
  ~settings: Ink.settings,
  ~themeOf: Pad.stroke => (string, Ink.tokens),
  ~page: Pages.t,
  ~canvas: option<Pad.canvas>=?,
) => {
  let size = canvas->Option.mapOr(a4, ({width, height}) => (width *. scale, height *. scale))
  let inked = switch canvas {
  | None =>
    inkedPages(strokes)->Array.map(((sheet, list)) => ((Pages.left, Pages.topOf(sheet)), page.color, list))
  | Some({width, height}) => {
      let sheet: Ink.bounds = {left: 0., top: 0., right: width, bottom: height}
      switch strokes->Array.filter(stroke => Rtree.touches(sheet, boxOf(stroke, ~settings))) {
      | [] => []
      | list => [((0., 0.), page.on ? page.color : page.desk == "" ? Pages.white : page.desk, list)]
      }
    }
  }
  switch inked {
  | [] => None
  | inked => {
      let looks: array<(float, string)> = []
      let stateName = (alpha, blend) => {
        let index = switch looks->Array.findIndex(look => look == (alpha, blend)) {
        | -1 => {
            looks->Array.push((alpha, blend))
            looks->Array.length - 1
          }
        | index => index
        }
        `/A${index->Int.toString}`
      }
      let drawn = inked->Array.map(((corner, color, list)) =>
        pdfPage(~size, ~corner, ~color, list, ~settings, ~themeOf, ~stateName)
      )
      let objects: array<string> = []
      let adds = body => {
        objects->Array.push(body)
        objects->Array.length
      }
      let stream = (dict, content) =>
        `<< ${dict}/Length ${content->String.length->Int.toString} >>\nstream\n${content}\nendstream`
      let catalog = adds("")
      let tree = adds("")
      let states =
        looks
        ->Array.mapWithIndex(((alpha, blend), index) =>
          `/A${index->Int.toString} << /Type /ExtGState /ca ${number(alpha)} /CA ${number(alpha)}${blend == "Normal"
              ? ""
              : ` /BM /${blend}`} >>`
        )
        ->Array.join(" ")
      let (width, height) = size
      let kids = drawn->Array.mapWithIndex((one, index) => {
        let ((left, top), _, _) = inked->Array.getUnsafe(index)
        let forms = one.forms->Array.mapWithIndex(((body, box), index) => {
          let form = adds(
            stream(
              `/Type /XObject /Subtype /Form /BBox [${number(box.left)} ${number(box.top)} ${number(box.right)} ${number(
                  box.bottom,
                )}] /Group << /S /Transparency /I true >> `,
              body,
            ),
          )
          `/G${index->Int.toString} ${form->Int.toString} 0 R`
        })
        let ink = one.ink->Option.mapOr([], body => {
          let form = adds(
            stream(
              `/Type /XObject /Subtype /Form /BBox [${number(left)} ${number(top)} ${number(left +. width /. scale)} ${number(
                  top +. height /. scale,
                )}] /Group << /S /Transparency /I true >> /Resources << /ExtGState << ${states} >> /XObject << ${forms->Array.join(
                  " ",
                )} >> >> `,
              body,
            ),
          )
          [`/Ink ${form->Int.toString} 0 R`]
        })
        let content = adds(stream("", one.content))
        adds(
          `<< /Type /Page /Parent ${tree->Int.toString} 0 R /MediaBox [0 0 ${number(width)} ${number(height)}] /Resources << /ExtGState << ${states} >> /XObject << ${[...forms, ...ink]->Array.join(
              " ",
            )} >> >> /Contents ${content->Int.toString} 0 R >>`,
        )
      })
      objects->Array.setUnsafe(catalog - 1, `<< /Type /Catalog /Pages ${tree->Int.toString} 0 R >>`)
      objects->Array.setUnsafe(
        tree - 1,
        `<< /Type /Pages /Kids [${kids->Array.map(kid => `${kid->Int.toString} 0 R`)->Array.join(" ")}] /Count ${kids
          ->Array.length
          ->Int.toString} >>`,
      )
      let out = ref("%PDF-1.4\n")
      let offsets = objects->Array.mapWithIndex((body, index) => {
        let offset = out.contents->String.length
        out := `${out.contents}${(index + 1)->Int.toString} 0 obj\n${body}\nendobj\n`
        offset
      })
      let xref = out.contents->String.length
      let pad10 = value => value->Int.toString->String.padStart(10, "0")
      Some(
        `${out.contents}xref\n0 ${(objects->Array.length + 1)->Int.toString}\n0000000000 65535 f \n${offsets
          ->Array.map(offset => `${pad10(offset)} 00000 n \n`)
          ->Array.join("")}trailer\n<< /Size ${(objects->Array.length + 1)->Int.toString} /Root ${catalog->Int.toString} 0 R >>\nstartxref\n${xref->Int.toString}\n%%EOF\n`,
      )
    }
  }
}
