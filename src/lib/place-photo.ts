import { getTableColumns, sql, type SQL } from "drizzle-orm";
import { places, placeImages } from "@/lib/db/schema";

// Most place photos are stored in the database as `data:` text, 100-300 KB each.
// Selecting that column for a list put every photo inside the page itself:
// /destinations was a 21 MB document. Lists select these expressions instead,
// which turn a stored photo into a short link to /api/place-photo, so the page
// stays small and the browser fetches only the photos that scroll into view.
//
// `v` is the stored size, so replacing a photo changes its link and the old copy
// kept by browsers and the CDN is never shown again.
export const PLACE_PHOTO_PATH = "/api/place-photo";

export const placePhoto: SQL<string | null> = sql<string | null>`CASE WHEN left(${places.imageUrl}, 5) = 'data:'
  THEN '/api/place-photo/' || ${places.id} || '?v=' || octet_length(${places.imageUrl})
  ELSE ${places.imageUrl} END`;

export const galleryPhoto = sql<string>`CASE WHEN left(${placeImages.url}, 5) = 'data:'
  THEN '/api/place-photo/gallery/' || ${placeImages.id} || '?v=' || octet_length(${placeImages.url})
  ELSE ${placeImages.url} END`;

/** Every `places` column, with the photo as a link. Use instead of `select()`. */
export const PLACE_COLUMNS = { ...getTableColumns(places), imageUrl: placePhoto };
