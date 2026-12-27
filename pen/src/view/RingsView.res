// The ring of hues and the square of lightness and strength as SVG, in
// screen pixels.

let number = Ink.number

let hexPoints = (c: Rings.spot, r, ~angle=0.) =>
  Array.fromInitializer(~length=6, index => {
    let a = angle +. Int.toFloat(index) *. Rings.pi /. 3.
    `${number(c.x +. Math.cos(a) *. r)},${number(c.y +. Math.sin(a) *. r)}`
  })->Array.join(" ")

// The ring and the square, kept from drawing again while the pen only
// moves.

module RingSlices = {
  @react.component
  let make = (~ring: Rings.ring, ~gaps: bool, ~memoKey as _: string) => {
    // The base hue lies on its way, and a larger hue goes counterclockwise. The
    // screen turns clockwise, so a slice a turn `f` on gives the hue `-f` on.
    let {way} = ring
    let base = Math.atan2(~y=way.y, ~x=way.x)
    let root = Rings.rooted(ring.base)
    let paint = f => {
      let c = Rings.around(root, -.f)
      gaps && !Color.inRange(c) ? "#2b2b2b" : Color.css(c)
    }
    let slices = 150
    let at = (r, t) => `${number(ring.center.x +. Math.cos(t) *. r)} ${number(ring.center.y +. Math.sin(t) *. r)}`
    let (outer, inner) = (Rings.outer, Rings.inner)
    <g>
      {Array.fromInitializer(~length=slices, index => {
        let a0 = 2. *. Rings.pi *. (Int.toFloat(index) /. Int.toFloat(slices) -. 0.5)
        let a1 = 2. *. Rings.pi *. (Int.toFloat(index + 1) /. Int.toFloat(slices) -. 0.5)
        <path
          key={index->Int.toString}
          d={`M${at(outer, base +. a0)}A${number(outer)} ${number(outer)} 0 0 1 ${at(outer, base +. a1 +. 0.01)}L${at(inner, base +. a1 +. 0.01)}A${number(inner)} ${number(inner)} 0 0 0 ${at(inner, base +. a0)}Z`}
          fill={paint((a0 +. a1) /. 2. /. (2. *. Rings.pi))}
        />
      })->React.array}
    </g>
  }
  let make = React.memoCustomCompareProps(make, (a, b) => a.memoKey == b.memoKey)
}

/** The key that draws a ring again only when it changes. */
let ringKey = (ring: Rings.ring) => {
  let {way} = ring
  `${Color.hex(ring.base)}:${number(ring.center.x)},${number(ring.center.y)}:${number(way.x)},${number(way.y)}`
}

/** The center of the ring, cut on its diagonal: the color before the hold
 * at the top left, the selected color at the bottom right. A thin gap
 * along the diagonal and around the center shows the dark disc under the
 * ring. */
let center = (c: Rings.spot, ~before: Color.t, ~selected: Color.t) => {
  let r = Rings.inner -. 2.
  let k = r /. Math.sqrt(2.)
  let corner = `M${number(c.x +. k)} ${number(c.y -. k)}`
  let other = `${number(c.x -. k)} ${number(c.y +. k)}`
  <g>
    <path transform="translate(-0.7 -0.7)" d={`${corner}A${number(r)} ${number(r)} 0 0 0 ${other}Z`} fill={Color.css(before)} />
    <path transform="translate(0.7 0.7)" d={`${corner}A${number(r)} ${number(r)} 0 0 1 ${other}Z`} fill={Color.css(selected)} />
  </g>
}

/** The square of lightness and strength for its hue, as one picture of a
 * pixel for every 2 px, that the browser smooths to the square's size. */
module Square = {
  @react.component
  let make = (~square: Rings.square, ~memoKey as _: string) => {
    let n = Math.Int.max(1, Float.toInt(square.side /. 2.))
    let step = square.side /. Int.toFloat(n)
    let byte = value => Math.round(Color.toScreen(Math.max(0., Math.min(1., value))) *. 255.)->Float.toInt
    let bytes = Array.make(~length=n * n * 4, 255)
    for row in 0 to n - 1 {
      for column in 0 to n - 1 {
        let p: Rings.spot = {
          x: square.corner.x +. (Int.toFloat(column) +. 0.5) *. step,
          y: square.corner.y +. (Int.toFloat(row) +. 0.5) *. step,
        }
        let s = Color.shown(Rings.squareColor(square, p))
        let at = (row * n + column) * 4
        Color.linear(s.l, s.c, s.h)->Array.forEachWithIndex((value, index) => bytes->Array.setUnsafe(at + index, byte(value)))
      }
    }
    <image
      x={number(square.corner.x)}
      y={number(square.corner.y)}
      width={number(square.side)}
      height={number(square.side)}
      preserveAspectRatio="none"
      href={Browser.pictureOf(bytes, n)}
    />
  }
  let make = React.memoCustomCompareProps(make, (a, b) => a.memoKey == b.memoKey)
}
