# Ember Bricks

A responsive image grid for Ember that balances each row to fill the available
width, in the style of a justified photo gallery.

Reach for the `ImageGrid` component. It renders the grid and brings its own
styles, so there is nothing else to set up. `balanceRows`, the modifier
underneath it, is also exported for the rare case where you need your own
container or item elements, but most apps only need the component.

## ImageGrid component

```gjs
import { ImageGrid } from "bricks";

const images = [
  {
    src: "https://picsum.photos/seed/1/200/300",
    width: 200,
    height: 300,
  },
  {
    src: "https://picsum.photos/seed/2/123/87",
    width: 123,
    height: 87,
  },
  {
    src: "https://picsum.photos/seed/3/422/211",
    width: 422,
    height: 211,
  },
  // ...more images
];

<template>
  <ImageGrid @images={{images}} as |image|>
    <img src={{image.src}} />
  </ImageGrid>
</template>
```

Each image is `{ src, width?, height? }`. The width and height drive the layout;
they are optional because they are often unknown until the image loads, in which
case you can read them from the image's `load` event and update your data. The
grid re-balances on its own when that happens.

Arguments:

- `@images` is an `Image[]`.
- `@items` with `@key` lets you pass your own objects instead, where `@key` is a
  path to the image on each one (for example `@key="preview"`). The block then
  yields the item first and the resolved image second.
- `@preserve` is `"aspect-ratio"` (the default, rows vary in height to keep every
  image undistorted) or `"height"` (rows keep an exact height and images crop).
- `@aggressive` spreads items evenly across rows and justifies the last row.
- `@rowHeight` and `@gap` set the base row height and the gap. Pass a CSS length
  (`"160px"`) or a number of pixels.

The block gives you full control over each cell's contents, and splattributes
pass through to the underlying `<ul>`, so the component covers most needs on its
own.

## Advanced: the balanceRows modifier

Only reach for this when you need markup the component can't produce, such as a
container or item element other than `<ul>`/`<li>`. You own the markup and the
CSS, which means a few things have to be right or the grid silently won't lay
out:

- Every item needs an aspect ratio (from its image's width and height), so it
  has a natural width before the row is balanced.
- The item's base height must come from a stylesheet, not an inline style,
  because the modifier clears each item's inline width and height on every pass.
- The container has to be a wrapping flex row with a gap.

The modifier itself takes no data. It reads each item's laid-out size from the
DOM, writes back widths and a `data-row` attribute, and re-runs on its own when
items are added or removed, the container resizes, or an item's size changes.

```gjs
import { balanceRows } from "bricks";

<template>
  <ul class="my-grid" {{balanceRows}}>
    {{#each this.images key="src" as |image|}}
      <li style={{aspectRatioFor image}}>
        <img src={{image.src}} alt="" />
      </li>
    {{/each}}
  </ul>
</template>
```

- `selector` is the CSS selector for the item elements, matched against the
  container's direct children only. It defaults to `"li"`, so with `<li>` items
  you can leave it off; pass it (for example `selector=".cell"`) for other
  elements.
- `preserve` and `aggressive` work as on the component.

The library ships no stylesheet for this path. The rules are short, so write
your own:

```css
.my-grid {
  display: flex;
  flex-wrap: wrap;
  gap: 0.5rem;
}

.my-grid > * {
  height: 140px;
  overflow: hidden;
}

.my-grid img {
  height: 100%;
  width: auto;
  min-width: 100%;
  object-fit: cover;
}
```
