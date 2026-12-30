"use client";

import { useEffect, useRef, useState } from "react";
import { createPortal } from "react-dom";
import Link from "next/link";
import { CalendarDays, CarFront, Check, Flag, Loader2, LocateFixed, MapPin, PartyPopper, Phone, Users, X } from "lucide-react";
import { Confetti } from "./Confetti";
import { FuelSelect, withFuel, type FuelPrice } from "./FuelSelect";
import { PriceBreakdown, type PriceLine } from "./PriceBreakdown";
import { CAR_META } from "@/lib/carbooking/car-meta";
import { MAX_DAYS, daysBetween } from "@/lib/carbooking/dates";
import { reverseGeocodeAddress } from "@/lib/actions/geo";

export type BookSource = {
  kind: "planner" | "group" | "long-trip" | "one-day";
  ref?: string | null;
  title?: string;
  summary?: string | null;
  km?: number;
  days?: number;
  hours?: number;
};

interface CarOption {
  carType: string;
  label: string;
  models: string;
  seats: number;
  fits: boolean;
  covers: string;
  total: number;
  saved: number | null;
  breakdown: PriceLine[];
  fuels?: FuelPrice[];
}
interface Quote {
  trip: { title: string; summary: string | null; days: number; km: number; passengers: number; startDate: string | null; pickup: string | null };
  cars: CarOption[];
  terms: string[];
}
interface Booked {
  booking: { id: string; ref: string; tripTitle: string; startDate: string; pickupTime: string; dropDate?: string | null; carLabel: string; fareEstimate: number };
  saved: number | null;
}

const inr = (n: number) => "₹" + n.toLocaleString("en-IN");
const todayIst = () => new Date(Date.now() + 5.5 * 3600_000).toISOString().slice(0, 10);

const addDays = (ymd: string, n: number) => {
  const t = Date.parse(ymd + "T00:00:00Z");
  return Number.isNaN(t) ? "" : new Date(t + n * 86_400_000).toISOString().slice(0, 10);
};

function devicePosition(): Promise<GeolocationPosition> {
  return new Promise((resolve, reject) => {
    if (!("geolocation" in navigator)) return reject(new Error("This browser can’t share your location. Type the pickup address instead."));
    const refused = () => reject(new Error("Location is turned off. Allow it for this site in your browser and in Saafera settings, or type the pickup address."));
    navigator.geolocation.getCurrentPosition(
      resolve,
      (e) => {
        if (e.code === 1) return refused();
        // No GPS fix in time (indoors, or a laptop): take the network location.
        navigator.geolocation.getCurrentPosition(
          resolve,
          (x) => (x.code === 1 ? refused() : reject(new Error("Couldn’t find your location. Type the pickup address instead."))),
          { enableHighAccuracy: false, timeout: 10_000, maximumAge: 60_000 },
        );
      },
      { enableHighAccuracy: true, timeout: 10_000, maximumAge: 30_000 },
    );
  });
}

async function post<T>(url: string, body: unknown): Promise<T> {
  const res = await fetch(url, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body) });
  const data = await res.json().catch(() => ({}));
  if (!res.ok || data.ok === false) throw new Error(data.error ?? "Something went wrong. Please try again.");
  return data as T;
}

/** "Book a car for this trip": a button that opens the booking sheet. */
export function BookCarButton({
  source,
  passengers = 2,
  startDate,
  className,
  label = "Book a car for this trip",
  initialCar,
  initialFuel,
}: {
  source: BookSource;
  passengers?: number;
  startDate?: string | null;
  className?: string;
  label?: string;
  initialCar?: string;
  initialFuel?: string;
}) {
  const [open, setOpen] = useState(false);
  return (
    <>
      <button
        type="button"
        onClick={() => setOpen(true)}
        className={
          className ??
          "inline-flex min-h-[48px] w-full items-center justify-center gap-2 rounded-2xl bg-[color:var(--s-terra,#d4612a)] px-5 py-3 text-sm font-bold text-white shadow-lg shadow-orange-600/25 transition active:scale-[0.98]"
        }
      >
        <CarFront className="h-5 w-5" /> {label}
      </button>
      {open && <BookCarSheet source={source} passengers={passengers} startDate={startDate} initialCar={initialCar} initialFuel={initialFuel} onClose={() => setOpen(false)} />}
    </>
  );
}

