// The check of the brushes: it draws on the chat page in Chrome with each
// brush, keeps a picture of each scene, and measures undo and a pan.
//
//   node check/check.mjs <folder>             draws the scenes into the folder
//   node check/check.mjs <folder> <reference> also compares them
//   ONLY=pencil,ink-cross draws only these scenes; SPEED=no measures no time
//
// A pixel that differs by more than 2 of 255 is counted. It needs a real GPU,
// so it is not a part of `pnpm test`.

import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { join } from 'node:path'
import { createServer } from 'vite'

const { chromium } = createRequire(join(import.meta.dirname, '../../editor/package.json'))('@playwright/test')
const [out, reference] = process.argv.slice(2)
const only = process.env.ONLY?.split(',')
mkdirSync(out, { recursive: true })

const server = await createServer({
  // ROOT is another copy of `pen/`, to draw the reference of an older
  // version, from the time of the chat page: an older one has its own check.
  root: process.env.ROOT ?? join(import.meta.dirname, '..'),
  server: { port: Number(process.env.PORT ?? 8197), strictPort: true, hmr: false, watch: null },
  logLevel: 'error',
})
await server.listen()
const browser = await chromium.launch({ channel: 'chrome', headless: true, args: ['--use-angle=metal', '--enable-gpu', '--ignore-gpu-blocklist'] })
// The traces of a device do not go to the log of the server: see the route.
const errors = []
const pageOf = async () => {
  // A context for each page: the settings of one do not reach another.
  const context = await browser.newContext({ viewport: { width: 420, height: 800 }, deviceScaleFactor: 3 })
  await context.route(/__(trace|tune)/, (route) => route.fulfill({ body: '' }))
  // WETGPU is the built engine of another version, to draw a reference with it.
  if (process.env.WETGPU) await context.route(/WetGpu\.mjs/, async (route) => {
    const served = await (await route.fetch()).text()
    const imports = served.match(/^import .*$/gm).join('\n')
    const own = readFileSync(process.env.WETGPU, 'utf8').replace(/^import .*$/gm, '')
    await route.fulfill({ contentType: 'text/javascript', body: `${imports}\n${own}` })
  })
  const page = await context.newPage()
  // The buttons change at once: a picture never takes them halfway. Those of
  // the page do not show: the paper under them does.
  await page.addInitScript(() => addEventListener('DOMContentLoaded', () => {
    const style = document.createElement('style')
    style.textContent = '*, *::before, *::after { transition: none !important; animation: none !important } nav.tabs, .chat, .chat-done, .chat-home, .chat-recorder { visibility: hidden }'
    document.head.append(style)
  }))
  page.on('pageerror', (error) => errors.push(String(error)))
  page.on('console', (message) => message.type() === 'error' && errors.push(message.text()))
  return page
}

const opens = async (page, brush, view = { x: 0, y: 0, zoom: 1 }) => {
  await page.goto(`http://127.0.0.1:${process.env.PORT ?? 8197}/chat.html`)
  await page.evaluate(() => localStorage.clear())
  await page.reload()
  await page.waitForFunction(() => document.querySelector('.scribble__surface canvas'), null, { timeout: 8000 })
  await page.evaluate(async ({ brush, view }) => {
    const { pad } = await import('/src/playground/ChatPen.mjs')
    const frame = () => new Promise((resolve) => requestAnimationFrame(() => resolve()))
    const frames = async (n = 3) => { for (let i = 0; i < n; i++) await frame() }
    let clock = 0
    window.the = {
      pad, frame, frames,
      brush: (name) => the.takes(name, true),
      vector: () => the.takes(the.name, false),
      // As the paint button of the tray: the paint of the brush in hand soaks first.
      takes: async (name, paints) => {
        the.name = name
        await new Promise((then) => pad.flattens(then))
        pad.sets({ ...pad.settings, brushName: name, brushOn: paints && name !== 'gouache', paper: paints && name === 'gouache' ? 'wet' : 'strokes' })
        await frames(4)
      },
      undoes: (tool = 'Undo') => {
        const at = { id: 9, kind: 'Pen', x: 0, y: 0 }
        pad.trays({ TAG: 'Down', _0: at, _1: { TAG: 'Tool', _0: tool } })
        pad.trays({ TAG: 'Up', _0: at })
      },
      sets: (more) => pad.sets({ ...pad.settings, ...more }),
      /** One line of the pen, `each` points for each frame of the screen. */
      line: async (points, { each = 8, p = 0.2 } = {}) => {
        const at = (kind, [x, y, own, turn]) => {
          clock += 8
          const { view } = pad
          pad.takes({ TAG: kind, _0: { id: 1, kind: 'Pen', x: (x - view.x) * view.zoom, y: (y - view.y) * view.zoom, turn, pressure: own ?? p, t: clock, mouse: false } })
        }
        at('Down', points[0])
        for (let i = 1; i < points.length; i++) { at('Move', points[i]); if (each && i % each === 0) await frame() }
        at('Up', points.at(-1))
        if (each) await frame()
        clock += 400
      },
      wave: (x0, y0, x1, y1, n = 60, high = 25) => Array.from({ length: n }, (_, i) => {
        const k = i / (n - 1)
        return [x0 + (x1 - x0) * k, y0 + (y1 - y0) * k + Math.sin(k * 9) * high, 0.1 + 0.25 * Math.sin(k * Math.PI)]
      }),
    }
    await frames(5)
    the.sets({ gravity: false, pressure: true, width: 22, trayHidden: true, brushForm: 0 })
    pad.trayHidden = true
    pad.boardShut = true
    await the.brush(brush)
    pad.view = view
    await frames(3)
  }, { brush, view })
}

