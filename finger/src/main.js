import { keep, memory } from './memory.js'
import { askBeforeLeaving, freeBack, holdBack } from './back.js'
import { makeChat } from './chat.js'
import { makeSheet } from './sheet.js'
import { makeBoard, tubes } from './board.js'
import { makeBrush } from './brush.js'
import { charge } from './paint.js'
import { ofHex, toHex } from './pen.js'
import { makeHolder } from './ringView.js'
import { makeTilt } from './tilt.js'
import { followScreen, unit } from './unit.js'
import { dial, dialOpacity } from './width.js'

followScreen()

const $ = id => document.getElementById(id)
const tilt = makeTilt()

// The tube whose paint is on the brush: an arc around it shows the load.
let charged = null
const brush = makeBrush(({ load }) => {
  charged?.classList.toggle('charged', load > 0)
  charged?.style.setProperty('--load', load)
  paintDot()
})
// The drop above a finger that rests: it charges the brush, or it picks a
// `color` on dry paper.
const showPress = at => {
  open('press', at !== null)
  if (!at) return
  const { style } = $('press')
  if (at.color) {
    style.background = at.color
    style.setProperty('--load', 1)
  } else {
    charged?.classList.remove('charged')
    charged = null
    const { color, load } = brush.read()
    style.background = toHex(color)
    style.setProperty('--load', load)
  }
  style.left = at.x + 'px'
  style.top = at.y + 'px'
}
const open = (id, on) => $(id).classList.toggle('open', on)

// On wet paper, the circle of the color is as full as the brush.
const paintDot = () => {
  const { style } = $('color')
  const { color, load } = brush.read()
  const { state } = sheet
  const level = load * 100 + '%'
  style.background = state.wet ? `linear-gradient(to top, ${color ? toHex(color) : '#fff'} ${level}, #fff ${level})` : state.color
  $('color').classList.toggle('off', state.eraser)
  $('eraser').classList.toggle('on', state.eraser)
}
const take = color => {
  sheet.state.color = color
  keep({ color })
  sheet.state.eraser = false
  paintDot()
}
// A color from the board or from a wet page. The brush has no paint of a tube.
const pick = color => {
  charged?.classList.remove('charged')
  charged = null
  take(color)
}
const sheet = makeSheet($('canvas'), $('under'), {
  tilt: () => ($('gravity').checked ? tilt.read() : null),
  brush,
  onPress: showPress,
  onPick: pick,
})

sheet.state.color = memory.color ?? sheet.state.color
sheet.state.base = memory.line ?? sheet.state.base
sheet.state.opacity = memory.opacity ?? 1
$('gravity').checked = memory.gravity ?? true
$('wet').checked = memory.wet ?? false
sheet.setWet($('wet').checked)
$('wet').onclick = () => {
  keep({ wet: $('wet').checked })
  sheet.setWet($('wet').checked)
  keep({ line: sheet.state.base })
  paintDot()
}

// The drawing stays until the host sends it or drops it.
const chat = makeChat({
  onDraw: () => {
    open('sheet', true)
    holdBack()
    // An empty board gives no color: the tubes open first.
    open('mix', board.isEmpty())
    if ($('gravity').checked) startGravity()
  },
  onGone: () => sheet.clear(),
})
askBeforeLeaving(() => !sheet.isEmpty())
$('done').onclick = () => {
  open('sheet', false)
  freeBack()
  chat.receives(sheet.isEmpty() ? null : sheet.image())
}
// The button shows while the page is not at its first place. A tap goes back.
sheet.onView(({ x, y, zoom }) => {
  open('home', Math.hypot(x, y) > 1 || Math.abs(zoom - 1) > 0.01)
})
$('home').onclick = sheet.goHome
// Safari zooms the whole page on a pinch, whatever the viewport says.
document.addEventListener('gesturestart', event => event.preventDefault())
$('undo').onclick = () => sheet.undo()
sheet.onChange(() => {
  $('paper').style.background = sheet.background()
  // A pinch shows the stage where the canvases moved away.
  $('stage').style.setProperty('--paper', sheet.background())
  // Undo can make the paper dry again.
  if ($('wet').checked !== sheet.state.wet) {
    $('wet').checked = sheet.state.wet
    keep({ wet: sheet.state.wet })
    paintDot()
  }
})
$('paper').style.background = sheet.background()