export function BookCarSheet({ source, passengers: initialPax, startDate, initialCar, initialFuel, onClose }: { source: BookSource; passengers: number; startDate?: string | null; initialCar?: string; initialFuel?: string; onClose: () => void }) {
  const [quote, setQuote] = useState<Quote | null>(null);
  const [error, setError] = useState("");
  const [pax, setPax] = useState(initialPax);
  const [car, setCar] = useState<string | null>(initialCar ?? null);
  // Fuel picked per car; a car with no entry uses its default.
  const [fuels, setFuels] = useState<Record<string, string>>(initialCar && initialFuel ? { [initialCar]: initialFuel } : {});
  const [date, setDate] = useState(startDate && startDate >= todayIst() ? startDate : "");
  const [time, setTime] = useState("07:00");
  // Drop date the traveller picked; null follows the length of the trip.
  const [end, setEnd] = useState<string | null>(null);
  const [address, setAddressState] = useState("");
  const addressRef = useRef("");
  const setAddress = (v: string) => {
    addressRef.current = v;
    setAddressState(v);
  };
  const [sameDrop, setSameDrop] = useState(true);
  const [drop, setDrop] = useState("");
  const [locating, setLocating] = useState(false);
  const [locNote, setLocNote] = useState<{ ok: boolean; text: string } | null>(null);
  // True while the prices on screen don't match the form yet.
  const [stale, setStale] = useState(true);
  const [tries, setTries] = useState(0);
  const [phone, setPhone] = useState("");
  const [note, setNote] = useState("");
  const [busy, setBusy] = useState(false);
  const [done, setDone] = useState<Booked | null>(null);

  const planDays = quote?.trip.days ?? 1;
  const endDate = end ?? (date && quote ? addDays(date, planDays - 1) : "");
  const span = date && endDate ? daysBetween(date, endDate) : planDays;
  const spanOk = span >= planDays && span <= Math.max(MAX_DAYS, planDays);
  const days = spanOk ? span : planDays;

  useEffect(() => {
    let live = true;
    setStale(true);
    setError("");
    post<Quote>("/api/car-booking/quote", { source, passengers: pax, pickupTime: time, days: end && days > 1 ? Math.min(days, MAX_DAYS) : null })
      .then((q) => {
        if (!live) return;
        setQuote(q);
        setStale(false);
        if (q.trip.pickup && !addressRef.current) setAddress(q.trip.pickup);
        setCar((c) => (c && q.cars.find((x) => x.carType === c)?.fits ? c : q.cars.find((x) => x.fits)?.carType ?? null));
      })
      .catch((e) => live && setError(e.message));
    return () => {
      live = false;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [pax, time, end ? days : 0, tries]);

  useEffect(() => {
    const prev = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    return () => {
      document.body.style.overflow = prev;
    };
  }, []);

  const cars = quote?.cars.map((c) => withFuel(c, fuels[c.carType]));
  const chosen = cars?.find((c) => c.carType === car);

  function changeDate(v: string) {
    // A drop date picked by hand moves along, so the car is kept for as many days.
    if (end && v) setEnd(addDays(v, days - 1) || null);
    setDate(v);
  }

  async function fillCurrentLocation() {
    const before = addressRef.current;
    setLocating(true);
    setLocNote(null);
    try {
      const { latitude: lat, longitude: lng, accuracy } = (await devicePosition()).coords;
      const found = await reverseGeocodeAddress(lat, lng).catch(() => null);
      // Typed something meanwhile: that wins.
      if (addressRef.current !== before) return;
      setAddress(found ?? `Map location ${lat.toFixed(5)}, ${lng.toFixed(5)}`);
      setLocNote({
        ok: true,
        text: accuracy > 1000 ? "This is only your approximate area. Please correct the address." : "Check the address and add your house or flat number.",
      });
    } catch (e) {
      setLocNote({ ok: false, text: (e as Error).message });
    } finally {
      setLocating(false);
    }
  }

  async function book() {
    if (!car) return setError("Choose a car.");
    if (!date) return setError("Choose the pickup date.");
    if (span < planDays) return setError(planDays > 1 ? `This trip takes ${planDays} days. Choose a later drop date.` : "The drop date can’t be before the pickup date.");
    if (!spanOk) return setError(`A car can be booked for up to ${MAX_DAYS} days.`);
    if (address.trim().length < 5) return setError("Enter the pickup location.");
    if (!sameDrop && drop.trim().length < 5) return setError("Enter the drop location.");
    setBusy(true);
    setError("");
    try {
      setDone(await post<Booked>("/api/car-booking/book", { source, carType: car, fuel: chosen?.fuel ?? null, passengers: pax, startDate: date, pickupTime: time, pickupAddress: address, endDate, dropAddress: sameDrop ? address : drop, phone, note: note || null }));
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  }

  const field = "w-full rounded-2xl border border-[color:var(--border,#e2d7c3)] bg-[color:var(--surface,#fff)] px-4 py-3 text-[15px] text-[color:var(--text,#17211c)] outline-none focus:border-[color:var(--s-terra,#d4612a)]";

  return createPortal(
    <div className="fixed inset-0 z-[2000] flex items-end justify-center bg-black/50 sm:items-center" role="dialog" aria-modal="true" aria-label="Book a car">
      {done && <Confetti />}
      <div className="flex max-h-[92dvh] w-full max-w-lg flex-col overflow-hidden rounded-t-[28px] bg-[color:var(--app-bg,#f7f2e8)] shadow-2xl sm:rounded-[28px]">
        <header className="flex items-center justify-between gap-3 border-b border-[color:var(--border,#e2d7c3)] px-5 py-4">
          <div className="min-w-0">
            <p className="text-xs font-bold uppercase tracking-wide text-[color:var(--muted,#7a857e)]">Book a car</p>
            <h2 className="truncate text-lg font-extrabold text-[color:var(--text,#17211c)]">{quote?.trip.title ?? source.title ?? "Your trip"}</h2>
          </div>
          <button onClick={onClose} aria-label="Close" className="grid h-10 w-10 shrink-0 place-items-center rounded-full border border-[color:var(--border,#e2d7c3)]">
            <X className="h-5 w-5" />
          </button>
        </header>

        {done ? (
          <Celebration done={done} onClose={onClose} />
        ) : (
          <>
            <div className="flex-1 space-y-5 overflow-y-auto px-5 py-4">
              {quote?.trip.summary && <p className="text-sm text-[color:var(--muted,#7a857e)]">{quote.trip.summary}</p>}

              <section>
                <h3 className="mb-2 text-sm font-bold text-[color:var(--text,#17211c)]">Choose your car</h3>
                {!quote && !error && (
                  <p className="flex items-center gap-2 py-6 text-sm text-[color:var(--muted,#7a857e)]"><Loader2 className="h-4 w-4 animate-spin" /> Working out prices…</p>
                )}
                <div className="space-y-2">
                  {cars?.map((c) => (
                    <div
                      key={c.carType}
                      className={`rounded-2xl border-2 p-3 transition ${
                        car === c.carType ? "border-[color:var(--s-terra,#d4612a)] bg-orange-500/5" : "border-[color:var(--border,#e2d7c3)] bg-[color:var(--surface,#fff)]"
                      } ${c.fits ? "" : "opacity-45"}`}
                    >
                    <button
                      type="button"
                      disabled={!c.fits}
                      onClick={() => setCar(c.carType)}
                      className="flex w-full items-center gap-3 text-left"
                    >
                      {CAR_META[c.carType] ? (
                        <span className="relative shrink-0">
                          {/* eslint-disable-next-line @next/next/no-img-element */}
                          <img src={CAR_META[c.carType].photo} alt="" width={72} height={48} className="h-12 w-[72px] rounded-xl border border-slate-100 bg-white object-contain p-0.5" />
                          {car === c.carType && (
                            <span className="absolute -right-1.5 -top-1.5 grid h-5 w-5 place-items-center rounded-full bg-[color:var(--s-terra,#d4612a)] text-white">
                              <Check className="h-3 w-3" />
                            </span>
                          )}
                        </span>
                      ) : (
                        <span className="grid h-11 w-11 shrink-0 place-items-center rounded-xl bg-orange-500/10 text-[color:var(--s-terra,#d4612a)]">
                          {car === c.carType ? <Check className="h-5 w-5" /> : <CarFront className="h-5 w-5" />}
                        </span>
                      )}
                      <span className="min-w-0 flex-1">
                        <span className="block font-extrabold text-[color:var(--text,#17211c)]">{c.label}</span>
                        <span className="block truncate text-xs text-[color:var(--muted,#7a857e)]">
                          {c.models} · {c.seats} seats{c.fits ? "" : ` · too small for ${pax}`}
                        </span>
                      </span>
                      <span className="text-right">
                        <span className="block text-lg font-extrabold text-[color:var(--text,#17211c)]">{inr(c.total)}</span>
                        {c.saved ? <span className="block text-[11px] font-bold text-emerald-600">Save {inr(c.saved)}</span> : null}
                      </span>
                    </button>
                    <FuelSelect
                      car={c}
                      value={c.fuel}
                      disabled={!c.fits}
                      onChange={(f) => {
                        setFuels((v) => ({ ...v, [c.carType]: f }));
                        setCar(c.carType);
                      }}
                    />
                    </div>
                  ))}
                </div>
                {chosen && (
                  <div className="mt-3">
                    <p className="mb-1.5 text-xs font-bold text-[color:var(--muted,#7a857e)]">
                      {chosen.label}: {chosen.covers.toLowerCase()}
                    </p>
                    <PriceBreakdown lines={chosen.breakdown} total={chosen.total} saved={chosen.saved} />
                  </div>
                )}
              </section>

              <section className="grid grid-cols-2 gap-3">
                <label className="col-span-2 text-xs font-bold text-[color:var(--muted,#7a857e)]">
                  <span className="mb-1 flex items-center gap-1"><Users className="h-3.5 w-3.5" /> Passengers</span>
                  <div className="flex items-center gap-2">
                    <button type="button" onClick={() => setPax((p) => Math.max(1, p - 1))} className="h-11 w-11 rounded-2xl border border-[color:var(--border,#e2d7c3)] text-lg font-bold">−</button>
                    <span className="w-10 text-center text-lg font-extrabold text-[color:var(--text,#17211c)]">{pax}</span>
                    <button type="button" onClick={() => setPax((p) => Math.min(7, p + 1))} className="h-11 w-11 rounded-2xl border border-[color:var(--border,#e2d7c3)] text-lg font-bold">+</button>
                  </div>
                </label>
                <label className="text-xs font-bold text-[color:var(--muted,#7a857e)]">
                  <span className="mb-1 flex items-center gap-1"><CalendarDays className="h-3.5 w-3.5" /> Pickup date</span>
                  <input type="date" min={todayIst()} value={date} onChange={(e) => changeDate(e.target.value)} className={field} />
                </label>
                <label className="text-xs font-bold text-[color:var(--muted,#7a857e)]">
                  <span className="mb-1 block">Pickup time</span>
                  <input type="time" min="06:00" max="22:00" step={900} value={time} onChange={(e) => setTime(e.target.value)} className={field} />
                </label>
                <div className="col-span-2 text-xs font-bold text-[color:var(--muted,#7a857e)]">
                  <div className="mb-1 flex items-center justify-between gap-2">
                    <label htmlFor="car-pickup" className="flex items-center gap-1"><MapPin className="h-3.5 w-3.5" /> Pickup location</label>
                    <button type="button" onClick={fillCurrentLocation} disabled={locating} className="flex min-h-[36px] items-center gap-1.5 rounded-full border border-[color:var(--s-terra,#d4612a)] px-3 text-xs font-bold text-[color:var(--s-terra,#d4612a)] disabled:opacity-60">
                      {locating ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <LocateFixed className="h-3.5 w-3.5" />}
                      {locating ? "Finding you…" : "Use current location"}
                    </button>
                  </div>
                  <textarea id="car-pickup" rows={3} maxLength={300} value={address} onChange={(e) => setAddress(e.target.value)} placeholder="Or type: house / building, area, landmark" className={field} />
                  {locNote && <p role="status" className={`mt-1 font-semibold ${locNote.ok ? "" : "text-red-600"}`}>{locNote.text}</p>}
                </div>
                <div className="col-span-2 text-xs font-bold text-[color:var(--muted,#7a857e)]">
                  <div className="mb-1 flex min-h-[36px] items-center justify-between gap-2">
                    <span className="flex items-center gap-1"><Flag className="h-3.5 w-3.5" /> Drop location</span>
                    <label className="flex min-h-[36px] cursor-pointer items-center gap-2">
                      <input type="checkbox" checked={sameDrop} onChange={(e) => setSameDrop(e.target.checked)} className="h-4 w-4 accent-[color:var(--s-terra,#d4612a)]" />
                      Same as pickup
                    </label>
                  </div>
                  {!sameDrop && (
                    <>
                      <textarea aria-label="Drop location" rows={2} maxLength={300} value={drop} onChange={(e) => setDrop(e.target.value)} placeholder="Where should the driver drop you?" className={field} />
                      <p className="mt-1 font-medium">A different drop place can change the distance. The final amount is settled on the actual km.</p>
                    </>
                  )}
                </div>
                <label className="col-span-2 text-xs font-bold text-[color:var(--muted,#7a857e)]">
                  <span className="mb-1 flex items-center gap-1"><CalendarDays className="h-3.5 w-3.5" /> Drop date</span>
                  <input type="date" min={date ? addDays(date, planDays - 1) : todayIst()} max={date ? addDays(date, Math.max(MAX_DAYS, planDays) - 1) : undefined} value={endDate} disabled={!date} onChange={(e) => setEnd(e.target.value || null)} className={`${field} disabled:opacity-60`} />
                  <span className="mt-1 block font-medium">
                    {!date ? "Choose the pickup date first." : !spanOk ? (span < planDays ? `This trip takes ${planDays} ${planDays === 1 ? "day" : "days"}. Choose a later date.` : `A car can be booked for up to ${MAX_DAYS} days.`) : `${days} ${days === 1 ? "day" : "days"}${days > planDays ? `, ${days - planDays} more than the trip needs. The price includes this.` : ""}`}
                  </span>
                </label>
                <label className="col-span-2 text-xs font-bold text-[color:var(--muted,#7a857e)]">
                  <span className="mb-1 flex items-center gap-1"><Phone className="h-3.5 w-3.5" /> Mobile number (for WhatsApp updates)</span>
                  <input type="tel" inputMode="tel" value={phone} onChange={(e) => setPhone(e.target.value)} placeholder="10-digit mobile number" className={field} />
                </label>
                <label className="col-span-2 text-xs font-bold text-[color:var(--muted,#7a857e)]">
                  <span className="mb-1 block">Anything the driver should know? (optional)</span>
                  <input value={note} onChange={(e) => setNote(e.target.value)} placeholder="Luggage, child seat, pickup landmark…" className={field} />
                </label>
              </section>

              {quote && (
                <ul className="space-y-1 rounded-2xl bg-[color:var(--surface-2,#ece2cf)] p-3 text-xs text-[color:var(--muted,#7a857e)]">
                  {quote.terms.map((t) => (
                    <li key={t}>• {t}</li>
                  ))}
                </ul>
              )}
            </div>

            <footer className="border-t border-[color:var(--border,#e2d7c3)] px-5 py-4">
              {error && <p className="mb-2 rounded-xl bg-red-500/10 px-3 py-2 text-sm font-semibold text-red-600">{error}</p>}
              <button
                type="button"
                onClick={stale && error ? () => setTries((n) => n + 1) : book}
                disabled={busy || (stale ? !error : !chosen)}
                className="flex min-h-[52px] w-full items-center justify-center gap-2 rounded-2xl bg-[color:var(--s-terra,#d4612a)] px-5 text-base font-extrabold text-white disabled:opacity-50"
              >
                {busy || (stale && !error) ? <Loader2 className="h-5 w-5 animate-spin" /> : <CarFront className="h-5 w-5" />}
                {stale ? (error ? "Try again" : "Updating price…") : chosen ? `Book ${chosen.label} · ${inr(chosen.total)}` : "Choose a car"}
              </button>
              <p className="mt-2 text-center text-[11px] text-[color:var(--muted,#7a857e)]">Pay the driver after the trip. No payment now.</p>
            </footer>
          </>
        )}
      </div>
    </div>,
    document.body,
  );
}

function Celebration({ done, onClose }: { done: Booked; onClose: () => void }) {
  const b = done.booking;
  return (
    <div className="flex flex-1 flex-col items-center overflow-y-auto px-6 py-8 text-center">
      <span className="grid h-20 w-20 animate-[pop_0.5s_ease-out] place-items-center rounded-full bg-gradient-to-br from-amber-400 to-orange-600 text-white shadow-xl shadow-orange-600/30">
        <PartyPopper className="h-10 w-10" />
      </span>
      <h3 className="mt-5 text-3xl font-extrabold text-[color:var(--text,#17211c)]">Congratulations!</h3>
      <p className="mt-1 text-[15px] text-[color:var(--muted,#7a857e)]">Your car is booked for {b.tripTitle}.</p>
      {done.saved ? (
        <div className="mt-5 w-full rounded-3xl border-2 border-dashed border-emerald-500/50 bg-emerald-500/10 px-5 py-4">
          <p className="text-xs font-bold uppercase tracking-wide text-emerald-700">You saved</p>
          <p className="text-4xl font-extrabold text-emerald-600">{inr(done.saved)}</p>
          <p className="text-xs text-emerald-700">compared with usual cab prices for this trip</p>
        </div>
      ) : null}
      <dl className="mt-5 w-full space-y-2 rounded-3xl bg-[color:var(--surface,#fff)] p-4 text-left text-sm">
        <div className="flex justify-between"><dt className="text-[color:var(--muted,#7a857e)]">Booking ID</dt><dd className="font-extrabold">{b.ref}</dd></div>
        <div className="flex justify-between"><dt className="text-[color:var(--muted,#7a857e)]">Car</dt><dd className="font-bold">{b.carLabel}</dd></div>
        <div className="flex justify-between"><dt className="text-[color:var(--muted,#7a857e)]">Pickup</dt><dd className="font-bold">{new Date(`${b.startDate}T${b.pickupTime}:00+05:30`).toLocaleString("en-IN", { day: "numeric", month: "short", hour: "numeric", minute: "2-digit", timeZone: "Asia/Kolkata" })}</dd></div>
        {b.dropDate && <div className="flex justify-between"><dt className="text-[color:var(--muted,#7a857e)]">Drop</dt><dd className="font-bold">{new Date(`${b.dropDate}T00:00:00+05:30`).toLocaleDateString("en-IN", { day: "numeric", month: "short", timeZone: "Asia/Kolkata" })}</dd></div>}
        <div className="flex justify-between"><dt className="text-[color:var(--muted,#7a857e)]">Estimated fare</dt><dd className="font-extrabold">{inr(b.fareEstimate)}</dd></div>
      </dl>
      <p className="mt-4 text-sm text-[color:var(--muted,#7a857e)]">We’ve sent the details to your WhatsApp. The driver’s name and car number will follow once your booking is confirmed.</p>
      <div className="mt-6 grid w-full gap-2">
        <Link href="/cars" className="flex min-h-[48px] items-center justify-center rounded-2xl bg-[color:var(--s-terra,#d4612a)] font-bold text-white">View my bookings</Link>
        <button onClick={onClose} className="min-h-[48px] rounded-2xl border border-[color:var(--border,#e2d7c3)] font-bold">Done</button>
      </div>
    </div>
  );
}
