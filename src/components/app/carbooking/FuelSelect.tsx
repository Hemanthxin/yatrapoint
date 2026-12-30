"use client";

import { Fuel } from "lucide-react";

export interface FuelPrice {
  fuel: string;
  label: string;
  total: number;
  saved: number | null;
  breakdown: { label: string; amount: number }[];
}

/** The car priced for the chosen fuel; unchanged for cars with no choice. */
export function withFuel<T extends { fuels?: FuelPrice[] }>(car: T, fuel?: string): T & { fuel?: string } {
  const f = car.fuels?.find((x) => x.fuel === fuel) ?? car.fuels?.[0];
  return f ? { ...car, fuel: f.fuel, total: f.total, saved: f.saved, breakdown: f.breakdown } : car;
}

/** Fuel dropdown, only for cars that come in more than one. */
export function FuelSelect({ car, value, onChange, disabled }: { car: { label: string; fuels?: FuelPrice[] }; value?: string; onChange: (fuel: string) => void; disabled?: boolean }) {
  if (!car.fuels?.length) return null;
  return (
    <label className="mt-2 flex items-center gap-2 text-xs font-bold text-[color:var(--muted,#7a857e)]">
      <Fuel className="h-3.5 w-3.5" /> Fuel
      <select
        aria-label={`Fuel for ${car.label}`}
        value={value ?? car.fuels[0].fuel}
        disabled={disabled}
        onChange={(e) => onChange(e.target.value)}
        className="min-h-[40px] flex-1 rounded-xl border border-[color:var(--border,#e2d7c3)] bg-[color:var(--surface,#fff)] px-3 text-sm font-semibold text-[color:var(--text,#17211c)] outline-none focus:border-[color:var(--s-terra,#d4612a)] sm:max-w-[180px]"
      >
        {car.fuels.map((f) => (
          <option key={f.fuel} value={f.fuel}>
            {f.label}
          </option>
        ))}
      </select>
    </label>
  );
}
