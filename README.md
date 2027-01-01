# epure

Text, diagrams and ink on one infinite surface.

**Try the pen: [pen.midasum.com](https://pen.midasum.com)**, a simple place to
draw and paint. It runs in the browser, and your drawings stay on your device.

## Packages

- [`@epure/pen`](pen/): an ink surface for the iPad, with vector lines,
  gouache, ink and a pencil.
- [`@epure/editor`](editor/): a block editor over sections of markdown.
- [`@epure/text`](text/): the core of the editor, with no dependency.
- [`@epure/surface`](surface/): ink that follows its content.

The [Pen page](editor/docs/content/pages/PEN.md) explains how the pen works and
why. [`pen/llms.txt`](pen/llms.txt) explains how to use the package.

## Run it

```sh
pnpm install
pnpm docs:dev
```

## License

MIT
