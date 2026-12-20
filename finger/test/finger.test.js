import { describe, expect, it } from 'vitest'
import { Board, Rings, ofHex, toHex } from '../src/pen.js'
import { byTilt, dial, dialOpacity, smooth } from '../src/width.js'
import { charge, emptyBrush, full, smear, soak } from '../src/paint.js'
import { unitOf } from '../src/unit.js'
import { frameOf, home, pinch, toPage, within } from '../src/view.js'
import { moveRing, openRing, zoom } from '../src/ring.js'

describe('the width of a line', () => {
  it('is more with a drag up, and less with a drag left', () => {
    expect(dial(6, 0, -80)).toBe(12)
    expect(dial(6, -80, 0)).toBe(3)
    expect(dial(6, 0, -800)).toBe(6144)
    expect(dial(6, -800, 0)).toBe(0.05)
  })
  it('is lighter with a drag left, and stronger with a drag right', () => {
    expect(dialOpacity(1, -100)).toBe(0.5)
    expect(dialOpacity(0.5, 300)).toBe(1)
    expect(dialOpacity(0.5, -300)).toBe(0.05)
  })
  it('is large with the top of the phone up, and thin with it down', () => {
    expect(byTilt(6, 50)).toBe(30)
    expect(byTilt(6, 0)).toBe(6)
    expect(byTilt(6, -50)).toBeCloseTo(0.5)
    expect(byTilt(0.1, -50)).toBe(0.05)
    expect(byTilt(6, 80)).toBe(30)
  })
  it('goes to the next width with time', () => {
    expect(smooth(4, 8, 0)).toBe(4)
    expect(smooth(4, 8, 1000)).toBeCloseTo(8)
  })
})

describe('the size on the glass', () => {
  const screen = { width: 390, height: 844 }
  it('is the same on a phone that asks for the desktop site', () => {
    expect(unitOf({ width: 390, height: 750, screen, touch: true })).toBe(1)
    expect(unitOf({ width: 975, height: 1900, screen, touch: true })).toBe(2.5)
    expect(unitOf({ width: 844, height: 390, screen, touch: true })).toBe(1)
  })
  it('does not change on a computer', () => {
    expect(unitOf({ width: 1000, height: 1100, screen: { width: 1440, height: 900 }, touch: false })).toBe(1)
  })
})

describe('two fingers on the drawing', () => {
  it('move the page with them', () => {
    const view = pinch(home, [{ x: 100, y: 100 }, { x: 200, y: 100 }], [{ x: 130, y: 150 }, { x: 230, y: 150 }])
    expect(view).toEqual({ x: -30, y: -50, zoom: 1 })
  })
  it('zoom the page, which stays under them', () => {
    const after = [{ x: 50, y: 300 }, { x: 250, y: 300 }]
    const view = pinch(home, [{ x: 100, y: 300 }, { x: 200, y: 300 }], after)
    expect(view.zoom).toBe(2)
    expect(toPage(view, after[0])).toEqual({ x: 100, y: 300 })
    expect(toPage(view, after[1])).toEqual({ x: 200, y: 300 })
  })
})

describe('the page of a wet paper', () => {
  const screen = { width: 390, height: 600 }
  const page = { x: 0, y: 0, ...screen }
  it('is in the middle of the desk when the view zooms out', () => {
    expect(within({ x: -50, y: 20, zoom: 0.5 }, page, screen)).toEqual({ x: -195, y: -300, zoom: 0.5 })
  })
  it('fills the screen when the view zooms in', () => {
    expect(within({ x: 300, y: -10, zoom: 2 }, page, screen)).toEqual({ x: 195, y: 0, zoom: 2 })
  })
  it('is in the middle of a screen of another shape', () => {
    expect(within(home, page, { width: 800, height: 600 })).toEqual({ x: -205, y: 0, zoom: 1 })
  })
})

describe('the image of the drawing', () => {
  const screen = { width: 390, height: 600 }
  const dot = (x, y) => ({ erase: false, points: [{ x, y, w: 10 }] })
  it('is the first screen when all the ink is in it', () => {
    expect(frameOf([dot(50, 50)], screen)).toEqual({ x: 0, y: 0, ...screen })
  })
  it('holds all the ink when some is out of the first screen', () => {
    const frame = frameOf([dot(50, 50), dot(900, 50)], screen)
    expect(frame.x).toBeLessThan(45)
    expect(frame.x + frame.width).toBeGreaterThan(905)
  })
})