const RED = '#d6453dff', YELLOW = '#e0a21bff', BLUE = '#2f6fd0ff', GREEN = '#3c9d4eff'
const cross = async (page) => page.evaluate(async ([RED, YELLOW, BLUE]) => {
  const { sets, line, wave, pad } = the
  sets({ color: RED }); pad.brush = undefined
  await line(wave(30, 120, 380, 160))
  sets({ color: YELLOW }); pad.brush = undefined
  await line(wave(60, 60, 330, 420))
  sets({ color: BLUE, width: 40 }); pad.brush = undefined
  // Over the edges of the tiles, at 256 units.
  await line(wave(256, 40, 256, 480, 60, 60))
  sets({ width: 6 })
  await line(wave(40, 256, 390, 256, 60, 6))
  await line([[120, 330, 0.2]])
}, [RED, YELLOW, BLUE])

const brushes = ['gouache', 'ink', 'pencil']
const scenes = {}
// A phone: 3 lanes, a wide smudge with few points, down two colors and out of them.
scenes['gouache-fast'] = async (page) => {
  await opens(page, 'gouache')
  await page.evaluate(async ([RED, BLUE]) => {
    const { sets, line, pad } = the
    sets({ width: 70, pressure: false, drop: 'full' })
    for (const [color, x] of [[RED, 150], [BLUE, 215]]) {
      sets({ color }); pad.brush = undefined
      await line([[x, 60], [x, 200], [x, 330]], { each: 1 })
    }
    sets({ drop: 'empty', width: 90 }); pad.brush = { color: undefined, load: 0 }
    await line([[170, 90], [200, 330], [190, 520], [120, 300], [260, 200], [190, 560]], { each: 2 })
  }, [RED, BLUE])
}
// The largest zoom: two colors that a smudge mixed. Each cell is one flat square.
scenes['gouache-near'] = async (page) => {
  await opens(page, 'gouache')
  await page.evaluate(async ([RED, BLUE]) => {
    const { sets, line, pad } = the
    sets({ width: 5, pressure: false, drop: 'full', color: BLUE }); pad.brush = undefined
    await line([[103, 104], [106, 107], [104, 110], [108, 112], [109, 117]], { each: 1 })
    sets({ width: 4, color: RED }); pad.brush = undefined
    await line([[106, 113], [107, 117], [104, 120]], { each: 1 })
    sets({ drop: 'empty', width: 5 }); pad.brush = { color: undefined, load: 0 }
    await line([[103, 103], [107, 112], [104, 121], [111, 118]], { each: 1 })
    pad.view = { x: 100, y: 101, zoom: 32 }
  }, [RED, BLUE])
}
for (const brush of brushes) {
  scenes[`${brush}-cross`] = async (page) => { await opens(page, brush); await cross(page) }
  scenes[`${brush}-half`] = async (page) => {
    await opens(page, brush)
    await page.evaluate(() => the.sets({ opacity: 0.5 }))
    await cross(page)
  }
  scenes[`${brush}-panned`] = async (page) => { await opens(page, brush, { x: -300, y: -200, zoom: 1 }); await page.evaluate(() => { the.pad.view = { x: 0, y: 0, zoom: 1 } }); await cross(page) }
  scenes[`${brush}-undone`] = async (page) => {
    await opens(page, brush)
    await cross(page)
    await page.evaluate(async () => { for (const _ of 'ab') { the.undoes(); await the.frames(2) } })
  }
  scenes[`${brush}-vector`] = async (page) => {
    await opens(page, brush)
    await cross(page)
    await page.evaluate(async () => {
      await the.vector()
      the.sets({ color: '#111111ff', width: 8 })
      await the.line(the.wave(30, 200, 380, 300))
    })
  }
}
for (const mode of ['multiply', 'lighten', 'difference', 'pigment', 'grain'])
  for (const brush of ['ink', 'pencil'])
    scenes[`${brush}-${mode}`] = async (page) => {
      await opens(page, brush)
      await page.evaluate(async ([RED, BLUE]) => {
        const { sets, line, wave, pad } = the
        sets({ color: RED, width: 50 }); pad.brush = undefined
        await line(wave(30, 200, 380, 240))
        sets({ color: BLUE, width: 34 }); pad.brush = undefined
      }, [RED, BLUE])
      await page.evaluate(async (mode) => {
        const { sets, line, wave } = the
        sets({ mix: mode })
        await line(wave(60, 90, 340, 430))
      }, mode)
    }
