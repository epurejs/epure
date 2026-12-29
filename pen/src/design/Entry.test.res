// A module that `Pen.res` does not list is hidden from the hosts.

@module("vitest") external test: (string, unit => promise<unit>) => unit = "test"
type expected
@module("vitest") external expect: 'a => expected = "expect"
@send external toEqual: (expected, 'a) => unit = "toEqual"

/** The modules of the package, and those that `Pen.res` lists. */
let modules: unit => promise<(array<string>, array<string>)> = %raw(`async () => {
  const { readFileSync, readdirSync } = await import("node:fs")
  const all = ["domain", "view", "written"]
    .flatMap(dir => readdirSync("src/" + dir))
    .filter(name => name.endsWith(".res") && name !== "Pen.res")
    .map(name => name.slice(0, -4))
  const listed = [...readFileSync("src/view/Pen.res", "utf8").matchAll(/^module (\w+) = \1$/gm)]
  return [all.toSorted(), listed.map(([, name]) => name).toSorted()]
}`)

test("Pen lists each module of the package", async () => {
  let (all, listed) = await modules()
  expect(listed)->toEqual(all)
})
