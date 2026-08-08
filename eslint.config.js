/**
 * This config simultaneously supports apps, libraries, typescript, etc.
 *
 * but in a way that abstracts the dependencies and configuration
 * out of your project.
 *
 * Handles: (G)TS + (G)JS, QUnit, Supporting Node files
 *          for apps and libraries
 */
import { configs } from "@nullvoxpopuli/eslint-configs";

export default [
  ...configs.ember(import.meta.dirname),
  // your modifications here
  // see: https://eslint.org/docs/user-guide/configuring/configuration-files#how-do-overrides-work
  {
    // Non-null assertions on DOM queries (e.g. `items[0]!`) are idiomatic in
    // rendering tests, where the element is known to exist by construction.
    files: ["tests/**/*.{gts,gjs,ts,js}"],
    rules: {
      "@typescript-eslint/no-non-null-assertion": "off",
    },
  },
  {
    // eslint's plain-TypeScript program can't resolve types across `.gts`
    // module boundaries the way glint can, so wiring an imported template
    // component into the strict resolver's module map reads as an unsafe
    // assignment. The build and `lint:types` (glint) type-check this properly.
    files: ["demo-app/**/*.{gts,gjs,ts,js}"],
    rules: {
      "@typescript-eslint/no-unsafe-assignment": "off",
    },
  },
];