for (const from of brushes) for (const to of brushes) if (from !== to)
  scenes[`${from}-then-${to}`] = async (page) => {
    await opens(page, from)
    await cross(page)
    await page.evaluate(async ([to, GREEN]) => {
      await the.brush(to)
      the.sets({ color: GREEN, width: 30 }); the.pad.brush = undefined
      await the.line(the.wave(30, 380, 390, 90))
    }, [to, GREEN])
  }

/** Undo gives the picture of before, and redo the picture of after, pixel for
 * pixel. The same for the next line: it starts with the same brush. */
const returns = async (page, brush) => {
  await opens(page, brush)
  const shoots = async () => { await page.evaluate(() => the.frames(3)); return page.locator('.scribble__surface').first().screenshot() }
  await page.evaluate(async (RED) => { the.sets({ color: RED, width: 30 }); await the.line(the.wave(30, 200, 380, 240)) }, RED)
  const before = await shoots()
  const line = (YELLOW) => { the.sets({ color: YELLOW }); return the.line(the.wave(60, 90, 340, 430)) }
  await page.evaluate(line, YELLOW)
  const after = await shoots()
  const said = []
  const tells = async (name, a, b) => { const { over, most, box, picture } = await compares(page, a, b); if (most > 0) { writeFileSync(join(out, `${brush}-${name}.diff.png`), Buffer.from(picture, 'base64')); bad++; said.push(`${name}: ${over} px, most ${most}, in ${box}`) } }
  await page.evaluate(() => the.undoes())
  // The color of the pen shows in the tray: it stays yellow.
  await page.evaluate((RED) => the.sets({ color: RED }), RED)
  await tells('undo', before, await shoots())
  await page.evaluate((YELLOW) => { the.sets({ color: YELLOW }); the.undoes('Redo') }, YELLOW)
  await tells('redo', after, await shoots())
  await page.evaluate(() => the.undoes())
  await page.evaluate(line, YELLOW)
  await tells('again', after, await shoots())
  console.log(`${said.length ? 'DIFF' : 'same'}  ${brush} undo, redo and the same line again  ${said.join('; ')}`)
}

