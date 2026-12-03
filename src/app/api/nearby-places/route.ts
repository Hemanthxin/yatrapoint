import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { and, inArray, or, sql } from "drizzle-orm";
import { db } from "@/lib/db";
import { places } from "@/lib/db/schema";
import { haversineKm } from "@/lib/geo";
import { isVisiblePlace } from "@/lib/place-visibility";
import { PLACE_KINDS, hasKind, kindsOf, notPermanentlyClosed } from "@/lib/queries/places";

export const runtime = "nodejs";

// Curated places WITHIN a radius of the user, nearest first.
//
// This used to union three overlapping tables and then de-duplicate the result,
// which is how the same place kept appearing two or three times in one list. It
// now reads the single `places` catalogue, so a place can only be returned
// once — the duplication is gone structurally rather than filtered out.
const querySchema = z.object({
  lat: z.coerce.number().finite().gte(-90).lte(90),
  lng: z.coerce.number().finite().gte(-180).lte(180),
  radiusKm: z.coerce.number().min(1).max(400).default(30),
  limit: z.coerce.number().int().min(1).max(1200).default(24),
  // Optional comma-separated city `kind` values (e.g. "mall,market"). Applied
  // in SQL, BEFORE the distance sort and limit — without this a category like
  // malls (a few dozen citywide) gets squeezed out entirely by the nearest
  // `limit` restaurants/temples (thousands citywide) before filtering runs.
  kinds: z
    .string()
    .optional()
    .transform((v) => (v ? v.split(",").map((s) => s.trim()).filter(Boolean) : null)),
});

export interface NearPlace {
  id: string;
  name: string;
  slug: string;
  source: "city" | "destination" | "nearby";
  category: string | null;
  kind: string | null;
  area: string | null;
  imageUrl: string | null;
  latitude: string;
  longitude: string;
  distanceKm: number;
  // What the place cards show besides the name.
  shortDescription?: string;
  entryFeePerPerson?: number;
  avgCostForTwo?: number | null;
  openTime?: string | null;
  closeTime?: string | null;
  idealMinutesAtPlace?: number | null;
  googleRating?: number | null;
  googleRatingCount?: number | null;
  googleWeeklyHours?: string | null;
  googleBusinessStatus?: string | null;
}

const numeric = (v: string | null) => {
  if (v == null || String(v).trim() === "") return null;
  const n = Number(v);
  return Number.isFinite(n) ? n : null;
};

