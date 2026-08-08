/**
 * The minimal shape ImageGrid needs to lay an image out. `src` renders it;
 * `width` and `height` drive the row-balancing math and the per-item
 * aspect ratio. Both dimensions are optional because they are often not
 * known until the image loads. Consumers that carry richer data (a name,
 * upload state, and so on) pass their own items through `@items` and
 * `@key` instead of widening this type.
 */
export interface Image {
  src: string;
  /** Pixel width. Undefined until the image dimensions are known. */
  width?: number;
  /** Pixel height. Undefined until the image dimensions are known. */
  height?: number;
}
