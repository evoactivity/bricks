# Ember Bricks

A responsive, justified image grid for Ember. It lays images out row by row and
scales each row to fill the available width, so there are no ragged right edges,
in the style of Google Photos or Flickr.

The `ImageGrid` component renders and styles the grid for you, and it works
whether you know each image's dimensions up front or only discover them as the
images load. The layout engine underneath, the `balanceRows` modifier can
be used on your own markup even with non-image content.

## Installation

```sh
pnpm add ember-bricks
```

## Usage

Import `ImageGrid` and pass it an array of images. The block renders each image,
so you decide the markup inside every cell (an `<img>`, a link, an overlay, and
so on). The component brings its own styles, so there is no stylesheet to add.

```gjs
import { ImageGrid } from "ember-bricks";
import { trackedArray } from "@ember/reactive/collections";

const photos = trackedArray([
  { src: "/images/1.jpg", width: 1200, height: 800 },
  { src: "/images/2.jpg", width: 800, height: 1200 },
  { src: "/images/3.jpg", width: 1600, height: 900 },
]);

<template>
  <ImageGrid @images={{photos}} as |image|>
    <img src={{image.src}} alt="" />
  </ImageGrid>
</template>
```

### Arguments

| Argument      | Type                         | Default          | Description                                                                                                                          |
| ------------- | ---------------------------- | ---------------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| `@images`     | `Image[]`                    | —                | The images to lay out.                                                                                                               |
| `@items`      | `Item[]`                     | —                | Your own objects, used with `@key` in place of `@images`.                                                                            |
| `@key`        | `string`                     | —                | Dot path to the image on each item (for example `"preview"`). Required when `@items` is set.                                         |
| `@preserve`   | `"aspect-ratio" \| "height"` | `"aspect-ratio"` | `aspect-ratio` varies each row's height to keep images undistorted. `height` pins the row height and crops images to fill the width. |
| `@aggressive` | `boolean`                    | `false`          | Spread items evenly across rows and always justify the last row, so the block stays flush.                                           |
| `@rowHeight`  | `string \| number`           | `140px`          | Base row height. Sets the `--row-height` custom property. A number is treated as pixels.                                             |
| `@gap`        | `string \| number`           | `0.5rem`         | Gap between images. Sets the `--gap` custom property. A number is treated as pixels.                                                 |

The default block yields two values, the item and its resolved image. With
`@images` they are the same object. With `@items` the first is your object and
the second is the image found at `@key`. Splattributes pass through to the
underlying `<ul>`, so you can add a `class`, `aria-label`, and the like.

In `aspect-ratio` mode, `@rowHeight` is a target rather than an exact height:
filling each row's width while keeping images undistorted forces the row heights
to vary, so it mainly influences how many images pack onto a row. In `height`
mode it is exact.

An image is an object with a `src` and optional pixel `width` and `height`:

```ts
type Image = {
  src: string;
  width?: number;
  height?: number;
};
```

The width and height drive the layout. They are optional because they are often
unknown until an image loads. When they are missing, read them from the image's
`load` event (`naturalWidth` / `naturalHeight`) and update your data; the grid
re-balances on its own when it does. See the [Unknown dimensions](#unknown-dimensions)
section for an example.

### Custom items

When your data isn't a bare list of images, pass it to `@items` and point
`@key` at the image on each object. The block then yields the original item
first and the resolved image second, so you can render both.

```gjs
<template>
  <ImageGrid @items={{this.uploads}} @key="preview" as |upload image|>
    <img src={{image.src}} alt={{upload.title}} />
    <figcaption>{{upload.title}}</figcaption>
  </ImageGrid>
</template>
```

### Unknown dimensions

Images don't need their dimensions up front. That is common with an upload
preview grid, where the user has just picked files off their file system and
nothing has measured them yet, or with images from an API you don't control that
returns URLs without any width or height. Render each image with only its `src`,
read its real size from the `load` event, and update your data. The grid
re-balances as each size arrives.

A tracked array keeps this tidy: replacing an entry re-renders that image, so
you can swap the measured dimensions in by index.

```gjs
import Component from "@glimmer/component";
import { trackedArray } from "@ember/reactive/collections";
import { on } from "@ember/modifier";
import { ImageGrid } from "ember-bricks";

export default class Gallery extends Component {
  images = trackedArray([{ src: "/a.jpg" }, { src: "/b.jpg" }, { src: "/c.jpg" }]);

  measure = (event) => {
    const img = event.target;
    const src = img.getAttribute("src");
    const index = this.images.findIndex((image) => image.src === src && !image.width);

    if (index === -1) return;

    this.images[index] = {
      src,
      width: img.naturalWidth,
      height: img.naturalHeight,
    };
  };

  <template>
    <ImageGrid @images={{this.images}} as |image|>
      <img src={{image.src}} alt="" {{on "load" this.measure}} />
    </ImageGrid>
  </template>
}
```

## The `balanceRows` modifier

Reach for the modifier when you need to balance rows of content that isn't an image grid.
You own the markup and the CSS, which means a few things have to be right or the grid
silently won't lay out:

- Every item needs an aspect ratio, so it has a natural width before the row is
  balanced.
- The item's base height must come from a stylesheet, not an inline style,
  because the modifier clears each item's inline width and height on every pass.
- The container has to be a wrapping flex row.

The modifier itself takes no data. It reads each item's laid-out size from the
DOM, writes back widths and a `data-row` attribute, and re-runs on its own when
items are added or removed, the container resizes, or an item's size changes. So
it isn't limited to images: it justifies any content you give it.

A bento of content cards shows this off. Each cell takes its aspect ratio from a
class, with no images at all.

```gjs
import { balanceRows } from "ember-bricks";

<template>
  <div class="bento" {{balanceRows selector=".bento__cell"}}>
    {{#each this.cards key="label" as |card|}}
      <div class="bento__cell bento__cell--{{card.shape}}">{{card.label}}</div>
    {{/each}}
  </div>
</template>
```

The modifier accepts these named arguments:

| Argument     | Type                         | Default          | Description                                                                                                             |
| ------------ | ---------------------------- | ---------------- | ----------------------------------------------------------------------------------------------------------------------- |
| `selector`   | `string`                     | `"li"`           | CSS selector for the item elements, matched against the container's direct children only. Pass it for non-`<li>` items. |
| `preserve`   | `"aspect-ratio" \| "height"` | `"aspect-ratio"` | Same as the component's `@preserve`.                                                                                    |
| `aggressive` | `boolean`                    | `false`          | Same as the component's `@aggressive`.                                                                                  |

The library ships no stylesheet for this path. The rules are short, so write
your own. Put each item's aspect ratio in a class and take the base height from
CSS. Because the ratios are classes, a container query can reshape the cards as
the container narrows, and the modifier re-packs to match:

```css
.bento {
  display: flex;
  flex-wrap: wrap;
  gap: 0.75rem;
  container-type: inline-size;
}

.bento__cell {
  height: 120px;
  overflow: hidden;
  border-radius: 0.75rem;
}

.bento__cell--wide {
  aspect-ratio: 3 / 1;
}
.bento__cell--square {
  aspect-ratio: 1 / 1;
}
.bento__cell--landscape {
  aspect-ratio: 3 / 2;
}

@container (max-width: 520px) {
  .bento__cell--wide {
    aspect-ratio: 2 / 1;
  }
}
```

## License

MIT
