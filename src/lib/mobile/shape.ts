import type { CityPlace, Destination, Hotel, LongTripTemplate, NearbyDestination } from "@/lib/db/schema";
import { parseItinerary } from "@/lib/queries/long-trips";
import { placeImageUrl } from "@/lib/place-images";
import { absUrl } from "./http";

// The JSON the app reads. Kept small and stable: the app is released through
// the store, so a field removed here breaks installed copies.

const num = (v: string | null | undefined) => {
  const n = v == null ? NaN : Number(v);
  return Number.isFinite(n) ? n : null;
};

export function destinationCard(req: Request, d: Destination) {
  return {
    id: d.id,
    slug: d.slug,
    name: d.name,
    state: d.state,
    district: d.district,
    category: d.category,
    shortDescription: d.shortDescription,
    imageUrl: absUrl(req, d.imageUrl, `place/${d.id}`) ?? placeImageUrl(d.name, d.category),
    budgetPerDay: d.budgetPerDay,
    recommendedDays: d.recommendedDays,
    isHidden: d.isHidden,
    rating: d.googleRating,
    ratingCount: d.googleRatingCount,
    lat: num(d.latitude),
    lng: num(d.longitude),
  };
}

export function destinationDetail(req: Request, d: Destination) {
  let ticketOptions: { label: string; price: number }[] = [];
  try {
    const parsed = d.ticketOptions ? JSON.parse(d.ticketOptions) : [];
    if (Array.isArray(parsed)) ticketOptions = parsed;
  } catch {
    /* ignore bad JSON */
  }
  return {
    ...destinationCard(req, d),
    description: d.description,
    placeType: d.placeType,
    openingTimings: d.openingTimings,
    entryFees: d.entryFees,
    entryFeesForeigner: d.entryFeesForeigner,
    entryFeesChild: d.entryFeesChild,
    ticketOptions,
    bookingUrl: d.bookingUrl,
    visitorGuidelines: d.visitorGuidelines,
    bestMonths: d.bestMonths,
  };
}

export function dayTripCard(req: Request, n: NearbyDestination) {
  return {
    id: n.id,
    slug: n.slug,
    name: n.name,
    baseCity: n.baseCity,
    category: n.category,
    shortDescription: n.shortDescription,
    description: n.description,
    imageUrl: absUrl(req, n.imageUrl, `place/${n.id}`) ?? placeImageUrl(n.name, n.category),
    distanceKm: n.distanceKm,
    drivingMinutes: n.drivingMinutes,
    entryFeePerPerson: n.entryFeePerPerson,
    idealHoursAtPlace: n.idealHoursAtPlace,
    bestStartTime: n.bestStartTime,
    highlights: (n.highlights ?? "").split(/[,|\n;]/).map((s) => s.trim()).filter(Boolean),
    bookingUrl: n.bookingUrl,
    rating: n.googleRating,
    ratingCount: n.googleRatingCount,
    lat: num(n.latitude),
    lng: num(n.longitude),
  };
}

export function cityPlaceCard(req: Request, c: CityPlace) {
  return {
    id: c.id,
    slug: c.slug,
    name: c.name,
    city: c.city,
    kind: c.kind,
    category: c.category,
    area: c.area,
    shortDescription: c.shortDescription,
    description: c.description,
    imageUrl: absUrl(req, c.imageUrl, `place/${c.id}`) ?? placeImageUrl(c.name, c.category),
    entryFeePerPerson: c.entryFeePerPerson,
    avgCostForTwo: c.avgCostForTwo,
    idealMinutesAtPlace: c.idealMinutesAtPlace,
    openTime: c.openTime,
    closeTime: c.closeTime,
    openDays: c.openDays,
    tags: (c.tags ?? "").split(/[,|]/).map((s) => s.trim()).filter(Boolean),
    bookingUrl: c.bookingUrl,
    rating: c.googleRating,
    ratingCount: c.googleRatingCount,
    lat: num(c.latitude),
    lng: num(c.longitude),
  };
}

export function longTripCard(t: LongTripTemplate, saved = false) {
  return {
    id: t.id,
    slug: t.slug,
    title: t.title,
    baseCity: t.baseCity,
    state: t.state,
    days: t.days,
    distanceKm: t.distanceKm,
    summary: t.destinationSummary,
    saved,
  };
}

export function longTripDetail(t: LongTripTemplate, saved = false) {
  return { ...longTripCard(t, saved), itinerary: parseItinerary(t.itinerary) };
}

export function hotelCard(h: Hotel) {
  return {
    id: h.id,
    slug: h.slug,
    name: h.name,
    city: h.city,
    area: h.area,
    state: h.state,
    pricePerNight: h.pricePerNight,
    taxPerNight: h.taxPerNight,
    rating: h.rating,
    starRating: h.starRating,
    reviews: h.reviews,
    propertyType: h.propertyType,
    roomType: h.roomType,
    nearestLandmark: h.nearestLandmark,
    lat: num(h.latitude),
    lng: num(h.longitude),
  };
}
