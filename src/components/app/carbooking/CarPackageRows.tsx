"use client";

import { useState } from "react";
import { ChevronDown } from "lucide-react";
import { BookCarButton, type BookSource } from "./BookCar";
import { PriceBreakdown, type PriceLine } from "./PriceBreakdown";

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
  return (
    <div className="mt-4 space-y-2">
      {cars.map((c) => {
        const isOpen = open === c.carType;
        return (
          <div key={c.carType} className="rounded-2xl bg-white p-3">
            <div className="flex items-center gap-3">
              <button
                type="button"
                onClick={() => setOpen(isOpen ? null : c.carType)}
                aria-expanded={isOpen}
                className="flex min-w-0 flex-1 items-center gap-3 text-left"
              >
                <span className="min-w-0 flex-1">
                  <span className="block font-extrabold text-slate-900">{c.label}</span>
                  <span className="block truncate text-xs text-slate-500">{c.models} · {c.seats} seats</span>
                </span>
                <span className="text-right">
                  <span className="block text-lg font-extrabold text-slate-900">{inr(c.total)}</span>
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
                label="Book"
                className="min-h-[44px] shrink-0 rounded-xl bg-orange-600 px-4 text-sm font-bold text-white active:scale-95"
              />
            </div>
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
  );
}
