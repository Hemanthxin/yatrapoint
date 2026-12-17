import { db } from "@/lib/db";
import { listNearbyPoi } from "@/lib/queries/nearby-poi";
import { fail, intParam, ok } from "@/lib/mobile/http";
import { isDataUrl, mediaLink, siteOrigin } from "@/lib/mobile/media";

export const runtime = "nodejs";

// Food and shopping near a point, from Saafera's own catalogue (the same rows the
// website's place page lists), with photo links in place of inline photos.
export async function GET(req: Request) {
  const url = new URL(req.url);
  const lat = Number(url.searchParams.get("lat"));
  const lng = Number(url.searchParams.get("lng"));
  if (!Number.isFinite(lat) || !Number.isFinite(lng)) return fail("Missing location.");
  const radiusKm = Math.min(20, Math.max(1, intParam(url, "radiusKm", 5) ?? 5));

  const origin = siteOrigin(req);
  const { food, shopping } = await listNearbyPoi(db, lat, lng, radiusKm, 40);
  const slim = <T extends { osmId: string; imageUrl: string | null }>(list: T[]) =>
    list.map((p) => ({ ...p, imageUrl: isDataUrl(p.imageUrl) ? mediaLink(origin, `place/${p.osmId}`) : p.imageUrl }));
  return ok({ food: slim(food), shopping: slim(shopping) });
}
