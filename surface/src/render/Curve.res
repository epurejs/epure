// The math of a cubic curve of a stroke, once for the CPU and once for the
// GPU: the point and the direction at `t`, the count of straight pieces,
// the length, and the distance along the curve at `t`. The GLSL repeats the
// ReScript, with the same constants.

/** Each piece stays within this many pixels of its curve. */
let tolerance = 0.25

/** A curve takes at most this many pieces. */
let most = 16

/** A half disc at an end of a curve takes at most this many sides. */
let sides = 32

/** The pixels for one pad unit at the largest zoom, on a screen of pixel
 * ratio 3. A fitted curve is split until it takes `most` pieces there. */
let finest =
  Shape.largest *. 3.

/** The point at `t`. */
let at = (c: Shape.cubic, t) => Shape.bezier(c, t)

/** The speed at `t`: the first derivative, as x and y. */
let speed = (c: Shape.cubic, t) => {
  let u = 1. -. t
  let a = 3. *. u *. u
  let b = 6. *. u *. t
  let d = 3. *. t *. t
  (
    a *. (c.c1.x -. c.p0.x) +. b *. (c.c2.x -. c.c1.x) +. d *. (c.p3.x -. c.c2.x),
    a *. (c.c1.y -. c.p0.y) +. b *. (c.c2.y -. c.c1.y) +. d *. (c.p3.y -. c.c2.y),
  )
}

/** The direction at `t`, of length 1. Where the speed is zero, the chord
 * gives it, and a curve of no length goes right. */
let direction = (c: Shape.cubic, t) => {
  let (dx, dy) = speed(c, t)
  let (dx, dy) = Math.hypot(dx, dy) < 1e-6 ? (c.p3.x -. c.p0.x, c.p3.y -. c.p0.y) : (dx, dy)
  let length = Math.hypot(dx, dy)
  length < 1e-9 ? (1., 0.) : (dx /. length, dy /. length)
}

/** Wang's count of pieces for a quarter pixel, before the limit. */
let need = (c: Shape.cubic, ~scale) => {
  let bend = (a: Shape.point, b: Shape.point, d: Shape.point) =>
    Math.hypot(a.x -. 2. *. b.x +. d.x, a.y -. 2. *. b.y +. d.y)
  let reach = Math.max(bend(c.p0, c.c1, c.c2), bend(c.c1, c.c2, c.p3)) *. scale
  Math.sqrt(3. /. (4. *. tolerance) *. reach)
}

/** The count of straight pieces at `scale` pixels for each pad unit: each
 * piece stays within `tolerance` of the curve, up to `most` pieces. */
let pieces = (c: Shape.cubic, ~scale) =>
  Math.Int.max(1, Math.Int.min(most, Math.ceil(need(c, ~scale))->Float.toInt))

/** The most pieces that a split curve takes at `scale`: Wang's count grows
 * with the square root of the scale. */
let piecesAt = (~scale) =>
  Math.Int.max(
    1,
    Math.Int.min(most, Math.ceil(Int.toFloat(most) *. Math.sqrt(scale /. finest))->Float.toInt),
  )

/** The sides of a half disc of this radius in pixels: each side stays
 * within `tolerance` of the circle, up to `limit` sides. */
let sidesOf = (radius, ~limit=sides) =>
  radius <= tolerance
    ? 2
    : Math.Int.max(
        2,
        Math.Int.min(
          limit,
          Math.ceil(Math.Constants.pi /. (2. *. Math.acos(1. -. tolerance /. radius)))->Float.toInt,
        ),
      )

let point = (x, y): Shape.point => {x, y, p: 1.}

let mid = (a: Shape.point, b: Shape.point) => point((a.x +. b.x) /. 2., (a.y +. b.y) /. 2.)

/** The two halves of a curve, at `t` = 0.5. */
let halves = (c: Shape.cubic) => {
  let ab = mid(c.p0, c.c1)
  let bc = mid(c.c1, c.c2)
  let cd = mid(c.c2, c.p3)
  let abc = mid(ab, bc)
  let bcd = mid(bc, cd)
  let middle = mid(abc, bcd)
  ({...c, c1: ab, c2: abc, p3: middle}, {...c, p0: middle, c1: bcd, c2: cd})
}