export async function GET(req: NextRequest) {
  const sp = req.nextUrl.searchParams;
  const parsed = querySchema.safeParse({
    lat: sp.get("lat"),
    lng: sp.get("lng"),
    radiusKm: sp.get("radiusKm") ?? undefined,
    limit: sp.get("limit") ?? undefined,
    kinds: sp.get("kinds") ?? undefined,
  });
  if (!parsed.success) {
    return NextResponse.json(
      { error: parsed.error.issues[0]?.message ?? "Invalid input" },
      { status: 400 }
    );
  }

  const { lat, lng, radiusKm, limit, kinds } = parsed.data;
  const centre = { lat, lng };
  // Bounding box around the user, a little wider than the radius so the corners
  // aren't clipped before the exact circular filter below.
  const dLat = radiusKm / 111 + 0.02;
  const dLng = radiusKm / (111 * Math.max(0.2, Math.cos((lat * Math.PI) / 180))) + 0.02;

  try {
    // `imageUrl` stores a full base64-encoded image inline (not a link), so
    // it's the single biggest column in this table by far. Pulling it for up
    // to 2000 bounding-box candidates just to keep `limit` of them made this
    // query take 8-20+ seconds; selecting everything EXCEPT the image here,
    // then fetching images only for the final shortlist below, keeps the
    // first query's payload small regardless of how many candidates match.
    const rows = await db
      .select({
        id: places.id,
        name: places.name,
        slug: places.slug,
        category: places.category,
        cityKind: places.cityKind,
        placeType: places.placeType,
        kinds: places.kinds,
        district: places.district,
        state: places.state,
        baseCity: places.baseCity,
        area: places.area,
        city: places.city,
        latitude: places.latitude,
        longitude: places.longitude,
        googleBusinessStatus: places.googleBusinessStatus,
      })
      .from(places)
      .where(
        and(
          notPermanentlyClosed,
          sql`${places.isHidden} = false`,
          sql`CAST(${places.latitude} AS double precision) BETWEEN ${lat - dLat} AND ${lat + dLat}`,
          sql`CAST(${places.longitude} AS double precision) BETWEEN ${lng - dLng} AND ${lng + dLng}`,
          // A `kinds` filter targets the city taxonomy, so it must also let
          // through destinations and day trips, which have no city kind.
          kinds
            ? or(
                inArray(places.cityKind, kinds),
                hasKind(PLACE_KINDS.destination),
                hasKind(PLACE_KINDS.dayTrip)
              )
            : undefined
        )
      )
      // Nearest first IN SQL. Without this the 2000-row cap kept an arbitrary
      // 2000 of a dense city's places, so the ones actually next door could be
      // missing before the distance sort below ever ran.
      .orderBy(
        sql`power(CAST(${places.latitude} AS double precision) - ${lat}, 2) + power((CAST(${places.longitude} AS double precision) - ${lng}) * ${Math.cos((lat * Math.PI) / 180)}, 2)`
      )
      .limit(2000);

    // The place's most specific catalogue decides which detail page it links
    // to: a destination page is richer than a day-trip page, which is richer
    // than a city listing.
    const sourceOf = (p: (typeof rows)[number]): NearPlace["source"] => {
      const k = kindsOf(p);
      if (k.includes(PLACE_KINDS.destination)) return "destination";
      if (k.includes(PLACE_KINDS.dayTrip)) return "nearby";
      return "city";
    };

    const all: NearPlace[] = [];
    for (const r of rows) {
      const la = numeric(r.latitude);
      const lo = numeric(r.longitude);
      if (la == null || lo == null) continue;
      if (!isVisiblePlace(r)) continue;
      const source = sourceOf(r);
      all.push({
        id: r.id,
        name: r.name,
        slug: r.slug,
        source,
        category: r.category,
        kind: r.cityKind ?? r.placeType ?? null,
        area:
          source === "destination"
            ? [r.district, r.state].filter(Boolean).join(", ") || null
            : source === "nearby"
            ? `From ${r.baseCity ?? "Bangalore"}`
            : r.area || r.city || null,
        imageUrl: null,
        latitude: r.latitude!,
        longitude: r.longitude!,
        distanceKm: haversineKm(centre, { lat: la, lng: lo }),
      });
    }

    const result = all
      .filter((p) => p.distanceKm <= radiusKm)
      .sort((a, b) => a.distanceKm - b.distanceKm)
      .slice(0, limit);

    // Images only ever get fetched for the final shortlist, not the up-to-2000
    // bounding-box candidates above — that's the whole point of the split.
    // And inline (base64) ones only for the nearest 60: hundreds of them can
    // exceed the database's response limit and fail the whole list. Plain links
    // are small, so every place keeps those.
    if (result.length > 0) {
      const inline = result.slice(0, 60).map((p) => p.id);
      const imageRows = await db
        .select({
          id: places.id,
          shortDescription: places.shortDescription,
          entryFeePerPerson: places.entryFeePerPerson,
          avgCostForTwo: places.avgCostForTwo,
          openTime: places.openTime,
          closeTime: places.closeTime,
          idealMinutesAtPlace: places.idealMinutesAtPlace,
          googleRating: places.googleRating,
          googleRatingCount: places.googleRatingCount,
          googleWeeklyHours: places.googleWeeklyHours,
          googleBusinessStatus: places.googleBusinessStatus,
          imageUrl: sql<string | null>`CASE WHEN length(${places.imageUrl}) < 2000 OR ${inArray(places.id, inline)} THEN ${places.imageUrl} END`,
        })
        .from(places)
        .where(inArray(places.id, result.map((p) => p.id)));
      const extraById = new Map(imageRows.map((r) => [r.id, r]));
      for (const p of result) Object.assign(p, extraById.get(p.id));
    }

    return NextResponse.json({ ok: true, count: result.length, places: result });
  } catch (err) {
    return NextResponse.json(
      { ok: false, error: err instanceof Error ? err.message : "Query failed" },
      { status: 500 }
    );
  }
}
