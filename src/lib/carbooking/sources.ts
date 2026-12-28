import { and, eq } from "drizzle-orm";
import { db } from "@/lib/db";
import { groupTripMembers, groupTrips, longTripTemplates } from "@/lib/db/schema";
import { getNearbyBySlug } from "@/lib/queries/nearby";
import type { GeneratedItinerary } from "@/lib/itinerary";

// Where a car booking comes from. For trips Saafera stores, the distance and
// days are read here rather than trusted from the client.

export const SOURCE_KINDS = ["planner", "group", "long-trip", "one-day"] as const;
export type SourceKind = (typeof SOURCE_KINDS)[number];

export interface TripFacts {
  title: string;
  summary: string | null;
  km: number;
  days: number;
  hours: number;
  passengers?: number;
  startDate?: string | null;
  pickup?: string | null;
  /** Where a ready-made trip starts and goes, for headings like "Bangalore → Coorg". */
  route?: { from: string; to: string };
}

/** Local running at the destination on a ready-made road trip, on top of there and back. */
const LOCAL_RUNNING = 1.15;

export async function resolveSource(
  kind: SourceKind,
  ref: string | null,
  userId: string,
  client: { title?: string; summary?: string | null; km?: number; days?: number; hours?: number },
): Promise<TripFacts | { error: string }> {
  if (kind === "group") {
    if (!ref) return { error: "Missing group trip." };
    const [trip] = await db.select().from(groupTrips).where(eq(groupTrips.id, ref)).limit(1);
    if (!trip) return { error: "That group trip no longer exists." };
    const [member] = await db
      .select({ userId: groupTripMembers.userId })
      .from(groupTripMembers)
      .where(and(eq(groupTripMembers.groupTripId, ref), eq(groupTripMembers.userId, userId)))
      .limit(1);
    if (!member && trip.creatorId !== userId) return { error: "Only members of this group trip can book its car." };
    if (trip.status !== "finalized" || !trip.itineraryJson) return { error: "Finalise the plan first, then book the car." };
    const it = JSON.parse(trip.itineraryJson) as GeneratedItinerary;
    const stopMinutes = it.days.flatMap((d) => d.stops).reduce((s, x) => s + (x.idealMinutes || 0), 0);
    return {
      title: trip.name,
      summary: `${trip.startLabel} → ${it.days.flatMap((d) => d.stops.map((s) => s.name)).join(" → ")} → back`,
      km: it.totalDistanceKm,
      days: Math.max(1, it.days.length || trip.days),
      hours: (it.totalDurationMinutes + stopMinutes) / 60,
      passengers: trip.travellers,
      startDate: trip.startDate,
      pickup: trip.startLabel,
    };
  }
  if (kind === "long-trip") {
    if (!ref) return { error: "Missing trip." };
    const [t] = await db.select().from(longTripTemplates).where(eq(longTripTemplates.slug, ref)).limit(1);
    if (!t) return { error: "That trip no longer exists." };
    const oneWay = t.distanceKm ?? 250;
    return {
      title: t.title,
      summary: `${t.baseCity} → ${t.destinationSummary} → ${t.baseCity}`,
      km: Math.round(oneWay * 2 * LOCAL_RUNNING),
      days: t.days,
      hours: 10,
      route: { from: t.baseCity, to: t.destinationSummary },
    };
  }
  if (kind === "one-day") {
    if (!ref) return { error: "Missing trip." };
    const t = await getNearbyBySlug(ref);
    if (!t) return { error: "That trip no longer exists." };
    return {
      title: `Day trip to ${t.name}`,
      summary: `${t.baseCity ?? "Bengaluru"} → ${t.name} → ${t.baseCity ?? "Bengaluru"}`,
      km: t.distanceKm * 2,
      days: 1,
      hours: (t.drivingMinutes * 2) / 60 + (t.idealHoursAtPlace ?? 3),
      route: { from: t.baseCity ?? "Bengaluru", to: t.name },
    };
  }
  // The automatic planner's plan lives only in the browser, so its figures come from the client.
  const km = Number(client.km);
  const days = Number(client.days);
  if (!Number.isFinite(km) || km <= 0) return { error: "This plan has no route distance yet." };
  return {
    title: (client.title || "My Saafera trip").slice(0, 200),
    summary: client.summary?.slice(0, 2000) ?? null,
    km: Math.min(6000, km),
    days: Math.min(30, Math.max(1, Math.round(days) || 1)),
    hours: Math.min(16, Math.max(1, Number(client.hours) || 8)),
  };
}
