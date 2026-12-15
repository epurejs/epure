open EpureVitest

// A section and an earlier one, written as in `Changes.yaml`. `touched` is
// the value of the atom the host says has changed, and `changed` the ids of
// the blocks that changed.
type since = {
  base: string,
  next: string,
  was?: ChangesSteps.held,
  now?: ChangesSteps.held,
  touched?: string,
  changed: array<string>,
}

given1("a section over its earlier text", (_on, example: since) => {
  let changed = Since.changed(
    Some(Since.make(ChangesSteps.section(example.base, example.was))),
    Storage.read(ChangesSteps.section(example.next, example.now)),
    ~touched=atom =>
      example.touched->Option.mapOr(false, value => atom.value == JSON.String(value)),
  )
  expect(changed).toEqual(example.changed)
})
