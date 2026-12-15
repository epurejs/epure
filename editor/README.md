# @epure/editor

The rendering of [`@epure/text`](https://www.npmjs.com/package/@epure/text):
React over contentEditable, input events into acts, and block views keyed by
id through [tilia](https://tiliajs.dev).

## Install

```sh
npm install @epure/editor @epure/text tilia @tilia/react react react-dom @rescript/runtime
```

ReScript projects also need `@rescript/react`.

Import the stylesheet once, in the entry of the app:

```js
import "@epure/editor/editor.css";
```

It draws the grips, the drag, the menus and the cards, and leaves the text to
your own styles.

## ReScript

Add `@epure/editor` and `@epure/text` to the `dependencies` of
`rescript.json`, and use the `Editor` namespace: `Editor.View`
edits the sections of a storage, `Editor.Block` edits one line of
markdown in place, and `Editor.Rule` draws and edits the atoms of a
format.

The package ships its sources and their compiled modules, with the suffix
`.mjs`, under `src/`.

## JavaScript

```js
import { Block, Rule, View } from "@epure/editor";
```

Its types are written by hand: `Block` is typed, and `View` and `Rule`
loosely.

## License

MIT