describe('the image of a wet paper', () => {
  const page = { x: 0, y: 0, width: 390, height: 600 }
  it('is its page, and grows with the ink out of it', () => {
    expect(frameOf([], page, page)).toEqual(page)
    const frame = frameOf([{ erase: false, points: [{ x: 500, y: 50, w: 10 }] }], page, page)
    expect(frame.x).toBeLessThanOrEqual(0)
    expect(frame.x + frame.width).toBeGreaterThan(505)
  })
})

describe('the brush on the board', () => {
  const red = ofHex('#d6453d')
  const yellow = ofHex('#e0a21b')
  const from = { x: 20, y: 40 }
  const to = { x: 270, y: 40 }
  it('adds its paint until it is empty', () => {
    const board = Board.make()
    let brush = smear(board, charge(red), from, to)
    expect(toHex(Board.at(board, to))).toBe('#d6453d')
    expect(brush.load).toBeGreaterThan(0)
    brush = smear(board, brush, { x: 270, y: 80 }, { x: 20, y: 80 })
    brush = smear(board, brush, { x: 270, y: 120 }, { x: 20, y: 120 })
    expect(brush.load).toBe(0)
    expect(Board.at(board, { x: 40, y: 120 })).toBeFalsy()
  })
  it('covers the paint on the board with its pure color when it is full', () => {
    const board = Board.make()
    smear(board, charge(yellow), from, to)
    const brush = smear(board, charge(red), from, to)
    expect(toHex(Board.at(board, { x: 260, y: 40 }))).toBe('#d6453d')
    expect(toHex(brush.color)).toBe('#d6453d')
  })
  it('takes more paint from a longer press', () => {
    expect(soak(emptyBrush, red, full / 4).load).toBeCloseTo(0.25)
    expect(soak(emptyBrush, red, full * 2)).toEqual({ color: red, load: 1 })
  })
  it('mixes the paint of a press with the paint that it has', () => {
    const { color, load } = soak({ color: red, load: 0.5 }, yellow, full / 2)
    expect(load).toBe(1)
    expect(color.h).toBeGreaterThan(red.h + 5)
    expect(color.h).toBeLessThan(yellow.h - 5)
  })
  it('lays nothing when it is empty on an empty board', () => {
    const board = Board.make()
    smear(board, emptyBrush, from, to)
    expect(Board.isEmpty(board)).toBe(true)
  })
  it('mixes the paint on the board when it is empty', () => {
    const board = Board.make()
    smear(board, charge(red), from, { x: 140, y: 40 })
    smear(board, charge(yellow), { x: 170, y: 40 }, to)
    const before = Board.at(board, { x: 175, y: 40 })
    smear(board, emptyBrush, { x: 100, y: 40 }, { x: 180, y: 40 })
    const after = Board.at(board, { x: 175, y: 40 })
    expect(Math.abs(after.h - red.h)).toBeLessThan(Math.abs(before.h - red.h))
  })
})

describe('the ring of a long press', () => {
  const window = { width: 390, height: 844 }
  const red = ofHex('#d6453d')
  const finger = { x: 200, y: 600 }
  const center = ({ ring }) => ({ x: ring.center.x * zoom, y: ring.center.y * zoom })
  it('starts on the color, and changes the hue around the center', () => {
    const ring = openRing(red, finger, window)
    expect(toHex(moveRing(ring, finger).color)).toBe('#d6453d')
    const { x, y } = center(ring)
    const across = moveRing(ring, { x: 2 * x - finger.x, y: 2 * y - finger.y })
    expect(Math.abs(across.color.h - red.h)).toBeCloseTo(180)
  })
  it('gives the first color back in the center', () => {
    const ring = openRing(red, finger, window)
    const moved = moveRing(ring, { x: center(ring).x + 60, y: center(ring).y })
    expect(moveRing(moved, center(ring)).color).toEqual(red)
  })
  it('opens the square past its edge: up is lighter', () => {
    const ring = openRing(red, finger, window)
    const out = { x: center(ring).x + Rings.outer * zoom + 2, y: center(ring).y }
    const square = moveRing(ring, out)
    expect(square.square).not.toBeNull()
    expect(moveRing(square, { x: out.x, y: out.y - 30 }).color.l).toBeGreaterThan(square.color.l)
  })
  it('shows hues for a white and a black', () => {
    for (const hex of ['#ffffff', '#111111']) {
      const ring = openRing(ofHex(hex), finger, window)
      expect(moveRing(ring, { x: center(ring).x + 60, y: center(ring).y }).color.c).toBeGreaterThan(0.05)
    }
  })
  it('starts in the band from a corner of the window', () => {
    const corner = { x: 50, y: 815 }
    const at = center(openRing(red, corner, window))
    expect(Math.hypot(corner.x - at.x, corner.y - at.y)).toBeLessThan(Rings.outer * zoom)
  })
})
