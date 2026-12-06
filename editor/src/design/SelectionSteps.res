open EpureVitest
open Text
open World

// Steps for Selection.feature. The section renders into jsdom. The steps
// play the browser: they move its selection with the original
// `setBaseAndExtent`, and they count the editor's own calls.

// The editor's writes of the DOM selection, counted until the scenario
// ends. `place` is the browser's own, which the count leaves out.
type writes = {
  mutable count: int,
  place: (Browser.selection, Browser.node, int, Browser.node, int) => unit,
}
let countWrites: ((unit => unit) => unit) => writes = %raw(`finished => {
  const proto = Object.getPrototypeOf(document.getSelection())
  const original = proto.setBaseAndExtent
  const writes = {
    count: 0,
    place: (selection, a, ao, f, fo) => original.call(selection, a, ao, f, fo),
  }
  proto.setBaseAndExtent = function (...args) {
    writes.count += 1
    return original.apply(this, args)
  }
  finished(() => { proto.setBaseAndExtent = original })
  return writes
}`)

// The frames the view asks for wait until the scenario says the next one
// comes.
type frames
let holdFrames: ((unit => unit) => unit) => frames = %raw(`finished => {
  const before = [window.requestAnimationFrame, window.cancelAnimationFrame]
  const frames = {queue: new Map(), next: 1}
  window.requestAnimationFrame = callback => {
    const id = frames.next++
    frames.queue.set(id, callback)
    return id
  }
  window.cancelAnimationFrame = id => { frames.queue.delete(id) }
  finished(() => {
    window.requestAnimationFrame = before[0]
    window.cancelAnimationFrame = before[1]
  })
  return frames
}`)
let runFrames: frames => unit = %raw(`frames => {
  const due = [...frames.queue.values()]
  frames.queue.clear()
  due.forEach(callback => callback(performance.now()))
}`)

@new
external pointerEvent: (string, {"bubbles": bool, "pointerType": string}) => Dom.event =
  "PointerEvent"
@val @scope("window") external dispatchOnWindow: Dom.event => unit = "dispatchEvent"
let firstText: Dom.element => Nullable.t<Browser.node> = %raw(`element =>
  document.createTreeWalker(element, NodeFilter.SHOW_TEXT).nextNode()`)
@send external shownText: Browser.selection => string = "toString"

