// The swipe from the edge of an Android phone goes back, and no page can stop
// the gesture itself. So the drawing puts one more step in the history, and
// puts it again each time that the swipe takes it.
let holds = false

const step = () => history.pushState({ drawing: true }, '')

window.addEventListener('popstate', () => holds && step())

/** Call it from a tap: the browser skips a step that no tap made. */
export const holdBack = () => {
  if (holds) return
  holds = true
  step()
}

export const freeBack = () => {
  if (!holds) return
  holds = false
  history.back()
}

/** The browser asks before it leaves the page while `keeps` is true. */
export const askBeforeLeaving = keeps =>
  window.addEventListener('beforeunload', event => keeps() && event.preventDefault())
