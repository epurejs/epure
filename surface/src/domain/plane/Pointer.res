// A pointer on the screen and its events. They come from the pen's
// `Gesture`, which keeps their names and re-exports them.

type kind = Pen | Touch

/** A pointer on the screen, in CSS pixels from the pad's top left. */
type pointer = {
  id: int,
  kind: kind,
  x: float,
  y: float,
  pressure: float,
  t?: float,
  altitude?: float,
  azimuth?: float,
  /** How the pen turns the brush, in radians, clockwise, when a brush asks for it. */
  turn?: float,
  /** A mouse moves as the pen does, but it never hovers as a pencil. */
  mouse?: bool,
}

/** Cancel: the browser took the pointer back, as Safari can do with the
 * pen. */
type event = Down(pointer) | Move(pointer) | Up(pointer) | Cancel(pointer)

/** The pen touches the paper: a move of the pen with no pressure is a hover. */
let touches = (pointer: pointer) => pointer.kind == Pen && pointer.pressure > 0.
