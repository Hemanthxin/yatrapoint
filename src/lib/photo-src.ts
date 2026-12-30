// Client-safe helpers for links made by lib/place-photo.ts.
const PREFIX = "/api/place-photo/";

/** Widths /api/place-photo will make. Anything else gets the largest. */
export const PHOTO_WIDTHS = [480, 960, 1600] as const;

export const photoAt = (src: string, w: (typeof PHOTO_WIDTHS)[number]) =>
  src.startsWith(PREFIX) ? `${src}${src.includes("?") ? "&" : "?"}w=${w}` : src;

/** `srcSet` for a stored place photo; undefined for any other image. */
export const photoSrcSet = (src: string) =>
  src.startsWith(PREFIX) ? PHOTO_WIDTHS.map((w) => `${photoAt(src, w)} ${w}w`).join(", ") : undefined;
