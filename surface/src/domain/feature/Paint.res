// The paint of a host, in layers over the plane: wet paper, a pencil. The
// surface does not know how a layer keeps its paint. It asks the same acts of
// each one, and joins what they changed into one patch, with the ink tiles.

/** What an act changed in a layer. `swaps` puts it back, and answers the change
 * that undoes that. `bytes` is the memory that it keeps. */
type rec change = {swaps: unit => change, bytes: unit => float}

/** A layer of paint. A line or the eraser changes it until `ends`, which
 * answers the change: none when nothing changed. */
type layer = {
  name: string,
  /** The eraser from a point to another one, in a band of this width. */
  wipes: (Model.point, Model.point, ~width: float) => unit,
  ends: unit => option<change>,
  /** All its paint goes. */
  clears: unit => option<change>,
}

/** A brush: the vector pen, or one that paints in a layer. `goes` gets all the
 * points of the line so far, and the brush lays the new ones. With `atOnce`, it
 * lays each point as it comes; else once for each frame. */
type brush<'start, 'point> = {
  atOnce: bool,
  begins: 'start => unit,
  goes: (array<'point>, ~lifted: bool) => unit,
}
