"use client";

import { useState, useTransition } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { CalendarDays, MessageCircle, Phone, Users } from "lucide-react";
import { resendBookingWhatsapp, updateCarBooking } from "@/lib/actions/admin-car-bookings";

interface Row {
  id: string;
  ref: string;
  userName: string | null;
  phone: string;
  sourceKind: string;
  tripTitle: string;
  routeSummary: string | null;
  startDate: string;
  pickupTime: string;
  pickupAddress: string;
  dropDate: string | null;
  dropAddress: string | null;
  days: number;
  km: number;
  passengers: number;
  carLabel: string;
  tripKind: string;
  fareEstimate: number;
  saved: number | null;
  breakdownJson: string | null;
  note: string | null;
  status: "requested" | "confirmed" | "completed" | "cancelled";
  driverName: string | null;
  driverPhone: string | null;
  vehicleNo: string | null;
  finalFare: number | null;
  adminNote: string | null;
  whatsappStatus: string | null;
  createdAt: string;
}

const TABS = [
  ["requested", "New"],
  ["confirmed", "Confirmed"],
  ["completed", "Completed"],
  ["cancelled", "Cancelled"],
  ["all", "All"],
] as const;
const TONE: Record<Row["status"], string> = {
  requested: "bg-amber-100 text-amber-800",
  confirmed: "bg-sky-100 text-sky-800",
  completed: "bg-emerald-100 text-emerald-800",
  cancelled: "bg-slate-200 text-slate-600",
};
const SOURCE: Record<string, string> = { planner: "Trip planner", group: "Group trip", "long-trip": "Road trip package", "one-day": "One-day trip" };
const inr = (n: number) => "₹" + n.toLocaleString("en-IN");
const when = (d: string, t: string) => {
  const date = new Date(`${d}T${t}:00+05:30`);
  return date.toLocaleString("en-IN", { weekday: "short", day: "numeric", month: "short", hour: "numeric", minute: "2-digit", timeZone: "Asia/Kolkata" });
};

const day = (d: string) => new Date(`${d}T00:00:00+05:30`).toLocaleDateString("en-IN", { weekday: "short", day: "numeric", month: "short", timeZone: "Asia/Kolkata" });

export function BookingAdminList({ bookings, status }: { bookings: Row[]; status: string }) {
  return (
    <section className="mb-10">
      <nav className="mb-4 flex flex-wrap gap-2">
        {TABS.map(([key, label]) => (
          <Link
            key={key}
            href={`/admin/car-bookings?status=${key}`}
            className={`rounded-full px-4 py-2 text-sm font-semibold ${status === key ? "bg-slate-900 text-white" : "border border-slate-200 bg-white text-slate-700"}`}
          >
            {label}
          </Link>
        ))}
      </nav>
      {bookings.length === 0 ? (
        <div className="rounded-3xl border border-dashed border-slate-300 bg-white p-10 text-center text-slate-500">No bookings here.</div>
      ) : (
        <div className="space-y-4">
          {bookings.map((b) => (
            <BookingCard key={b.id} b={b} />
          ))}
        </div>
      )}
    </section>
  );
}

