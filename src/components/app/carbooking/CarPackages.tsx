import { CarFront } from "lucide-react";
import { quoteTrip } from "@/lib/carbooking/core";
import { resolveSource, type SourceKind } from "@/lib/carbooking/sources";
import { BookCarButton } from "./BookCar";

const inr = (n: number) => "₹" + n.toLocaleString("en-IN");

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
      <div className="mt-4 space-y-2">
        {cars.map((c) => (
          <div key={c.carType} className="flex items-center gap-3 rounded-2xl bg-white p-3">
            <div className="min-w-0 flex-1">
              <p className="font-extrabold text-slate-900">{c.label}</p>
              <p className="truncate text-xs text-slate-500">{c.models} · {c.seats} seats</p>
            </div>
            <div className="text-right">
              <p className="text-lg font-extrabold text-slate-900">{inr(c.total)}</p>
              {c.saved ? <p className="text-[11px] font-bold text-emerald-600">Save {inr(c.saved)}</p> : null}
            </div>
            <BookCarButton
              source={source}
              initialCar={c.carType}
              passengers={Math.min(2, c.seats)}
              label="Book"
              className="min-h-[44px] shrink-0 rounded-xl bg-orange-600 px-4 text-sm font-bold text-white active:scale-95"
            />
          </div>
        ))}
      </div>
      <p className="mt-3 text-[11px] text-slate-500">Toll, permit and parking extra. Driver bata extra after 10 PM.</p>
    </section>
  );
}