// Scenes with no old picture: a person looks at them.
for (const brush of ['ink', 'pencil']) {
  scenes[`${brush}-zoomed`] = async (page) => {
    await opens(page, brush)
    await cross(page)
    // The corner of four tiles, at (256, 256).
    await page.evaluate(() => { the.pad.view = { x: 186, y: 180, zoom: 3 } })
  }
  scenes[`${brush}-far`] = async (page) => {
    await opens(page, brush)
    await cross(page)
    await page.evaluate(() => { the.pad.view = { x: -200, y: -100, zoom: 0.5 } })
  }
  scenes[`${brush}-erased`] = async (page) => {
    await opens(page, brush)
    await cross(page)
    await page.evaluate(async () => {
      the.sets({ tool: 'eraser', eraser: 30 })
      await the.line(the.wave(40, 420, 390, 100))
      the.sets({ tool: 'ink' })
    })
  }
  // A flat tip that the pen turns by a whole turn along the line.
  scenes[`${brush}-turned`] = async (page) => {
    await opens(page, brush)
    await page.evaluate(async (RED) => {
      the.sets({ color: RED, width: 60, brushForm: 1, pressure: false })
      for (const [y, brushAngle] of [[110, 0], [260, 45], [410, 90]]) {
        the.sets({ brushAngle }); the.pad.brush = undefined
        await the.line(Array.from({ length: 90 }, (_, i) => [50 + 3.5 * i, y, 0.2, (i / 89) * 2 * Math.PI]))
      }
    }, '#d6453dff')
  }
  // A round tip, a slightly irregular one, and flat ones, along two ways.
  scenes[`${brush}-shapes`] = async (page) => {
    await opens(page, brush)
    await page.evaluate(async (RED) => {
      const shapes = [[0, 0], [0.15, 0], [0.3, 0], [0.65, 45], [1, 0]]
      for (const [i, [brushForm, brushAngle]] of shapes.entries()) {
        the.sets({ color: RED, width: 44, brushForm, brushAngle }); the.pad.brush = undefined
        await the.line(the.wave(45 + 80 * i, 60, 45 + 80 * i, 300, 60, 20))
        the.sets({ width: 6 }); the.pad.brush = undefined
        await the.line(the.wave(45 + 80 * i, 350, 45 + 80 * i, 520, 60, 25))
      }
    }, '#d6453dff')
  }
  scenes[`${brush}-wide`] = async (page) => {
    await opens(page, brush)
    await page.evaluate(async (RED) => {
      the.sets({ color: RED, width: 160 }); the.pad.brush = undefined
      await the.line(the.wave(100, 150, 300, 400))
    }, '#d6453dff')
  }
  // Undo past a change of brush, then a line of the other brush.
  scenes[`${brush}-returned`] = async (page) => {
    await opens(page, brush)
    await cross(page)
    await page.evaluate(async ([to, GREEN]) => {
      await the.brush(to)
      the.undoes()
      await the.frames(4)
      the.sets({ color: GREEN, width: 30 }); the.pad.brush = undefined
      await the.line(the.wave(30, 380, 390, 90))
    }, [brush === 'ink' ? 'pencil' : 'ink', GREEN])
  }
}

const speeds = async (page, brush, count) => {
  await opens(page, brush)
  return page.evaluate(async (count) => {
    const { pad, line, frame, frames, sets } = the
    sets({ width: 10 })
    for (let i = 0; i < count; i++) {
      const x = 20 + (i * 37) % 300, y = 30 + (i * 53) % 400
      await line(Array.from({ length: 30 }, (_, k) => [x + 3 * k, y + 20 * Math.sin(k / 4), 0.2]), { each: 0 })
      if (i % 20 === 0) await frame()
    }
    await frames(10)
    // The GPU has finished: one pixel comes back.
    const canvases = [...document.querySelectorAll('.scribble__surface canvas')]
    const settles = () => canvases.concat([...document.querySelectorAll('.scribble__surface canvas')]).forEach((canvas) => {
      const gl = canvas.getContext('webgl2')
      if (gl) gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array(4))
    })
    const timed = async (act) => { const from = performance.now(); await act(); await frame(); await frame(); settles(); return performance.now() - from }
    await timed(() => {})
    const idle = await timed(() => {})
    const undo = []
    for (let i = 0; i < 3; i++) undo.push(await timed(() => the.undoes()))
    const pan = []
    for (let i = 0; i < 4; i++) pan.push(await timed(() => { pad.view = { ...pad.view, x: pad.view.x + 23, y: pad.view.y + 17 } }))
    // The work of the page in each frame while a line goes on, and to erase.
    const from = performance.now()
    await line(the.wave(30, 100, 380, 500, 240), { each: 4 })
    settles()
    const took = (performance.now() - from) / 61
    sets({ tool: 'eraser', eraser: 30 })
    const then = performance.now()
    await line(the.wave(40, 420, 390, 100, 240), { each: 4 })
    settles()
    const erase = (performance.now() - then) / 61
    sets({ tool: 'ink' })
    const round = (list) => Math.round(Math.max(...list))
    return { idle: Math.round(idle), undo: round(undo), pan: round(pan), 'line, each frame': Math.round(took), 'eraser, each frame': Math.round(erase) }
  }, count)
}

