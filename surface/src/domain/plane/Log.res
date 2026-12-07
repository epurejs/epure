// What changed, for readers that follow at their own pace: the painter and
// the index. A reader keeps the count of the changes it read. A reader that
// is too far behind, or that missed a whole new list, reads all again.

type t<'a> = {mutable entries: array<'a>, mutable from: int}

/** The log keeps at least this many changes, and at most two times more. */
let kept = 512

let make = (): t<'a> => {entries: [], from: 0}

let count = (log: t<'a>) => log.from + log.entries->Array.length

let adds = (log: t<'a>, entry: 'a) => {
  log.entries->Array.push(entry)
  if log.entries->Array.length > 2 * kept {
    log.entries = log.entries->Array.slice(~start=kept)
    log.from = log.from + kept
  }
}

/** All is new: every reader reads all again. */
let resets = (log: t<'a>) => {
  log.from = count(log) + 1
  log.entries = []
}

/** The changes after the first `since` ones, or none when some are gone. */
let news = (log: t<'a>, ~since) =>
  since < log.from ? None : Some(log.entries->Array.slice(~start=since - log.from))
