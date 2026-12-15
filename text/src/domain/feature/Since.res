// The blocks of a document that an earlier section does not hold. Two
// blocks are one when they hold the same content: the same form, words and
// marks, at the same step, and the same atoms. The ids do not count, so a
// text read twice from a file compares, and a block that only moved is not
// new. The number of a numbered item does not count either: it changes when
// an item above does.

// How many times the earlier section holds each content.
type t = dict<int>

let reference = /\{\{([^{}]+)\}\}/g

let replace: (string, RegExp.t, (string, string) => string) => string = %raw(`(text, pattern, by) =>
  text.replace(pattern, (whole, id) => by(whole, id))`)

// An atom and its uses, spelt with no id.
let spelt = (doc: Doc.t, id: Doc.id, atom: Doc.atom) => {
  let prefix = id ++ "."
  let uses =
    doc.uses
    ->Array.filter(((key, _)) => key->String.startsWith(prefix))
    ->Array.map(((key, row)) => (key->String.slice(~start=prefix->String.length), row))
    ->Array.toSorted(((a, _), (b, _)) => String.compare(a, b))
  let placement =
    atom.placement->Dict.toArray->Array.toSorted(((a, _), (b, _)) => String.compare(a, b))
  JSON.stringifyAny((atom.format, atom.value, placement, uses))->Option.getOr("")
}

let content = (doc: Doc.t, block: Doc.block) => {
  let block = switch block.form {
  | Numbered({box}) => {...block, form: Doc.Numbered({number: 1, box})}
  | _ => block
  }
  Storage.row(block)->replace(reference, (whole, id) =>
    doc.atoms->Dict.get(id)->Option.mapOr(whole, atom => spelt(doc, id, atom))
  )
}

let make = (section: Section.t): t => {
  let doc = Storage.read(section)
  let held = Dict.make()
  doc.blocks->Array.forEach(block => {
    let content = content(doc, block)
    held->Dict.set(content, held->Dict.get(content)->Option.getOr(0) + 1)
  })
  held
}

let atomsOf = (doc: Doc.t, block: Doc.block): array<Doc.atom> => {
  let found = []
  Storage.row(block)
  ->replace(reference, (whole, id) => {
    doc.atoms->Dict.get(id)->Option.forEach(atom => found->Array.push(atom))
    whole
  })
  ->ignore
  found
}

// The ids of the blocks that the earlier section does not hold, in order,
// and of those that hold an atom the host says has changed. Of two blocks
// with one content, the first is the one the earlier section held. An empty
// paragraph shows nothing, so it is never among them. With no earlier
// section, only the host's atoms count.
let changed = (since: option<t>, doc: Doc.t, ~touched: option<Doc.atom => bool>=?): array<
  Doc.id,
> => {
  let left = since->Option.map(held => Dict.copy(held))
  doc.blocks->Array.filterMap(block => {
    let isNew = switch left {
    | None => false
    | Some(left) =>
      let content = content(doc, block)
      switch left->Dict.get(content) {
      | Some(count) if count > 0 =>
        left->Dict.set(content, count - 1)
        false
      | _ => !(block.form == Paragraph && block.content.text == "")
      }
    }
    isNew || touched->Option.mapOr(false, touched => atomsOf(doc, block)->Array.some(touched))
      ? Some(block.id)
      : None
  })
}
