"use client";

import { useRouter } from "next/navigation";
import { Play } from "lucide-react";

import { useLocation } from "@/components/app/LocationContext";

// Same key and shape the live tracker (/multi-stop/live) reads — the Trip
// Planner writes it too when you press "Start live tracking" on a fresh plan.
const PLAN_STORAGE_KEY = "yatra-point/multi-stop-plan";
// Typical time at a stop when a saved plan didn't record one.
const DEFAULT_STOP_MINUTES = 60;

export interface LiveTrackStop {
  id: string;
  name: string;
  category?: string | null;
  lat: number;
  lng: number;
  idealMinutes?: number | null;
}

// Starts live, turn-by-turn tracking for a SAVED trip plan. The route begins
// wherever the traveller is right now (falling back to the first stop when the
// location isn't known yet; the tracker itself asks for it and follows along).
export function LiveTrackButton({
  stops,
  className,
}: {
  stops: LiveTrackStop[];
  className?: string;
}) {
  const router = useRouter();
  const { coords, status } = useLocation();
  const usable = stops.filter((s) => Number.isFinite(s.lat) && Number.isFinite(s.lng));
  if (usable.length === 0) return null;

  function start() {
    const origin =
      status === "granted" ? { lat: coords.lat, lng: coords.lng } : { lat: usable[0].lat, lng: usable[0].lng };
    try {
      sessionStorage.setItem(
        PLAN_STORAGE_KEY,
        JSON.stringify({
          start: origin,
          stops: usable.map((s) => ({
            id: s.id,
            name: s.name,
            category: s.category ?? "tourist_attraction",
            lat: s.lat,
            lng: s.lng,
            idealMinutes: s.idealMinutes ?? DEFAULT_STOP_MINUTES,
          })),
          // No stored road geometry for a saved plan — the tracker draws
          // straight legs between stops instead.
          geometry: null,
          savedAt: Date.now(),
        })
      );
    } catch {
      // Storage blocked: the tracker will show its own "no plan" state.
    }
    router.push("/multi-stop/live");
  }

  return (
    <button
      type="button"
      onClick={start}
      className={
        className ??
        "flex w-full items-center justify-center gap-2 rounded-2xl bg-emerald-600 px-4 py-2.5 text-sm font-bold text-white shadow-lg shadow-emerald-500/30 transition hover:scale-[1.01] active:scale-95"
      }
    >
      <Play className="h-4 w-4 fill-current" /> Start live tracking
    </button>
  );
}
