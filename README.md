# bricks

A responsive image grid for Ember that balances each row to fill the available
width, in the style of a justified photo gallery. It ships two things.

- `ImageGrid`, a component that renders and styles the grid for you.
- `balanceRows`, the modifier underneath it, for when you want your own markup.

## ImageGrid component

```gjs
import { ImageGrid } from "bricks";

<template>
  <ImageGrid @images={{this.images}} as |image|>
    <img src={{image.src}} alt="" />
  </ImageGrid>
</template>
```

Each image is `{ src, width?, height? }`. The width and height drive the layout;
they are optional because they are often unknown until the image loads, in which
case you can read them from the image's `load` event and update your data.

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

The component brings its own styles, so it needs no stylesheet from you.

## balanceRows modifier

Use the modifier directly when you want to build the markup yourself. It reads
each item's laid-out size and writes back widths and a `data-row` attribute.

```gjs
import { balanceRows } from "bricks";

<template>
  <ul class="my-grid" {{balanceRows this.images selector=".my-grid__item"}}>
    {{#each this.images key="src" as |image|}}
      <li class="my-grid__item" style={{aspectRatioFor image}}>
        <img src={{image.src}} alt="" />
      </li>
    {{/each}}
  </ul>
</template>
```

- The first (positional) argument is the `Image[]`.
- `selector` is the CSS selector for the item elements, matched against the
  container's direct children only. It defaults to `"li"`, so with `<li>` items
  you can leave it off.
- `preserve` and `aggressive` work as on the component.

Give each item an aspect ratio derived from its image, so it has a natural width
before the modifier balances the row (`aspect-ratio: {{width}} / {{height}}`).

## Styling the modifier-only grid

You have three choices.

### Import the minimal stylesheet

```js
import "bricks/bricks-grid.css";
```

Put `class="bricks-grid"` on the container. Every direct child is styled as a
cell by position, so no per-item classes are needed. Tune it with the
`--row-height` and `--gap` custom properties.

### Import the BEM stylesheet

```js
import "bricks/bricks-grid-bem.css";
```

The same layout with explicit classes and nothing styled by position:
`bricks-grid`, `bricks-grid__item`, and `bricks-grid__img`.

### Write your own

The modifier only needs a wrapping flex row and cells with a fixed base height.
This is the whole of it:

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

The base height must come from your CSS, not an inline style, because the
modifier clears each item's inline width and height on every pass.
