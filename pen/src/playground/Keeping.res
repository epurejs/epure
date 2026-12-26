// How a playground page keeps its last drawing in the browser's storage: the
// pen file in base64 under a key, written 2 s after the last change and never
// while a pen or a finger is down.

external any: 'a => unknown = "%identity"

/** The pen file kept under the key, or none. */
let stored = (key: string) =>
  switch Browser.stored(key) {
  | Some(text) if text != "" =>
    try Some(File.ofBase64(text)) catch {
    | _ => None
    }
  | _ => None
  }

let tries: (string, string) => bool = %raw(`(key, value) => {
  try { localStorage.setItem(key, value); return true } catch { return false }
}`)

/** False when the browser has no place for the file. */
let stores = (key: string, bytes: File.bytes) => tries(key, File.toBase64(bytes))

/** Calls `saves` 2 s after the last change of the values that `changes`
 * reads, compared one by one by identity, and never while a pen or a finger
 * is down. */
let watches = (pad: Pad.t, ~changes: unit => array<unknown>, ~saves: unit => unit) => {
  let timer = ref(None)
  let changed = ref(false)
  let known = ref(changes())
  let cancel: unit => unit = Tilia.watch(() => (changes(), pad.gesture), ((now, gesture)) => {
    if now->Array.someWithIndex((value, index) => known.contents->Array.getUnsafe(index) !== value) {
      known := now
      changed := true
    }
    timer.contents->Option.forEach(clearTimeout)
    timer := None
    switch gesture {
    | Idle if changed.contents =>
      timer := Some(setTimeout(() => {
        timer := None
        changed := false
        saves()
      }, 2000))
    | _ => ()
    }
  })
  ignore(cancel)
}
