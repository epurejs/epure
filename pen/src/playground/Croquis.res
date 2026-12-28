// What the two croquis of the ink tiles share: the class diagram and the HTML
// text. A new layout gives the pad only the items that changed, and tells what
// that cost. The guides show the tiles over the ink.

open TiliaReact

module Surface = EpureSurface.Surface
module Tiles = EpureSurface.Tiles

/** Gives the pad the items that changed between two layouts. Answers what the
 * change cost, in words. `noun` names the items. */
let gives = (pad: Pad.t, ~before: Surface.layout, ~next: Surface.layout, ~noun) => {
  let ink = pad.box.kept.ink
  let gone = Map.fromArray(before->Array.map(item => (item.id, item)))
  let set = next->Array.filter(item =>
    switch gone->Map.get(item.id) {
    | Some(old) => old.rect != item.rect || old.zone != item.zone
    | None => true
    }
  )
  next->Array.forEach(item => ignore(gone->Map.delete(item.id)))
  let removed = gone->Map.keys->Array.fromIterator
  let read = EpureSurface.Log.count(ink.log)
  let start = Painter.clock()
  pad.changes({set, removed})
  let took = Painter.clock() -. start
  let news = ink.log->EpureSurface.Log.news(~since=read)->Option.getOr([])
  let sum = count => news->Array.reduce(0, (sum, one: Tiles.news) => sum + count(one))->Int.toString
  `${Int.toString(set->Array.length)} ${noun} changed: ${sum(one =>
      one.tiles->Array.length
    )} tiles and ${sum(one => one.strokes->Array.length)} of ${Int.toString(
      pad.strokes->Array.length,
    )} strokes, ${took->Float.toFixed(~digits=2)} ms`
}

/** The box around all the ink of a made tile, where it is now. */
let inkBox = (pad: Pad.t, tile: Tiles.tile): Surface.rect => {
  let box =
    pad.box.kept.ink.members
    ->Tiles.listed(tile.id)
    ->Array.filterMap(id => pad.box.kept.pile->Pile.find(id))
    ->Array.flatMap(stroke => {
      let place = Pad.placeOf(pad, stroke)
      stroke.raw->Array.map(point => Pad.movedPoint(point, place))
    })
    ->Ink.bounds
  {x: box.left, y: box.top, width: box.right -. box.left, height: box.bottom -. box.top}
}

/** What the guides draw. The stamp changes with the layout. */
type guided = {items: Surface.layout, tune: Tiles.tune, stamp: string}

/** The follow tiles are dashed. A made tile is solid, around all its ink,
 * with the name of its item. The dots show where ink joins it at any time.
 * `reads` gives none when the guides are off. */
module Guides = {
  @react.component
  let make = leaf((~pad: Pad.t, ~reads: unit => option<guided>) =>
    switch pad.playing ? None : reads() {
    | None => React.null
    | Some({items, tune, stamp}) => {
        let ink = pad.box.kept.ink
        // The guides draw again when the ink or the layout changes.
        let key = `${Int.toString(pad.strokes->Array.length)} ${Int.toString(pad.placed)} ${stamp}`
        let {x: left, y: top, zoom} = pad.view
        let n = Ink.number
        let rect = (r: Surface.rect, ~className, ~key) =>
          <rect
            key
            className
            x={n((r.x -. left) *. zoom)}
            y={n((r.y -. top) *. zoom)}
            width={n(r.width *. zoom)}
            height={n(r.height *. zoom)}
          />
        let z = Tiles.tunedZoom /. zoom
        <svg className="diagram__guides" ariaLabel=key>
          <g transform={`rotate(${n(Gesture.View.degrees(pad.view))})`}>
          {items
          ->Array.map(item => rect(ink->Tiles.tileBox(item), ~className="follow", ~key=item.id))
          ->React.array}
          {ink
          ->Tiles.madeTiles
          ->Array.map(tile => {
            let box = Tiles.widen(inkBox(pad, tile), 3. *. z, 3. *. z)
            let item = Tiles.followed(tile)->Option.flatMap(id => ink.items->Map.get(id))
            <g key=tile.id>
              {rect(box, ~className="tile", ~key="tile")}
              {rect(Tiles.room(tile, tune, ~z), ~className="room", ~key="room")}
              <text
                x={n((box.x +. box.width -. left) *. zoom +. 4.)} y={n((box.y -. top) *. zoom +. 10.)}>
                {React.string(
                  switch (item, tile.orphan) {
                  | (Some({id}), _) => id
                  | (None, true) => "orphan"
                  | (None, false) => "free"
                  },
                )}
              </text>
            </g>
          })
          ->React.array}
          </g>
        </svg>
      }
    }
  )
}

/** The three words that tell when the lines to the items show. */
module Links = {
  @react.component
  let make = leaf((~pad: Pad.t) => {
    let word = (label, links: Pad.links) =>
      <button className="word" disabled={pad.links == links} onClick={_ => pad.links = links}>
        {React.string(label)}
      </button>
    <span className="diagram__group">
      <span> {React.string("links")} </span>
      {word("never", Never)}
      {word("selected", Selected)}
      {word("always", Always)}
    </span>
  })
}

/** The croquis on the page: the class diagram, or the HTML text. The address
 * keeps the choice, so a reload opens the same one. */
type shown = {mutable text: bool}

let hash: unit => string = %raw(`() => location.hash`)
let setsHash: string => unit = %raw(`hash => history.replaceState(null, "", location.pathname + location.search + hash)`)

let shown = Tilia.tilia({text: hash() == "#text"})

let shows = (~text) => {
  setsHash(text ? "#text" : "")
  shown.text = text
}