/** Pixels that differ by more than 2, and the largest difference. */
const compares = (page, a, b) => page.evaluate(async ([a, b]) => {
  const read = async (data) => {
    const image = new Image()
    image.src = `data:image/png;base64,${data}`
    await image.decode()
    const canvas = new OffscreenCanvas(image.width, image.height)
    const context = canvas.getContext('2d')
    context.drawImage(image, 0, 0)
    return context.getImageData(0, 0, image.width, image.height)
  }
  const [one, two] = [await read(a), await read(b)]
  let over = 0, most = 0
  const far24 = []
  let box
  const shown = new ImageData(one.width, one.height)
  // The paper only: the tray starts at 560 px.
  for (let i = 0; i < one.width * 560 * 3 * 4; i += 4) {
    const far = Math.max(...[0, 1, 2].map((k) => Math.abs(one.data[i + k] - two.data[i + k])))
    if (far > 2) { over++; const x = (i / 4) % one.width, y = Math.floor(i / 4 / one.width); box = box ? [Math.min(box[0], x), Math.min(box[1], y), Math.max(box[2], x), Math.max(box[3], y)] : [x, y, x, y] }
    if (far > 24) far24.push([(i / 4) % one.width, Math.floor(i / 4 / one.width), far])
    most = Math.max(most, far)
    shown.data.set([255 - Math.min(255, far * 8), 255 - Math.min(255, far * 8), 255 - Math.min(255, far * 8), 255], i)
  }
  const canvas = new OffscreenCanvas(one.width, one.height)
  canvas.getContext('2d').putImageData(shown, 0, 0)
  const bytes = new Uint8Array(await (await canvas.convertToBlob()).arrayBuffer())
  let text = ''
  for (const byte of bytes) text += String.fromCharCode(byte)
  return { over, most, box: box?.map((one) => Math.round(one / 3)), places: far24.slice(0, 12), picture: btoa(text) }
}, [a.toString('base64'), b.toString('base64')])

let bad = 0
const start = Date.now()
try {
  const pages = await Promise.all(Array.from({ length: 4 }, pageOf))
  console.log(await pages[0].evaluate(() => {
    const gl = document.createElement('canvas').getContext('webgl2')
    return gl.getParameter(gl.getExtension('WEBGL_debug_renderer_info').UNMASKED_RENDERER_WEBGL)
  }))
  const waiting = Object.entries(scenes).filter(([name]) => !only || only.some((one) => name.includes(one)))
  // Four pages take the scenes in turns.
  const works = async (page) => {
    for (let next = waiting.shift(); next; next = waiting.shift()) {
      const [name, scene] = next
      await scene(page)
      await page.evaluate(() => the.frames(4))
      const picture = await page.locator('.scribble__surface').first().screenshot()
      writeFileSync(join(out, `${name}.png`), picture)
      const before = reference && join(reference, `${name}.png`)
      if (before && existsSync(before)) {
        const { over, most, box, places, picture: shown } = await compares(page, readFileSync(before), picture)
        if (over > 0) { bad++; writeFileSync(join(out, `${name}.diff.png`), Buffer.from(shown, 'base64')) }
        console.log(`${over === 0 ? 'same' : 'DIFF'}  ${name}  ${over} px over 2, most ${most}  in ${box}  ${places.map((one) => one.join(',')).join(' ')}`)
      } else console.log(`drawn ${name}`)
    }
  }
  await Promise.all(pages.map(works))
  await Promise.all(brushes.map((brush, i) => returns(pages[i], brush)))
  // The times come alone, so nothing else uses the GPU.
  if (process.env.SPEED !== 'no') for (const brush of brushes) for (const count of (process.env.LINES ?? '25,100').split(',').map(Number))
    console.log(`speed ${brush} ${count} lines`, JSON.stringify(await speeds(pages[0], brush, count)))
} finally {
  if (errors.length) console.log('errors', [...new Set(errors)].slice(0, 5))
  console.log(`${Math.round((Date.now() - start) / 1000)} s`)
  await browser.close()
  await server.close()
}
process.exit(bad ? 1 : 0)
