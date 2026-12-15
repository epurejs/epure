// A numbered list is numbered blocks at one step, all in a callout or all
// out of one. The items under them do not end it. Any other block ends it,
// and so do a shallower item and the edge of a callout. The list starts at
// the number of its first item, and each item under it takes the next
// number.

// The number a numbered block takes under the blocks `above`, when it goes
// on a list of theirs.
let after = (above: array<Doc.block>, block: Doc.block): option<int> =>
  switch (block.form, Nesting.sibling(above, block)) {
  | (Numbered(_), Some({form: Numbered({number})})) => Some(number + 1)
  | _ => None
  }

// The blocks with each numbered item under the first of its list holding
// the number after the one above it.
let renumber = (blocks: array<Doc.block>): array<Doc.block> => {
  let out = []
  blocks->Array.forEach(block =>
    out->Array.push(
      switch (after(out, block), block.form) {
      | (Some(number), Numbered(numbered)) if numbered.number != number => {
          ...block,
          form: Numbered({...numbered, number}),
        }
      | _ => block
      },
    )
  )
  out
}

// The form of a numbered item that starts a list at one.
let first: Doc.form = Numbered({number: 1, box: None})