given1("a section", (on, table: array<array<string>>) => {
  let given = ref(sectionOf(table))
  let records: dict<record> = Dict.make()
  let paned: ref<option<paned>> = ref(None)
  let rules = rules(~records, ~paned)
  let storage: Section.storage = {
    sections: [],
    update: _ => (),
    merge: (~base as _, ~local as _, ~remote) => remote,
  }
  let finished = cleanup => on.test.onTestFinished(_ => cleanup())
  let writes = countWrites(finished)
  let frames = holdFrames(finished)
  let reads = ref(0)

  let built: ref<option<(View.state, Dom.element)>> = ref(None)
  let ensure = () =>
    switch built.contents {
    | Some(done) => done
    | None =>
      let state = View.prepare(Storage.write(given.contents, ~id="s"), ~blocks=[{rules: rules}])
      View.load(state, given.contents)
      let container = render(on, <View state storage />)
      finished(Tilia.watch(() => state.live.typed, _ => reads := reads.contents + 1))
      reads := 0
      writes.count = 0
      built := Some((state, container))
      (state, container)
    }
  let doc = () => {
    let (state, _) = ensure()
    View.doc(state)
  }
  let editor = () => {
    let (_, container) = ensure()
    switch container->querySelector("[data-editor]")->Nullable.toOption {
    | Some(editor) => editor
    | None => panic("No section editor is drawn")
    }
  }
  let blockElement = (id: string) =>
    switch editor()->Browser.query(`#block-${id}`)->Nullable.toOption {
    | Some(block) => block
    | None => panic(`No block ${id} is drawn`)
    }
  let ends = () =>
    switch doc().selection {
    | Some({anchor, focus}) => (anchor, focus)
    | None => panic("The model holds no selection")
    }

  // The browser moves its selection and fires `selectionchange`, which
  // jsdom does not.
  let select = ((a, ao), (f, fo)) => {
    let root = editor()
    act(() => {
      writes.place(Browser.selectionIn(root)->Nullable.getUnsafe, a, ao, f, fo)
      dispatchOnDocument(event("selectionchange", {"bubbles": false}))
    })
  }
  // A press focuses the editor, as the browser does.
  let press = (kind: string, id: string) => {
    let block = blockElement(id)
    act(() => {
      block->dispatchEvent(pointerEvent("pointerdown", {"bubbles": true, "pointerType": kind}))
      editor()->Browser.focus
    })
  }

  on.step("its atoms", (table: array<array<string>>) =>
    given := {
        ...given.contents,
        atoms: Storage.readAtoms(atomsOf(table)),
        uses: usesOf(table),
      }
  )
  on.step("the pen goes down in block {string}", (id: string) => press("pen", id))
  on.step("the mouse goes down in block {string}", (id: string) => press("mouse", id))
  on.step("the pen lifts", () =>
    act(() => dispatchOnWindow(pointerEvent("pointerup", {"bubbles": true, "pointerType": "pen"})))
  )
  on.step("the next frame comes", () => act(() => runFrames(frames)))
  on.step("the browser selects {string} in block {string}", (text: string, id: string) => {
    let block = blockElement(id)
    switch Browser.plainText(block)->String.indexOf(text) {
    | -1 => panic(`Block ${id} holds no ${text}`)
    | at => select(Browser.pointAt(block, at), Browser.pointAt(block, at + text->String.length))
    }
  })
  on.step("the browser selects from the start of block {string} into atom {string}", (
    id: string,
    atom: string,
  ) => {
    let block = blockElement(id)
    let inside =
      block
      ->Browser.query(`[data-ref="${atom}"]`)
      ->Nullable.toOption
      ->Option.flatMap(drawn => firstText(drawn)->Nullable.toOption)
    switch inside {
    | Some(text) => select(Browser.pointAt(block, 0), (text, 1))
    | None => panic(`Atom ${atom} draws no text in block ${id}`)
    }
  })
  on.step("the person types {string} at the end of block {string}", (text: string, id: string) => {
    let root = editor()
    let block = blockElement(id)
    let shown = Browser.plainText(root)
    let end = Browser.offsetOf(root, block, block->Browser.children->Browser.listed->Array.length)
    let written =
      shown->String.slice(~start=0, ~end) ++ text ++ caret ++ shown->String.slice(~start=end)
    typeInto(root, written, ~place=writes.place)
  })

  on.step("the editor wrote no selection to the browser", () => expect(writes.count).toBe(0))
  on.step("the editor wrote the selection to the browser {number} time", (count: int) =>
    expect(writes.count).toBe(count)
  )
  on.step("the editor read the selection {number} time", (count: int) =>
    expect(reads.contents).toBe(count)
  )
  on.step("the browser selection holds {string}", (text: string) =>
    expect(Browser.selectionIn(editor())->Nullable.getUnsafe->shownText).toBe(text)
  )
  on.step("the browser caret is at the end of block {string}", (id: string) =>
    caretAtEnd(editor(), id)
  )
  on.step("the selection is empty in the model", () =>
    expect(doc().selection->Option.mapOr(true, ({anchor, focus}) => anchor == focus)).toBe(true)
  )
  on.step("the selection holds {string}", (text: string) => {
    let (anchor, focus) = ends()
    let held = switch Doc.block(doc(), focus.block) {
    | Some(block) if anchor.block == focus.block =>
      block.content.text->String.slice(
        ~start=Math.Int.min(anchor.offset, focus.offset),
        ~end=Math.Int.max(anchor.offset, focus.offset),
      )
    | _ => panic("The selection runs across blocks")
    }
    expect(held).toBe(text)
  })
  on.step("the selection runs from the start of block {string} to after atom {string}", (
    id: string,
    atom: string,
  ) => {
    let after =
      Doc.block(doc(), id)
      ->Option.flatMap(block => block.content.marks->Array.find(mark => mark.kind == Ref(atom)))
      ->Option.map(mark => {Doc.block: id, offset: mark.stop})
    expect(Some(ends())).toEqual(after->Option.map(point => ({Doc.block: id, offset: 0}, point)))
  })
})
