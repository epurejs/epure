import assert from "node:assert/strict"
import {existsSync, readFileSync} from "node:fs"
import test from "node:test"

const dist = new URL("../dist/", import.meta.url)
const page = name => readFileSync(new URL(name, dist), "utf8")

const guide = ["start.html", "markdown.html", "api.html", "demo.html", "try-editor.html", "pen-demo/play.html"]
const design = [
  "method.html",
  "operations.html",
  "editor.html",
  "image.html",
  "pen.html",
  "lab.html",
  "written.html",
  "decisions.html",
]

// The links of the list that follows a contents label, in their order.
function group(html, label) {
  const found = html.match(
    new RegExp(`<p class="contents__label">${label}</p>\\s*<ol class="contents__pages">([\\s\\S]*?)</ol>\\s*(?:<p|<footer)`),
  )
  assert.ok(found, `no ${label} group in the contents`)
  return [...found[1].matchAll(/<li><a href="\.\/([^"#]+)"/g)].map(([, href]) => href)
}

// The pages and files a page points to. The site writes each of its own
// links with "./" or "../"; the links of a document drawn on a card are the
// fixture's, such as "/compactness".
function links(html) {
  return [...html.matchAll(/(?:href|src)="(\.\.?\/[^"]*)"/g)]
    .map(([, link]) => link.replace(/[?#].*$/, ""))
}

test("every page is built with the shell", () => {
  for (const name of ["index.html", "operations.html", "editor.html", "start.html", "decisions.html"]) {
    const html = page(name)
    assert.match(html, /<aside class="contents"/)
    assert.match(html, /<article class="prose"/)
  }
})

test("the home links both try pages", () => {
  const html = page("index.html")
  assert.match(html, /<a class="door" href="\.\/try-editor\.html">/)
  assert.match(html, /<a class="door" href="\.\/pen-demo\/play\.html">/)
  assert.doesNotMatch(html, /pen-demo\/index\.html/)
})

// A screenshot is taken at two pixels for each CSS pixel, so the page shows
// it at half its width in pixels.
test("the home shows a gallery of screenshots with a caption each", () => {
  const html = page("index.html")
  const shots = [...html.matchAll(/<figure class="shot"><img src="\.\/screens\/([a-z-]+\.png)" width="(\d+)"[^>]*><figcaption>[^<]+/g)]
  assert.ok(shots.length >= 6, `only ${shots.length} screenshots`)
  for (const [, name, width] of shots) {
    const png = new URL(`screens/${name}`, dist)
    assert.ok(existsSync(png), `no screens/${name}`)
    assert.equal(Number(width) * 2, readFileSync(png).readUInt32BE(16), `the width of screens/${name}`)
  }
})

test("the contents keep the guide and the design apart", () => {
  for (const name of ["index.html", "operations.html", "api.html"]) {
    const html = page(name)
    assert.deepEqual(group(html, "Guide"), guide)
    assert.deepEqual(group(html, "Design"), design)
  }
})

test("the home links both groups", () => {
  const html = page("index.html")
  assert.deepEqual(group(html, "Guide"), guide)
  assert.deepEqual(group(html, "Design"), design)
})

test("the try page holds the editor and a bar to open, save, load the sample and clear", () => {
  const html = page("try-editor.html")
  assert.doesNotMatch(html, /<aside class="contents"/)
  assert.match(html, /id="try-editor"/)
  assert.match(html, /<button[^>]* id="try-open"[^>]*>open<\/button>/)
  assert.match(html, /<button[^>]* id="try-save"[^>]*>save<\/button>/)
  assert.match(html, /<button[^>]* id="try-sample"[^>]*>sample<\/button>/)
  assert.match(html, /<button[^>]* id="try-clear"[^>]*>clear<\/button>/)
  assert.match(html, /<span[^>]* id="try-confirm"[^>]*>clear\? <button[^>]*>yes<\/button> <button[^>]*>no<\/button><\/span>/)
  assert.match(html, /<script type="module" src="\.\/try\.js"><\/script>/)
  assert.ok(existsSync(new URL("try.js", dist)))
})

test("the pen's play page is built", () => {
  assert.match(page("pen-demo/play.html"), /<div id="root"><\/div>/)
})

test("every link from the home reaches a built file", () => {
  const seen = new Set()
  const queue = ["index.html"]
  while (queue.length) {
    const name = queue.shift()
    if (seen.has(name)) continue
    seen.add(name)
    for (const link of links(page(name))) {
      const target = new URL(link, new URL(name, dist))
      assert.ok(existsSync(target), `${name} links ${link}, which is not built`)
      assert.notEqual(link, "./pen-demo/index.html", `${name} links the pen's dev pad`)
      const path = target.pathname.slice(dist.pathname.length)
      if (path.endsWith(".html")) queue.push(path)
    }
  }
  for (const name of [...guide, ...design]) assert.ok(seen.has(name), `${name} is not reached from the home`)
})

test("the operations page draws a card for the join fixture", () => {
  const html = page("operations.html")
  assert.match(html, /<figure class="op" id="/)
  assert.match(html, /<ol class="contents__sections">/)
  assert.match(html, /<span class="tree__caret"><\/span>/)
  assert.match(html, /Join/)
})

test("the operations page draws a file beside its blocks", () => {
  const html = page("operations.html")
  assert.match(html, /<p class="op__label">File<\/p><div class="op__file">/)
  assert.match(html, /<p class="op__label">Editor blocks<\/p>/)
  assert.match(html, /op__line--changed/)
})

test("the operations page draws a frontmatter beside its value", () => {
  const html = page("operations.html")
  assert.match(html, /<p class="op__label">Value<\/p><div class="op__value">/)
  assert.match(html, /<kbd class="op__act-name">encoder<\/kbd><span class="op__argument-text">lines<\/span>/)
  assert.match(html, /<p class="op__same">No value<\/p>/)
})

test("the decisions page keeps the double braces of its entries as text", () => {
  const html = page("decisions.html")
  assert.match(html, /<code>\{\{id\}\}<\/code>/)
})

test("the editor page draws its schemas and flows", () => {
  const html = page("editor.html")
  assert.match(html, /<figure class="schema">/)
  assert.match(html, /<span class="schema__class">Section<\/span>/)
  assert.match(html, /<span class="schema__embed">/)
  assert.match(html, /<figure class="flow">/)
  assert.match(html, /<ol class="contents__sections">/)
})

test("the demo page is built with the shell and loads the demo", () => {
  const html = page("demo.html")
  assert.match(html, /<aside class="contents"/)
  assert.match(html, /<article class="prose"/)
  assert.match(html, /id="demo-editor"/)
  assert.match(html, /<script type="module" src="\.\/demo\.js"><\/script>/)
  assert.ok(existsSync(new URL("demo.js", dist)))
})