/** The two parts of a curve, cut at `t`. */
let cutAt = (c: Shape.cubic, t) => {
  let between = (a: Shape.point, b: Shape.point) => point(a.x +. (b.x -. a.x) *. t, a.y +. (b.y -. a.y) *. t)
  let ab = between(c.p0, c.c1)
  let bc = between(c.c1, c.c2)
  let cd = between(c.c2, c.p3)
  let abc = between(ab, bc)
  let bcd = between(bc, cd)
  let middle = between(abc, bcd)
  ({...c, c1: ab, c2: abc, p3: middle}, {...c, p0: middle, c1: bcd, c2: cd})
}

/** The curve, split in halves until each takes at most `most` pieces at the
 * finest scale. */
let rec splits = (c: Shape.cubic, ~depth=0) =>
  if depth >= 8 || need(c, ~scale=finest) <= Int.toFloat(most) {
    [c]
  } else {
    let (a, b) = halves(c)
    [...splits(a, ~depth=depth + 1), ...splits(b, ~depth=depth + 1)]
  }

/** A straight piece as a curve, with its controls at the thirds. */
let straight = (a: Shape.point, b: Shape.point): Shape.cubic => {
  p0: point(a.x, a.y),
  c1: point(a.x +. (b.x -. a.x) /. 3., a.y +. (b.y -. a.y) /. 3.),
  c2: point(a.x +. (b.x -. a.x) *. 2. /. 3., a.y +. (b.y -. a.y) *. 2. /. 3.),
  p3: point(b.x, b.y),
  from: 0,
  to: 0,
}

/** A dot as a curve of no length. */
let dot = (a: Shape.point) => straight(a, a)

/** Straight pieces through the points, as curves: one point is a dot. */
let through = (points: array<Shape.point>) => {
  let kept = []
  points->Array.forEach(p =>
    switch kept->Array.at(-1) {
    | Some(last: Shape.point) if Math.abs(last.x -. p.x) +. Math.abs(last.y -. p.y) < 1e-4 => ()
    | _ => kept->Array.push(p)
    }
  )
  switch kept {
  | [] => []
  | [one] => [dot(one)]
  | _ =>
    kept
    ->Array.slice(~start=1)
    ->Array.mapWithIndex((b, index) => straight(kept->Array.getUnsafe(index), b))
  }
}

/** A line as curves the GPU draws. */
let ofLine = (line: Shape.line) =>
  switch line {
  | Single(one) => [dot(one)]
  | Straight(points) => through(points)
  | Bezier(curves) => curves->Array.flatMap(c => splits(c))
  }

/** The nodes and weights of Gauss–Legendre with 5 points, on -1 to 1. */
let nodes = [0., -0.5384693101056831, 0.5384693101056831, -0.9061798459386640, 0.9061798459386640]
let weights = [
  0.5688888888888889,
  0.4786286704993665,
  0.4786286704993665,
  0.2369268850561891,
  0.2369268850561891,
]

/** The distance along the curve from its start to `t`. */
let alongAt = (c: Shape.cubic, t) => {
  let sum = ref(0.)
  for index in 0 to 4 {
    let (dx, dy) = speed(c, t *. (nodes->Array.getUnsafe(index) +. 1.) /. 2.)
    sum := sum.contents +. weights->Array.getUnsafe(index) *. Math.hypot(dx, dy)
  }
  sum.contents *. t /. 2.
}

let length = (c: Shape.cubic) => alongAt(c, 1.)

/** A half width may lie this far from the straight one that the GPU draws, in pad units. */
let widthTolerance = 0.05

/** The curves, cut where the half width does not go straight from one end to the other: the
 * GPU knows it only at the ends of a curve, and a change of the pressure inside a long curve was
 * lost (Anna, 2027-01-01: a very wide line looked like a succession of circles). `halfAt`
 * gives the half width at a distance along the line, and the first curve starts at `from`. A
 * piece much shorter than it is wide stays whole: its ends show as one circle. */
let widened = (curves: array<Shape.cubic>, ~halfAt: float => float, ~from=0.) => {
  let out = []
  let rec cuts = (c, along, depth) => {
    let whole = length(c)
    let (h0, h1) = (halfAt(along), halfAt(along +. whole))
    let bends = t => Math.abs(halfAt(along +. alongAt(c, t)) -. (h0 +. (h1 -. h0) *. t)) > widthTolerance
    if (
      depth < 8 && whole > Math.max(0.1, 0.05 *. Math.max(h0, h1)) && (bends(0.5) || bends(0.25) || bends(0.75))
    ) {
      let (a, b) = halves(c)
      cuts(a, along, depth + 1)
      cuts(b, along +. length(a), depth + 1)
    } else {
      out->Array.push(c)
    }
  }
  curves->Array.reduce(from, (along, c) => {
    cuts(c, along, 0)
    along +. length(c)
  })->ignore
  out
}

