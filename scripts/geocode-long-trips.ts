// Builds src/lib/data/long-trip-routes.json: a pin for every real place in the
// curated road trips (seed-long-trips.ts) plus the driving route between them,
// so a road trip page can show a proper map and per-day Google Maps routes.
//
// Free text is classified first: travel lines ("Bangalore → Ooty", "Drive to
// Thekkady") pin their destination, "<Town> sightseeing" pins the town, and
// activities (Check-in, Shopping, Boating…) get no pin. Each place is looked up
// with Photon (OpenStreetMap search) biased to the previous stop, so
// "Botanical Garden" on an Ooty trip is Ooty's. Routes come from OSRM.
//
// Network only, no database. Re-run after editing the seed:
//   npx tsx scripts/geocode-long-trips.ts [cacheFile]
import fs from "node:fs";
import path from "node:path";
import { longTripSeeds } from "../src/lib/db/seed-long-trips";

type Pt = { lat: number; lng: number };
type Stop = { day: number; item: number; name: string; lat: number; lng: number; kind: "place" | "town" };

const UA = { "User-Agent": "SaaferaTripMaps/1.0", "Accept-Language": "en" };
const OUT = path.join(process.cwd(), "src/lib/data/long-trip-routes.json");
const CACHE = process.argv[2] ?? path.join(process.cwd(), ".geocode-cache.json");
const cache: Record<string, unknown> = fs.existsSync(CACHE) ? JSON.parse(fs.readFileSync(CACHE, "utf8")) : {};
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

const BASE: Pt = { lat: 12.9716, lng: 77.5946 };

// Lines that are things to do, not somewhere to drive to.
const ACTIVITY = /^(check-?in|stay|overnight stay|return|local market|shopping.*|sunrise|sunset|sunset view|nature walk|camping|adventure activities|water sports|boating|beach|beaches|waterfalls|temple visit|local food tour|local sightseeing|local exploration|trek & temples|casino\/nightlife|kathakali show|scuba diving|coffee plantation tour|coffee plantations?|tea gardens|spice plantation|fort visit|breakfast at .*|start from .*)$/i;

// Generic names that only make sense near the previous stop.
const GENERIC = /^(botanical garden|rose garden|tea factory|tea museum|echo point|sunset point|pine forest|marine drive|nature park|environmental park|coffee museum|tribal museum|grand canyon view|hanging pillar|giant nandi|jamia masjid|pennar river|anna park|lake|beach)$/i;

type Parsed = { query: string; kind: "place" | "town"; label: string } | null;

function parse(raw: string): Parsed {
  let s = raw.replace(/\s*\([^)]*\)\s*/g, " ").trim();
  if (ACTIVITY.test(s)) return null;
  if (/^return\b/i.test(s) || /→\s*bangalore$/i.test(s) || /^bangalore$/i.test(s)) return null;
  let kind: "place" | "town" = "place";
  const arrow = s.split("→");
  if (arrow.length > 1) {
    s = arrow[arrow.length - 1].trim();
    kind = "town";
  }
  const travel = s.match(/^(?:drive|travel|train|scenic train|toy train)\s+to\s+(.+)$/i);
  if (travel) {
    s = travel[1];
    kind = "town";
  }
  const stayAt = s.match(/^stay at\s+(.+)$/i);
  if (stayAt) {
    s = stayAt[1];
    kind = "town";
  }
  const town = s.match(/^(.+?)\s+(sightseeing|attractions|exploration|city)$/i);
  if (town) {
    s = town[1];
    kind = "town";
  }
  s = s.replace(/\s+(sunset|darshan|safari|houseboat(?: stay)?|drive)$/i, (m) => (/safari|drive/i.test(m) ? m : "")).trim();
  if (/^(goa north|north goa beaches)$/i.test(s)) s = "Calangute Beach";
  if (/^(goa south|south goa)$/i.test(s)) s = "Colva Beach";
  if (/^bandra & juhu$/i.test(s)) s = "Juhu Beach";
  if (/^south mumbai$/i.test(s)) s = "Gateway of India";
  if (/^alleppey$/i.test(s)) s = "Alappuzha";
  if (/^mudumalai safari$/i.test(s)) s = "Mudumalai National Park";
  if (/^periyar (boat )?safari$/i.test(s)) s = "Periyar Tiger Reserve";
  if (/^bandipur drive$/i.test(s)) s = "Bandipur National Park";
  if (/^vizag$/i.test(s)) s = "Visakhapatnam";
  if (/^elephanta$/i.test(s)) s = "Elephanta Caves";
  if (/^(ajanta|ellora)$/i.test(s)) s += " Caves";
  if (/^(goa)$/i.test(s)) s = "Panaji";
  return { query: s, kind, label: s };
}

type Hit = Pt & { town: boolean; label: string };

