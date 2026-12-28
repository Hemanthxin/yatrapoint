import { getLongTripBySlug, listSavedLongTripIds } from "@/lib/queries/long-trips";
import { mobileUserFromRequest } from "@/lib/mobile/token";
import { longTripDetail } from "@/lib/mobile/shape";
import { fail, ok } from "@/lib/mobile/http";
import { siteOrigin } from "@/lib/mobile/media";
import { getTripRoute } from "@/lib/long-trip-routes";

export const runtime = "nodejs";

export async function GET(req: Request, { params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  const trip = await getLongTripBySlug(slug);
  if (!trip) return fail("Trip not found.", 404);
  const user = await mobileUserFromRequest(req);
  const saved = user ? (await listSavedLongTripIds(user.id)).has(trip.id) : false;
  // Pins, driving legs and Google Maps links for the route map; photo links made absolute.
  const route = await getTripRoute(trip.slug, trip.days);
  if (route) {
    const origin = siteOrigin(req);
    for (const st of route.stops) {
      if (st.place?.image?.startsWith("/")) st.place.image = origin + st.place.image;
      if (st.place?.href) st.place.href = origin + st.place.href;
    }
  }
  return ok({ trip: longTripDetail(trip, saved), route });
}
