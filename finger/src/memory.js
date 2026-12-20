// What a reload keeps: the paint of the board, the tubes, the color, the line
// and the gravity. Without storage, as in a private window, all still works.
const key = 'epure-finger'

const read = () => {
  try {
    return JSON.parse(localStorage.getItem(key)) ?? {}
  } catch {
    return {}
  }
}

export const memory = read()

export const keep = values => {
  Object.assign(memory, values)
  try {
    localStorage.setItem(key, JSON.stringify(memory))
  } catch {
    // The page goes on without its memory.
  }
}
