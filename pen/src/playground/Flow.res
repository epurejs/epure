// The text page: HTML under the real pen. The browser lays the blocks of a
// text, and each block is an item that the ink follows. The canvas of the ink
// is clear, and lies over the HTML.
//
// The pad holds the view, and the HTML takes it as a transform. The page never
// scrolls by itself: a native scroll moves the text before the canvas hears of
// it, and the ink then comes late.

open TiliaReact

module Surface = EpureSurface.Surface
module Tiles = EpureSurface.Tiles

type kind = Heading | Paragraph | Quote

type block = {id: string, kind: kind, phrases: array<string>}

type flow = {
  mutable blocks: array<block>,
  mutable width: float,
  mutable guides: bool,
  /** The last edit, in words, and the block that it changed. */
  mutable edit: string,
  mutable edited: option<string>,
  mutable cost: string,
}

let usual = 620.

let start = [
  (Heading, ["Notes in the margin"]),
  (
    Paragraph,
    [
      "A reader with a pencil is never alone with a book.",
      "The pencil asks, doubts and agrees.",
      "Years later, the margin still tells what the reader saw that day.",
    ],
  ),
  (
    Paragraph,
    [
      "On paper, the text never moves.",
      "A ring around a word stays around that word, because neither can leave.",
      "On a screen, the text lives: a phrase comes, another one goes, and all that is under it takes a new place.",
    ],
  ),
  (Quote, ["I have a truly marvelous proof, which this margin is too narrow to contain."]),
  (Heading, ["Ink that stays"]),
  (
    Paragraph,
    [
      "Write on this paragraph, then change the text.",
      "The ink goes with its block.",
      "A note beside the block goes with it too.",
    ],
  ),
  (
    Paragraph,
    [
      "The difficult place is inside a block.",
      "When a phrase comes before your ring, the words after it move, and the ring does not know.",
    ],
  ),
  (Heading, ["What to try"]),
  (Paragraph, ["Underline a phrase.", "Draw a line between two paragraphs.", "Put a sign beside a title."]),
  (
    Paragraph,
    [
      "Then scroll fast, and look at the edge of a letter that you circled.",
      "If the ink swims on the text, the eye sees it at once.",
    ],
  ),
]->Array.mapWithIndex(((kind, phrases), index) => {id: `b${Int.toString(index + 1)}`, kind, phrases})

let spare = [
  "The rain had stopped before anyone noticed.",
  "Nobody had asked the question in that way.",
  "It was a small change, and it moved everything.",
  "She drew an arrow, then crossed it out.",
  "Look again at the second line.",
  "The answer came three pages later, in another color.",
  "This is where most readers turn back.",
  "A short phrase.",
  "He wrote the date beside it, and the name of the café, and the first words of a song that he would not remember the next morning.",
]

let flow = Tilia.tilia({
  blocks: start,
  width: usual,
  guides: true,
  edit: "",
  edited: None,
  cost: "",
})

let pad = Pad.make(~settings=JSON.Object(Dict.fromArray([("trayHidden", JSON.Boolean(false))])))

// The random edits.

