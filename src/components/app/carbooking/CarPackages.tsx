import { CarFront } from "lucide-react";
import { quoteTrip } from "@/lib/carbooking/core";
import { resolveSource, type SourceKind } from "@/lib/carbooking/sources";
import { CarPackageRows } from "./CarPackageRows";

/** A ready-made trip sold as car packages: one total per car, each with its own Book button. */
export async function CarPackages({ kind, slug, userId, className = "" }: { kind: Extract<SourceKind, "long-trip" | "one-day">; slug: string; userId: string; className?: string }) {
  const facts = await resolveSource(kind, slug, userId, {}).catch(() => null);
  if (!facts || "error" in facts) return null;
  const cars = await quoteTrip({ km: facts.km, days: facts.days, hours: facts.hours, passengers: 1, pickupTime: "07:00" }).catch(() => []);
  if (!cars.length) return null;
  const source = { kind, ref: slug, title: facts.title };

  return (
    <section className={`rounded-3xl border border-orange-200 bg-gradient-to-br from-orange-50 to-amber-50 p-5 shadow-sm ${className}`}>
      <div className="flex items-center gap-3">
        <span className="grid h-11 w-11 shrink-0 place-items-center rounded-2xl bg-gradient-to-br from-amber-500 to-orange-600 text-white">
          <CarFront className="h-5 w-5" />
        </span>
        <div>
          <h2 className="text-lg font-extrabold tracking-tight text-slate-900">Car packages</h2>
          <p className="text-xs text-slate-600">
            With a trusted driver, {facts.days} {facts.days === 1 ? "day" : "days"}. Pay the driver after the trip.
          </p>
        </div>
      </div>
      <CarPackageRows cars={cars} source={source} />
      <p className="mt-3 text-[11px] text-slate-500">Tap a car to see how the price is made up. Toll, permit and parking extra. Driver bata extra after 10 PM.</p>
    </section>
  );
}