const board = makeBoard($('board'), {
  saved: memory.board,
  brush,
  read: () => sheet.state.color,
  onPaint: board => keep({ board }),
  onPress: showPress,
  onPick: pick,
})
const holds = makeHolder()
const colors = memory.tubes ?? tubes
colors.forEach((first, index) => {
  let color = first
  const tube = document.createElement('button')
  tube.className = 'tube'
  const use = () => {
    brush.rinse()
    charged = tube
    take(color)
    brush.set(charge(ofHex(color)))
  }
  const fill = next => {
    color = next
    tube.style.background = color
    tube.setAttribute('aria-label', 'Tube ' + color)
  }
  fill(first)
  holds(tube, {
    read: () => color,
    onTap: use,
    onColor: next => {
      fill(next)
      colors[index] = next
      keep({ tubes: colors })
      use()
    },
  })
  $('tubes').append(tube)
})

holds($('color'), {
  read: () => sheet.state.color,
  onTap: () => open('mix', !$('mix').classList.contains('open')),
  onColor: color => {
    take(color)
    if (sheet.state.wet) brush.set(charge(ofHex(color)))
  },
})
// A tap puts the color of the pen on the paper. A long press opens the ring.
holds($('paper'), {
  read: sheet.background,
  onTap: () => sheet.setBackground(sheet.state.color),
  onColor: sheet.setBackground,
})
$('cleanBoard').onclick = () => board.clean()
$('closeMix').onclick = () => {
  // A wet page still needs the paint of the brush.
  if (!sheet.state.wet) brush.rinse()
  open('mix', false)
}
$('eraser').onclick = () => {
  sheet.state.eraser = !sheet.state.eraser
  paintDot()
}

// The sheet has no words: a gravity that cannot work is crossed out, and the
// console says why.
const startGravity = async () => {
  const answer = await tilt.start()
  $('gravity').checked = answer === 'on'
  $('gravity').parentElement.classList.toggle('missing', answer !== 'on')
  if (answer !== 'on') console.info('No gravity:', answer)
}
$('gravity').onclick = () => {
  keep({ gravity: $('gravity').checked })
  if ($('gravity').checked) startGravity()
}

// The line button: a drag up is wider, down is thinner. A drag right is
// stronger, left is lighter.
// The dot of the button and the preview have the real size of a line drawn
// now, so they also follow the tilt of the phone. The dot stops at its button.
let drag = null
const showLine = () => {
  const width = sheet.width()
  const { color, opacity } = sheet.state
  Object.assign($('dot').style, { background: color, opacity })
  $('dot').style.width = $('dot').style.height = Math.min(width, 62 * unit()) + 'px'
  if (!drag) return
  const gap = 36 * unit()
  const { style } = $('preview')
  style.width = style.height = width + 'px'
  style.background = color
  style.opacity = opacity
  style.left = Math.max(4, drag.at.x - gap - width) + 'px'
  style.top = Math.max(4, drag.at.y - gap - width) + 'px'
}
const follow = () => {
  if ($('sheet').classList.contains('open')) showLine()
  requestAnimationFrame(follow)
}
$('line').onpointerdown = event => {
  if (drag) return
  $('line').setPointerCapture(event.pointerId)
  const at = { x: event.clientX, y: event.clientY }
  drag = { id: event.pointerId, from: at, at, base: Math.min(sheet.state.base, sheet.widest()), opacity: sheet.state.opacity }
  open('preview', true)
}
$('line').onpointermove = event => {
  if (event.pointerId !== drag?.id) return
  drag.at = { x: event.clientX, y: event.clientY }
  const width = dial(drag.base, 0, (drag.at.y - drag.from.y) / unit())
  sheet.state.opacity = dialOpacity(drag.opacity, (drag.at.x - drag.from.x) / unit())
  sheet.state.base = Math.min(width, sheet.widest())
}
$('line').onpointerup = $('line').onpointercancel = event => {
  if (event.pointerId !== drag?.id) return
  // A tap opens the settings, as a tap on the color does.
  const still = Math.hypot(drag.at.x - drag.from.x, drag.at.y - drag.from.y) < 6 * unit()
  if (still && event.type === 'pointerup') open('mix', !$('mix').classList.contains('open'))
  drag = null
  open('preview', false)
  keep({ line: sheet.state.base, opacity: sheet.state.opacity })
}
follow()
paintDot()
