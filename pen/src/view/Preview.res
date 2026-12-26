/** The preview of a pen file, as an `<img>`: the browser reads the picture, so
 * a host needs no codec and no pad. `bytes` is the file, or its first bytes.
 * `otherwise` shows when they give no preview. */
@react.component
let make = (~bytes: File.bytes, ~alt, ~className=?, ~otherwise=React.null) => {
  let preview = React.useMemo(() => File.previewOf(bytes), [bytes])
  let (url, setUrl) = React.useState(() => None)
  React.useEffect(() =>
    preview->Option.map(preview => {
      let url = File.urlOf(preview)
      setUrl(_ => Some(url))
      () => File.revokes(url)
    })
  , [preview])
  switch preview {
  | Some({width, height}) =>
    <img src=?url alt ?className width={Int.toString(width)} height={Int.toString(height)} />
  | None => otherwise
  }
}
