import { tracked } from "@glimmer/tracking";
import { getRootElement, render, settled, waitUntil } from "@ember/test-helpers";
import { module, test } from "qunit";
import { setupRenderingTest } from "ember-qunit";

import ImageGrid, { type Image } from "#src/components/image-grid.gts";

function makeImage(overrides: Partial<Image> = {}): Image {
  return {
    src: "https://example.test/a.jpg",
    width: 200,
    height: 100,
    ...overrides,
  };
}

module("Integration | Component | ImageGrid", function (hooks) {
  setupRenderingTest(hooks);

  test("it renders a <ul> element with no items when given an empty array", async function (assert) {
    const images: Image[] = [];

    await render(<template><ImageGrid @images={{images}} /></template>);

    assert.dom("ul").exists("renders a ul root element");
    assert.dom("ul > li").doesNotExist("renders no list items");
  });

  test("it renders one <li> per image", async function (assert) {
    const images: Image[] = [
      makeImage({ src: "a.jpg" }),
      makeImage({ src: "b.jpg" }),
      makeImage({ src: "c.jpg" }),
    ];

    await render(<template><ImageGrid @images={{images}} /></template>);

    assert.dom("ul > li").exists({ count: 3 }, "renders one li per image");
  });

  test("it sets an aspect-ratio style on each <li> derived from width / height", async function (assert) {
    const images: Image[] = [
      makeImage({ src: "wide.jpg", width: 400, height: 100 }),
      makeImage({ src: "square.jpg", width: 150, height: 150 }),
    ];

    await render(<template><ImageGrid @images={{images}} /></template>);

    const items = getRootElement().querySelectorAll<HTMLLIElement>("ul > li");

    assert.strictEqual(items.length, 2, "renders both items");
    assert.strictEqual(items[0]!.style.aspectRatio, "4 / 1", "first li gets 4/1 aspect ratio");
    assert.strictEqual(items[1]!.style.aspectRatio, "1 / 1", "second li gets 1/1 aspect ratio");
  });

  test("it yields each image to the default block", async function (assert) {
    const images: Image[] = [makeImage({ src: "one.jpg" }), makeImage({ src: "two.jpg" })];

    await render(
      <template>
        <ImageGrid @images={{images}} as |image|>
          <span data-test-src>{{image.src}}</span>
          <img src={{image.src}} alt={{image.src}} />
        </ImageGrid>
      </template>,
    );

    assert.dom("ul > li [data-test-src]").exists({ count: 2 }, "yields once per image");
    assert.dom("ul > li:nth-child(1) [data-test-src]").hasText("one.jpg");
    assert.dom("ul > li:nth-child(2) [data-test-src]").hasText("two.jpg");
    assert
      .dom("ul > li:nth-child(1) img")
      .hasAttribute("src", "one.jpg")
      .hasAttribute("alt", "one.jpg");
  });

  test("it forwards splattributes to the <ul>", async function (assert) {
    const images: Image[] = [makeImage()];

    await render(
      <template>
        {{! template-lint-disable no-bare-strings }}
        <ImageGrid @images={{images}} data-test-grid="hello" aria-label="My grid" />
      </template>,
    );

    assert.dom("ul").hasAttribute("data-test-grid", "hello");
    assert.dom("ul").hasAttribute("aria-label", "My grid");
  });

  test("it applies a class to the <ul>", async function (assert) {
    const images: Image[] = [makeImage()];

    await render(<template><ImageGrid @images={{images}} /></template>);

    const ul = getRootElement().querySelector("ul")!;

    assert.ok(ul.className.length > 0, "ul has a class applied from the CSS module");
  });

  test("it sets the --row-height and --gap custom properties from @rowHeight and @gap", async function (assert) {
    const images: Image[] = [makeImage()];

    await render(
      <template><ImageGrid @images={{images}} @rowHeight="200px" @gap="1rem" /></template>,
    );

    const ul = getRootElement().querySelector("ul")!;

    assert.strictEqual(ul.style.getPropertyValue("--row-height").trim(), "200px");
    assert.strictEqual(ul.style.getPropertyValue("--gap").trim(), "1rem");
  });

  test("it treats numeric @rowHeight and @gap as pixels", async function (assert) {
    const images: Image[] = [makeImage()];

    await render(
      <template><ImageGrid @images={{images}} @rowHeight={{160}} @gap={{12}} /></template>,
    );

    const ul = getRootElement().querySelector("ul")!;

    assert.strictEqual(ul.style.getPropertyValue("--row-height").trim(), "160px");
    assert.strictEqual(ul.style.getPropertyValue("--gap").trim(), "12px");
  });

  test("it updates reactively when the images argument changes", async function (assert) {
    class State {
      @tracked images: Image[] = [makeImage({ src: "a.jpg", width: 100, height: 100 })];
    }

    const state = new State();

    await render(<template><ImageGrid @images={{state.images}} /></template>);

    assert.dom("ul > li").exists({ count: 1 }, "starts with one item");

    state.images = [
      makeImage({ src: "a.jpg", width: 100, height: 100 }),
      makeImage({ src: "b.jpg", width: 300, height: 100 }),
      makeImage({ src: "c.jpg", width: 200, height: 200 }),
    ];
    await settled();

    assert.dom("ul > li").exists({ count: 3 }, "updates to three items");

    const items = getRootElement().querySelectorAll<HTMLLIElement>("ul > li");

    assert.strictEqual(items[1]!.style.aspectRatio, "3 / 1");
    assert.strictEqual(items[2]!.style.aspectRatio, "1 / 1");
  });

  test("it keys each list item by src so stable items are not re-created", async function (assert) {
    class State {
      @tracked images: Image[] = [
        makeImage({ src: "stable.jpg" }),
        makeImage({ src: "removable.jpg" }),
      ];
    }

    const state = new State();

    await render(
      <template>
        <ImageGrid @images={{state.images}} as |image|>
          <span data-test-src={{image.src}}>{{image.src}}</span>
        </ImageGrid>
      </template>,
    );

    const stableBefore = getRootElement().querySelector('[data-test-src="stable.jpg"]');

    assert.ok(stableBefore, "stable item exists before update");

    state.images = [makeImage({ src: "stable.jpg" })];
    await settled();

    assert.dom("ul > li").exists({ count: 1 }, "removable item is gone");

    const stableAfter = getRootElement().querySelector('[data-test-src="stable.jpg"]');

    assert.strictEqual(
      stableAfter,
      stableBefore,
      "stable item DOM node is preserved via src-based keying",
    );
  });

  test("it installs the balance-rows modifier which tags items with data-row", async function (assert) {
    const images: Image[] = [
      makeImage({ src: "a.jpg", width: 100, height: 100 }),
      makeImage({ src: "b.jpg", width: 100, height: 100 }),
    ];

    await render(<template><ImageGrid @images={{images}} /></template>);

    const items = getRootElement().querySelectorAll<HTMLLIElement>("ul > li");

    items.forEach((item, index) => {
      assert.notStrictEqual(
        item.dataset["row"],
        undefined,
        `item ${index} has a data-row attribute set by the modifier`,
      );
    });
  });

  // Layout tests. These drive the balance-rows modifier deterministically
  // by pinning the container's width, padding, gap, and --row-height via
  // inline styles (splattributes → <ul>). That removes every environmental
  // knob that would otherwise make pixel-level assertions flaky:
  //
  // - width:500px       fixes containerWidth
  // - padding:0         makes containerWidth match width exactly
  // - gap:10px          fixes gapWidth independent of root font-size
  // - --row-height:100px cascades into the <li>'s CSS height
  //
  // With these pinned, every item's natural width is
  //   rowHeight * (image.width / image.height)
  // which makes greedy row packing deterministic, and all scale math in
  // balance-rows.ts becomes reproducible.
  //
  // Tolerance: the modifier pre-subtracts ROW_SAFETY_MARGIN_PX (1px) from
  // `available` to avoid floating-point wrap, so item widths are ~0.25%
  // under "perfectly fills the row". We assert with small epsilon tolerances
  // rather than exact equality.
  module("layout", function () {
    const FIXED_STYLE = "width:500px;padding:0;gap:10px;--row-height:100px;box-sizing:border-box;";
    const CONTAINER_WIDTH = 500;
    const GAP = 10;
    const ROW_HEIGHT = 100;
    const SAFETY_MARGIN = 1; // ROW_SAFETY_MARGIN_PX in balance-rows.ts
    // clientWidth/clientHeight round to integers, and the modifier itself
    // pre-subtracts 1px of safety margin before scaling, so allow ~1.5px
    // of slack on any pixel-level equality check.
    const EPSILON = 1.5;

    function rowsOf(items: NodeListOf<HTMLLIElement>): number[] {
      return Array.from(items).map((item) => Number(item.dataset["row"] ?? -1));
    }

    // Use clientWidth/clientHeight rather than getBoundingClientRect here:
    // Ember's test container is rendered at transform: scale(0.5), which
    // halves getBoundingClientRect() values. clientWidth/clientHeight report
    // the unscaled layout-box dimensions — the same values the modifier
    // itself reads — so assertions stay in the coordinate space the layout
    // math actually operates in.
    function widthsOf(items: NodeListOf<HTMLLIElement>): number[] {
      return Array.from(items).map((item) => item.clientWidth);
    }

    function heightsOf(items: NodeListOf<HTMLLIElement>): number[] {
      return Array.from(items).map((item) => item.clientHeight);
    }

    test("it packs a full, symmetric row of 2:1 images and stretches them to fill the container", async function (assert) {
      // Four 2:1 images. Natural width per item = 100 * 2 = 200.
      // Greedy packing: row 1 fits [0,1] (200+10+200=410 ≤ 500, +10+200=620 > 500).
      // Row 2 fits [2,3] by the same math. Both rows have identical content,
      // so last-row fill triggers and every item is scaled identically.
      const images: Image[] = [
        makeImage({ src: "a.jpg", width: 200, height: 100 }),
        makeImage({ src: "b.jpg", width: 200, height: 100 }),
        makeImage({ src: "c.jpg", width: 200, height: 100 }),
        makeImage({ src: "d.jpg", width: 200, height: 100 }),
      ];

      await render(<template><ImageGrid @images={{images}} style={{FIXED_STYLE}} /></template>);

      const items = getRootElement().querySelectorAll<HTMLLIElement>("ul > li");

      assert.deepEqual(rowsOf(items), [0, 0, 1, 1], "packs into two rows of two");

      // scale = (500 - 10 - 1) / (200 + 200) = 489 / 400 = 1.2225
      // item width = 200 * 1.2225 = 244.5
      // item height = 100 * 1.2225 = 122.25
      const expectedWidth = 244.5;
      const expectedHeight = 122.25;

      widthsOf(items).forEach((w, i) => {
        assert.ok(Math.abs(w - expectedWidth) < EPSILON, `item ${i} width ${w} ≈ ${expectedWidth}`);
      });
      heightsOf(items).forEach((h, i) => {
        assert.ok(
          Math.abs(h - expectedHeight) < EPSILON,
          `item ${i} height ${h} ≈ ${expectedHeight}`,
        );
      });

      // Row invariant: sum of item widths + gaps = containerWidth - safety margin.
      // Row 1 total = 244.5 + 10 + 244.5 = 499 = 500 - 1. ✓
      const row1Total = items[0]!.clientWidth + GAP + items[1]!.clientWidth;

      assert.ok(
        Math.abs(row1Total - (CONTAINER_WIDTH - SAFETY_MARGIN)) < EPSILON,
        `row 1 total width ${row1Total} fills container minus safety margin`,
      );
    });

    test("it leaves a sparse last row unfilled when it would be more than 150% of the tallest row above", async function (assert) {
      // Three 2:1 images. Natural width per item = 200.
      // Greedy packing: row 1 [0,1] (200+10+200=410 ≤ 500). Adding item 2
      // would be 620 > 500, so row 2 = [2]. That last row has one item
      // whose scaledHeight would be 100 * (499/200) = 249.5 — way more
      // than 150% of row 1's 122.25. shouldLastRowFill bails and the last
      // item is NOT stretched to 499px. Instead applyRowStyles writes the
      // fallback height (minScaledHeight = 122.25) and leaves width alone.
      // Because aspect-ratio is still on the <li>, the browser resolves
      // the width from height × ratio = 122.25 × 2 = 244.5 — the same
      // pixel width as row 0 items, but without the inline style.width
      // write that row 0 gets.
      const images: Image[] = [
        makeImage({ src: "a.jpg", width: 200, height: 100 }),
        makeImage({ src: "b.jpg", width: 200, height: 100 }),
        makeImage({ src: "c.jpg", width: 200, height: 100 }),
      ];

      await render(<template><ImageGrid @images={{images}} style={{FIXED_STYLE}} /></template>);

      const items = getRootElement().querySelectorAll<HTMLLIElement>("ul > li");

      assert.deepEqual(rowsOf(items), [0, 0, 1], "packs two items on row 0 and one on row 1");

      const widths = widthsOf(items);
      const heights = heightsOf(items);

      // Row 0 fills: scale 1.2225, width 244.5, height 122.25.
      assert.ok(
        Math.abs(widths[0]! - 244.5) < EPSILON,
        `row 0 item 0 width ${widths[0]} ≈ 244.5 (filled)`,
      );
      assert.ok(
        Math.abs(widths[1]! - 244.5) < EPSILON,
        `row 0 item 1 width ${widths[1]} ≈ 244.5 (filled)`,
      );

      // Row 1 item is NOT stretched to fill — inline style.width is never
      // set on it, unlike row 0. Verify that distinction at the style level.
      // The exact value is a calc() expression (percentage-based), so we
      // only check presence / absence rather than an exact string.
      assert.notStrictEqual(
        items[0]!.style.width,
        "",
        "row 0 item has inline width written by applyRowStyles",
      );
      assert.strictEqual(
        items[2]!.style.width,
        "",
        "row 1 item has no inline width (not stretched)",
      );

      // Row 1 item gets fallback height (minScaledHeight = 122.25) and
      // the browser resolves width from aspect-ratio: 122.25 × 2 = 244.5.
      assert.ok(
        Math.abs(heights[2]! - 122.25) < EPSILON,
        `row 1 item height ${heights[2]} ≈ 122.25 (fallback to shortest row)`,
      );
      assert.ok(
        Math.abs(widths[2]! - 244.5) < EPSILON,
        `row 1 item width ${widths[2]} ≈ 244.5 (resolved from aspect-ratio × fallback height)`,
      );
    });

    test("items in the same row share a common height", async function (assert) {
      // Mixed aspect ratios in one row. Natural widths:
      //   1.5:1 → 150, 2:1 → 200, 1:1 → 100. Total 150+10+200+10+100=470 ≤ 500.
      const images: Image[] = [
        makeImage({ src: "a.jpg", width: 150, height: 100 }), // 1.5:1 → 150
        makeImage({ src: "b.jpg", width: 200, height: 100 }), // 2:1 → 200
        makeImage({ src: "c.jpg", width: 100, height: 100 }), // 1:1 → 100
      ];

      await render(<template><ImageGrid @images={{images}} style={{FIXED_STYLE}} /></template>);

      const items = getRootElement().querySelectorAll<HTMLLIElement>("ul > li");

      // All three pack on one row: 150+10+200+10+100 = 470 ≤ 500. ✓
      assert.deepEqual(rowsOf(items), [0, 0, 0], "all three items pack on one row");

      const heights = heightsOf(items);

      assert.ok(
        Math.abs(heights[0]! - heights[1]!) < EPSILON,
        `row heights 0 and 1 equal: ${heights.join(", ")}`,
      );
      assert.ok(
        Math.abs(heights[1]! - heights[2]!) < EPSILON,
        `row heights 1 and 2 equal: ${heights.join(", ")}`,
      );

      // With only one row, it's also the last row — shouldLastRowFill
      // returns true when maxOtherHeight is 0 (no other rows). So the row
      // stretches to fill: scale = (500 - 20 - 1) / (150+200+100) = 479/450.
      const scale = (CONTAINER_WIDTH - 2 * GAP - SAFETY_MARGIN) / 450;
      const widths = widthsOf(items);

      assert.ok(
        Math.abs(widths[0]! - 150 * scale) < EPSILON,
        `item 0 width ${widths[0]} ≈ ${150 * scale}`,
      );
      assert.ok(
        Math.abs(widths[1]! - 200 * scale) < EPSILON,
        `item 1 width ${widths[1]} ≈ ${200 * scale}`,
      );
      assert.ok(
        Math.abs(widths[2]! - 100 * scale) < EPSILON,
        `item 2 width ${widths[2]} ≈ ${100 * scale}`,
      );
      assert.ok(
        Math.abs(heights[0]! - ROW_HEIGHT * scale) < EPSILON,
        `row height ${heights[0]} ≈ ${ROW_HEIGHT * scale}`,
      );
    });

    test('in preserve="height" mode row heights stay pinned and only widths scale', async function (assert) {
      // Three items with natural widths summing to 460 + 2 gaps = 480, so
      // fillRatio = 480/500 = 0.96 ≥ LAST_ROW_FILL_THRESHOLD (0.95) and
      // the row stretches. (450/500 = 0.94 would fall just under the
      // threshold and leave widths unchanged.)
      //
      // @preserve="height": rows grow/shrink horizontally only and every
      // item keeps its CSS height of 100px — applyRowStyles writes width
      // but not height when preserveHeight is true.
      const images: Image[] = [
        makeImage({ src: "a.jpg", width: 150, height: 100 }), // 1.5 → 150
        makeImage({ src: "b.jpg", width: 200, height: 100 }), // 2.0 → 200
        makeImage({ src: "c.jpg", width: 110, height: 100 }), // 1.1 → 110
      ];
      const totalNatural = 150 + 200 + 110; // 460

      await render(
        <template>
          <ImageGrid @images={{images}} @preserve="height" style={{FIXED_STYLE}} />
        </template>,
      );

      const items = getRootElement().querySelectorAll<HTMLLIElement>("ul > li");

      assert.deepEqual(rowsOf(items), [0, 0, 0], "one row");

      heightsOf(items).forEach((h, i) => {
        assert.ok(
          Math.abs(h - ROW_HEIGHT) < EPSILON,
          `item ${i} height ${h} stays pinned at ${ROW_HEIGHT}px`,
        );
      });

      // Widths still scale to fill the row.
      const scale = (CONTAINER_WIDTH - 2 * GAP - SAFETY_MARGIN) / totalNatural;
      const widths = widthsOf(items);

      assert.ok(
        Math.abs(widths[0]! - 150 * scale) < EPSILON,
        `item 0 width ${widths[0]} ≈ ${150 * scale} (scaled, preserve=height)`,
      );
      assert.ok(
        Math.abs(widths[1]! - 200 * scale) < EPSILON,
        `item 1 width ${widths[1]} ≈ ${200 * scale} (scaled, preserve=height)`,
      );
      assert.ok(
        Math.abs(widths[2]! - 110 * scale) < EPSILON,
        `item 2 width ${widths[2]} ≈ ${110 * scale} (scaled, preserve=height)`,
      );
    });

    test("in @aggressive mode it redistributes items evenly across rows", async function (assert) {
      // Four 1.2:1 images (natural width 120). Greedy packing:
      // 120+10+120+10+120=380 ≤ 500, +10+120=510 > 500 → [0,1,2][3].
      // Aggressive with rowCount 2, baseCount = 2, remainder = 0 →
      // [0,1][2,3]. Different from greedy.
      const images: Image[] = [
        makeImage({ src: "a.jpg", width: 120, height: 100 }),
        makeImage({ src: "b.jpg", width: 120, height: 100 }),
        makeImage({ src: "c.jpg", width: 120, height: 100 }),
        makeImage({ src: "d.jpg", width: 120, height: 100 }),
      ];

      await render(
        <template>
          <ImageGrid @images={{images}} @aggressive={{true}} style={{FIXED_STYLE}} />
        </template>,
      );

      const items = getRootElement().querySelectorAll<HTMLLIElement>("ul > li");

      assert.deepEqual(
        rowsOf(items),
        [0, 0, 1, 1],
        "aggressive redistributes 3+1 greedy packing to 2+2",
      );
    });

    test("non-aggressive (default) greedy packing leaves the last item on its own row when it doesn\u2019t fit", async function (assert) {
      // Same 4 items as the aggressive test but without @aggressive, to
      // prove the difference. Greedy packing: [0,1,2] (natural 380 ≤ 500),
      // then row 2 = [3] (adding would be 510 > 500).
      const images: Image[] = [
        makeImage({ src: "a.jpg", width: 120, height: 100 }),
        makeImage({ src: "b.jpg", width: 120, height: 100 }),
        makeImage({ src: "c.jpg", width: 120, height: 100 }),
        makeImage({ src: "d.jpg", width: 120, height: 100 }),
      ];

      await render(<template><ImageGrid @images={{images}} style={{FIXED_STYLE}} /></template>);

      const items = getRootElement().querySelectorAll<HTMLLIElement>("ul > li");

      assert.deepEqual(
        rowsOf(items),
        [0, 0, 0, 1],
        "greedy packs three items on row 0 and orphans the fourth",
      );
    });

    test("it rebalances when the container width changes", async function (assert) {
      // Start at 500px with 3 items of 1.5:1 ratio (natural width 150).
      // Row 0: [0,1,2] (150+10+150+10+150 = 470 ≤ 500). One row.
      // Shrink to 320px: 150+10+150=310 ≤ 320, +10+150=470 > 320 →
      // [0,1][2]. Two rows.
      class State {
        @tracked style = "width:500px;padding:0;gap:10px;--row-height:100px;";
      }

      const state = new State();

      const images: Image[] = [
        makeImage({ src: "a.jpg", width: 150, height: 100 }),
        makeImage({ src: "b.jpg", width: 150, height: 100 }),
        makeImage({ src: "c.jpg", width: 150, height: 100 }),
      ];

      await render(<template><ImageGrid @images={{images}} style={{state.style}} /></template>);

      let items = getRootElement().querySelectorAll<HTMLLIElement>("ul > li");

      assert.deepEqual(rowsOf(items), [0, 0, 0], "at 500px all three items fit on one row");

      state.style = "width:320px;padding:0;gap:10px;--row-height:100px;";
      await settled();
      // The ResizeObserver delivers the width change asynchronously; wait
      // for the resulting balance() call to promote the third item to a
      // second row before asserting.
      await waitUntil(() => {
        const li = getRootElement().querySelectorAll<HTMLLIElement>("ul > li");

        return li[2]?.dataset["row"] === "1";
      });

      items = getRootElement().querySelectorAll<HTMLLIElement>("ul > li");
      assert.deepEqual(rowsOf(items), [0, 0, 1], "at 320px the row splits to [0,1] and [2]");
    });
  });
});
