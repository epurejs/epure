// A sample: the state of a drawing, kept as it is, to test the pen file. It
// is not a pen file, so an error of that format cannot hide in it. Its bytes
// are the length of a JSON text, the text, then the raw bytes of each tile:
// its cells as floats, and its dry lines if it has them. All is in one gzip.

/** What a sample keeps beside the tiles. `screen` is the window that drew it. */
type header = {
  strokes: array<Pad.stroke>,
  page: Pages.t,
  settings: JSON.t,
  view: Gesture.view,
  screen: Case.screen,
  /** The cells for a pad unit. None in a sample of before 2026-12-29: one, and a
   * picture in the cells that no brush touched. */
  scale?: int,
  /** The place of each tile, and the scale of that picture: 0 with none. */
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
      scale: pad.paper.scale.contents,
      tiles: tiles->Array.map(tile => (tile.column, tile.row, 0)),
      dry: tiles->Array.map(tile => tile.dry == None ? 0 : tile.scale),
    },
    tiles,
  }
}

type blob

let packs: (string, array<Float32Array.t>, array<option<Uint8Array.t>>) => promise<blob> = %raw(`async (text, cells, dry) => {
  const json = new TextEncoder().encode(text)
  const parts = [new Uint8Array(new Uint32Array([json.length]).buffer), json]
  cells.forEach((one, k) => {
    parts.push(one)
    if (dry[k]) parts.push(dry[k])
  })
  return new Response(new Blob(parts).stream().pipeThrough(new CompressionStream("gzip"))).blob()
}`)

let write = (sample: t) =>
  packs(
    JSON.stringifyAny(sample.header)->Option.getOrThrow,
    sample.tiles->Array.map(tile => tile.cells),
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
    let own = header.scale->Option.getOr(1)
    let tile = Wet.tileMade(column, row, ~scale=own)
    tile.cells = Float32Array.fromBuffer(takes(Wet.countOf(own) * 4))
    let picture = scale > 0 ? Some(Uint8Array.fromBuffer(takes(Wet.countOf(scale)))) : None
    let dry = header.dry->Option.flatMap(dry => dry[index])->Option.getOr(0)
    let lines = Wet.tileMade(column, row, ~scale=Math.Int.max(dry, 1))
    if dry > 0 {
      lines.dry = Some({pixels: Uint8Array.fromBuffer(takes(Wet.countOf(dry)))})
    }
    let finest = Math.Int.max(own, Math.Int.max(scale, dry))
    let tile = Wet.sharpened(tile, finest)
    picture->Option.forEach(bytes => Layers.takesCells(tile, bytes, ~scale))
    tile.dry = Wet.sharpened(lines, finest).dry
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
  let pad = Pad.make(~settings, ~page)
  pad.fits({width: window.width, height: window.height})
  pad.loads(strokes)
  let paper = Wet.make(~scale=sample.tiles->Array.reduce(1, (most, tile) => Math.Int.max(most, tile.scale)))
  sample.tiles->Array.forEach(tile =>
    paper.tiles->Dict.set(Wet.keyOf(tile.column, tile.row), Wet.sharpened(tile, paper.scale.contents))
  )
  Wet.opens(pad.paper, paper)
  let fit = Math.min(window.width /. screen.width, window.height /. screen.height)
  let way: Gesture.spot = {
    x: (window.width -. screen.width *. fit) /. 2.,
    y: (window.height -. screen.height *. fit) /. 2.,
  }
  pad.view = Gesture.View.moved({...view, zoom: view.zoom *. fit}, way)
  pad
}
