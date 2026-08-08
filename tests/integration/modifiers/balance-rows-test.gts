import { tracked } from "@glimmer/tracking";
import { htmlSafe } from "@ember/template";
import { getRootElement, render, settled } from "@ember/test-helpers";
import { module, test } from "qunit";
import { setupRenderingTest } from "ember-qunit";

import { balanceRows, type Image } from "#src/index.ts";

// The component tests lean on the image-grid CSS module for the flex
// container and per-item height. Applied directly, the modifier owns none of
// that, so these tests provide the styling to prove balanceRows works on
// arbitrary markup imported straight from the package.
//
// The item height must come from a stylesheet, not an inline style: the
// modifier clears each item's inline width and height on every pass, so an
// inline height would vanish and the items would collapse. It leaves
// aspect-ratio alone, so that stays inline.
const CONTAINER = htmlSafe(
  "width:500px;padding:0;gap:10px;display:flex;flex-wrap:wrap;" +
    "list-style:none;margin:0;box-sizing:border-box;",
);

function aspectRatio(image: Image): ReturnType<typeof htmlSafe> {
  return htmlSafe(`aspect-ratio:${image.width! / image.height!} / 1;`);
}

module("Integration | Modifier | balanceRows", function (hooks) {
  setupRenderingTest(hooks);

  test("it packs items into rows and tags each with data-row", async function (assert) {
    // Four 2:1 images at 100px tall are 200px wide. Container 500, gap 10:
    // [0,1] fits (410), [2,3] on the next row.
    const images: Image[] = [
      { src: "a", width: 200, height: 100 },
      { src: "b", width: 200, height: 100 },
      { src: "c", width: 200, height: 100 },
      { src: "d", width: 200, height: 100 },
    ];

    await render(
      <template>
        {{! stylesheet, not inline: see the note above }}
        <style>
          .balance-rows-test li {
            height: 100px;
            overflow: hidden;
          }
        </style>
        <ul class="balance-rows-test" style={{CONTAINER}} {{balanceRows}}>
          {{#each images key="src" as |image|}}
            <li style={{aspectRatio image}}></li>
          {{/each}}
        </ul>
      </template>,
    );

    const items = getRootElement().querySelectorAll<HTMLLIElement>("ul > li");
    const rows = Array.from(items).map((li) => li.dataset["row"]);

    assert.deepEqual(rows, ["0", "0", "1", "1"], "packs four 2:1 items into two rows of two");

    // Every laid-out item gets an inline width from the modifier.
    items.forEach((li, index) => {
      assert.notStrictEqual(li.style.width, "", `item ${index} received an inline width`);
    });
  });

  test("it lays out a custom element chosen by the selector arg", async function (assert) {
    // Same four 2:1 items, but as <div>s selected by class. Proves the
    // modifier isn't tied to <li> and that its own sentinel <div> is excluded.
    const images: Image[] = [
      { src: "a", width: 200, height: 100 },
      { src: "b", width: 200, height: 100 },
      { src: "c", width: 200, height: 100 },
      { src: "d", width: 200, height: 100 },
    ];

    await render(
      <template>
        <style>
          .selector-test .tile {
            height: 100px;
            overflow: hidden;
          }
        </style>
        <div class="selector-test" style={{CONTAINER}} {{balanceRows selector=".tile"}}>
          {{#each images key="src" as |image|}}
            <div class="tile" style={{aspectRatio image}}></div>
          {{/each}}
        </div>
      </template>,
    );

    const items = getRootElement().querySelectorAll<HTMLElement>(".selector-test > .tile");
    const rows = Array.from(items).map((tile) => tile.dataset["row"]);

    assert.strictEqual(items.length, 4, "only the four tiles are laid out, not the sentinel");
    assert.deepEqual(rows, ["0", "0", "1", "1"], "packs the div tiles into two rows of two");
  });

  test("it only lays out direct children, not nested matches", async function (assert) {
    // Each item contains a nested element that also matches the selector. Only
    // the two direct children should be laid out and tagged.
    const images: Image[] = [
      { src: "a", width: 200, height: 100 },
      { src: "b", width: 200, height: 100 },
    ];

    await render(
      <template>
        <style>
          .nested-test .tile {
            height: 100px;
            overflow: hidden;
          }
        </style>
        <div class="nested-test" style={{CONTAINER}} {{balanceRows selector=".tile"}}>
          {{#each images key="src" as |image|}}
            <div class="tile" style={{aspectRatio image}}>
              <div class="tile" data-nested></div>
            </div>
          {{/each}}
        </div>
      </template>,
    );

    const direct = getRootElement().querySelectorAll<HTMLElement>(".nested-test > .tile");

    assert.deepEqual(
      Array.from(direct).map((tile) => tile.dataset["row"]),
      ["0", "0"],
      "both direct tiles are laid out on one row",
    );

    const nested = getRootElement().querySelectorAll<HTMLElement>(".tile[data-nested]");

    nested.forEach((tile, index) => {
      assert.strictEqual(tile.dataset["row"], undefined, `nested tile ${index} is left untouched`);
    });
  });

  test("it re-balances when an item's aspect ratio changes, with no data passed", async function (assert) {
    // The modifier takes no image data. It reads geometry from the DOM and
    // re-runs when an item's style changes, so widening the first tile via
    // tracked state must reflow the rows on its own.
    class State {
      @tracked firstRatio = 1;

      get firstStyle(): ReturnType<typeof htmlSafe> {
        return htmlSafe(`aspect-ratio:${this.firstRatio} / 1;`);
      }
    }

    const state = new State();
    const square = htmlSafe("aspect-ratio:1 / 1;");

    await render(
      <template>
        <style>
          .reflow-test .tile {
            height: 100px;
            overflow: hidden;
          }
        </style>
        <div class="reflow-test" style={{CONTAINER}} {{balanceRows selector=".tile"}}>
          <div class="tile" style={{state.firstStyle}}></div>
          <div class="tile" style={{square}}></div>
        </div>
      </template>,
    );

    const rowsNow = () =>
      Array.from(getRootElement().querySelectorAll<HTMLElement>(".reflow-test > .tile")).map(
        (tile) => tile.dataset["row"],
      );

    assert.deepEqual(rowsNow(), ["0", "0"], "two 1:1 tiles fit on one row");

    state.firstRatio = 6;
    await settled();

    assert.deepEqual(
      rowsNow(),
      ["0", "1"],
      "widening the first tile to 6:1 pushes the second onto a new row",
    );
  });
});
