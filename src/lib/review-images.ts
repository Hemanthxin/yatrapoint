// Shared by the review form, its server action and the photo route.
export const MAX_REVIEW_IMAGES = 3;
export const MAX_REVIEW_IMAGE_CHARS = 900_000; // ~650 KB; the form's resize lands far below
export const REVIEW_IMAGE_RE = /^data:(image\/(?:jpeg|png|webp));base64,([A-Za-z0-9+/]+=*)$/;

// A photo in a saved review: one already stored (its position) or a new one.
export type ReviewImageInput = { keep: number } | { data: string };
