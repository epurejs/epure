// The steps of nested lists. An item is at most one step under the item
// above it. A block that is no item has no step and ends the list, and so
// does the edge of a callout.

// The blocks with each depth read as an indent: an item deeper than an open
// item is one step under it, and items of one depth stay at one step.
let settle = (blocks: array<Doc.block>): array<Doc.block> => {
  let open_ = ref([])
  let inside = ref(false)
  blocks->Array.map(block => {
    let listed = Doc.isListed(block.form)
    if !listed || Doc.isIn(block) != inside.contents {
      open_ := []
    }
    inside := Doc.isIn(block)
    let depth = if listed {
      let own = Doc.depthOf(block)
      let over = open_.contents->Array.filter(depth => depth < own)
      open_ := [...over, own]
      switch over->Array.length {
      | 0 => None
      | depth => Some(depth)
      }
    } else {
      None
    }
    block.depth == depth ? block : {...block, ?depth}
  })
}

// The index after the items under the one at `index`.
let rec after = (blocks: array<Doc.block>, index, ~from=index + 1) =>
  switch (blocks->Array.get(index), blocks->Array.get(from)) {
  | (Some(item), Some(block))
    if Doc.isListed(block.form) &&
    Doc.isIn(block) == Doc.isIn(item) &&
    Doc.depthOf(block) > Doc.depthOf(item) =>
    after(blocks, index, ~from=from + 1)
  | _ => from
  }

// The item before `block` at its step, in a list of the blocks `above`.
let sibling = (above: array<Doc.block>, block: Doc.block): option<Doc.block> => {
  let rec back = index =>
    switch above->Array.get(index) {
    | Some(item) if Doc.isListed(item.form) && Doc.isIn(item) == Doc.isIn(block) =>
      switch Doc.depthOf(item) - Doc.depthOf(block) {
      | 0 => Some(item)
      | deeper if deeper > 0 => back(index - 1)
      | _ => None
      }
    | _ => None
    }
  back(above->Array.length - 1)
}
