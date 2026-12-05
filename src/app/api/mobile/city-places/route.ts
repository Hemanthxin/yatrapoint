import { listCityPlacesByKinds, listPopularCityPlaces, searchCityPlaces } from "@/lib/queries/city-places";
import { cityPlaceCard } from "@/lib/mobile/shape";
import { ok, strParam } from "@/lib/mobile/http";

export const runtime = "nodejs";

/** Places in Bengaluru: ?kind=a,b filters by kind, ?q= searches. */
export async function GET(req: Request) {
  const url = new URL(req.url);
  const q = strParam(url, "q");
  const kinds = (strParam(url, "kind") ?? "").split(",").map((s) => s.trim()).filter(Boolean);
  const rows = q
    ? await searchCityPlaces(q, 40)
    : kinds.length
      ? await listCityPlacesByKinds(kinds, 200)
      : await listPopularCityPlaces(200);
  const items = rows.map((c) => cityPlaceCard(req, c));
  const kindCounts = new Map<string, number>();
  for (const i of items) if (i.kind) kindCounts.set(i.kind, (kindCounts.get(i.kind) ?? 0) + 1);
  return ok({ items, kinds: [...kindCounts.entries()].sort((a, b) => b[1] - a[1]).map(([k]) => k) });
}
