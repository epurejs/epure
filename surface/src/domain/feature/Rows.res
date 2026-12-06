// Lines that break at a width: the layout of `boxes`.

/** The lines of these widths, in order: a line holds as many as fit the
 width. A width wider than the region stands alone on its line. Each line
 is the indices of its widths. */
let lines = (widths: array<float>, ~width: float): array<array<int>> => {
  let out = []
  let line = ref([])
  let x = ref(0.)
  widths->Array.forEachWithIndex((w, index) => {
    if Array.length(line.contents) > 0 && x.contents +. w > width {
      out->Array.push(line.contents)
      line := []
      x := 0.
    }
    line.contents->Array.push(index)
    x := x.contents +. w
  })
  if Array.length(line.contents) > 0 {
    out->Array.push(line.contents)
  }
  out
}

/** The rects of these sizes, in lines from the corner 0,0. A line is as
 tall as its tallest size, and `spacing` is the room between two lines. */
let lay = (sizes: array<(float, float)>, ~width: float, ~spacing=0.): array<Model.rect> => {
  let rects = sizes->Array.map(((w, h)): Model.rect => {x: 0., y: 0., width: w, height: h})
  let y = ref(0.)
  lines(sizes->Array.map(((w, _)) => w), ~width)->Array.forEach(line => {
    let x = ref(0.)
    let tallest = ref(0.)
    line->Array.forEach(index => {
      let (w, h) = sizes->Array.getUnsafe(index)
      rects->Array.setUnsafe(index, {x: x.contents, y: y.contents, width: w, height: h})
      x := x.contents +. w
      tallest := Math.max(tallest.contents, h)
    })
    y := y.contents +. tallest.contents +. spacing
  })
  rects
}
