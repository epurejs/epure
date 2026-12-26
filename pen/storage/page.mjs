// storage.html: the results of measure.mjs and previews.mjs.
const at = '/samples/storage/'
const read = async (name) => {
  const response = await fetch(at + name, { cache: 'no-store' })
  if (!response.ok) throw new Error(name + ': ' + response.status)
  return response.json()
}
const [results, previews] = await Promise.all([read('results.json'), read('previews.json')])
const $ = (id) => document.getElementById(id)

const codings = [
  ['none', 'No loss, deflate', 'no'],
  ['webpnone', 'No loss, WebP', 'yes'],
  ['loss1', 'Loss of 1, deflate', 'no'],
  ['near60', 'WebP "near lossless" 60', 'yes'],
  ['webploss1', 'Loss of 1, then WebP with no loss', 'yes'],
  ['webploss2', 'Loss of 2, then WebP with no loss', 'yes'],
  ['webploss4', 'Loss of 4, then WebP with no loss', 'yes'],
  ['webp95', 'WebP quality 95', 'yes'],
  ['webp90', 'WebP quality 90', 'yes'],
  ['webp80', 'WebP quality 80', 'yes'],
  ['jpeg90', 'JPEG 90, alpha apart', 'no'],
]
const sizeOf = (bytes) => (bytes < 1048576 ? Math.round(bytes / 1024) + ' KiB' : (bytes / 1048576).toFixed(1) + ' MiB')
const state = { coding: 'webploss1', drawing: 0, zone: 0, view: 'wipe', zoom: 4, wipe: 0.5, x: 512, y: 512 }

const element = (tag, more = {}, ...children) => {
  const made = Object.assign(document.createElement(tag), more)
  made.append(...children)
  return made
}

const totalOf = (coding) => results.reduce((sum, one) => sum + one.v[coding].bytes, 0)
const table = () => {
  const head = element('tr', {}, ...['Coding', 'All', 'Of no loss', 'Likeness', 'Visible change', '10 saves', 'Library to write', ...results.map((one) => one.name)].map((text) => element('th', { textContent: text })))
  const rows = codings.map(([id, name, library]) => {
    const zones = results.flatMap((one) => one.v[id].crops ?? [])
    const ten = results.flatMap((one) => one.v[id].ten ?? [])
    const cells = [
      name,
      sizeOf(totalOf(id)),
      Math.round((100 * totalOf(id)) / totalOf('none')) + ' %',
      zones.length ? Math.round(Math.min(...zones.map((zone) => zone.score))) : 'exact',
      zones.length ? (100 * Math.max(...zones.map((zone) => zone.visible))).toFixed(1) + ' %' : '0 %',
      ten.length ? Math.round(Math.min(...ten)) : id === 'jpeg90' ? 'not measured' : zones.length ? 'no change' : 'exact',
      library,
      ...results.map((one) => sizeOf(one.v[id].bytes)),
    ]
    const row = element('tr', { onclick: () => { state.coding = id; shows() } }, ...cells.map((text) => element('td', { textContent: text })))
    row.setAttribute('aria-selected', state.coding === id)
    return row
  })
  $('codings').replaceChildren(element('thead', {}, head), element('tbody', {}, ...rows))
}

const button = (text, pressed, acts) => {
  const made = element('button', { textContent: text, onclick: () => { acts(); shows() } })
  made.setAttribute('aria-pressed', pressed)
  return made
}
const gap = () => element('span', { className: 'gap' })

const pictures = new Map()
const picture = (name) => {
  if (!pictures.has(name)) {
    // Few at once: an iPad has little memory for them.
    if (pictures.size > 8) pictures.delete(pictures.keys().next().value)
    const image = new Image()
    image.src = at + name
    pictures.set(name, image.decode().then(() => image))
  }
  return pictures.get(name)
}

