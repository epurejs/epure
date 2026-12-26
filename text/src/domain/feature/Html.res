// The html another app puts on the clipboard, read into blocks. The host
// parses the html into a tree, so the core needs no DOM. A paste writes the
// blocks as markdown and reads that markdown, as a paste of text does.

type rec node = Text(string) | Element(element)
and element = {tag: string, attributes: dict<string>, children: array<node>}

// The marks a run of text takes from the elements around it.
type style = {bold: bool, italic: bool, code: bool, href: option<string>}

type run = {text: string, style: style}

// Where the walk stands: the marks, the form of the next block (a ref, so
// a checkbox can make its item a task), the step in a nested list, and
// whether the blocks sit in a quote.
type context = {style: style, form: ref<Doc.form>, depth: int, quoted: bool}

type state = {mutable runs: array<run>, blocks: array<Doc.block>}

let plain = {bold: false, italic: false, code: false, href: None}

let attribute = (element: element, name) => element.attributes->Dict.get(name)

// The declarations of an element's `style`, each a lowercase property and
// its value.
let declarations = (element: element): array<(string, string)> =>
  element
  ->attribute("style")
  ->Option.getOr("")
  ->String.split(";")
  ->Array.filterMap(declaration =>
    switch declaration->String.indexOf(":") {
    | -1 => None
    | at =>
      Some((
        declaration->String.slice(~start=0, ~end=at)->String.trim->String.toLowerCase,
        declaration->String.slice(~start=at + 1)->String.trim->String.toLowerCase,
      ))
    }
  )

let declared = (element, property) =>
  declarations(element)->Array.findMap(((name, value)) => name == property ? Some(value) : None)

let monospace = /monospace|menlo|monaco|consolas|courier|sf mono|fira code|jetbrains mono|source code pro/

// A weight of 600 and more is bold, and a lighter one undoes the bold of
// the element around it, as Google Docs wraps all it copies in a `<b>` of
// normal weight.
let weighs = (value: string): option<bool> =>
  switch value {
  | "bold" | "bolder" => Some(true)
  | "normal" | "lighter" => Some(false)
  | _ => Int.fromString(value)->Option.map(weight => weight >= 600)
  }

// A `javascript:` address is no link.
let safe = (href: string) => !(/^\s*javascript:/i->RegExp.test(href))

// The tag gives its mark first, then the style may undo it.
let styled = (style: style, element: element): style => {
  let style = switch element.tag {
  | "b" | "strong" => {...style, bold: true}
  | "i" | "em" | "cite" | "dfn" => {...style, italic: true}
  | "code" | "kbd" | "samp" | "tt" => {...style, code: true}
  | "a" =>
    switch element->attribute("href") {
    | Some(href) if href != "" && safe(href) => {...style, href: Some(href)}
    | _ => style
    }
  | _ => style
  }
  let style = switch declared(element, "font-weight")->Option.flatMap(weighs) {
  | Some(bold) => {...style, bold}
  | None => style
  }
  let style = switch declared(element, "font-style") {
  | Some("italic") | Some("oblique") => {...style, italic: true}
  | Some("normal") => {...style, italic: false}
  | _ => style
  }
  switch declared(element, "font-family") {
  | Some(family) if monospace->RegExp.test(family) => {...style, code: true}
  | _ => style
  }
}

// What a paste drops with all it holds.
let dropped = tag =>
  switch tag {
  | "script" | "style" | "head" | "title" | "meta" | "link" | "template" | "noscript" | "img"
  | "picture" | "video" | "audio" | "svg" | "canvas" | "iframe" | "object" | "button"
  | "select" | "textarea" =>
    true
  | _ => false
  }

let blockTags = [
  "p",
  "div",
  "section",
  "article",
  "header",
  "footer",
  "main",
  "aside",
  "nav",
  "figure",
  "figcaption",
  "address",
  "h1",
  "h2",
  "h3",
  "h4",
  "h5",
  "h6",
  "ul",
  "ol",
  "li",
  "dl",
  "dt",
  "dd",
  "pre",
  "table",
  "tr",
  "hr",
  "blockquote",
]

let isBlock = (node: node) =>
  switch node {
  | Element({tag}) => blockTags->Array.includes(tag)
  | Text(_) => false
  }

// The text of a node as it is laid out: a line break is a new line, and a
// block starts on a line of its own. A code block reads its lines so.
let rec raw = (node: node): string =>
  switch node {
  | Text(text) => text->String.replaceAll(" ", " ")
  | Element({tag: "br"}) => "\n"
  | Element({tag}) if dropped(tag) => ""
  | Element({children}) =>
    children->Array.reduce("", (out, child) => {
      let text = raw(child)
      if isBlock(child) {
        let out = out == "" || out->String.endsWith("\n") ? out : out ++ "\n"
        text->String.endsWith("\n") ? out ++ text : out ++ text ++ "\n"
      } else {
        out ++ text
      }
    })
  }

