import { CarFront, Info } from "lucide-react";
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
  const length = facts.days === 1 ? "Day trip" : `${facts.days} Days`;
  const heading = facts.route ? `${facts.route.from} → ${facts.route.to} (${length}, Round Trip)` : `${facts.title} (${length}, Round Trip)`;

  return (
    <section className={`rounded-3xl border border-slate-200 bg-slate-50 p-4 shadow-sm sm:p-5 ${className}`}>
      <div className="flex items-start gap-3">
        <span className="grid h-11 w-11 shrink-0 place-items-center rounded-xl bg-orange-500 text-white">
          <CarFront className="h-5 w-5" />
        </span>
        <div className="min-w-0">
          <h2 className="text-lg font-extrabold leading-snug tracking-tight text-slate-900">{heading}</h2>
          <p className="text-xs text-slate-600">With trusted driver · Pay after trip · Driver allowance included</p>
        </div>
      </div>
      <CarPackageRows cars={cars} source={source} />
      <p className="mt-3 flex items-start gap-2 rounded-xl border border-amber-200 bg-amber-50 px-3 py-2 text-[11px] text-amber-900">
        <Info className="mt-px h-3.5 w-3.5 shrink-0" />
        <span>Driver allowance included. Tolls, state permit and parking are paid at actuals. Driving after 10 PM adds a night allowance. No hidden charges. Tap a car to see how its price is made up.</span>
      </p>
    </section>
  );
}
