// Checks in Chrome the lift of ink from the wet paper: see `Tip.lifted`. A lift alone changes no
// color, the smudge moves old ink and gouache, a slow line lifts as a fast one, and undo and
// redo give the same paper. `node check/lift.mjs <folder>` also writes pictures there.
import { createRequire } from 'node:module'
import { mkdirSync } from 'node:fs'
import { createServer } from 'vite'

const { chromium } = createRequire(new URL('../../editor/package.json', import.meta.url))('@playwright/test')
const root = new URL('../', import.meta.url).pathname
const out = process.argv[2]
if (out) mkdirSync(out, { recursive: true })
const server = await createServer({ root, server: { port: 8293, strictPort: true, host: '127.0.0.1', hmr: false, watch: null }, logLevel: 'error' })
await server.listen()
const browser = await chromium.launch({ channel: 'chrome', args: ['--use-angle=metal', '--enable-gpu', '--ignore-gpu-blocklist'] })
let failures = 0
const says = (name, ok, more = '') => { if (!ok) failures++; console.log(ok ? 'ok  ' : 'FAIL', name, more) }
try {
  const page = await (await browser.newContext({ viewport: { width: 700, height: 600 }, deviceScaleFactor: 2 })).newPage()
  const told = new Set()
  const once = (text) => { if (!told.has(text)) { told.add(text); says('no error', false, text) } }
  page.on('pageerror', (error) => once(String(error)))
  page.on('console', (message) => /error|warning/.test(message.type()) && !/performance warning|too many errors/.test(message.text()) && once(message.text()))
  await page.route(/__(trace|tune|samples)/, (route) => route.fulfill({ json: [] }))
  // With `TAKES` at 0, the tip takes nothing: only the lift is left.
  await page.route(/domain\/Tip\.mjs/, async (route) => {
    const response = await route.fetch()
    await route.fulfill({ response, body: (await response.text()).replace('takes: 0.45', 'takes: globalThis.TAKES ?? 0.45') })
  })
  // The ink in the textures: on the paper, and in the tip.
  await page.route(/view\/TipGpu\.mjs/, async (route) => {
    const response = await route.fetch()
    const body = (await response.text()).replace('steps: () => steps,', `steps: () => steps,
    amount: () => keeps(() => { let s = 0; const w = SIDE * cells; const out = new Float32Array(w * w * 4); tiles.forEach((t) => { gl.bindFramebuffer(gl.FRAMEBUFFER, t.frame); gl.readPixels(1, 1, w, w, gl.RGBA, gl.FLOAT, out); for (let i = 0; i < out.length; i += 4) s += out[i + 3] }); return s / cells / cells }),
    sum: () => keeps(() => { let s = 0; const w = SIDE * cells; const out = new Float32Array(w * w * 4); tiles.forEach((t) => { gl.bindFramebuffer(gl.FRAMEBUFFER, t.frame); gl.readPixels(1, 1, w, w, gl.RGBA, gl.FLOAT, out); for (let i = 0; i < out.length; i += 4) s += out[i] }); return s / cells / cells }),
    inTip: () => keeps(() => { if (!tip) return 0; const out = new Float32Array(PLACES * PLACES * 4); gl.bindFramebuffer(gl.FRAMEBUFFER, disc[0].frame); gl.readPixels(0, 0, PLACES, PLACES, gl.RGBA, gl.FLOAT, out); let s = 0; for (let i = 0; i < out.length; i += 4) s += out[i]; return s * (2 * tip.r * stroke.nib.reach / PLACES) ** 2 }),`)
    await route.fulfill({ response, body })
  })
  await page.goto('http://127.0.0.1:8293/chat.html')
  await page.waitForFunction(() => document.querySelector('.scribble__surface canvas'))
  await page.addStyleTag({ content: 'nav.tabs,.chat,.chat-done,.chat-home,.chat-recorder,.tray-theme{display:none!important}' })
  await page.evaluate(async () => {
    const { pad } = await import('/src/playground/ChatPen.mjs')
    const [Tip, Pad, Wet] = await Promise.all(['Tip', 'Pad', 'Wet'].map((name) => import(`/src/domain/${name}.mjs`)))
    const wait = (count = 4) => new Promise((done) => { const next = () => (count-- ? requestAnimationFrame(next) : done()); next() })
    let clock = 0
    const sets = (more) => pad.sets({ ...pad.settings, ...more })
    const brush = async (name, paints = true) => {
      await new Promise((then) => pad.flattens(then)) // the old ink dries
      sets({ tool: 'ink', drop: 'half', brushName: name, brushOn: paints && name !== 'gouache', paper: paints && name === 'gouache' ? 'wet' : 'strokes' })
      await wait()
    }
    const line = async (x0, y0, x1, y1, { n = 40, color, smudge = false } = {}) => {
      sets({ drop: smudge ? 'empty' : 'half', ...(color ? { color } : {}) })
      pad.brush = smudge ? { color: undefined, load: 0 } : undefined
      const at = (k) => ({ id: 1, kind: 'Pen', x: x0 + ((x1 - x0) * k) / n, y: y0 + ((y1 - y0) * k) / n, pressure: 0.2, t: (clock += 8), mouse: false })
      pad.takes({ TAG: 'Down', _0: at(0) })
      for (let k = 1; k <= n; k++) { pad.takes({ TAG: 'Move', _0: at(k) }); if (k % 8 === 0) await wait(1) }
      pad.takes({ TAG: 'Up', _0: at(n) })
      await wait()
      clock += 500
    }
    /** One stroke that goes left and right many times over the same place. */
    const scrubs = async (drop, passes, color = '#111111') => {
      sets({ drop, color })
      pad.brush = drop === 'empty' ? { color: undefined, load: 0 } : undefined
      const at = (s, i) => ({ id: 1, kind: 'Pen', x: 200 + 300 * (i % 2 ? s : 1 - s), y: 260 + 20 * Math.sin(i + s), pressure: 0.2, t: (clock += 8), mouse: false })
      pad.takes({ TAG: 'Down', _0: at(0, 1) })
      for (let i = 1; i <= passes; i++) for (let j = 1; j <= 24; j++) { pad.takes({ TAG: 'Move', _0: at(j / 24, i) }); if (j % 24 === 0) await wait(1) }
      pad.takes({ TAG: 'Up', _0: at(1, passes) })
      await wait()
      clock += 500
    }
    const act = async (name) => {
      const at = { id: 9, kind: 'Pen', x: 0, y: 0 }
      pad.trays({ TAG: 'Down', _0: at, _1: { TAG: 'Tool', _0: name } })
      pad.trays({ TAG: 'Up', _0: at })
      await wait()
    }
    const held = (paper) => {
      const tiles = {}
      for (const [key, tile] of Object.entries(paper.tiles)) { const one = Wet.copy(tile); Wet.cpu(one); one.gpu = undefined; tiles[key] = one }
      return tiles
    }
    /** All the paint with the fresh ink, and the wet paper alone. */
    const shows = () => held(Pad.wholePaper(pad))
    const paperOnly = () => held(pad.paper)
    /** A place in the color that it shows on white. */
    const pixel = (tiles, x, y) => {
      const tile = tiles[`${Math.floor(x / 256)},${Math.floor(y / 256)}`]
      if (!tile) return [255, 255, 255]
      const k = tile.scale
      const i = Math.floor((y % 256) * k) * 256 * k + Math.floor((x % 256) * k)
      const bytes = Wet.screenBytes(tile, i)
      const line = tile.dry ? tile.dry.pixels.slice(4 * i, 4 * i + 4) : [0, 0, 0, 0]
      return [0, 1, 2].map((c) => Math.round(line[c] + ((bytes[c] + 255 - bytes[3]) * (255 - line[3])) / 255))
    }
    const farthest = (a, b) => {
      let most = 0
      for (const key of new Set([...Object.keys(a), ...Object.keys(b)])) for (let y = 0; y < 256; y += 2.5) for (let x = 0; x < 256; x += 2.5) {
        const [column, row] = key.split(',').map(Number)
        if (column < 0 || row < 0) continue
        const [p, q] = [pixel(a, column * 256 + x, row * 256 + y), pixel(b, column * 256 + x, row * 256 + y)]
        most = Math.max(most, ...p.map((one, i) => Math.abs(one - q[i])))
      }
      return most
    }
    // The checks measure the whole force: the values that Anna chose have a check of their own.
    const fresh = async () => { Tip.smudgeForce.contents = 1; Tip.eraserForce.contents = 1; Tip.eraserWide.contents = 1; Tip.lifted.contents = 0.5; pad.clears(); await wait(); pad.view = { x: 0, y: 0, zoom: 1, angle: 0 }; await brush('ink') }
    sets({ gravity: false, pressure: false, finger: true, trayHidden: true, screenWidth: false, brushForm: 0, width: 30, opacity: 1, mix: 'over' })
    window.the = { pad, Tip, sets, brush, line, scrubs, act, shows, paperOnly, pixel, farthest, fresh, wait }
  })
  const shot = (name) => out && page.screenshot({ path: `${out}/${name}.png` })
  const old = (colors, brush = 'ink') => page.evaluate(async ([colors, brush]) => {
    await the.fresh()
    await the.brush(brush)
    for (const [i, color] of colors.entries()) await the.line(60, 100 + 60 * i, 640, 100 + 60 * i, { color })
    await the.brush('ink')
  }, [colors, brush])
  const colors = ['#d02020', '#109040', '#ff9a30', '#f5d020', '#3050c0', '#111111', '#f4d8d8']

  for (const brush of ['ink', 'gouache']) {
    await old(colors, brush)
    await shot(`${brush}-old`)
    const alone = await page.evaluate(async () => {
      const [a, pa] = [the.shows(), the.paperOnly()]
      globalThis.TAKES = 0
      for (let i = 0; i < 4; i++) await the.line(450, 80, 450, 480, { smudge: true })
      globalThis.TAKES = undefined
      return { look: the.farthest(a, the.shows()), paper: the.farthest(pa, the.paperOnly()) }
    })
    await shot(`${brush}-lifted`)
    says(`${brush}: four lifts alone change no color`, alone.look <= 8 && alone.paper > 100, JSON.stringify(alone))
    const moved = await page.evaluate(async () => {
      const before = the.shows()
      const edge = (tiles, y) => the.pixel(tiles, 300, y)
      const reads = []
      for (let i = 0; i < 7; i++) {
        const y = 100 + 60 * i
        await the.line(300, y, 300, y + 29, { smudge: true })
        const now = the.shows()
        reads.push([edge(before, y + 24), edge(now, y + 24), edge(before, y), edge(now, y)])
      }
      return reads
    })
    await shot(`${brush}-smudged`)
    moved.forEach(([was, now], i) => {
      const far = Math.max(...was.map((one, k) => Math.abs(one - now[k])), ...moved[i][2].map((one, k) => Math.abs(one - moved[i][3][k])))
      says(`${brush} ${colors[i]}: the smudge moves old paint`, far > (i === 6 ? 4 : 8), JSON.stringify(moved[i]))
    })
  }

  // Undo and redo.
  await old(['#d02020', '#109040'])
  const undone = await page.evaluate(async () => {
    const [a, pa] = [the.shows(), the.paperOnly()]
    await the.line(200, 80, 200, 220, { smudge: true })
    const [b, pb] = [the.shows(), the.paperOnly()]
    await the.act('Undo')
    const [c, pc] = [the.shows(), the.paperOnly()]
    await the.act('Redo')
    const [d, pd] = [the.shows(), the.paperOnly()]
    // A step that lost its copies of the paper lifts again.
    const last = the.pad.box.kept.past.at(-1)
    await the.act('Undo')
    const again = the.pad.box.kept.future.at(-1)
    const patch = {}
    again.laid._0(the.pad.paper, patch)
    const pe = the.paperOnly()
    return { moved: the.farthest(a, b), lifted: the.farthest(pa, pb), undo: the.farthest(a, c), paperUndo: the.farthest(pa, pc), redo: the.farthest(b, d), paperRedo: the.farthest(pb, pd), again: the.farthest(pb, pe), laid: last.laid?.TAG }
  })
  says('the smudge changes the drawing and the paper', undone.moved > 12 && undone.lifted > 12, JSON.stringify(undone))
  says('undo and redo', undone.undo === 0 && undone.paperUndo === 0 && undone.redo === 0 && undone.paperRedo === 0)
  says('the lift again gives the same paper', undone.again <= 2)

  // Many wide smudges fill the budget of undo. An undo then painted all the lifts again: 3 s on a
  // Mac, and an iPad took the GPU away. No undo runs a step of the brush.
  await old(['#d02020', '#109040', '#3050c0', '#111111', '#f5d020', '#d02020', '#109040'], 'gouache')
  const many = await page.evaluate(async () => {
    the.sets({ width: 60 })
    for (let i = 0; i < 24; i++) await the.line(60, 60 + 10 * i, 640, 500 - 10 * i, { smudge: true, n: 30 })
    const kept = the.pad.box.kept
    const [steps, past] = [kept.tips.steps(), kept.past.length]
    for (let i = 0; i < past; i++) await the.act('Undo')
    return { past, left: kept.past.length, ran: kept.tips.steps() - steps }
  })
  says('an undo paints no lift again', many.ran === 0 && many.left === 0 && many.past >= 6, JSON.stringify(many))

  // How far old ink goes, beside fresh ink: both lines lie under one smudge each.
  await old(['#3050c0'])
  const drag = await page.evaluate(async () => {
    await the.line(60, 300, 640, 300, { color: '#3050c0' })
    const reads = []
    for (const y of [100, 300]) {
      await the.line(300, y, 300, y + 80, { smudge: true })
      const now = the.shows()
      reads.push([0, 20, 40, 60].map((far) => the.pixel(now, 300, y + far)[0]))
    }
    return { old: reads[0], fresh: reads[1] }
  })
  says('old ink goes less far than fresh ink', drag.old[2] > drag.fresh[2] && drag.old[2] < 250, JSON.stringify(drag))
  await shot('old-and-fresh')

  // The smudge is as strong as the opacity of the pen, and it keeps the ink at each one.
  const forces = await page.evaluate(async () => {
    const out = []
    for (const opacity of [0.1, 0.3, 1]) {
      await the.fresh()
      the.sets({ width: 60 })
      await the.line(60, 200, 640, 200, { color: '#111111' })
      const ink = the.pad.box.kept.tips.sum()
      the.sets({ width: 40, opacity })
      await the.line(300, 200, 300, 300, { smudge: true })
      const now = the.shows()
      out.push({ opacity, trail: the.pixel(now, 300, 250)[1], place: the.pixel(now, 300, 200)[1], ink: the.pad.box.kept.tips.sum() / ink })
      the.sets({ opacity: 1 })
    }
    return out
  })
  says('the smudge follows the opacity', forces[0].trail > forces[1].trail && forces[1].trail > forces[2].trail && forces.every((one) => Math.abs(one.ink - 1) < 0.03), JSON.stringify(forces))

  // At the width and the opacity of the brush, with the values of Anna: the eraser takes off less
  // than the brush lays, and the smudge keeps its place dark.
  const match = await page.evaluate(async () => {
    const out = []
    for (const opacity of [0.3, 1]) {
      await the.fresh()
      Object.assign(the.Tip.smudgeForce, { contents: 0.3 }); the.Tip.eraserForce.contents = 0.5; the.Tip.eraserWide.contents = 0.8; the.Tip.lifted.contents = 0.15
      the.sets({ width: 60 })
      for (const y of [200, 240, 280]) await the.line(60, y, 640, y, { color: '#111111ff' })
      the.sets({ width: 30, eraser: 30, opacity, eraserOpacity: opacity })
      await the.line(200, 60, 200, 140, { color: '#111111ff' })
      await the.line(300, 180, 300, 300, { smudge: true })
      the.sets({ tool: 'eraser' })
      await the.line(450, 150, 450, 330)
      the.sets({ tool: 'ink', opacity: 1 })
      const now = the.shows(), at = (x, y) => the.pixel(now, x, y)[1]
      const reads = []; for (let x = 420; x <= 480; x++) if (at(x, 220) > at(400, 220) + 4) reads.push(x)
      out.push({ opacity, brush: at(200, 100), smudge: at(300, 240), eraser: at(450, 220), was: at(400, 220), wide: reads.length })
    }
    return out
  })
  says('the smudge and the eraser match the brush', match.every((one) => one.smudge < 60 && one.eraser > one.was + 5 && one.eraser < 140 && one.wide >= 22 && one.wide <= 27), JSON.stringify(match))

  // Slow and fast, one pass and two.
  const lifts = async (n, passes) => {
    await old(['#d02020'])
    return page.evaluate(async ([n, passes]) => {
      for (let i = 0; i < passes; i++) await the.line(200, 60, 200, 140, { n, smudge: true })
      return the.pixel(the.paperOnly(), 200, 100)
    }, [n, passes])
  }
  const [slow, fast, twice] = [await lifts(160, 1), await lifts(12, 1), await lifts(40, 2)]
  says('a slow pass lifts as a fast one', Math.max(...slow.map((one, i) => Math.abs(one - fast[i]))) <= 4, JSON.stringify({ slow, fast }))
  says('a second pass lifts more', twice[1] > slow[1] + 10 && slow[1] > 50 && twice[1] < 250, JSON.stringify({ twice }))

  // Red ink over old yellow, and what is locked.
  const mixed = await page.evaluate(async () => {
    await the.fresh()
    await the.line(60, 100, 640, 100, { color: '#f5d020' })
    await the.brush('pencil')
    await the.line(60, 200, 640, 200, { color: '#111111' })
    await the.brush('ink')
    const before = the.paperOnly()
    const shown = the.shows()
    await the.line(300, 170, 300, 230, { smudge: true })
    const pencil = the.farthest(shown, the.shows())
    await the.line(200, 70, 200, 130, { color: '#d02020' })
    return { pencil, over: the.pixel(the.shows(), 200, 100), bare: the.pixel(the.shows(), 200, 75), paper: [the.pixel(before, 200, 100), the.pixel(the.paperOnly(), 200, 100)] }
  })
  says('the pencil stays', mixed.pencil <= 1, String(mixed.pencil))
  says('a red line takes old yellow', mixed.paper[1][2] > mixed.paper[0][2] + 10, JSON.stringify(mixed))
  await shot('mixed')

  // No ink goes: a wide fast tip, and short smudges on one place, once turned it to white.
  const ink = await page.evaluate(async () => {
    const tips = () => the.pad.box.kept.tips
    const laid = async () => { await the.fresh(); the.sets({ width: 60 }); for (let y = 60; y < 320; y += 40) await the.line(60, y, 640, y, { color: '#111111' }) }
    await laid()
    the.sets({ width: 100 })
    const before = tips().sum()
    for (let i = 0; i < 6; i++) await the.line(i % 2 ? 640 : 60, 180, i % 2 ? 60 : 640, 200, { n: 24, smudge: true })
    const fast = tips().sum() / before
    await laid()
    for (let i = 0; i < 15; i++) await the.line(300, 180, 315, 180, { n: 8, smudge: true })
    return { fast, short: tips().sum() / before }
  })
  // The tip still holds a part, which this sum does not count.
  says('the smudge keeps the ink', ink.fast > 0.95 && ink.fast < 1.03 && ink.short > 0.97 && ink.short < 1.03, JSON.stringify(ink))
  // The smudge in each mixing mode: black stays black, and the amount of ink is that of "over". The
  // ink that a mode other than "over" lifted once went nowhere, and the place turned white.
  const modes = await page.evaluate(async () => {
    const { modes } = await import('/src/domain/Mix.mjs')
    const out = []
    for (const { name } of modes) for (const drop of ['empty', 'half']) {
      await the.fresh()
      the.Tip.lifted.contents = 0.15
      the.sets({ width: 60, mix: 'over' })
      await the.brush('gouache')
      for (const y of [200, 230, 260, 290, 320]) await the.line(150, y, 550, y, { color: '#111111' })
      await the.brush('ink')
      the.sets({ mix: name })
      await the.scrubs(drop, name === 'flat' ? 60 : 16)
      const now = the.shows()
      out.push({ name, drop, ink: Math.round(the.pad.box.kept.tips.amount() / 1000), colors: [250, 350, 450].map((x) => Math.round(the.pixel(now, x, 260).reduce((a, b) => a + b) / 3)) })
      the.sets({ mix: 'over' })
    }
    return out
  })
  const plainInk = modes.find((one) => one.name === 'over' && one.drop === 'empty').ink
  modes.forEach((one) => {
    if (one.drop === 'empty' && one.name !== 'flat') says(`${one.name}: the smudge keeps the amount of ink`, Math.abs(one.ink / plainInk - 1) < 0.05, JSON.stringify(one))
    // A brush with ink lays its own, in the color of the mode: only the modes that cover stay black.
    if (one.drop === 'empty' ? !['fluorescent', 'film'].includes(one.name) : ['over', 'flat', 'multiply', 'darken'].includes(one.name)) says(`${one.name}, ${one.drop}: black stays black`, Math.max(...one.colors) < 60, JSON.stringify(one))
  })
  // A long smudge ends with no dot: along its trail, no place is darker than the one before it.
  const dots = await page.evaluate(async () => {
    const out = {}
    for (const age of ['fresh', 'old']) for (const [name, far, wide, n] of [['long', 400, 50, 60], ['middle', 180, 50, 60], ['short', 60, 50, 60], ['wide', 130, 80, 20], ['fast', 90, 80, 10]]) {
      await the.fresh()
      the.Tip.lifted.contents = 0.15
      the.sets({ width: 60 })
      await the.line(60, 100, 640, 100, { color: '#111111' })
      await the.line(60, 130, 640, 130, { color: '#111111' })
      if (age === 'old') await the.brush('ink')
      the.sets({ width: wide })
      await the.line(300, 110, 300, 110 + far, { smudge: true, n })
      const now = the.shows()
      let most = 0, before = 0
      for (let y = 175; y < 110 + far + 30; y += 2) { const one = the.pixel(now, 300, y)[1]; if (y > 175) most = Math.max(most, before - one); before = Math.max(before, one) }
      out[`${age} ${name}`] = most
    }
    return out
  })
  says('a smudge ends with no dot', Math.max(...Object.values(dots)) <= 3, JSON.stringify(dots))
  await shot('no-dot')

  // The lift of the pen changes nothing (Anna, 2027-01-02: "Release changes the ink!"): the pen
  // rests before it, and the picture is the same after it, but for the end of the tip.
  const releases = await page.evaluate(async () => {
    const out = {}
    for (const age of ['fresh', 'old']) for (const drop of ['empty', 'half']) {
      await the.fresh()
      the.Tip.lifted.contents = 0.15
      the.sets({ width: 60 })
      for (const y of [100, 140]) await the.line(60, y, 640, y, { color: '#111111ff' })
      if (age === 'old') await the.brush('ink')
      the.sets({ width: 60, drop, color: '#d02020ff' })
      the.pad.brush = drop === 'empty' ? { color: undefined, load: 0 } : undefined
      const at = (y, t) => ({ id: 1, kind: 'Pen', x: 300, y, pressure: 0.2, t, mouse: false })
      let t = performance.now() + 1e6
      the.pad.takes({ TAG: 'Down', _0: at(90, t) })
      for (let i = 1; i <= 40; i++) { the.pad.takes({ TAG: 'Move', _0: at(90 + 4 * i, (t += 8)) }); if (i % 8 === 0) await the.wait(1) }
      await the.wait()
      const reads = () => { const now = the.shows(); return [80, 100, 120, 140, 160, 180, 200].map((y) => the.pixel(now, 300, y)) }
      const a = reads()
      the.pad.takes({ TAG: 'Up', _0: at(250, t + 8) })
      await the.wait()
      const b = reads()
      out[`${age} ${drop}`] = Math.max(...a.flatMap((one, i) => one.map((v, c) => Math.abs(v - b[i][c]))))
    }
    return out
  })
  says('the lift of the pen changes no ink', Math.max(...Object.values(releases)) <= 2, JSON.stringify(releases))
  // On bare paper, the next smudge starts clean.
  const clean = await page.evaluate(async () => {
    await the.fresh()
    the.sets({ width: 60 })
    await the.line(60, 100, 640, 100, { color: '#111111ff' })
    await the.line(300, 100, 300, 130, { smudge: true })
    await the.line(200, 400, 400, 400, { smudge: true })
    return Math.min(...[190, 200, 250, 300].map((x) => the.pixel(the.shows(), x, 400)[1]))
  })
  says('the next smudge starts clean on bare paper', clean === 255, String(clean))

  // The eraser of gouache: one stroke takes its opacity off what shows, in fresh ink, dry ink and both.
  const erased = await page.evaluate(async () => {
    const out = []
    for (const age of ['fresh', 'dry', 'both', 'pencil']) for (const opacity of [0.3, 0.5, 1]) {
      await the.fresh()
      the.sets({ width: 60 })
      if (age === 'pencil') await the.brush('pencil')
      await the.line(60, 200, 640, 200, { color: '#3050c0' })
      if (age === 'dry' || age === 'both') await the.brush('ink')
      if (age === 'both') { await the.line(60, 200, 640, 200, { color: '#d02020' }); }
      const a = the.pixel(the.shows(), 300, 200)
      const pen = the.pad.settings
      if (age !== 'pencil') the.sets({ brushName: 'gouache', brushOn: false, paper: 'wet' })
      the.sets({ tool: 'eraser', eraser: 40, eraserOpacity: opacity })
      const go = async () => { const at = (k) => ({ id: 1, kind: 'Pen', x: 300, y: 120 + 160 * (k < 20 ? k / 20 : 2 - k / 20), pressure: 0.2, t: performance.now(), mouse: false })
        the.pad.takes({ TAG: 'Down', _0: at(0) }); for (let k = 1; k <= 40; k++) { the.pad.takes({ TAG: 'Move', _0: at(k) }); if (k % 8 === 0) await the.wait(1) } the.pad.takes({ TAG: 'Up', _0: at(40) }); await the.wait() }
      await go()
      const b = the.pixel(the.shows(), 300, 200), side = the.pixel(the.shows(), 400, 200)
      await the.act('Undo')
      const c = the.pixel(the.shows(), 300, 200)
      the.sets({ tool: 'ink' })
      const wants = a.map((v) => 255 - (255 - v) * (1 - opacity))
      out.push({ age, opacity, a, b, off: Math.max(...b.map((v, i) => Math.abs(v - wants[i]))), undo: Math.max(...c.map((v, i) => Math.abs(v - a[i]))) })
    }
    return out
  })
  // The eraser of ink is a smudge whose ink never comes back: each pass takes more, in one line too,
  // of the fresh ink and of the dry one, and it lays no ink beside them.
  const inked = await page.evaluate(async () => {
    const out = []
    for (const age of ['fresh', 'dry']) for (const opacity of [0.01, 0.3, 1]) {
      await the.fresh()
      the.Tip.lifted.contents = 0.15
      the.sets({ width: 60 })
      for (const y of [220, 260, 300]) await the.line(150, y, 550, y, { color: '#111111' })
      if (age === 'dry') await the.brush('ink')
      const [whole, paper] = [the.shows(), the.paperOnly()]
      const light = () => the.pixel(the.shows(), 350, 260)[1]
      the.sets({ tool: 'eraser', eraser: 60, eraserOpacity: opacity })
      const reads = [light()]
      for (const passes of [1, 10, 60]) { await the.scrubs('half', passes); reads.push(light()); if (passes < 60) await the.act('Undo') }
      const beside = Math.min(...[590, 610, 640].map((x) => the.pixel(the.shows(), x, 260)[1]))
      await the.act('Undo')
      out.push({ age, opacity, reads, beside, undo: Math.max(the.farthest(whole, the.shows()), the.farthest(paper, the.paperOnly())) })
      the.sets({ tool: 'ink' })
    }
    return out
  })
  inked.forEach(({ age, opacity, reads: [a, b, c, d], beside, undo }) => says(`the eraser of ink at ${opacity * 100}% on ${age} ink`, undo === 0 && beside >= 254 && (opacity < 0.1 ? b - a <= 3 : d >= c && c > a + 5) && (opacity < 1 || d > 235), JSON.stringify({ reads: [a, b, c, d], beside, undo })))
  erased.forEach((one) => says(`the eraser at ${one.opacity * 100}% on ${one.age}`, one.off <= 4 && one.undo === 0, JSON.stringify(one)))

  // The time of a wide line over old paint, and over bare paper.
  const times = await page.evaluate(async () => {
    const gl = document.querySelector('.scribble__surface canvas').getContext('webgl2')
    const px = new Uint8Array(4)
    const timed = async (y, share) => {
      the.Tip.lifted.contents = share
      const all = []
      for (let i = 0; i < 5; i++) {
        const from = performance.now()
        await the.line(100, y, 600, y + 60, { n: 120, smudge: true })
        gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px)
        all.push(performance.now() - from)
      }
      the.Tip.lifted.contents = 0.5
      return Math.round(all.sort((a, b) => a - b)[2])
    }
    await the.fresh()
    the.sets({ width: 100 })
    for (const y of [100, 200, 300, 400]) await the.line(60, y, 640, y, { color: '#3050c0' })
    await the.brush('ink')
    return { lift: await timed(200, 0.5), none: await timed(200, 0) }
  })
  console.log('ms for a line 100 wide, with its frames', JSON.stringify(times))

  // The reads of the GPU fill the count of warnings of Chrome, so the errors are asked for too.
  const wrong = await page.evaluate(() => document.querySelector('.scribble__surface canvas').getContext('webgl2').getError())
  says('no error of WebGL', wrong === 0, String(wrong))

  // On a dark page, for the eye: the lift alone at the left, the smudge at the right.
  const dark = async (name) => shot(`dark-${name}`)
  await page.evaluate(() => { the.sets({ width: 30 }); the.pad.setsDesk('#2a2a2e') })
  await old(colors, 'gouache')
  await dark('old')
  await page.evaluate(async () => {
    globalThis.TAKES = 0
    for (let i = 0; i < 4; i++) await the.line(200, 80, 200, 480, { smudge: true })
    globalThis.TAKES = undefined
    await the.line(350, 80, 350, 480, { smudge: true })
  })
  await dark('lifted')
} catch (error) {
  says('the check ran', false, String(error))
} finally {
  await browser.close()
  await server.close()
}
process.exit(failures ? 1 : 0)