let trimLines = (text: string) => text->String.replaceRegExp(/\n+$/, "")

// The language a code block names in its class, as `language-python` or
// `lang-python`.
let language = (element: element): string =>
  element
  ->attribute("class")
  ->Option.getOr("")
  ->String.split(" ")
  ->Array.findMap(name =>
    RegExp.exec(/^(?:language|lang)-(\S+)$/, name)->Option.flatMap(found =>
      found->RegExp.Result.matches->Array.getUnsafe(0)
    )
  )
  ->Option.getOr("")

let rec codeLanguage = (element: element): string =>
  switch language(element) {
  | "" =>
    element.children
    ->Array.findMap(child =>
      switch child {
      | Element(inner) =>
        switch codeLanguage(inner) {
        | "" => None
        | found => Some(found)
        }
      | Text(_) => None
      }
    )
    ->Option.getOr("")
  | found => found
  }

// Lines kept as they are in a monospace font, as a code editor copies
// them.
let preformatted = (element: element) =>
  switch (declared(element, "white-space"), declared(element, "font-family")) {
  | (Some("pre") | Some("pre-wrap"), Some(family)) => monospace->RegExp.test(family)
  | _ => false
  }

// Runs as one text, with a mark over each run for each of its marks.
let textOf = (runs: array<run>): Doc.text =>
  runs->Array.reduce(Edit.plain(""), (text, {text: inserted, style}) => {
    let start = text.text->String.length
    let stop = start + inserted->String.length
    let kinds: array<Doc.kind> = [
      style.href->Option.map(href => Doc.Link(href)),
      style.bold ? Some(Doc.Bold) : None,
      style.italic ? Some(Doc.Italic) : None,
      style.code ? Some(Doc.Code) : None,
    ]->Array.filterMap(kind => kind)
    Runs.normalize({
      text: text.text ++ inserted,
      marks: text.marks->Array.concat(kinds->Array.map(kind => {Doc.kind, start, stop})),
    })
  })

// The spaces at the edges of a block, and before and after a new line, go
// away.
let trimmed = (runs: array<run>): array<run> => {
  let runs = runs->Array.map(run => run)
  let rec start = () =>
    switch runs[0] {
    | Some(first) =>
      let text = first.text->String.trimStart
      if text == "" {
        runs->Array.shift->ignore
        start()
      } else {
        runs[0] = {...first, text}
      }
    | None => ()
    }
  let rec stop = () =>
    switch runs->Array.at(-1) {
    | Some(last) =>
      let text = last.text->String.trimEnd
      if text == "" {
        runs->Array.pop->ignore
        stop()
      } else {
        runs[runs->Array.length - 1] = {...last, text}
      }
    | None => ()
    }
  start()
  stop()
  runs
}

// Text as the browser lays it out: each run of white space is one space,
// and a space after a space, at the start of a block or after a new line
// goes away.
let add = (state: state, text: string, style: style) => {
  let text = text->String.replaceAll(" ", " ")->String.replaceRegExp(/[ \t\n\r\f]+/g, " ")
  let last = state.runs->Array.at(-1)->Option.mapOr("", run => run.text)
  let text =
    (last == "" || last->String.endsWith(" ") || last->String.endsWith("\n")) &&
      text->String.startsWith(" ")
      ? text->String.slice(~start=1)
      : text
  if text != "" {
    state.runs->Array.push({text, style})
  }
}

let newLine = (state: state, style: style) =>
  switch state.runs->Array.at(-1) {
  | Some(last) =>
    state.runs[state.runs->Array.length - 1] = {...last, text: last.text->String.trimEnd}
    state.runs->Array.push({text: "\n", style})
  | None => ()
  }

let push = (state: state, context: context, form: Doc.form, content: Doc.text) =>
  state.blocks->Array.push({
    id: "h" ++ state.blocks->Array.length->Int.toString,
    form,
    content,
    inCallout: ?(context.quoted ? Some(true) : None),
    depth: ?(context.depth > 0 ? Some(context.depth) : None),
  })

// The runs so far as a block of the context's form. Nothing but spaces
// makes no block.
let flush = (state: state, context: context) => {
  let runs = trimmed(state.runs)
  state.runs = []
  if runs->Array.length > 0 {
    push(state, context, context.form.contents, textOf(runs))
  }
}

let heading = tag =>
  switch tag {
  | "h1" => Some(1)
  | "h2" => Some(2)
  | "h3" => Some(3)
  | "h4" | "h5" | "h6" => Some(4)
  | _ => None
  }

