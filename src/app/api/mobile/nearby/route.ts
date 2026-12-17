import { NextRequest } from "next/server";
import { GET as nearbyPlaces } from "@/app/api/nearby-places/route";
import { isDataUrl, mediaLink, siteOrigin } from "@/lib/mobile/media";
import { fail, ok } from "@/lib/mobile/http";

export const runtime = "nodejs";

// The website's nearby-places lookup, with photo links instead of inline photo
// text: 60 places came to 2.2 MB, most of it photos.
export async function GET(req: Request) {
  const origin = siteOrigin(req);
  const inner = new NextRequest(new URL(`/api/nearby-places${new URL(req.url).search}`, origin));
  const res = await nearbyPlaces(inner);
  const data = (await res.json()) as { ok?: boolean; places?: { id: string; imageUrl: string | null }[]; error?: string };
  if (!res.ok || !data.places) return fail(data.error ?? "Could not load nearby places.", res.status || 500);
  for (const p of data.places) {
    if (isDataUrl(p.imageUrl)) p.imageUrl = mediaLink(origin, `place/${p.id}`);
  }
  return ok(data);
}
