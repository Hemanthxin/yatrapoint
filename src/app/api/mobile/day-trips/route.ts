import { listNearby } from "@/lib/queries/nearby";
import { dayTripCard } from "@/lib/mobile/shape";
import { intParam, ok, strParam } from "@/lib/mobile/http";

export const runtime = "nodejs";

export async function GET(req: Request) {
  const url = new URL(req.url);
  const rows = await listNearby({
    baseCity: strParam(url, "baseCity"),
    category: strParam(url, "category"),
    maxDistanceKm: intParam(url, "maxKm"),
    limit: Math.min(200, intParam(url, "limit", 120)!),
  });
  return ok({ items: rows.map((n) => dayTripCard(req, n)) });
}
