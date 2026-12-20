// What the croquis takes from the pen. The pen's build makes these files:
// `pnpm --filter @epure/pen res:build`.
import * as Color from '../../pen/src/domain/Color.mjs'

export * as Board from '../../pen/src/domain/Board.mjs'
export * as Rings from '../../pen/src/domain/Rings.mjs'
export * as Wet from '../../pen/src/domain/Wet.mjs'
export { Color }

/** "#rrggbb": a color input and a canvas need no opacity. */
export const toHex = color => Color.hex(color).slice(0, 7)
export const ofHex = Color.ofHex
export const ofBytes = Color.ofBytes