const canvas = $('look')
const context = canvas.getContext('2d', { willReadFrequently: true })
let pair = null
const draws = () => {
  if (!pair) return
  const [before, after] = pair
  const side = 1024 / state.zoom
  state.x = Math.max(side / 2, Math.min(1024 - side / 2, state.x))
  state.y = Math.max(side / 2, Math.min(1024 - side / 2, state.y))
  const lays = (image) => context.drawImage(image, state.x - side / 2, state.y - side / 2, side, side, 0, 0, 1024, 1024)
  context.imageSmoothingEnabled = false
  if (state.view === 'difference') {
    lays(before)
    const a = context.getImageData(0, 0, 1024, 1024).data
    lays(after)
    const b = context.getImageData(0, 0, 1024, 1024)
    for (let i = 0; i < a.length; i++) if (i % 4 < 3) b.data[i] = Math.min(255, 16 * Math.abs(b.data[i] - a[i]))
    context.putImageData(b, 0, 0)
    return
  }
  lays(state.view === 'before' ? before : after)
  if (state.view === 'wipe') {
    const x = Math.round(state.wipe * 1024)
    context.save()
    context.beginPath()
    context.rect(0, 0, x, 1024)
    context.clip()
    lays(before)
    context.restore()
    context.fillStyle = '#fff'
    context.fillRect(x - 2, 0, 4, 1024)
    context.fillStyle = '#2f6fd0'
    context.fillRect(x - 1, 0, 2, 1024)
  }
}

let turn = 0
const looks = async () => {
  const mine = ++turn
  const one = results[state.drawing]
  const exact = !one.v[state.coding].crops
  const names = ['orig', exact ? 'orig' : state.coding].map((name) => `sample-${one.n}/c${state.zone}-${name}.png`)
  const next = await Promise.all(names.map(picture)).catch(() => null)
  if (mine !== turn) return
  if (!next) return ($('says').textContent = 'A picture did not load.')
  pair = next
  draws()
  const zone = one.v[state.coding].crops?.[state.zone]
  $('says').textContent = `${one.name}, ${codings.find(([id]) => id === state.coding)[1]}: ${sizeOf(one.v[state.coding].bytes)}. ` +
    (zone ? `This zone: likeness ${Math.round(zone.score)}, ${(100 * zone.visible).toFixed(1)} % of the pixels change visibly.` : 'Each pixel is the same.') +
    (state.view === 'wipe' ? ' Left is the original. Drag the line.' : ' Drag to move.')
}

const shows = () => {
  table()
  const one = results[state.drawing]
  $('drawings').replaceChildren(
    ...results.map((each, k) => button(each.name, k === state.drawing, () => { state.drawing = k; state.zone = 0 })),
    gap(),
    ...one.crops.map((_, k) => button('zone ' + (k + 1), k === state.zone, () => (state.zone = k))),
  )
  $('views').replaceChildren(
    ...[['wipe', 'compare'], ['before', 'original'], ['after', 'saved'], ['difference', 'difference × 16']].map(([id, name]) => button(name, id === state.view, () => (state.view = id))),
    gap(),
    ...[1, 2, 4, 8].map((zoom) => button(zoom + '×', zoom === state.zoom, () => (state.zoom = zoom))),
  )
  canvas.className = state.view === 'wipe' ? '' : 'moves'
  looks()
}

let last = null
canvas.onpointerdown = (event) => {
  canvas.setPointerCapture(event.pointerId)
  last = event
  canvas.onpointermove(event)
}
canvas.onpointermove = (event) => {
  if (!last) return
  const box = canvas.getBoundingClientRect()
  if (state.view === 'wipe') state.wipe = Math.max(0, Math.min(1, (event.clientX - box.left) / box.width))
  else {
    const by = 1024 / box.width / state.zoom
    state.x -= (event.clientX - last.clientX) * by
    state.y -= (event.clientY - last.clientY) * by
  }
  last = event
  draws()
}
canvas.onpointerup = canvas.onpointercancel = () => (last = null)

const kinds = [['whole', 'Whole'], ['fill', 'Fill'], ['focus', 'Close']]
const card = (source, name, kind, bytes, over = []) =>
  element('figure', {},
    element('div', { className: 'in' }, element('img', { src: at + 'whole/' + source, alt: name, loading: 'lazy' }), ...over),
    element('figcaption', {}, element('b', { className: kind, textContent: name }), element('span', { textContent: bytes })))
$('frames').append(...previews.flatMap((one) => [
  element('h2', { textContent: one.name }),
  element('div', { className: 'row' },
    card(one.n + '-now.jpg', 'Now', '', sizeOf(one.now)),
    ...kinds.map(([kind, name]) => card(`${one.n}-${kind}.jpg`, name, kind, sizeOf(one.frames[kind].bytes))),
    card(one.n + '-all.jpg', 'All, with the frames', '', '', kinds.map(([kind]) => {
      const mark = element('i', { className: kind })
      const { x, y, w, h } = one.frames[kind]
      Object.assign(mark.style, { left: 100 * x + '%', top: 100 * y + '%', width: 100 * w + '%', height: 100 * h + '%' })
      return mark
    }))),
]))
shows()
