/**
 * Type declarations for the co-located CSS Module. The build (tsdown via
 * @tsdown/css, and vite in tests) generates the scoped class-name map at
 * build time; this file tells TypeScript what that default export looks
 * like. Keys are camelCased to match `localsConvention: "camelCase"` in
 * both build configs.
 */
declare const styles: {
  readonly imageGrid: string;
  readonly uploading: string;
};

export default styles;
