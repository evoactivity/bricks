// The demo imports the shipped plain stylesheet as a side effect. A consuming
// app gets this ambient declaration from its own bundler (e.g. vite/client);
// the demo declares it here so `import "bricks/image-grid.css"` type-checks.
// Co-located `*.module.css.d.ts` files still win for CSS Modules, since
// file-based resolution takes precedence over this wildcard.
declare module "*.css";
