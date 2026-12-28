"use client";

import { useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import { updateCarRate } from "@/lib/actions/admin-car-bookings";

interface Rate {
  carType: string;
  label: string;
  models: string;
  seats: number;
  active: boolean;
  local4Price: number | null;
  local8Price: number;
  extraHour: number;
  extraKm: number;
  outPerKm: number;
  bataPerDay: number;
  minKmPerDay: number;
  marketPerKm: number | null;
  marketLocal4: number | null;
  marketLocal8: number | null;
}

const FIELDS: [keyof Rate, string][] = [
  ["seats", "Seats"],
  ["local4Price", "4 h / 40 km ₹ (blank = none)"],
  ["local8Price", "8 h / 80 km ₹"],
  ["extraHour", "Extra hour ₹"],
  ["extraKm", "Extra km ₹ (local)"],
  ["outPerKm", "Outstation ₹ / km"],
  ["bataPerDay", "Driver bata ₹ / day"],
  ["minKmPerDay", "Minimum km / day"],
  ["marketPerKm", "Market ₹ / km outstation"],
  ["marketLocal4", "Market 4 h / 40 km ₹"],
  ["marketLocal8", "Market 8 h / 80 km ₹"],
];

export function RateEditor({ rates }: { rates: Rate[] }) {
  return (
    <section>
      <h2 className="text-xl font-extrabold text-slate-900">Rate card</h2>
      <p className="mb-4 mt-1 text-sm text-slate-500">
        Travellers only see the total. Toll, permit and parking are always extra; driver bata applies again after 10 PM. The market prices are only for the “you saved” line; leave them blank to hide it.
      </p>
      <div className="grid gap-4 lg:grid-cols-2">
        {rates.map((r) => (
          <RateCard key={r.carType} rate={r} />
        ))}
      </div>
    </section>
  );
}

function RateCard({ rate }: { rate: Rate }) {
  const router = useRouter();
  const [pending, start] = useTransition();
  const [msg, setMsg] = useState("");
  const [f, setF] = useState<Record<string, string | boolean>>(() =>
    Object.fromEntries(Object.entries(rate).map(([k, v]) => [k, typeof v === "boolean" ? v : v == null ? "" : String(v)])),
  );
  const input = "w-full rounded-xl border border-slate-200 px-3 py-2 text-sm";

  return (
    <article className="rounded-3xl border border-slate-200 bg-white p-4 shadow-sm">
      <div className="mb-3 grid gap-2 sm:grid-cols-2">
        <input className={`${input} font-bold`} value={String(f.label)} onChange={(e) => setF({ ...f, label: e.target.value })} />
        <input className={input} value={String(f.models)} onChange={(e) => setF({ ...f, models: e.target.value })} />
      </div>
      <div className="grid grid-cols-2 gap-2 sm:grid-cols-3">
        {FIELDS.map(([k, label]) => (
          <label key={k} className="text-xs font-semibold text-slate-500">
            {label}
            <input className={`${input} mt-1`} inputMode="numeric" value={String(f[k] ?? "")} onChange={(e) => setF({ ...f, [k]: e.target.value })} />
          </label>
        ))}
      </div>
      <div className="mt-3 flex items-center gap-3">
        <label className="flex items-center gap-2 text-sm font-semibold text-slate-700">
          <input type="checkbox" checked={Boolean(f.active)} onChange={(e) => setF({ ...f, active: e.target.checked })} /> Bookable
        </label>
        <button
          disabled={pending}
          onClick={() =>
            start(async () => {
              const res = await updateCarRate(rate.carType, f);
              setMsg(res.ok ? "Saved." : res.error);
              router.refresh();
            })
          }
          className="ml-auto rounded-xl bg-slate-900 px-4 py-2 text-sm font-bold text-white disabled:opacity-50"
        >
          Save
        </button>
        {msg && <span className="text-sm text-slate-500">{msg}</span>}
      </div>
    </article>
  );
}
