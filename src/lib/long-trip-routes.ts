import { sql } from "drizzle-orm";
import { db } from "@/lib/db";
import { places } from "@/lib/db/schema";
import { haversineKm } from "@/lib/geo";
import routes from "@/lib/data/long-trip-routes.json";

// Pins and driving route for each curated road trip, worked out offline by
// scripts/geocode-long-trips.ts (OpenStreetMap + OSRM) from the same text the
// itinerary shows. Stops keep the day and line they came from.

export const BASE_POINT = { lat: 12.9716, lng: 77.5946, name: "Bangalore" };

export interface RouteStop {
  day: number;
  /** Index of the itinerary line within its day. */
  item: number;
  name: string;
  lat: number;
  lng: number;
  kind: "place" | "town";
}
interface Leg {
  km: number;
  min: number;
}
interface StoredRoute {
  stops: RouteStop[];
  legs: Leg[];
  geometry: [number, number][];
  totalKm: number | null;
  driveMin: number | null;
}

export interface CatalogueMatch {
  id: string;
  href: string | null;
  image: string | null;
  summary: string | null;
  timings: string | null;
  entryFee: number | null;
  hours: number | null;
}

export interface TripStopView extends RouteStop {
  /** 1-based number on the map. */
  n: number;
  /** Drive from the previous pin (Bangalore for the first). */
  driveKm: number | null;
  driveMin: number | null;
  mapsUrl: string;
  place: CatalogueMatch | null;
}

export interface TripDayRoute {
  day: number;
  driveKm: number;
  driveMin: number;
  /** Google Maps driving links; long days are split so every link opens on phones. */
  navigate: { label: string; url: string }[];
}

export interface TripRouteView {
  stops: TripStopView[];
  days: TripDayRoute[];
  geometry: [number, number][];
  totalKm: number | null;
  driveMin: number | null;
  returnLeg: Leg | null;
  fullRouteUrl: string;
}

const ALL = routes as unknown as Record<string, StoredRoute>;

const ll = (p: { lat: number; lng: number }) => `${p.lat},${p.lng}`;

/** A pin in Google Maps, by coordinates so it is exactly where the map shows. */
export const pinUrl = (p: { lat: number; lng: number; name: string }) =>
  `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(ll(p))}`;

/**
 * Driving directions through `points` in order. Without an origin Google
 * starts from where the phone is, which is what a driver wants each morning.
 */
export function directionsUrl(points: { lat: number; lng: number }[], origin?: { lat: number; lng: number }) {
  const p = new URLSearchParams({ api: "1", travelmode: "driving", destination: ll(points[points.length - 1]) });
  if (origin) p.set("origin", ll(origin));
  const via = points.slice(0, -1);
  if (via.length) p.set("waypoints", via.map(ll).join("|"));
  return `https://www.google.com/maps/dir/?${p.toString()}`;
}

// Google opens at most 3 waypoints in a phone browser, so a link carries up to
// 4 points (3 via + the destination).
const PER_LINK = 4;

function chunks<T>(xs: T[], n: number): T[][] {
  const out: T[][] = [];
  for (let i = 0; i < xs.length; i += n) out.push(xs.slice(i, i + n));
  return out;
}

function placeHref(kinds: string, slug: string): string | null {
  const k = kinds.split(",");
  if (k.includes("destination")) return `/destinations/${encodeURIComponent(slug)}`;
  if (k.includes("day-trip")) return `/one-day-trips/${encodeURIComponent(slug)}`;
  if (k.includes("city")) return `/explore-bangalore/${encodeURIComponent(slug)}`;
  return null;
}

