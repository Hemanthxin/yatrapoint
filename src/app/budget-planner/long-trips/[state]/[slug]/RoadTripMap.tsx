"use client";

import dynamic from "next/dynamic";
import { useState } from "react";
import { Navigation, Share2 } from "lucide-react";

const TripMap = dynamic(() => import("@/components/map/TripMap"), {
  ssr: false,
  loading: () => <div className="h-[380px] w-full animate-pulse rounded-2xl bg-slate-100" />,
});

interface Pin {
  n: number;
  day: number;
  name: string;
  lat: number;
  lng: number;
}
interface DayNav {
  day: number;
  driveKm: number;
  driveMin: number;
  navigate: { label: string; url: string }[];
}

const fmt = (min: number) => {
  const h = Math.floor(min / 60);
  const m = min % 60;
  return h ? `${h} h${m ? ` ${m} min` : ""}` : `${m} min`;
};

/** The road trip on a real map, with Google Maps links a driver can follow. */
export function RoadTripMap({
  title,
  origin,
  pins,
  geometry,
  days,
  fullRouteUrl,
}: {
  title: string;
  origin: { lat: number; lng: number };
  pins: Pin[];
  geometry: [number, number][];
  days: DayNav[];
  fullRouteUrl: string;
}) {
  const [day, setDay] = useState<number | null>(null);
  const chosen = day == null ? null : days.find((d) => d.day === day) ?? null;

  function share() {
    const lines = [`${title}: route on Google Maps`, ...days.flatMap((d) => d.navigate.map((n) => `${n.label}: ${n.url}`))];
    const text = lines.join("\n");
    if (navigator.share) navigator.share({ title, text }).catch(() => {});
    else window.open(`https://wa.me/?text=${encodeURIComponent(text)}`, "_blank", "noopener");
  }

  const chip = (active: boolean) =>
    `min-h-[34px] rounded-full border px-3.5 text-xs font-bold transition ${
      active ? "border-emerald-600 bg-emerald-600 text-white" : "border-slate-300 bg-white text-slate-700 hover:border-emerald-400"
    }`;

  return (
    <section className="mt-6 rounded-3xl border border-slate-200 bg-white p-4 shadow-sm sm:p-5">
      <div className="flex flex-wrap items-end justify-between gap-2">
        <div>
          <h2 className="text-lg font-extrabold tracking-tight text-slate-900">Route map</h2>
          <p className="text-xs text-slate-500">Numbered pins are the stops in order. Pick a day to highlight it.</p>
        </div>
      </div>

      <div className="mt-3 flex flex-wrap gap-2" role="group" aria-label="Show a day">
        <button type="button" aria-pressed={day == null} onClick={() => setDay(null)} className={chip(day == null)}>
          Whole trip
        </button>
        {days.map((d) => (
          <button key={d.day} type="button" aria-pressed={day === d.day} onClick={() => setDay(d.day)} className={chip(day === d.day)}>
            Day {d.day}
          </button>
        ))}
      </div>

      <div className="mt-3 overflow-hidden rounded-2xl border border-slate-200">
        <TripMap
          origin={origin}
          stops={pins.map((p) => ({ lat: p.lat, lng: p.lng, name: `${p.n}. ${p.name} (Day ${p.day})`, active: day != null && p.day === day }))}
          route={geometry.length ? geometry : undefined}
          height={380}
        />
      </div>

      <div className="mt-3 space-y-2">
        {chosen ? (
          <>
            <p className="text-sm font-semibold text-slate-700">
              Day {chosen.day}: about {chosen.driveKm} km of driving, {fmt(chosen.driveMin)}
            </p>
            {chosen.navigate.map((n) => (
              <a
                key={n.url}
                href={n.url}
                target="_blank"
                rel="noopener noreferrer"
                className="flex min-h-[48px] w-full items-center justify-center gap-2 rounded-2xl bg-emerald-600 px-4 text-sm font-bold text-white shadow-sm transition hover:bg-emerald-700 active:scale-[0.99]"
              >
                <Navigation className="h-4 w-4" /> Navigate {n.label} in Google Maps
              </a>
            ))}
          </>
        ) : (
          <a
            href={fullRouteUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="flex min-h-[48px] w-full items-center justify-center gap-2 rounded-2xl bg-emerald-600 px-4 text-sm font-bold text-white shadow-sm transition hover:bg-emerald-700 active:scale-[0.99]"
          >
            <Navigation className="h-4 w-4" /> Open whole route in Google Maps
          </a>
        )}
        <button
          type="button"
          onClick={share}
          className="flex min-h-[44px] w-full items-center justify-center gap-2 rounded-2xl border border-slate-300 bg-white px-4 text-sm font-bold text-slate-700 transition hover:border-emerald-400"
        >
          <Share2 className="h-4 w-4" /> Send day-by-day route to the driver
        </button>
        <p className="text-[11px] text-slate-500">
          Each day&apos;s link starts from where the phone is, so the driver can tap it every morning. Long days are split into parts so they open on any phone.
        </p>
      </div>
    </section>
  );
}
