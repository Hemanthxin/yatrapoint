import { getLongTripBySlug, listSavedLongTripIds } from "@/lib/queries/long-trips";
import { mobileUserFromRequest } from "@/lib/mobile/token";
import { longTripDetail } from "@/lib/mobile/shape";
import { fail, ok } from "@/lib/mobile/http";

export const runtime = "nodejs";

export async function GET(req: Request, { params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  const trip = await getLongTripBySlug(slug);
  if (!trip) return fail("Trip not found.", 404);
  const user = await mobileUserFromRequest(req);
  const saved = user ? (await listSavedLongTripIds(user.id)).has(trip.id) : false;
  return ok({ trip: longTripDetail(trip, saved) });
}