/** Saafera catalogue entries with the same name within 20 km of a pin. */
async function matchCatalogue(stops: RouteStop[]): Promise<Map<string, CatalogueMatch>> {
  const names = [...new Set(stops.filter((s) => s.kind === "place").map((s) => s.name.toLowerCase()))];
  const found = new Map<string, CatalogueMatch>();
  if (!names.length) return found;
  try {
    const rows = await db
      .select({
        id: places.id,
        slug: places.slug,
        kinds: places.kinds,
        name: places.name,
        lat: places.latitude,
        lng: places.longitude,
        short: places.shortDescription,
        image: places.imageUrl,
        timings: places.openingTimings,
        fee: places.entryFeePerPerson,
        hours: places.idealHoursAtPlace,
        hidden: places.isHidden,
      })
      .from(places)
      .where(sql`lower(${places.name}) in (${sql.join(names.map((n) => sql`${n}`), sql`, `)})`)
      .limit(200);
    for (const s of stops) {
      let best: (typeof rows)[number] | null = null;
      let bestKm = 20;
      for (const r of rows) {
        if (r.hidden || r.name.toLowerCase() !== s.name.toLowerCase()) continue;
        const d = r.lat && r.lng ? haversineKm({ lat: +r.lat, lng: +r.lng }, s) : Infinity;
        if (Number.isFinite(d) && d < bestKm) {
          best = r;
          bestKm = d;
        }
      }
      if (best) {
        found.set(`${s.day}:${s.item}`, {
          id: best.id,
          href: placeHref(best.kinds ?? "", best.slug),
          image: best.image?.startsWith("data:") ? `/api/mobile/media/place/${best.id}` : best.image,
          summary: best.short || null,
          timings: best.timings || null,
          entryFee: best.fee ?? null,
          hours: best.hours ?? null,
        });
      }
    }
  } catch {
    // The map and directions still work without catalogue details.
  }
  return found;
}

export async function getTripRoute(slug: string, totalDays: number): Promise<TripRouteView | null> {
  const r = ALL[slug];
  if (!r || r.stops.length === 0) return null;
  const matches = await matchCatalogue(r.stops);
  const legOk = r.legs.length === r.stops.length + 1;

  const stops: TripStopView[] = r.stops.map((s, i) => ({
    ...s,
    n: i + 1,
    driveKm: legOk ? r.legs[i].km : null,
    driveMin: legOk ? r.legs[i].min : null,
    mapsUrl: pinUrl(s),
    place: matches.get(`${s.day}:${s.item}`) ?? null,
  }));
  const returnLeg = legOk ? r.legs[r.legs.length - 1] : null;

  const days: TripDayRoute[] = [];
  for (let d = 1; d <= totalDays; d++) {
    const own = stops.filter((s) => s.day === d);
    const last = d === totalDays;
    const pts = [...own, ...(last ? [BASE_POINT] : [])];
    let driveKm = own.reduce((t, s) => t + (s.driveKm ?? 0), 0);
    let driveMin = own.reduce((t, s) => t + (s.driveMin ?? 0), 0);
    if (last && returnLeg) {
      driveKm += returnLeg.km;
      driveMin += returnLeg.min;
    }
    const parts = pts.length ? chunks(pts, PER_LINK) : [];
    days.push({
      day: d,
      driveKm: Math.round(driveKm),
      driveMin,
      navigate: parts.map((part, i) => ({
        label: parts.length > 1 ? `Day ${d} · part ${i + 1} of ${parts.length}` : `Day ${d}`,
        url: directionsUrl(part),
      })),
    });
  }

  // Whole trip from Bangalore, with as many stops as Google takes (9 via).
  const all = stops.map((s) => ({ lat: s.lat, lng: s.lng }));
  const step = Math.max(1, Math.ceil(all.length / 9));
  const via = all.filter((_, i) => i % step === 0).slice(0, 9);

  return {
    stops,
    days,
    geometry: r.geometry,
    totalKm: r.totalKm,
    driveMin: r.driveMin,
    returnLeg,
    fullRouteUrl: directionsUrl([...via, BASE_POINT], BASE_POINT),
  };
}

export function fmtDrive(min: number | null | undefined): string {
  if (min == null) return "";
  const h = Math.floor(min / 60);
  const m = min % 60;
  return h ? `${h} h${m ? ` ${m} min` : ""}` : `${m} min`;
}
