import { hotelCities, listHotels } from "@/lib/queries/hotels";
import { hotelCard } from "@/lib/mobile/shape";
import { intParam, ok, strParam } from "@/lib/mobile/http";

export const runtime = "nodejs";

const SORTS = ["price", "-price", "rating", "popular"] as const;

export async function GET(req: Request) {
  const url = new URL(req.url);
  const sort = strParam(url, "sort");
  const page = Math.max(1, intParam(url, "page", 1)!);
  const [res, cities] = await Promise.all([
    listHotels({
      q: strParam(url, "q"),
      city: strParam(url, "city"),
      maxPrice: intParam(url, "maxPrice"),
      minRating: intParam(url, "minRating"),
      sort: SORTS.includes(sort as (typeof SORTS)[number]) ? (sort as (typeof SORTS)[number]) : "popular",
      page,
      pageSize: 20,
    }),
    page === 1 ? hotelCities(30) : Promise.resolve(undefined),
  ]);
  return ok({
    items: res.rows.map(hotelCard),
    total: res.total,
    page: res.page,
    hasMore: res.page < res.pages,
    ...(cities ? { cities } : {}),
  });
}
