// WebP for a pen file, with no loss for its paint: `@jsquash/webp`, the codec
// of Google as WebAssembly. Each half loads at its first use. The codec reads
// too: a browser multiplies the colors by the alpha as it decodes, so its
// bytes would not be exact.

let encode: File.encoder = %raw(`async (bytes, side) => {
  const {default: encode} = await import("@jsquash/webp/encode.js")
  const data = new Uint8ClampedArray(bytes.buffer, bytes.byteOffset, bytes.length)
  // "exact" keeps the color of a clear pixel.
  return new Uint8Array(await encode({data, width: side, height: side}, {lossless: 1, exact: 1, quality: 75, method: 4}))
}`)

/** A picture with alpha, with a loss: the preview. */
let lossy: Saving.encoder = %raw(`async (bytes, width, height, quality) => {
  const {default: encode} = await import("@jsquash/webp/encode.js")
  const data = new Uint8ClampedArray(bytes.buffer, bytes.byteOffset, bytes.length)
  return new Uint8Array(await encode({data, width, height}, {quality: quality * 100, method: 4}))
}`)

let decode: File.decoder = %raw(`async bytes => {
  const {default: decode} = await import("@jsquash/webp/decode.js")
  const {data} = await decode(bytes)
  return new Uint8Array(data.buffer, data.byteOffset, data.length)
}`)
