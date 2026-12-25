// A sample: the state of a drawing, kept as it is, to test the pen file. It
// is not a pen file, so an error of that format cannot hide in it. Its bytes
// are the length of a JSON text, the text, then the raw bytes of each tile:
// its cells as floats, its picture and its dry lines if it has them. All is in one gzip.

/** What a sample keeps beside the tiles. `screen` is the window that drew it. */
type header = {
  strokes: array<Pad.stroke>,
  page: Pages.t,
  settings: JSON.t,
  view: Gesture.view,
  screen: Case.screen,
  /** The place of each tile, and the scale of its picture: 0 with none. */
  tiles: array<(int, int, int)>,
  /** The scale of the dry lines of each tile: 0 with none. */
  dry?: array<int>,
}

type t = {header: header, tiles: array<Wet.tile>}

/** The state of the pad now. The cells on the GPU are read back. */
let of_ = (pad: Pad.t): t => {
  let tiles = pad.paper.tiles->Dict.valuesToArray
  tiles->Array.forEach(Wet.cpu)
  {
    header: {
      strokes: pad.strokes,
      page: pad.page,
      settings: Recorder.settingsOf(pad.settings),
      view: pad.view,
      screen: {width: pad.pane.width, height: pad.pane.height},
      tiles: tiles->Array.map(tile => (
        tile.column,
        tile.row,
        tile.crisp->Option.mapOr(0, crisp => crisp.scale),
      )),
      dry: tiles->Array.map(tile => tile.dry->Option.mapOr(0, dry => dry.scale)),
    },
    tiles,
  }
}

type blob

let packs: (string, array<Float32Array.t>, array<option<Uint8Array.t>>, array<option<Uint8Array.t>>) => promise<blob> = %raw(`async (text, cells, pictures, dry) => {
  const json = new TextEncoder().encode(text)
  const parts = [new Uint8Array(new Uint32Array([json.length]).buffer), json]
  cells.forEach((one, k) => {
    parts.push(one)
    if (pictures[k]) parts.push(pictures[k])
    if (dry[k]) parts.push(dry[k])
  })
  return new Response(new Blob(parts).stream().pipeThrough(new CompressionStream("gzip"))).blob()
}`)

let write = (sample: t) =>
  packs(
    JSON.stringifyAny(sample.header)->Option.getOrThrow,
    sample.tiles->Array.map(tile => tile.cells),
    sample.tiles->Array.map(tile => tile.crisp->Option.map(crisp => crisp.pixels)),
    sample.tiles->Array.map(tile => tile.dry->Option.map(dry => dry.pixels)),
  )

let unpacks: blob => promise<ArrayBuffer.t> = %raw(`blob =>
  new Response(blob.stream().pipeThrough(new DecompressionStream("gzip"))).arrayBuffer()`)

let headerOf: ArrayBuffer.t => (header, int) = %raw(`buffer => {
  const length = new Uint32Array(buffer.slice(0, 4))[0]
  return [JSON.parse(new TextDecoder().decode(new Uint8Array(buffer, 4, length))), 4 + length]
}`)

let read = async (blob: blob): t => {
  let buffer = await unpacks(blob)
  let (header, start) = headerOf(buffer)
  let at = ref(start)
  let takes = length => {
    let part = buffer->ArrayBuffer.slice(~start=at.contents, ~end=at.contents + length)
    at := at.contents + length
    part
  }
  let tiles = header.tiles->Array.mapWithIndex(((column, row, scale), index) => {
    let tile = Wet.tileMade(column, row)
    tile.cells = Float32Array.fromBuffer(takes(Wet.cellCount * 4))
    let picture = (scale): option<Wet.crisp> => {
      let side = Wet.size * scale
      scale > 0 ? Some({scale, pixels: Uint8Array.fromBuffer(takes(side * side * 4))}) : None
    }
    tile.crisp = picture(scale)
    tile.dry = picture(header.dry->Option.flatMap(dry => dry[index])->Option.getOr(0))
    tile
  })
  if at.contents != buffer->ArrayBuffer.byteLength {
    JsError.throwWithMessage("the sample has not the length that it says")
  }
  {header, tiles}
}

/** A pad that shows the sample, with what the screen showed in the middle of
 * a window of this size. The tiles go in after the strokes, so the pad makes
 * no copy of them for an undo. */
let shows = (sample: t, ~window: Case.screen): Pad.t => {
  let {strokes, page, settings, view, screen} = sample.header
  let pad = Pad.make(~wet=true, ~settings, ~page)
  pad.fits({width: window.width, height: window.height})
  pad.loads(strokes)
  sample.tiles->Array.forEach(tile =>
    pad.paper.tiles->Dict.set(Wet.keyOf(tile.column, tile.row), tile)
  )
  let fit = Math.min(window.width /. screen.width, window.height /. screen.height)
  let zoom = view.zoom *. fit
  pad.view = {
    x: view.x -. (window.width -. screen.width *. fit) /. 2. /. zoom,
    y: view.y -. (window.height -. screen.height *. fit) /. 2. /. zoom,
    zoom,
  }
  pad
}