/** How much the sides of a curve lean: its half width grows by this much for each unit of its
 * length. A side then touches the circles at both ends, where a side square to the curve left
 * a corner at each. At 1 or -1, one circle holds the other. */
let lean = (~h0, ~h1, ~length) =>
  length > 1e-6 ? Math.max(-1., Math.min(1., (h1 -. h0) /. length)) : 0.

/** The place on the curve nearest to a point, and its distance. */
let nearest = (c: Shape.cubic, point: Shape.spot) => {
  let away = t => {
    let on = at(c, t)
    Math.hypot(on.x -. point.x, on.y -. point.y)
  }
  let best = ref(0.)
  let near = ref(away(0.))
  for index in 1 to 32 {
    let t = Int.toFloat(index) /. 32.
    let d = away(t)
    if d < near.contents {
      best := t
      near := d
    }
  }
  let step = ref(1. /. 32.)
  for _ in 1 to 20 {
    step := step.contents /. 2.
    [best.contents -. step.contents, best.contents +. step.contents]->Array.forEach(t => {
      let t = Math.max(0., Math.min(1., t))
      let d = away(t)
      if d < near.contents {
        best := t
        near := d
      }
    })
  }
  (best.contents, near.contents)
}

/** A circle of the curve covers the point: its half width goes from `h0` to `h1`. */
let sweeps = (c: Shape.cubic, ~h0, ~h1, point: Shape.spot) => {
  let over = t => {
    let on = at(c, t)
    Math.hypot(on.x -. point.x, on.y -. point.y) -. (h0 +. (h1 -. h0) *. t)
  }
  let best = ref(0.)
  let least = ref(over(0.))
  let tries = t => {
    let d = over(Math.max(0., Math.min(1., t)))
    if d < least.contents {
      best := Math.max(0., Math.min(1., t))
      least := d
    }
  }
  for index in 1 to 16 {
    tries(Int.toFloat(index) /. 16.)
  }
  let step = ref(1. /. 16.)
  for _ in 1 to 14 {
    step := step.contents /. 2.
    let from = best.contents
    tries(from -. step.contents)
    tries(from +. step.contents)
  }
  least.contents <= 0.
}

/** The ribbon of a curve as the GPU draws it, at `scale` pixels for each pad
 * unit, covers the point: a half disc behind its start, its strip of straight
 * pieces, and a half disc ahead of its end. The half discs are taken as round;
 * the half width goes from `h0` to `h1`, and the sides lean with it: see `lean`. */
let drawnCovers = (c: Shape.cubic, ~h0, ~h1, ~scale, point: Shape.spot) => {
  let leans = lean(~h0, ~h1, ~length=length(c))
  let square = Math.sqrt(1. -. leans *. leans)
  let half = (center: Shape.point, radius, (tx, ty), ahead) => {
    let dx = point.x -. center.x
    let dy = point.y -. center.y
    let along = dx *. tx +. dy *. ty
    Math.hypot(dx, dy) <= radius && (ahead ? along >= -.leans *. radius : along <= -.leans *. radius)
  }
  let side = ((ux, uy), (vx, vy)) => (vx -. ux) *. (point.y -. uy) -. (vy -. uy) *. (point.x -. ux)
  let inside = (a, b, d) => {
    let one = side(a, b)
    let two = side(b, d)
    let three = side(d, a)
    !((one < 0. || two < 0. || three < 0.) && (one > 0. || two > 0. || three > 0.))
  }
  let n = pieces(c, ~scale)
  let edge = index => {
    let t = Int.toFloat(index) /. Int.toFloat(n)
    let on = index == 0 ? c.p0 : index == n ? c.p3 : at(c, t)
    let (tx, ty) = direction(c, t)
    let width = h0 +. (h1 -. h0) *. t
    let (x, y) = (on.x -. tx *. leans *. width, on.y -. ty *. leans *. width)
    let wide = width *. square
    ((x -. ty *. wide, y +. tx *. wide), (x +. ty *. wide, y -. tx *. wide))
  }
  let strip = ref(false)
  for index in 0 to n - 1 {
    let (a, b) = edge(index)
    let (d, e) = edge(index + 1)
    if inside(a, b, d) || inside(b, d, e) {
      strip := true
    }
  }
  strip.contents || half(c.p0, h0, direction(c, 0.), false) || half(c.p3, h1, direction(c, 1.), true)
}