// Names Photon can't place on their own, or that mean a spot inside a bigger one.
const ALIAS: Record<string, string> = {
  "hanging pillar": "Lepakshi Temple",
  "giant nandi": "Lepakshi Nandi",
  "veerabhadra temple": "Lepakshi Temple",
  "grand canyon view": "Gandikota Fort",
  "gandikota": "Gandikota Fort",
  "pennar river": "Gandikota Fort",
  "tirumala": "Tirumala Venkateswara Temple",
  "akasa ganga": "Akasaganga Teertham",
  "papavinasam": "Papavinasanam",
  "nisargadhama": "Kaveri Nisargadhama",
  "ooty lake": "Ooty Boat House",
  "sim's park": "Sims Park",
  "kochi": "Fort Kochi",
};

async function photon(q: string, bias: Pt): Promise<Hit[]> {
  const key = `photon|${q}|${bias.lat.toFixed(1)},${bias.lng.toFixed(1)}`;
  if (key in cache) return (cache[key] as unknown as Hit[]) ?? [];
  const p = new URLSearchParams({ q, limit: "10", lat: String(bias.lat), lon: String(bias.lng), lang: "en" });
  await sleep(1000);
  let hits: Hit[] = [];
  try {
    const r = await fetch(`https://photon.komoot.io/api/?${p}`, { headers: UA });
    if (!r.ok) {
      console.log(`  photon ${r.status} for ${q}; waiting`);
      await sleep(15000);
      return [];
    }
    const j = (await r.json()) as { features: { geometry: { coordinates: [number, number] }; properties: { countrycode?: string; osm_key?: string; osm_value?: string; name?: string } }[] };
    hits = j.features
      .filter((f) => f.properties.countrycode === "IN")
      .map((f) => ({
        lat: f.geometry.coordinates[1],
        lng: f.geometry.coordinates[0],
        town: f.properties.osm_key === "place" && /city|town|village|suburb|hamlet|locality/.test(f.properties.osm_value ?? ""),
        label: f.properties.name ?? q,
      }));
  } catch {
    photonDown = true; // refused or unreachable: use the other sources
    return [];
  }
  if (!hits.length) return hits; // never remember a miss: it may be a hiccup
  (cache as Record<string, unknown>)[key] = hits;
  fs.writeFileSync(CACHE, JSON.stringify(cache));
  return hits;
}

const km = (a: Pt, b: Pt) => {
  const R = 6371, d = Math.PI / 180;
  const h = Math.sin(((b.lat - a.lat) * d) / 2) ** 2 + Math.cos(a.lat * d) * Math.cos(b.lat * d) * Math.sin(((b.lng - a.lng) * d) / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
};

const norm = (s: string) => s.toLowerCase().replace(/\([^)]*\)/g, " ").replace(/[^a-z0-9]+/g, " ").replace(/\b(the|sri|shri)\b/g, "").trim();

/** Saafera's own catalogue (checked coordinates) through the public search. */
async function catalogue(q: string): Promise<Hit[]> {
  const key = `saafera|${q}`;
  if (key in cache) return cache[key] as Hit[];
  await sleep(300);
  try {
    const r = await fetch(`https://saafera.com/api/mobile/search?q=${encodeURIComponent(q)}`, { headers: UA });
    if (!r.ok) return [];
    const j = (await r.json()) as Record<string, { name: string; lat?: number | string; lng?: number | string; latitude?: string; longitude?: string }[]>;
    const want = norm(q);
    const hits: Hit[] = [];
    for (const list of Object.values(j)) {
      for (const x of list ?? []) {
        const lat = Number(x.lat ?? x.latitude), lng = Number(x.lng ?? x.longitude);
        const n = norm(x.name);
        if (!Number.isFinite(lat) || !Number.isFinite(lng) || !lat) continue;
        if (n === want || n.startsWith(want + " ") || want.startsWith(n + " ")) hits.push({ lat, lng, town: false, label: x.name });
      }
    }
    cache[key] = hits;
    fs.writeFileSync(CACHE, JSON.stringify(cache));
    return hits;
  } catch {
    return [];
  }
}

let nominatimAt = 0;
async function nominatim(q: string): Promise<Hit[]> {
  const key = `nominatim|${q}`;
  if (key in cache) return cache[key] as Hit[];
  const wait = 1100 - (Date.now() - nominatimAt);
  if (wait > 0) await sleep(wait);
  nominatimAt = Date.now();
  try {
    const p = new URLSearchParams({ q, format: "jsonv2", limit: "6", countrycodes: "in" });
    const r = await fetch(`https://nominatim.openstreetmap.org/search?${p}`, { headers: UA });
    if (!r.ok) return [];
    const j = (await r.json()) as { lat: string; lon: string; category?: string; type?: string; name?: string }[];
    const hits = j.map((x) => ({ lat: +x.lat, lng: +x.lon, town: x.category === "place" || x.category === "boundary", label: x.name ?? q }));
    cache[key] = hits;
    fs.writeFileSync(CACHE, JSON.stringify(cache));
    return hits;
  } catch {
    return [];
  }
}

let lastTown = "Bangalore";
let photonDown = false;