function BookingCard({ b }: { b: Row }) {
  const router = useRouter();
  const [pending, start] = useTransition();
  const [msg, setMsg] = useState<{ ok: boolean; text: string } | null>(null);
  const [f, setF] = useState({
    status: b.status,
    driverName: b.driverName ?? "",
    driverPhone: b.driverPhone ?? "",
    vehicleNo: b.vehicleNo ?? "",
    finalFare: b.finalFare?.toString() ?? "",
    adminNote: b.adminNote ?? "",
  });
  const set = (k: keyof typeof f) => (e: React.ChangeEvent<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>) =>
    setF((x) => ({ ...x, [k]: e.target.value }));
  const breakdown: { label: string; amount: number }[] = b.breakdownJson ? JSON.parse(b.breakdownJson) : [];

  function save(next?: Row["status"]) {
    setMsg(null);
    const body = { ...f, status: next ?? f.status };
    start(async () => {
      const res = await updateCarBooking(b.id, body);
      setMsg(res.ok ? { ok: true, text: res.whatsapp ? `Saved. WhatsApp: ${res.whatsapp}` : "Saved." } : { ok: false, text: res.error });
      if (res.ok) router.refresh();
    });
  }
  function resend() {
    setMsg(null);
    start(async () => {
      const res = await resendBookingWhatsapp(b.id);
      setMsg(res.ok ? { ok: true, text: `WhatsApp: ${res.whatsapp}` } : { ok: false, text: res.error });
      router.refresh();
    });
  }

  const input = "w-full rounded-xl border border-slate-200 px-3 py-2 text-sm";
  return (
    <article className="rounded-3xl border border-slate-200 bg-white p-5 shadow-sm">
      <header className="flex flex-wrap items-start justify-between gap-2">
        <div>
          <p className="text-xs font-bold uppercase tracking-wide text-slate-400">
            {b.ref} · {SOURCE[b.sourceKind] ?? b.sourceKind}
          </p>
          <h2 className="text-lg font-extrabold text-slate-900">{b.tripTitle}</h2>
          {b.routeSummary && <p className="mt-0.5 text-sm text-slate-500">{b.routeSummary}</p>}
        </div>
        <span className={`rounded-full px-3 py-1 text-xs font-bold capitalize ${TONE[b.status]}`}>{b.status}</span>
      </header>

      <div className="mt-4 grid gap-4 md:grid-cols-3">
        <div className="space-y-1.5 text-sm text-slate-700">
          <p className="flex items-center gap-2"><CalendarDays className="h-4 w-4 text-slate-400" /> {when(b.startDate, b.pickupTime)} · {b.days} {b.days === 1 ? "day" : "days"}</p>
          <p className="flex items-center gap-2"><Users className="h-4 w-4 text-slate-400" /> {b.passengers} passengers · {b.carLabel}</p>
          <p><span className="font-semibold">Pickup:</span> {b.pickupAddress}</p>
          {(b.dropDate || b.dropAddress) && (
            <p><span className="font-semibold">Drop:</span> {b.dropDate ? `${day(b.dropDate)} · ` : ""}{!b.dropAddress || b.dropAddress === b.pickupAddress ? "Same as pickup" : b.dropAddress}</p>
          )}
          {b.note && <p><span className="font-semibold">Note:</span> {b.note}</p>}
        </div>
        <div className="space-y-1.5 text-sm text-slate-700">
          <p className="font-semibold">{b.userName ?? "Traveller"}</p>
          <p className="flex items-center gap-3">
            <a href={`tel:${b.phone}`} className="inline-flex items-center gap-1 font-semibold text-sky-700"><Phone className="h-4 w-4" /> {b.phone}</a>
            <a href={`https://wa.me/${b.phone.replace(/\D/g, "").replace(/^(\d{10})$/, "91$1")}`} target="_blank" rel="noreferrer" className="inline-flex items-center gap-1 font-semibold text-emerald-700"><MessageCircle className="h-4 w-4" /> WhatsApp</a>
          </p>
          <p className="text-xs text-slate-400">Booked {new Date(b.createdAt).toLocaleString("en-IN", { timeZone: "Asia/Kolkata" })}</p>
          {b.whatsappStatus && <p className="text-xs text-slate-400">WhatsApp: {b.whatsappStatus}</p>}
        </div>
        <div className="rounded-2xl bg-slate-50 p-3 text-sm">
          <p className="flex justify-between font-bold text-slate-900"><span>Estimate ({b.km} km)</span><span>{inr(b.fareEstimate)}</span></p>
          {breakdown.map((x) => (
            <p key={x.label} className="flex justify-between text-slate-500"><span>{x.label}</span><span>{inr(x.amount)}</span></p>
          ))}
          <p className="mt-1 text-xs text-slate-400">Toll, permit and parking extra.{b.saved ? ` Shown to traveller as saving ${inr(b.saved)}.` : ""}</p>
        </div>
      </div>

      <div className="mt-4 grid gap-3 border-t border-slate-100 pt-4 sm:grid-cols-2 lg:grid-cols-5">
        <input className={input} placeholder="Driver name" value={f.driverName} onChange={set("driverName")} />
        <input className={input} placeholder="Driver phone" value={f.driverPhone} onChange={set("driverPhone")} inputMode="tel" />
        <input className={input} placeholder="Car number" value={f.vehicleNo} onChange={set("vehicleNo")} />
        <input className={input} placeholder="Final amount (after trip)" value={f.finalFare} onChange={set("finalFare")} inputMode="numeric" />
        <select className={input} value={f.status} onChange={set("status")}>
          <option value="requested">New</option>
          <option value="confirmed">Confirmed</option>
          <option value="completed">Completed</option>
          <option value="cancelled">Cancelled</option>
        </select>
        <textarea className={`${input} sm:col-span-2 lg:col-span-5`} rows={2} placeholder="Note for the team (not shown to the traveller)" value={f.adminNote} onChange={set("adminNote")} />
      </div>

      <footer className="mt-3 flex flex-wrap items-center gap-2">
        {b.status === "requested" && (
          <button disabled={pending} onClick={() => save("confirmed")} className="rounded-xl bg-emerald-600 px-4 py-2 text-sm font-bold text-white disabled:opacity-50">
            Confirm &amp; send driver details
          </button>
        )}
        {b.status === "confirmed" && (
          <button disabled={pending} onClick={() => save("completed")} className="rounded-xl bg-emerald-600 px-4 py-2 text-sm font-bold text-white disabled:opacity-50">
            Mark completed
          </button>
        )}
        <button disabled={pending} onClick={() => save()} className="rounded-xl border border-slate-200 px-4 py-2 text-sm font-bold text-slate-700 disabled:opacity-50">
          Save
        </button>
        <button disabled={pending} onClick={resend} className="rounded-xl border border-slate-200 px-4 py-2 text-sm font-bold text-slate-700 disabled:opacity-50">
          Resend WhatsApp
        </button>
        {msg && <span className={`text-sm font-semibold ${msg.ok ? "text-emerald-700" : "text-red-600"}`}>{msg.text}</span>}
      </footer>
    </article>
  );
}
