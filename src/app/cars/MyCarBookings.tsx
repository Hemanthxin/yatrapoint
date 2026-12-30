"use client";

import { useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import { CalendarDays, CarFront, Flag, MapPin, Phone, Users } from "lucide-react";
import { PriceBreakdown, type PriceLine } from "@/components/app/carbooking/PriceBreakdown";

interface Row {
  id: string;
  ref: string;
  tripTitle: string;
  routeSummary: string | null;
  startDate: string;
  pickupTime: string;
  pickupAddress: string;
  dropDate: string | null;
  dropAddress: string | null;
  days: number;
  passengers: number;
  carLabel: string;
  fareEstimate: number;
  saved: number | null;
  status: "requested" | "confirmed" | "completed" | "cancelled";
  driverName: string | null;
  driverPhone: string | null;
  vehicleNo: string | null;
  finalFare: number | null;
  breakdown: PriceLine[];
}

const LABEL: Record<Row["status"], [string, string]> = {
  requested: ["Waiting for confirmation", "bg-amber-100 text-amber-800"],
  confirmed: ["Confirmed", "bg-sky-100 text-sky-800"],
  completed: ["Completed", "bg-emerald-100 text-emerald-800"],
  cancelled: ["Cancelled", "bg-slate-200 text-slate-600"],
};
const inr = (n: number) => "₹" + n.toLocaleString("en-IN");
const when = (d: string, t: string) =>
  new Date(`${d}T${t}:00+05:30`).toLocaleString("en-IN", { weekday: "short", day: "numeric", month: "short", hour: "numeric", minute: "2-digit", timeZone: "Asia/Kolkata" });

const day = (d: string) => new Date(`${d}T00:00:00+05:30`).toLocaleDateString("en-IN", { weekday: "short", day: "numeric", month: "short", timeZone: "Asia/Kolkata" });

export function MyCarBookings({ bookings }: { bookings: Row[] }) {
  const router = useRouter();
  const [pending, start] = useTransition();
  const [error, setError] = useState("");

  function cancel(id: string) {
    if (!confirm("Cancel this car booking?")) return;
    setError("");
    start(async () => {
      const res = await fetch(`/api/car-booking/bookings/${id}`, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ action: "cancel" }) });
      const data = await res.json().catch(() => ({}));
      if (!res.ok) setError(data.error ?? "Couldn’t cancel.");
      router.refresh();
    });
  }

  if (bookings.length === 0) {
    return (
      <div className="mt-6 rounded-3xl border border-dashed border-slate-300 bg-white p-8 text-center">
        <CarFront className="mx-auto h-10 w-10 text-slate-300" />
        <p className="mt-2 font-bold text-slate-700">No car bookings yet</p>
        <p className="text-sm text-slate-500">Pick a road trip package or finalise a group trip below, then tap “Book a car”.</p>
      </div>
    );
  }

  return (
    <div className="mt-6 space-y-4">
      {error && <p className="rounded-xl bg-red-50 px-4 py-2 text-sm font-semibold text-red-600">{error}</p>}
      {bookings.map((b) => {
        const [label, tone] = LABEL[b.status];
        return (
          <article key={b.id} className="card rounded-3xl border border-slate-200 bg-white p-5 shadow-sm">
            <div className="flex items-start justify-between gap-3">
              <div className="min-w-0">
                <p className="text-xs font-bold uppercase tracking-wide text-slate-400">{b.ref}</p>
                <h3 className="text-lg font-extrabold text-slate-900">{b.tripTitle}</h3>
              </div>
              <span className={`shrink-0 rounded-full px-3 py-1 text-xs font-bold ${tone}`}>{label}</span>
            </div>
            <div className="mt-3 space-y-1.5 text-sm text-slate-600">
              <p className="flex items-center gap-2"><CalendarDays className="h-4 w-4 text-slate-400" /> {when(b.startDate, b.pickupTime)} · {b.days} {b.days === 1 ? "day" : "days"}</p>
              <p className="flex items-center gap-2"><Users className="h-4 w-4 text-slate-400" /> {b.carLabel} · {b.passengers} passengers</p>
              <p className="flex items-start gap-2"><MapPin className="mt-0.5 h-4 w-4 shrink-0 text-slate-400" /> <span className="min-w-0 break-words">Pickup: {b.pickupAddress}</span></p>
              {(b.dropDate || b.dropAddress) && (
                <p className="flex items-start gap-2"><Flag className="mt-0.5 h-4 w-4 shrink-0 text-slate-400" /> <span className="min-w-0 break-words">Drop: {b.dropDate ? `${day(b.dropDate)} · ` : ""}{!b.dropAddress || b.dropAddress === b.pickupAddress ? "same as pickup" : b.dropAddress}</span></p>
              )}
            </div>
            {b.status === "confirmed" && b.driverName && (
              <div className="mt-3 flex items-center justify-between gap-3 rounded-2xl bg-sky-50 p-3">
                <div className="text-sm">
                  <p className="font-extrabold text-slate-900">{b.driverName}</p>
                  <p className="text-slate-600">{b.vehicleNo}</p>
                </div>
                {b.driverPhone && (
                  <a href={`tel:${b.driverPhone}`} className="inline-flex min-h-[44px] items-center gap-2 rounded-xl bg-sky-600 px-4 text-sm font-bold text-white">
                    <Phone className="h-4 w-4" /> Call driver
                  </a>
                )}
              </div>
            )}
            {b.breakdown?.length > 0 && (
              <details className="group mt-3">
                <summary className="cursor-pointer list-none text-sm font-bold text-orange-700">
                  Price details <span className="inline-block transition group-open:rotate-180">▾</span>
                </summary>
                <PriceBreakdown lines={b.breakdown} total={b.fareEstimate} className="mt-2" />
                {b.finalFare ? <p className="mt-1 text-xs text-slate-500">Final amount after the trip: {inr(b.finalFare)}</p> : null}
              </details>
            )}
            <div className="mt-3 flex items-end justify-between gap-3 border-t border-slate-100 pt-3">
              <div>
                <p className="text-xs text-slate-400">{b.finalFare ? "Final amount" : "Estimated fare"}</p>
                <p className="text-xl font-extrabold text-slate-900">{inr(b.finalFare ?? b.fareEstimate)}</p>
                {b.saved && b.status !== "cancelled" ? <p className="text-xs font-bold text-emerald-600">You saved {inr(b.saved)}</p> : null}
              </div>
              {(b.status === "requested" || b.status === "confirmed") && (
                <button disabled={pending} onClick={() => cancel(b.id)} className="min-h-[44px] rounded-xl border border-slate-200 px-4 text-sm font-bold text-slate-600 disabled:opacity-50">
                  Cancel booking
                </button>
              )}
            </div>
          </article>
        );
      })}
    </div>
  );
}
