"use client";

import { useState } from "react";
import { Check, ChevronDown } from "lucide-react";
import { BookCarButton, type BookSource } from "./BookCar";
import { PriceBreakdown, type PriceLine } from "./PriceBreakdown";
import { CAR_GROUPS, CAR_META, type CarGroup } from "@/lib/carbooking/car-meta";

const inr = (n: number) => "₹" + n.toLocaleString("en-IN");

export interface PackageCar {
  carType: string;
  label: string;
  models: string;
  seats: number;
  total: number;
  saved: number | null;
  covers: string;
  breakdown: PriceLine[];
}

export function CarPackageRows({ cars, source }: { cars: PackageCar[]; source: BookSource }) {
  const [open, setOpen] = useState<string | null>(null);
  const [group, setGroup] = useState<CarGroup | "All">("All");
  const groups = CAR_GROUPS.filter((g) => cars.some((c) => CAR_META[c.carType]?.group === g));
  const shown = group === "All" ? cars : cars.filter((c) => CAR_META[c.carType]?.group === group);
  const credits = cars.map((c) => CAR_META[c.carType]?.credit).filter((x): x is NonNullable<typeof x> => !!x);

  const chip = (active: boolean) =>
    `min-h-[32px] rounded-full border px-3.5 text-xs font-semibold transition ${
      active ? "border-orange-500 bg-orange-500 text-white" : "border-slate-300 bg-white text-slate-700 hover:border-orange-300"
    }`;

  return (
    <>
      {groups.length > 1 && (
        <div className="mt-4 flex flex-wrap gap-2" role="group" aria-label="Filter cars">
          {(["All", ...groups] as const).map((g) => (
            <button key={g} type="button" aria-pressed={group === g} onClick={() => setGroup(g)} className={chip(group === g)}>
              {g}
            </button>
          ))}
        </div>
      )}

      <div className="mt-3 space-y-2.5">
        {shown.map((c) => {
          const meta = CAR_META[c.carType];
          const isOpen = open === c.carType;
          return (
            <div key={c.carType} className="rounded-2xl border border-slate-200 bg-white p-3 shadow-sm">
              <div className="flex items-center gap-3">
                <button
                  type="button"
                  onClick={() => setOpen(isOpen ? null : c.carType)}
                  aria-expanded={isOpen}
                  className="flex min-w-0 flex-1 items-center gap-3 text-left"
                >
                  {meta && (
                    // eslint-disable-next-line @next/next/no-img-element
                    <img
                      src={meta.photo}
                      alt={c.models}
                      width={112}
                      height={72}
                      loading="lazy"
                      className="h-[60px] w-[88px] shrink-0 rounded-xl object-cover sm:h-[72px] sm:w-[112px]"
                    />
                  )}
                  <span className="min-w-0 flex-1">
                    <span className="block font-extrabold text-slate-900">
                      {c.label}
                      {meta?.tag ? <span className="font-bold"> ({meta.tag})</span> : null}
                    </span>
                    <span className="block text-xs text-slate-500">
                      {c.models} · {c.seats} seats{meta ? ` · ${meta.ac} · ${meta.bags} bags` : ""}
                    </span>
                    {meta && (
                      <span className="mt-1 hidden flex-wrap gap-x-3 gap-y-0.5 text-[11px] text-slate-500 sm:flex">
                        {meta.features.map((f) => (
                          <span key={f} className="inline-flex items-center gap-1">
                            <Check className="h-3 w-3 text-emerald-600" /> {f}
                          </span>
                        ))}
                      </span>
                    )}
                  </span>
                  <span className="shrink-0 text-right">
                    <span className="block text-lg font-extrabold text-slate-900 sm:text-xl">{inr(c.total)}</span>
                    <span className="flex items-center justify-end gap-0.5 text-[11px] font-bold text-slate-500">
                      {c.saved ? <span className="text-emerald-600">Save {inr(c.saved)}</span> : "Price details"}
                      <ChevronDown className={`h-3.5 w-3.5 transition ${isOpen ? "rotate-180" : ""}`} />
                    </span>
                  </span>
                </button>
                <BookCarButton
                  source={source}
                  initialCar={c.carType}
                  passengers={Math.min(2, c.seats)}
                  label="Book Now"
                  className="hidden min-h-[44px] shrink-0 items-center gap-1.5 rounded-xl bg-orange-500 px-4 text-sm font-bold text-white transition hover:bg-orange-600 active:scale-95 sm:inline-flex"
                />
              </div>
              {meta && (
                <div className="mt-2 flex flex-wrap gap-x-3 gap-y-0.5 text-[11px] text-slate-500 sm:hidden">
                  {meta.features.map((f) => (
                    <span key={f} className="inline-flex items-center gap-1">
                      <Check className="h-3 w-3 text-emerald-600" /> {f}
                    </span>
                  ))}
                </div>
              )}
              <BookCarButton
                source={source}
                initialCar={c.carType}
                passengers={Math.min(2, c.seats)}
                label="Book Now"
                className="mt-2.5 inline-flex min-h-[44px] w-full items-center justify-center gap-1.5 rounded-xl bg-orange-500 px-4 text-sm font-bold text-white active:scale-95 sm:hidden"
              />
              {isOpen && (
                <>
                  <p className="mt-2 text-xs text-slate-500">{c.covers}</p>
                  <PriceBreakdown lines={c.breakdown} total={c.total} className="mt-1.5" />
                </>
              )}
            </div>
          );
        })}
      </div>

      {credits.length > 0 && (
        <p className="mt-2 text-[10px] leading-relaxed text-slate-400">
          Representative photos; the car you get may differ. Photos via Wikimedia Commons:{" "}
          {credits.map((cr, i) => (
            <span key={cr.url}>
              <a href={cr.url} target="_blank" rel="noopener noreferrer" className="underline hover:text-slate-600">
                {cr.author}
              </a>{" "}
              ({cr.licence}){i < credits.length - 1 ? ", " : "."}
            </span>
          ))}
        </p>
      )}
    </>
  );
}