let anyOf = (list: array<'a>) => list->Array.getUnsafe(Math.Int.random(0, list->Array.length))

let minted = ref(start->Array.length)
let mints = () => {
  minted := minted.contents + 1
  `b${Int.toString(minted.contents)}`
}

let inserted = (list: array<'a>, at, one: 'a) => [
  ...list->Array.slice(~start=0, ~end=at),
  one,
  ...list->Array.slice(~start=at),
]

let rephrases = (block: block, phrases) =>
  flow.blocks = flow.blocks->Array.map(one => one.id == block.id ? {...one, phrases} : one)

let tells = (edit, ~id=?) => {
  flow.edit = edit
  flow.edited = id
}

let addsPhrase = () =>
  switch flow.blocks->Array.filter(block => block.kind != Heading) {
  | [] => ()
  | texts => {
      let block = anyOf(texts)
      let at = Math.Int.random(0, block.phrases->Array.length + 1)
      rephrases(block, block.phrases->inserted(at, anyOf(spare)))
      tells(`added a phrase to ${block.id}`, ~id=block.id)
    }
  }

let deletesPhrase = () =>
  switch flow.blocks->Array.filter(block => block.phrases->Array.length > 1) {
  | [] => addsPhrase()
  | texts => {
      let block = anyOf(texts)
      let gone = Math.Int.random(0, block.phrases->Array.length)
      rephrases(block, block.phrases->Array.filterWithIndex((_, index) => index != gone))
      tells(`deleted a phrase of ${block.id}`, ~id=block.id)
    }
  }

let insertsBlock = () => {
  let id = mints()
  let at = Math.Int.random(0, flow.blocks->Array.length + 1)
  let first = anyOf(spare)
  let second = anyOf(spare->Array.filter(phrase => phrase != first))
  flow.blocks = flow.blocks->inserted(at, {id, kind: Paragraph, phrases: [first, second]})
  tells(`inserted ${id}`, ~id)
}

let removesBlock = () =>
  if flow.blocks->Array.length < 3 {
    insertsBlock()
  } else {
    let {id} = anyOf(flow.blocks)
    flow.blocks = flow.blocks->Array.filter(block => block.id != id)
    tells(`removed ${id}`)
  }

let edits = () =>
  Tilia.batch(() => anyOf([addsPhrase, deletesPhrase, insertsBlock, removesBlock])())

let resets = () =>
  Tilia.batch(() => {
    flow.blocks = start
    flow.width = usual
    flow.cost = ""
    tells("")
  })

// The layout of the browser, as items.

/** The text starts beside the tray, with a margin to write in. */
let corner = (340., 40.)

/** The box of each block, from the corner of the text, in pad units. The
 * browser gives them on the screen: the width of the text tells the scale.
 * A hundredth of a unit hides the noise of the division. */
let boxes: Dom.element => array<(string, Surface.rect)> = %raw(`article => {
  const all = article.getBoundingClientRect()
  const scale = all.width / article.offsetWidth || 1
  const round = value => Math.round(value / scale * 100) / 100
  return [...article.children].map(child => {
    const box = child.getBoundingClientRect()
    return [child.id, {x: round(box.left - all.left), y: round(box.top - all.top), width: round(box.width), height: round(box.height)}]
  })
}`)

let items: ref<Surface.layout> = ref([])

let relays = article => {
  let (left, top) = corner
  let next = boxes(article)->Array.map(((id, rect)): Surface.item => {
    id,
    version: 0,
    rect: {...rect, x: rect.x +. left, y: rect.y +. top},
  })
  if next != items.contents {
    let before = items.contents
    items := next
    flow.cost = Croquis.gives(pad, ~before, ~next, ~noun="blocks")
  }
}

/** The blocks. The pad hears of a new layout before the browser paints it, so
 * the text and its ink move in the same frame. */
module Article = {
  @react.component
  let make = leaf(() => {
    let article = React.useRef(Nullable.null)
    React.useLayoutEffectOnEveryRender(() => {
      article.current->Nullable.toOption->Option.forEach(relays)
      None
    })
    let (left, top) = corner
    let px = value => `${Float.toString(value)}px`
    <article
      ref={ReactDOM.Ref.domRef(article)}
      className="flow__text"
      style={{left: px(left), top: px(top), width: px(flow.width)}}
    >
      {flow.blocks
      ->Array.map(({id, kind, phrases}) => {
        let className = flow.edited == Some(id) ? "flow__edited" : ""
        let text = React.string(phrases->Array.join(" "))
        switch kind {
        | Heading => <h2 key=id id className> text </h2>
        | Paragraph => <p key=id id className> text </p>
        | Quote => <blockquote key=id id className> text </blockquote>
        }
      })
      ->React.array}
    </article>
  })
}

// The view.

let setsTransform: (Dom.element, string) => unit = %raw(`(element, value) => { element.style.transform = value }`)

/** The HTML on the view of the pad. The transform is written as the view
 * changes, and the painter draws in the next frame callback: the browser then
 * shows both at once. */
module Plane = {
  @react.component
  let make = () => {
    let plane = React.useRef(Nullable.null)
    React.useLayoutEffect0(() =>
      plane.current
      ->Nullable.toOption
      ->Option.map(element => {
        let places = (view: Gesture.view) => {
          let n = Float.toString
          let {x, y} = Gesture.View.toScreen(view, {x: 0., y: 0.})
          element->setsTransform(
            `translate(${n(x)}px, ${n(y)}px) rotate(${n(Gesture.View.degrees(view))}deg) scale(${n(view.zoom)})`,
          )
        }
        places(pad.view)
        Tilia.watch(() => pad.view, places)
      })
    )
    <div className="flow__plane" ref={ReactDOM.Ref.domRef(plane)}>
      <Article />
    </div>
  }
}

/** A trackpad or a wheel moves the view, and zooms it with a pinch. On the
 * iPad, the fingers do it through the pen. */
let wheels: (Dom.element, (float, float, float, float, bool) => unit) => (unit => unit) = %raw(`(element, hears) => {
  const wheel = event => {
    event.preventDefault()
    const box = element.getBoundingClientRect()
    hears(event.deltaX, event.deltaY, event.clientX - box.left, event.clientY - box.top, event.ctrlKey)
  }
  element.addEventListener("wheel", wheel, {passive: false})
  return () => element.removeEventListener("wheel", wheel)
}`)

let wheeled = (dx, dy, x, y, pinch) => {
  let view = pad.view
  pad.view = if pinch {
    let zoom = Gesture.within(view.zoom *. Math.exp(-.dy /. 100.), ~zooms=Gesture.anyZoom)
    Gesture.View.about(view, ~at={x, y}, ~zoom)
  } else {
    Gesture.View.moved(view, {x: -.dx, y: -.dy})
  }
}

module Panel = {
  @react.component
  let make = leaf(() => {
    let word = (label, act) =>
      <button className="word" onClick={_ => act()}> {React.string(label)} </button>
    <div className="diagram">
      {word("show the diagram", () => Croquis.shows(~text=false))}
      {word("random edit", edits)}
      <span> {React.string(flow.edit)} </span>
      <ScribbleView.Slider
        label="text width" value=flow.width min=240. max=900. step=10. sets={value => flow.width = value}
      />
      {word("reset text", resets)}
      {word("clear ink", () => pad.clears())}
      <label>
        <input type_="checkbox" checked=flow.guides onChange={_ => flow.guides = !flow.guides} />
        {React.string("tiles")}
      </label>
      <Croquis.Links pad />
      <span> {React.string(flow.cost)} </span>
    </div>
  })
}

let guides = () =>
  flow.guides ? Some({Croquis.items: items.contents, tune: Tiles.tuned, stamp: flow.cost}) : None

module Page = {
  @react.component
  let make = () => {
    let page = React.useRef(Nullable.null)
    React.useEffect0(() => page.current->Nullable.toOption->Option.map(element => element->wheels(wheeled)))
    <div className="flow" ref={ReactDOM.Ref.domRef(page)}>
      <Plane />
      <ScribbleView
        pad
        mode=#glaze
        tools={<>
          <Croquis.Guides pad reads=guides />
          <Panel />
        </>}
      />
    </div>
  }
}
