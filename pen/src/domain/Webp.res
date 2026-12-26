// WebP for a pen file, with no loss for its paint: `@jsquash/webp`, the codec
// of Google as WebAssembly. Each half loads at its first use. The codec reads
// too: a browser multiplies the colors by the alpha as it decodes, so its
// bytes would not be exact.

/** The RGBA bytes of a square with this side become a WebP file with no loss,
 * which keeps the color of a clear pixel too. */
type encoder = (Uint8Array.t, int) => promise<Uint8Array.t>

/** The exact RGBA bytes of such a file. */
type decoder = Uint8Array.t => promise<Uint8Array.t>

let encode: encoder = %raw(`async (bytes, side) => {
  const {default: encode} = await import("@jsquash/webp/encode.js")
  const data = new Uint8ClampedArray(bytes.buffer, bytes.byteOffset, bytes.length)
  // "exact" keeps the color of a clear pixel.
  return new Uint8Array(await encode({data, width: side, height: side}, {lossless: 1, exact: 1, quality: 75, method: 4}))
}`)

let decode: decoder = %raw(`async bytes => {
  const {default: decode} = await import("@jsquash/webp/decode.js")
  const {data} = await decode(bytes)
  return new Uint8Array(data.buffer, data.byteOffset, data.length)
}`)

/** A picture with alpha, of this width and height, with a loss: the preview,
 * at a quality from 0 to 1. */
let lossy: (Uint8Array.t, int, int, float) => promise<Uint8Array.t> = %raw(`async (bytes, width, height, quality) => {
  const {default: encode} = await import("@jsquash/webp/encode.js")
  const data = new Uint8ClampedArray(bytes.buffer, bytes.byteOffset, bytes.length)
  return new Uint8Array(await encode({data, width, height}, {quality: quality * 100, method: 4}))
}`)
