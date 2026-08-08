// The opt-in minimal stylesheet the library ships for exactly this use case. A
// consuming app would write: import "bricks/bricks-grid.css";
import "../../src/bricks-grid.css";

import { htmlSafe, type TrustedHTML } from "@ember/template";

import { balanceRows, type Image } from "#src/index.ts";

import { images } from "../images.ts";

// When you apply the modifier yourself, you own the markup. Here the items are
// plain <div>s with no per-item classes: the minimal "bricks-grid" stylesheet
// styles each direct child by position, and `selector` tells the modifier
// which elements to lay out. Each item still needs an aspect ratio (from the
// known image dimensions) so it has a natural width.
function aspectRatio(image: Image): TrustedHTML {
  if (image.width == null || image.height == null) return htmlSafe("");

  return htmlSafe(`aspect-ratio: ${image.width / image.height} / 1;`);
}

<template>
  <div class="bricks-grid" {{balanceRows images selector="div"}}>
    {{#each images key="src" as |image|}}
      <div style={{aspectRatio image}}>
        <img src={{image.src}} alt="" loading="lazy" />
      </div>
    {{/each}}
  </div>
</template>