// Checked by hand against OpenStreetMap where the searches above miss.
const FIXED: Record<string, Pt> = {
  "gateway of india": { lat: 18.92197, lng: 72.83457 },
  "cst heritage area": { lat: 18.93986, lng: 72.83552 },
  "dagdusheth temple": { lat: 18.51643, lng: 73.85611 },
  "grishneshwar temple": { lat: 20.0247, lng: 75.1697 },
  "guna caves": { lat: 10.21045, lng: 77.46161 },
  "coringa wildlife sanctuary": { lat: 16.81074, lng: 82.30032 },
  "punganoor lake": { lat: 12.59056, lng: 78.63641 },
  chikmagalur: { lat: 13.3161, lng: 75.772 },
  mumbai: { lat: 18.94, lng: 72.835 },
  "mahalaxmi temple": { lat: 16.69486, lng: 74.22289 },
};

async function locate(p: NonNullable<Parsed>, prev: Pt): Promise<Pt | null> {
  const fixed = FIXED[p.query.toLowerCase()];
  if (fixed) return fixed;
  const q = ALIAS[p.query.toLowerCase()] ?? p.query;
  const generic = GENERIC.test(p.query);
  const limit = p.kind === "town" ? 900 : generic ? 40 : 350;
  // Driving to a town means it is somewhere else: a namesake next door is wrong.
  const minKm = p.kind === "town" ? 15 : 0;
  const ok = (h: Hit, max: number) => km(h, prev) < max && km(h, prev) >= minKm;
  const pick = (hits: Hit[], max = limit) =>
    (p.kind === "town" ? hits.find((h) => h.town && ok(h, max)) : undefined) ?? hits.find((h) => ok(h, max)) ?? null;
  // A bare town name ("Hampi", "Munnar") may be further than a day's sightseeing.
  const pickTownFallback = (hits: Hit[]) => (p.kind === "place" && !generic ? hits.find((h) => h.town && km(h, prev) < 900) ?? null : null);

  let hit: Hit | null = null;
  if (!generic && p.kind === "place") hit = pick(await catalogue(q));
  if (!hit && !photonDown) {
    const ph = await photon(q, prev);
    hit = pick(ph) ?? pickTownFallback(ph);
  }
  if (!hit && p.kind === "place") hit = pick(await nominatim(`${q}, ${lastTown}`));
  if (!hit && !generic) {
    const nm = await nominatim(q);
    hit = pick(nm) ?? pickTownFallback(nm);
  }
  if (hit && p.kind === "town") lastTown = p.query;
  return hit;
}

async function route(points: Pt[]) {
  const coords = points.map((p) => `${p.lng.toFixed(5)},${p.lat.toFixed(5)}`).join(";");
  await sleep(1200);
  const r = await fetch(`https://router.project-osrm.org/route/v1/driving/${coords}?overview=simplified&geometries=geojson`, { headers: UA });
  const j = (await r.json()) as { code: string; routes?: { geometry: { coordinates: [number, number][] }; legs: { distance: number; duration: number }[] }[] };
  if (j.code !== "Ok" || !j.routes?.[0]) throw new Error(`OSRM ${j.code}`);
  const rt = j.routes[0];
  return {
    geometry: rt.geometry.coordinates.map(([lng, lat]) => [+lat.toFixed(4), +lng.toFixed(4)] as [number, number]),
    legs: rt.legs.map((l) => ({ km: Math.round(l.distance / 100) / 10, min: Math.round(l.duration / 60) })),
  };
}

async function main() {
  const out: Record<string, unknown> = {};
  const misses: string[] = [];
  for (const t of longTripSeeds) {
    const days = JSON.parse(t.itinerary as string) as { day: number; items: string[] }[];
    const stops: Stop[] = [];
    let prev = BASE;
    lastTown = "Bangalore";
    for (const d of days) {
      for (let i = 0; i < d.items.length; i++) {
        const p = parse(d.items[i]);
        if (!p) continue;
        const pt = await locate(p, prev);
        if (!pt) {
          misses.push(`${t.slug} d${d.day}: ${d.items[i]}`);
          continue;
        }
        const last = stops[stops.length - 1];
        if (last && km(last, pt) < 0.3) continue; // same spot twice in a row
        stops.push({ day: d.day, item: i, name: p.label, lat: +pt.lat.toFixed(5), lng: +pt.lng.toFixed(5), kind: p.kind });
        prev = pt;
      }
    }
    let r: Awaited<ReturnType<typeof route>> | null = null;
    try {
      r = await route([BASE, ...stops, BASE]);
    } catch (e) {
      console.log(`  route failed for ${t.slug}: ${(e as Error).message}`);
    }
    out[t.slug] = {
      stops,
      legs: r?.legs ?? [],
      geometry: r?.geometry ?? [],
      totalKm: r ? Math.round(r.legs.reduce((s, l) => s + l.km, 0)) : null,
      driveMin: r ? r.legs.reduce((s, l) => s + l.min, 0) : null,
    };
    console.log(`${t.slug}: ${stops.length} pins, ${r ? Math.round(r.legs.reduce((s, l) => s + l.km, 0)) + " km" : "no route"}`);
  }
  fs.mkdirSync(path.dirname(OUT), { recursive: true });
  fs.writeFileSync(OUT, JSON.stringify(out));
  console.log(`\nWrote ${OUT}\nNo pin for ${misses.length} lines:\n  ${misses.join("\n  ")}`);
}

main();
