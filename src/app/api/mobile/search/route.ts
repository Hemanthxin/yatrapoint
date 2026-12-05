import { listDestinations } from "@/lib/queries/destinations";
import { searchNearby } from "@/lib/queries/nearby";
import { searchCityPlaces } from "@/lib/queries/city-places";
import { cityPlaceCard, dayTripCard, destinationCard } from "@/lib/mobile/shape";
import { ok, strParam } from "@/lib/mobile/http";

export const runtime = "nodejs";

export async function GET(req: Request) {
  const q = strParam(new URL(req.url), "q");
  if (!q || q.length < 2) return ok({ destinations: [], dayTrips: [], cityPlaces: [] });
  const [d, n, c] = await Promise.all([
    listDestinations({ query: q, limit: 20 }),
    searchNearby(q, 10),
    searchCityPlaces(q, 10),
  ]);
  return ok({
    destinations: d.map((x) => destinationCard(req, x)),
    dayTrips: n.map((x) => dayTripCard(req, x)),
    cityPlaces: c.map((x) => cityPlaceCard(req, x)),
  });
}
