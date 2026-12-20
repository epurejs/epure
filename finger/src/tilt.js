// The tilt of the phone: above 0 when its top is up, below 0 when it is down.
// Browsers give it only to a page on https, and Safari asks the person first.
export const makeTilt = () => {
  let beta = null
  let listening = false

  const first = () =>
    new Promise(resolve => {
      const until = performance.now() + 1500
      const look = () => {
        if (beta !== null) resolve(true)
        else if (performance.now() > until) resolve(false)
        else setTimeout(look, 50)
      }
      look()
    })

  return {
    /** In degrees, or null without a sensor. */
    read: () => beta,
    /** Call it from a tap: Safari refuses the question elsewhere. Answers
     * "on", "refused", "https" or "none". */
    start: async () => {
      if (!window.isSecureContext) return 'https'
      const Orientation = window.DeviceOrientationEvent
      if (!Orientation) return 'none'
      if (Orientation.requestPermission) {
        const answer = await Orientation.requestPermission().catch(() => 'denied')
        if (answer !== 'granted') return 'refused'
      }
      if (!listening) {
        listening = true
        window.addEventListener('deviceorientation', event => (beta = event.beta))
      }
      return (await first()) ? 'on' : 'none'
    },
  }
}
