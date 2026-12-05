import { countDestinations, listDestinations, listStates, resolveDistrictOptions, type DestinationFilters } from "@/lib/queries/destinations";
import { destinationCard } from "@/lib/mobile/shape";
import { intParam, ok, strParam } from "@/lib/mobile/http";

export const runtime = "nodejs";

const PAGE = 20;

export async function GET(req: Request) {
  const url = new URL(req.url);
  const page = Math.max(1, intParam(url, "page", 1)!);
  const hidden = url.searchParams.get("hidden");
  const filters: DestinationFilters = {
    category: strParam(url, "category"),
    state: strParam(url, "state"),
    district: strParam(url, "district"),
    query: strParam(url, "q"),
    maxBudgetPerDay: intParam(url, "maxBudget"),
    isHidden: hidden === "1" ? true : undefined,
    limit: PAGE,
    offset: (page - 1) * PAGE,
  };
  const districts = await resolveDistrictOptions(filters);
  const [rows, total, states] = await Promise.all([
    listDestinations(filters, districts),
    countDestinations(filters, districts),
    page === 1 ? listStates() : Promise.resolve(undefined),
  ]);
  return ok({
    items: rows.map((d) => destinationCard(req, d)),
    total,
    page,
    hasMore: page * PAGE < total,
    ...(states ? { states } : {}),
  });
}