/** The vertices of a curve when a draw allows `pieces` pieces and half
 * discs of `sides` sides: a half disc at its start, its strip, a half disc
 * at its end, and one more vertex at each end to join the next curve. */
let vertices = (~pieces, ~sides) => 2 * sides + 2 * pieces + 2

/** The GLSL of the curves. A curve is 4 texels of `u_curves`: its points;
 * its half width and the time at each end; `along` at its start, its length
 * and its stroke. A stroke is 3 texels of `u_inks`: its color in bytes; its
 * depth, its number and its length; its tile, and its offset and stretch in
 * it. A tile is 1 texel of `u_tiles`: its place, and how much of its color
 * shows. The stretch goes to the points of the curve, so the ribbon keeps its
 * width. A draw of `u_pieces` pieces and
 * `u_sides` sides gives each curve `vertices` vertices in a triangle strip,
 * from the curve `u_first`. */
let glsl = `
const int MOST = ${most->Int.toString};
const int SIDES = ${sides->Int.toString};
const float TOLERANCE = ${tolerance->Float.toString};
const float PI = 3.14159265358979;
uniform highp sampler2D u_curves;
uniform highp sampler2D u_inks;
uniform highp sampler2D u_tiles;
uniform int u_first;
uniform int u_pieces;
uniform int u_sides;

vec4 texelOf(highp sampler2D table, int i) {
  return texelFetch(table, ivec2(i % 1024, i / 1024), 0);
}

vec2 bezier(vec2 p0, vec2 c1, vec2 c2, vec2 p3, float t) {
  float u = 1.0 - t;
  return u * u * u * p0 + 3.0 * u * u * t * c1 + 3.0 * u * t * t * c2 + t * t * t * p3;
}

vec2 speed(vec2 p0, vec2 c1, vec2 c2, vec2 p3, float t) {
  float u = 1.0 - t;
  return 3.0 * u * u * (c1 - p0) + 6.0 * u * t * (c2 - c1) + 3.0 * t * t * (p3 - c2);
}

vec2 direction(vec2 p0, vec2 c1, vec2 c2, vec2 p3, float t) {
  vec2 d = speed(p0, c1, c2, p3, t);
  if (length(d) < 1e-6) d = p3 - p0;
  return length(d) < 1e-9 ? vec2(1.0, 0.0) : normalize(d);
}

int pieces(vec2 p0, vec2 c1, vec2 c2, vec2 p3, float k) {
  float reach = max(length(p0 - 2.0 * c1 + c2), length(c1 - 2.0 * c2 + p3)) * k;
  return clamp(int(ceil(sqrt(3.0 / (4.0 * TOLERANCE) * reach))), 1, MOST);
}

int sidesOf(float radius, int limit) {
  if (radius <= TOLERANCE) return 2;
  return clamp(int(ceil(PI / (2.0 * acos(1.0 - TOLERANCE / radius)))), 2, limit);
}

float alongAt(vec2 p0, vec2 c1, vec2 c2, vec2 p3, float t) {
  const float x[5] = float[5](0.0, -0.5384693101056831, 0.5384693101056831, -0.9061798459386640, 0.9061798459386640);
  const float w[5] = float[5](0.5688888888888889, 0.4786286704993665, 0.4786286704993665, 0.2369268850561891, 0.2369268850561891);
  float sum = 0.0;
  for (int i = 0; i < 5; i++) {
    sum += w[i] * length(speed(p0, c1, c2, p3, t * (x[i] + 1.0) * 0.5));
  }
  return sum * t * 0.5;
}

// A vertex of a curve: its center on the curve, its direction out of it, which leans with the
// half width as 'lean' says,
// and where it lies across the ribbon, from -1 to 1.
struct Spot {
  vec2 center;
  vec2 dir;
  vec2 normal;
  float halfWidth;
  float across;
  float t;
  int curve;
  vec4 color;
  float depth;
  float seed;
  float total;
  bool cut;
};

// The vertex 'id' of a draw, at 'k' pixels for each pad unit. 'grown' widens
// the half discs, in pad units. 'scale' is the size of a stroke that the
// finger resizes: its width, its pieces and its sides follow it.
Spot spot(int id, float k, float grown, float scale) {
  int count = 2 * u_sides + 2 * u_pieces + 2;
  int curve = u_first + id / count;
  int j = id - (id / count) * count;
  vec4 a = texelOf(u_curves, curve * 4);
  vec4 b = texelOf(u_curves, curve * 4 + 1);
  vec4 c = texelOf(u_curves, curve * 4 + 2);
  vec4 d = texelOf(u_curves, curve * 4 + 3);
  int stroke = int(d.z + 0.5);
  vec4 look = texelOf(u_inks, stroke * 3);
  vec4 more = texelOf(u_inks, stroke * 3 + 1);
  vec4 held = texelOf(u_inks, stroke * 3 + 2);
  vec4 tile = texelOf(u_tiles, int(held.x + 0.5));
  vec2 place = held.yz + tile.xy;
  vec2 stretch = vec2(held.w, 1.0);
  vec2 p0 = a.xy * stretch + place;
  vec2 c1 = a.zw * stretch + place;
  vec2 c2 = b.xy * stretch + place;
  vec2 p3 = b.zw * stretch + place;
  int disc = u_sides - 1;
  int strip = 2 * (u_pieces + 1);
  int body = clamp(j - 1, 0, 2 * disc + strip - 1);
  // The stretch changes the length of the curve about as much as that of its chord.
  float chord = distance(a.xy, b.zw);
  float whole = d.y * (chord > 1e-6 ? distance(p0, p3) / chord : 1.0);
  float leans = whole > 1e-6 ? clamp((c.y - c.x) / whole, -1.0, 1.0) : 0.0;
  Spot s;
  s.curve = curve;
  // A cut writes its depth and no color, before the ink of its stroke, which the depth test
  // then keeps out of it. A later stroke is nearer, and an older one is drawn already.
  s.cut = d.w > 0.5;
  s.color = s.cut ? vec4(0.0) : look / 255.0 * tile.z;
  s.depth = more.x;
  s.seed = more.y;
  s.total = more.z;
  if (body >= disc && body < disc + strip) {
    int r = body - disc;
    int n = min(pieces(p0, c1, c2, p3, k * scale), u_pieces);
    s.t = float(min(r / 2, n)) / float(n);
    s.across = r % 2 == 0 ? 1.0 : -1.0;
    vec2 T = direction(p0, c1, c2, p3, s.t);
    s.normal = vec2(-T.y, T.x);
    s.center = s.t == 0.0 ? p0 : s.t == 1.0 ? p3 : bezier(p0, c1, c2, p3, s.t);
    s.halfWidth = mix(c.x, c.y, s.t) * scale;
    s.dir = s.normal * s.across * sqrt(1.0 - leans * leans) - T * leans;
  } else {
    // A half disc: behind the start, or ahead of the end. Its rim goes from
    // the side +1 to the side -1 by 'u', and its vertices zigzag to its tip.
    bool back = body < disc;
    int m = back ? disc - body : body - disc - strip + 1;
    s.t = back ? 0.0 : 1.0;
    s.halfWidth = (back ? c.x : c.y) * scale;
    s.center = back ? p0 : p3;
    vec2 T = direction(p0, c1, c2, p3, s.t);
    s.normal = vec2(-T.y, T.x);
    // The angle from the direction of the curve to its side: a quarter turn with no lean.
    float side = acos(-leans);
    float arc = back ? PI - side : side;
    int h = clamp(int(ceil(float(sidesOf((s.halfWidth + grown) * k, u_sides)) * arc * 2.0 / PI)), 2, u_sides);
    m = min(m, h - 1);
    float near = float((m + 1) / 2) / float(h);
    float far = 1.0 - float(m / 2) / float(h);
    float u = back ? (m % 2 == 1 ? 1.0 - near : 1.0 - far) : (m % 2 == 1 ? near : far);
    s.across = cos(PI * u);
    float turn = back ? side + 2.0 * arc * u : side - 2.0 * arc * u;
    s.dir = T * cos(turn) + s.normal * sin(turn);
  }
  return s;
}

// How far along its stroke a vertex lies, and the time the pen wrote it.
float alongOf(Spot s) {
  vec4 a = texelOf(u_curves, s.curve * 4);
  vec4 b = texelOf(u_curves, s.curve * 4 + 1);
  vec4 d = texelOf(u_curves, s.curve * 4 + 3);
  return d.x + (s.t == 0.0 ? 0.0 : s.t == 1.0 ? d.y : alongAt(a.xy, a.zw, b.xy, b.zw, s.t));
}

float bornOf(Spot s) {
  vec4 c = texelOf(u_curves, s.curve * 4 + 2);
  return mix(c.z, c.w, s.t);
}
`
