"use client";

import { useMemo, useState } from "react";
import type { NearbyDestination } from "@/lib/db/schema";
import { Glyph } from "@/components/app/Glyph";
import { useLocation } from "@/components/app/LocationContext";
import { sortByUserDistance } from "@/lib/nearby-utils";
import { NearbyTripCard } from "@/components/app/NearbyTripCard";
import { CATEGORIES } from "@/lib/catalog/categories";
import { EmptyState } from "@/components/app/EmptyState";
import { NoDataIllustration } from "@/components/illustrations";
import { RevealGrid } from "@/components/app/RevealGrid";

interface TripsListProps {
  trips: NearbyDestination[];
  baseCity?: string;
  // Pre-selected distance band, from the `?within=` query param — lets other
  // screens (e.g. the dashboard's distance chooser) link straight into a
  // filtered list (BUG-16).
  initialMaxDistance?: number;
}

export function TripsList({
  trips,
  baseCity = "Bangalore",
  initialMaxDistance = 0,
}: TripsListProps) {
  const { coords } = useLocation();
  const [category, setCategory] = useState<string>("");
  const [maxDistance, setMaxDistance] = useState<number>(initialMaxDistance);

  const sorted = useMemo(() => sortByUserDistance(trips, coords), [trips, coords]);
  // BUG-15: the km chips used to filter on `userDistanceKm` — the straight-line
  // distance from the traveller's LIVE GPS. On a page of day trips FROM a base
  // city that returns the wrong set for anyone who isn't standing in that city
  // (and nothing at all from another city), which is exactly the reported
  // "30/60/100/150 km do not return the expected places". The chips now filter
  // on each trip's real curated driving distance from the base city, which is
  // what the label means; the list is still SORTED by, and still shows,
  // distance from you.
  const filtered = useMemo(
    () =>
      sorted.filter((d) => {
        if (category && d.category !== category) return false;
        if (maxDistance > 0 && d.distanceKm > maxDistance) return false;
        return true;
      }),
    [sorted, category, maxDistance]
  );

  return (
    <>
      <div className="mt-4 flex items-center justify-between gap-3">
        <p className="text-xs font-semibold uppercase tracking-wide text-slate-400">
          Filter
        </p>
        <div className="flex items-center gap-2 text-sm">
          <span className="text-slate-500">Within</span>
          <select
            value={maxDistance}
            onChange={(e) => setMaxDistance(Number(e.target.value))}
            aria-label={`Maximum distance from ${baseCity}`}
            className="min-h-[44px] rounded-xl border border-slate-200 bg-white px-3 py-2 text-sm font-medium text-slate-700 outline-none transition focus:border-emerald-400 focus:ring-2 focus:ring-emerald-100"
          >
            <option value={0}>Any distance</option>
            <option value={30}>30 km</option>
            <option value={60}>60 km</option>
            <option value={100}>100 km</option>
            <option value={150}>150 km</option>
          </select>
          <span className="hidden text-slate-400 sm:inline">of {baseCity}</span>
        </div>
      </div>

      <div className="-mx-4 mt-3 flex gap-2 overflow-x-auto px-4 pb-1 no-scrollbar lg:mx-0 lg:flex-wrap lg:px-0">
        <Chip active={!category} onClick={() => setCategory("")}>
          All
        </Chip>
        {CATEGORIES.map((c) => (
          <Chip
            key={c.slug}
            active={category === c.slug}
            onClick={() => setCategory(c.slug)}
          >
            <Glyph e={c.emoji} /> {c.label}
          </Chip>
        ))}
      </div>

      {filtered.length === 0 ? (
        <EmptyState
          className="mt-8"
          illustration={NoDataIllustration}
          title="No places match those filters."
          description="Try removing one to see more trips."
        />
      ) : (
        <RevealGrid className="mt-6 grid gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 2xl:grid-cols-5">
          {filtered.map((d) => (
            <NearbyTripCard
              key={d.id}
              destination={d}
              userDistanceKm={d.userDistanceKm}
            />
          ))}
        </RevealGrid>
      )}
    </>
  );
}

function Chip({
  active,
  children,
  onClick,
}: {
  active?: boolean;
  children: React.ReactNode;
  onClick: () => void;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={`min-h-[44px] shrink-0 whitespace-nowrap rounded-full px-4 py-2 text-sm font-semibold transition active:scale-95 ${
        active
          ? "bg-gradient-to-r from-emerald-500 to-green-600 text-white shadow-lg shadow-emerald-500/30"
          : "border border-slate-200 bg-white text-slate-600 hover:bg-slate-50"
      }`}
    >
      {children}
    </button>
  );
}