let rec walk = (state: state, context: context, node: node) =>
  switch node {
  | Text(text) => add(state, text, context.style)
  | Element({tag}) if dropped(tag) => ()
  | Element({tag: "br"}) => newLine(state, context.style)
  | Element({tag: "input"} as input) =>
    if input->attribute("type") == Some("checkbox") && trimmed(state.runs) == [] {
      let check = input->attribute("checked") != None ? Doc.Done : Todo
      context.form :=
        switch context.form.contents {
        | Item => Task(check)
        | Numbered(numbered) => Numbered({...numbered, box: Some(check)})
        | form => form
        }
    }
  | Element({tag: "hr"}) =>
    flush(state, context)
    push(state, context, Rule, Edit.plain(""))
  | Element({tag: "pre"} as element) => code(state, context, element)
  | Element(element) if preformatted(element) => code(state, context, element)
  | Element({tag: "ul" | "ol"} as element) => list(state, context, element)
  | Element({tag: "table"} as element) => table(state, context, element)
  | Element({tag: "blockquote", children}) =>
    flush(state, context)
    if !context.quoted {
      push(state, context, Callout({kind: "quote", rest: ""}), Edit.plain(Fields.separator))
    }
    let inner = {...context, quoted: true, form: ref(Doc.Paragraph)}
    children->Array.forEach(child => walk(state, inner, child))
    flush(state, inner)
  | Element({tag, children} as element) =>
    let style = styled(context.style, element)
    switch heading(tag) {
    | Some(level) =>
      flush(state, context)
      let inner = {...context, style, form: ref(Doc.Heading(level))}
      children->Array.forEach(child => walk(state, inner, child))
      flush(state, inner)
    | None if isBlock(node) =>
      flush(state, context)
      let inner = {...context, style}
      children->Array.forEach(child => walk(state, inner, child))
      flush(state, inner)
    | None => children->Array.forEach(child => walk(state, {...context, style}, child))
    }
  }

and code = (state: state, context: context, element: element) => {
  flush(state, context)
  let text = trimLines(raw(Element(element)))
  push(state, context, Code({fence: "```"}), Edit.plain(codeLanguage(element) ++ "\n" ++ text))
}

// Each item of a list is a block of its own, and a list in an item goes
// one step under it.
and list = (state: state, context: context, element: element) => {
  flush(state, context)
  let numbered = element.tag == "ol"
  let first = element->attribute("start")->Option.flatMap(text => Int.fromString(text))->Option.getOr(1)
  let depth = context.form.contents == Paragraph ? context.depth : context.depth + 1
  let count = ref(0)
  element.children->Array.forEach(child =>
    switch child {
    | Element({tag: "li", children} as item) =>
      let form: Doc.form = numbered ? Numbered({number: first + count.contents, box: None}) : Item
      count := count.contents + 1
      let inner = {...context, style: styled(context.style, item), form: ref(form), depth}
      children->Array.forEach(child => walk(state, inner, child))
      flush(state, inner)
    | Element({tag: "ul" | "ol"} as nested) =>
      list(state, {...context, form: ref(Doc.Item), depth}, nested)
    | _ => ()
    }
  )
}

// A table's first row is its header. Every row takes as many cells as the
// longest, and a cell holds no new line.
and table = (state: state, context: context, element: element) => {
  flush(state, context)
  let rec rows = (element: element): array<element> =>
    element.children->Array.flatMap(child =>
      switch child {
      | Element({tag: "tr"} as row) => [row]
      | Element({tag: "thead" | "tbody" | "tfoot"} as group) => rows(group)
      | _ => []
      }
    )
  let cells = rows(element)->Array.map(row =>
    row.children->Array.filterMap(child =>
      switch child {
      | Element({tag: "td" | "th", children} as cell) =>
        let inner = {runs: [], blocks: []}
        let style = styled(context.style, cell)
        children->Array.forEach(child => walk(inner, {...context, style}, child))
        let runs =
          trimmed(inner.runs)->Array.map(run => {...run, text: run.text->String.replaceAll("\n", " ")})
        Some(textOf(runs))
      | _ => None
      }
    )
  )
  let columns = cells->Array.reduce(0, (most, row) => Math.Int.max(most, row->Array.length))
  if columns > 0 {
    cells->Array.forEachWithIndex((row, at) => {
      let padded =
        row->Array.concat(Array.make(~length=columns - row->Array.length, Edit.plain("")))
      let form: Doc.form = at == 0 ? Table({aligns: Array.make(~length=columns, Doc.Natural)}) : Row
      push(state, {...context, depth: 0}, form, Fields.joined(padded))
    })
  }
}

// Whether a copy of the editor made the html: it marks its drawing so.
let rec own = (nodes: array<node>) =>
  nodes->Array.some(node =>
    switch node {
    | Element(element) => element->attribute("data-epure") != None || own(element.children)
    | Text(_) => false
    }
  )

// Whether the blocks say what plain text cannot: a mark or a form.
let rich = (blocks: array<Doc.block>) =>
  blocks->Array.some(block => block.form != Paragraph || block.content.marks->Array.length > 0)

// The blocks the html holds.
let read = (nodes: array<node>): array<Doc.block> => {
  let state = {runs: [], blocks: []}
  let context = {style: plain, form: ref(Doc.Paragraph), depth: 0, quoted: false}
  nodes->Array.forEach(node => walk(state, context, node))
  flush(state, context)
  state.blocks
}
