import { defineConfig } from "tsdown";

import { ember } from "@nullvoxpopuli/ember-rolldown";

export default defineConfig({
  entry: ["./src/index.ts"],
  // The published declarations need `isolatedDeclarations`, but the root
  // tsconfig also covers the tests (for the editor and eslint) where that
  // constraint doesn't belong. tsconfig.build.json narrows the build to
  // `src` and turns isolated declarations on.
  tsconfig: "./tsconfig.build.json",
  plugins: [ember()],
  // Co-located `*.module.css` files are CSS Modules. `inject` keeps the
  // `import "./style.css"` in the built JS so consuming apps pull the
  // styles in through the module graph. `localsConvention: camelCase`
  // exposes `.image-grid` as `styles.imageGrid`, matching the vite test
  // build so the component resolves the class name the same way in both.
  css: {
    inject: true,
    modules: { localsConvention: "camelCase" },
  },
  attw: { profile: "esm-only" },
  publint: true,
});
