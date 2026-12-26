// The form of a block, read off the front of its markdown line and written
// back there: hashes for a heading, a dash for an item, a dash and a box
// for a task, a number and a dot for a numbered item, two colons for a
// display, three colons and a kind for a callout's start, a fence around a
// code block, three dashes alone for a rule, a label between `[^` and `]`
// and a colon for a footnote's definition, nothing for prose. A line that
// must start with a literal prefix escapes it.

let prefix = /^(#{1,4}) |^- |^:: /

// The number of a numbered item, as CommonMark reads it: up to nine digits.
let number = /^(\d{1,9})\. /

// A paragraph that starts with a number and a dot would read as a list.
let numberLike = /^\d{1,9}\.(?:\s|$)/

// The spaces before the marker of a nested item.
let nested = /^ +(?=- |\d{1,9}\. )/

// What stands before the dash or the dot of a paragraph that would read as
// a nested item.
let nestedLike = /^ +(?:(?=- )|\d{1,9}(?=\. ))/

// What a nested item takes before its marker for each step.
let step = "  "

// The number of spaces before the marker of a nested item, and the line
// after them. Any other line keeps its spaces.
let indented = (line: string) =>
  switch nested->RegExp.exec(line) {
  | Some(found) =>
    let spaces = found->RegExp.Result.fullMatch->String.length
    (spaces, line->String.slice(~start=spaces))
  | None => (0, line)
  }

// The box of a task, after its dash: `[ ]`, `[/]`, `[x]` or `[-]`, then a
// space or the end of the line, as GitHub reads it.
let box = /^\[([ xX\/-])\](?: |$)/

// The state a character of a box stands for.
let check = (char: string): Doc.check =>
  switch char {
  | "x" | "X" => Done
  | "/" => Doing
  | "-" => Cancelled
  | _ => Todo
  }

// The characters between the brackets of a state.
let mark = (check: Doc.check) =>
  switch check {
  | Todo => " "
  | Doing => "/"
  | Done => "x"
  | Cancelled => "-"
  }

// The row of a rule.
let rule = "---"

// The prefix of a footnote's definition, as GitHub reads it: the label
// holds no space and no `]`.
let footnote = /^\[\^([^\]\s]+)\]: /

// The definition of a footnote at the start of `line`, and the text after
// its prefix.
let footnoted = (line: string): option<(Doc.form, string)> =>
  footnote
  ->RegExp.exec(line)
  ->Option.flatMap(found =>
    found
    ->RegExp.Result.matches
    ->Array.getUnsafe(0)
    ->Option.map(label => (
      Doc.Footnote(label),
      line->String.slice(~start=found->RegExp.Result.fullMatch->String.length),
    ))
  )

// The box of a task at the start of `rest`, its state, and the text after it.
let boxed = (rest: string) =>
  box
  ->RegExp.exec(rest)
  ->Option.map(found => (
    found->RegExp.Result.matches->Array.getUnsafe(0)->Option.mapOr(Doc.Todo, check),
    rest->String.slice(~start=found->RegExp.Result.fullMatch->String.length),
  ))

let numbered = (line: string): option<(Doc.form, string)> =>
  number
  ->RegExp.exec(line)
  ->Option.flatMap(found =>
    found
    ->RegExp.Result.matches
    ->Array.getUnsafe(0)
    ->Option.flatMap(Int.fromString(_))
    ->Option.map(number => {
      let rest = line->String.slice(~start=found->RegExp.Result.fullMatch->String.length)
      switch boxed(rest) {
      | Some((done, text)) => (Doc.Numbered({number, box: Some(done)}), text)
      | None => (Numbered({number, box: None}), rest)
      }
    })
  )

let read = (line: string): (Doc.form, string) =>
  switch Callout.read(line)
  ->Option.orElse(Code.read(line))
  ->Option.orElse(Table.read(line))
  ->Option.orElse(numbered(line))
  ->Option.orElse(footnoted(line)) {
  | Some(read) => read
  | None =>
    switch prefix->RegExp.exec(line) {
    | Some(found) =>
      let whole = found->RegExp.Result.fullMatch
      let rest = line->String.slice(~start=whole->String.length)
      switch found->RegExp.Result.matches->Array.getUnsafe(0) {
      | Some(hashes) => (Heading(hashes->String.length), rest)
      | None if whole == ":: " => (Display, rest)
      | None =>
        switch boxed(rest) {
        | Some((done, text)) => (Task(done), text)
        | None => (Item, rest)
        }
      }
    | None if line == rule => (Rule, "")
    | None => (Paragraph, line)
    }
  }

let lead = (form: Doc.form) =>
  switch form {
  | Paragraph => ""
  | Heading(level) => "#"->String.repeat(level) ++ " "
  | Item => "- "
  | Task(check) => "- [" ++ mark(check) ++ "] "
  | Numbered({number, box}) =>
    Int.toString(number) ++
    switch box {
    | Some(check) => ". [" ++ mark(check) ++ "] "
    | None => ". "
    }
  | Display => ":: "
  | Callout(_) => "::: "
  | Code({fence}) => fence
  | Table(_) | Row => ""
  | Rule => rule
  | Footnote(label) => "[^" ++ label ++ "]: "
  }

// The line for a block: its prefix, then its text, with a backslash before
// a start that would otherwise read as a prefix. `#hashtag` and `-x` need
// none, since a prefix ends with a space. Three colons at the start are
// escaped whatever follows them, and so are three backticks or three
// tildes. A callout's start writes its own line, and a code block its
// fence. A paragraph that starts with a bar is no row of a table, a
// paragraph that starts with three dashes is no rule, a paragraph that
// starts with a footnote's prefix is no definition, and an item that starts
// with a box is no task. A paragraph that starts with a number and a
// dot is no numbered item: CommonMark escapes its dot, `1\. `, and the
// notation puts its backslash first, `\1. `, as for any other prefix. A
// paragraph that starts with spaces and a marker is no nested item: the
// backslash stands before its dash or its dot.
let write = (form: Doc.form, text: string, ~notation=false) => {
  let unboxed = switch form {
  | Item | Numbered({box: None}) => true
  | _ => false
  }
  switch form {
  | Callout(callout) => Callout.writeText(callout, text)
  | Code(code) => Code.write(code, text)
  | Paragraph if !notation && numberLike->RegExp.test(text) =>
    let dot = text->String.indexOf(".")
    text->String.slice(~start=0, ~end=dot) ++ "\\" ++ text->String.slice(~start=dot)
  | Paragraph if nestedLike->RegExp.test(text) =>
    let at = nestedLike->RegExp.exec(text)->Option.mapOr(0, found =>
      found->RegExp.Result.fullMatch->String.length
    )
    text->String.slice(~start=0, ~end=at) ++ "\\" ++ text->String.slice(~start=at)
  | _ =>
    let literal =
      prefix->RegExp.test(text) ||
      text->String.startsWith(":::") ||
      Code.opens(text) != None ||
      form == Paragraph &&
        (text->String.startsWith("|") ||
        text->String.startsWith(rule) ||
        footnote->RegExp.test(text) ||
        numberLike->RegExp.test(text)) ||
      (unboxed && box->RegExp.test(text))
    lead(form) ++ (literal ? "\\" : "") ++ text
  }
}
