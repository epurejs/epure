// The size of one unit of the design on the page. It is 1 px, but a phone that
// asks for the desktop site lays the page out at 980 px and shrinks it. There
// one unit is larger, so each thing keeps its size on the glass.

export const unitOf = ({ width, height, screen, touch }) => {
  if (!touch) return 1
  // Safari gives the screen of an upright phone, also when it lies on its side.
  const glass = width > height ? Math.max(screen.width, screen.height) : Math.min(screen.width, screen.height)
  const unit = width / glass
  return unit > 1.15 ? unit : 1
}

export const unit = () =>
  unitOf({ width: innerWidth, height: innerHeight, screen: window.screen, touch: navigator.maxTouchPoints > 0 })

/** Every size of the page is in rem. */
export const followScreen = () => {
  const set = () => (document.documentElement.style.fontSize = 16 * unit() + 'px')
  set()
  window.addEventListener('resize', set)
}
