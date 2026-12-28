import type { Metadata } from "next";
import { notFound, redirect } from "next/navigation";
import { Calendar, MapPin, Wallet, ExternalLink, Car, Clock, Navigation, Ticket, Timer } from "lucide-react";
import { auth } from "@/auth";
import { AppShell } from "@/components/app/AppShell";
import { BackButton } from "@/components/app/BackButton";
import { getLongTripBySlug, parseItinerary, listSavedLongTripIds } from "@/lib/queries/long-trips";
import { logTripHistory } from "@/lib/actions/long-trips";
import { estimateLongTripBudget, defaultBudgetParams } from "@/lib/budget";
import { formatINR } from "@/lib/format";
import { multiStopDirectionsUrl } from "@/lib/maps";
import { TripActions } from "./TripActions";
import { CarPackages } from "@/components/app/carbooking/CarPackages";
import { Reveal } from "@/components/app/Reveal";
import { BASE_POINT, directionsUrl, fmtDrive, getTripRoute, type TripStopView } from "@/lib/long-trip-routes";
import { RoadTripMap } from "./RoadTripMap";

interface PageProps {
  params: Promise<{ state: string; slug: string }>;
}

export async function generateMetadata({ params }: PageProps): Promise<Metadata> {
  const { slug } = await params;
  const trip = await getLongTripBySlug(slug);
  return { title: trip ? `${trip.title} | Saafera` : "Long trip" };
}

export default async function LongTripDetailPage({ params }: PageProps) {
  const session = await auth();
  if (!session?.user) redirect("/");
  const u = session.user;
  const { state: rawState, slug } = await params;
  const state = decodeURIComponent(rawState);

  const trip = await getLongTripBySlug(slug);
  if (!trip || trip.state !== state) notFound();

  const itinerary = parseItinerary(trip.itinerary);
  const budget = estimateLongTripBudget({
    days: trip.days,
    distanceKm: trip.distanceKm,
    vehicle: defaultBudgetParams.vehicle,
    people: defaultBudgetParams.people,
  });
  const mapsUrl = multiStopDirectionsUrl(trip.baseCity, itinerary.map((d) => d.items));

  const [savedIds, route] = await Promise.all([
    listSavedLongTripIds(u.id ?? ""),
    // Log every time this plan is opened — powers "Trip history".
    logTripHistory({ kind: "long-trip", refSlug: trip.slug, title: trip.title }),
    getTripRoute(trip.slug, trip.days),
  ]).then(([ids, , r]) => [ids, r] as const);
  const stopAt = new Map((route?.stops ?? []).map((st) => [`${st.day}:${st.item}`, st]));

  return (
    <AppShell userLabel={u.name || u.email || u.phone || "Traveller"} userImage={u.image}>
      <Reveal className="mx-auto max-w-3xl" amount={0}>
        <BackButton fallback={`/budget-planner/long-trips/${encodeURIComponent(state)}`} />

        <header className="mt-3">
          <p className="text-xs font-bold uppercase tracking-wide text-emerald-600">
            {trip.baseCity} → {state}
          </p>
          <h1 className="mt-1 text-2xl font-extrabold tracking-tight text-slate-900 sm:text-3xl">
            {trip.title}
          </h1>
          <p className="mt-1 flex items-center gap-1 text-sm font-medium text-slate-500">
            <MapPin className="h-4 w-4 shrink-0 text-emerald-600" /> {trip.destinationSummary}
          </p>
        </header>

        <div className="mt-4">
          <TripActions longTripId={trip.id} initialSaved={savedIds.has(trip.id)} title={trip.title} />
        </div>

        {route && (
          <RoadTripMap
            title={trip.title}
            origin={BASE_POINT}
            pins={route.stops.map((p) => ({ n: p.n, day: p.day, name: p.name, lat: p.lat, lng: p.lng }))}
            geometry={route.geometry}
            days={route.days}
            fullRouteUrl={route.fullRouteUrl}
          />
        )}

        <CarPackages kind="long-trip" slug={trip.slug} userId={u.id ?? ""} className="mt-5" />


        {/* Quick stats */}
        <div className="mt-5 grid grid-cols-2 gap-3 rounded-2xl border border-slate-200 bg-slate-50 p-4 sm:grid-cols-3">
          <Stat icon={<Calendar className="h-4 w-4" />} label="Duration" value={`${trip.days} days`} />
          <Stat
            icon={<MapPin className="h-4 w-4" />}
            label="Road distance"
            value={route?.totalKm ? `${route.totalKm} km round trip` : trip.distanceKm ? `${trip.distanceKm} km one-way` : "Varies"}
          />
          {route?.driveMin ? <Stat icon={<Car className="h-4 w-4" />} label="Driving time" value={fmtDrive(route.driveMin)} /> : null}
          {route ? <Stat icon={<MapPin className="h-4 w-4" />} label="Stops" value={`${route.stops.length} places`} /> : null}
          <Stat icon={<Wallet className="h-4 w-4" />} label="Est. total (2 people)" value={formatINR(budget.total)} />
          <Stat icon={<Wallet className="h-4 w-4" />} label="Per person" value={formatINR(budget.perPerson)} />
        </div>

        {/* Cost split */}
        <section className="mt-6 rounded-3xl border border-slate-200 bg-white p-5 shadow-sm">
          <h2 className="text-lg font-extrabold tracking-tight text-slate-900">Estimated cost split — in your own vehicle</h2>
          <p className="mt-0.5 text-xs text-slate-500">
            If you drive your own car. Mid-range estimate for a hatchback, 2 travellers — adjust in the budget planner for your own numbers. Booking a Saafera car instead? See the car prices above.
          </p>
          <dl className="mt-4 space-y-2 text-sm">
            <Row label="Fuel for your car (round trip)" value={formatINR(budget.fuelTotal)} />
            <Row label={`Stay (${Math.max(0, trip.days - 1)} nights)`} value={formatINR(budget.stayTotal)} />
            <Row label="Food (full board)" value={formatINR(budget.foodTotal)} />
            <Row label="Entry fees & local transport" value={formatINR(budget.miscTotal)} />
            <div className="my-2 h-px bg-slate-200" />
            <div className="flex items-center justify-between">
              <dt className="text-base font-extrabold text-slate-900">Total</dt>
              <dd className="text-xl font-extrabold text-gradient">{formatINR(budget.total)}</dd>
            </div>
          </dl>
        </section>

        {/* Day-by-day itinerary */}
        <section className="mt-6 rounded-3xl border border-slate-200 bg-white p-5 shadow-sm">
          <h2 className="text-lg font-extrabold tracking-tight text-slate-900">Day-by-day plan</h2>
          <p className="mt-0.5 text-xs text-slate-500">Numbers match the pins on the map. Drive times are without stops or traffic.</p>
          <ol className="mt-4 space-y-6">
            {itinerary.map((d) => {
              const dayRoute = route?.days.find((x) => x.day === d.day);
              const isLast = d.day === itinerary[itinerary.length - 1]?.day;
              return (
                <li key={d.day}>
                  <div className="flex flex-wrap items-center justify-between gap-2 border-b border-slate-100 pb-2">
                    <p className="flex items-center gap-2 text-base font-extrabold text-slate-900">
                      <span className="grid h-7 w-7 place-items-center rounded-full bg-gradient-to-br from-emerald-500 to-green-600 text-xs font-bold text-white">{d.day}</span>
                      Day {d.day}
                    </p>
                    {dayRoute && dayRoute.driveKm > 0 && (
                      <p className="flex items-center gap-1 text-xs font-semibold text-slate-500">
                        <Car className="h-3.5 w-3.5" /> {dayRoute.driveKm} km · {fmtDrive(dayRoute.driveMin)} driving
                      </p>
                    )}
                  </div>
                  <ul className="mt-3 space-y-3">
                    {d.items.map((item, i) => {
                      const st = stopAt.get(`${d.day}:${i}`);
                      return st ? <StopRow key={i} text={item} stop={st} /> : (
                        <li key={i} className="flex items-start gap-2 pl-1 text-sm text-slate-500">
                          <span className="mt-2 h-1.5 w-1.5 shrink-0 rounded-full bg-slate-300" />
                          {item}
                        </li>
                      );
                    })}
                    {isLast && route?.returnLeg && (
                      <li className="flex items-center gap-2 pl-1 text-sm font-semibold text-slate-600">
                        <Car className="h-4 w-4 text-emerald-600" /> Drive back to {trip.baseCity} · {Math.round(route.returnLeg.km)} km · {fmtDrive(route.returnLeg.min)}
                      </li>
                    )}
                  </ul>
                  {dayRoute?.navigate.map((n) => (
                    <a
                      key={n.url}
                      href={n.url}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="mt-3 inline-flex min-h-[40px] items-center gap-1.5 rounded-xl border border-emerald-200 bg-emerald-50 px-3 text-xs font-bold text-emerald-700 transition hover:bg-emerald-100"
                    >
                      <Navigation className="h-3.5 w-3.5" /> Navigate {n.label}
                    </a>
                  ))}
                </li>
              );
            })}
          </ol>
        </section>

        <a
          href={route?.fullRouteUrl ?? mapsUrl}
          target="_blank"
          rel="noopener noreferrer"
          className="mt-6 flex w-full items-center justify-center gap-2 rounded-2xl bg-gradient-to-r from-emerald-500 to-green-600 py-3.5 text-sm font-bold text-white shadow-lg shadow-emerald-500/40 transition hover:scale-[1.01] active:scale-95"
        >
          Open full route in Google Maps <ExternalLink className="h-4 w-4" />
        </a>

        <p className="mt-3 text-center text-xs text-slate-400">
          Distances, costs and timings are indicative — always reconfirm details before you travel.
        </p>
      </Reveal>
    </AppShell>
  );
}

function StopRow({ text, stop }: { text: string; stop: TripStopView }) {
  const p = stop.place;
  return (
    <li className="rounded-2xl border border-slate-200 bg-slate-50/60 p-3">
      {stop.driveKm != null && stop.driveKm > 0.5 && (
        <p className="mb-2 flex items-center gap-1 text-[11px] font-semibold text-slate-500">
          <Car className="h-3.5 w-3.5" /> {Math.round(stop.driveKm)} km · {fmtDrive(stop.driveMin)} from the last stop
        </p>
      )}
      <div className="flex gap-3">
        {p?.image ? (
          // eslint-disable-next-line @next/next/no-img-element
          <img src={p.image} alt={stop.name} loading="lazy" className="h-16 w-20 shrink-0 rounded-xl object-cover" />
        ) : null}
        <div className="min-w-0 flex-1">
          <p className="flex items-start gap-2 text-sm font-extrabold text-slate-900">
            <span className="grid h-5 w-5 shrink-0 place-items-center rounded-full bg-emerald-600 text-[10px] font-bold text-white">{stop.n}</span>
            {text}
          </p>
          {p?.summary && <p className="mt-1 line-clamp-2 text-xs text-slate-600">{p.summary}</p>}
          {(p?.timings || p?.hours || (p?.entryFee ?? 0) > 0) && (
            <p className="mt-1 flex flex-wrap gap-x-3 gap-y-0.5 text-[11px] text-slate-500">
              {p?.timings && <span className="inline-flex items-center gap-1"><Clock className="h-3 w-3" /> {p.timings}</span>}
              {p?.hours ? <span className="inline-flex items-center gap-1"><Timer className="h-3 w-3" /> about {p.hours} h here</span> : null}
              {(p?.entryFee ?? 0) > 0 && <span className="inline-flex items-center gap-1"><Ticket className="h-3 w-3" /> {formatINR(p!.entryFee!)} entry</span>}
            </p>
          )}
          <p className="mt-2 flex flex-wrap gap-2">
            <a href={directionsUrl([stop])} target="_blank" rel="noopener noreferrer" className="inline-flex min-h-[32px] items-center gap-1 rounded-lg bg-white px-2.5 text-[11px] font-bold text-emerald-700 ring-1 ring-emerald-200 hover:bg-emerald-50">
              <Navigation className="h-3 w-3" /> Directions
            </a>
            {p?.href && (
              <a href={p.href} className="inline-flex min-h-[32px] items-center rounded-lg bg-white px-2.5 text-[11px] font-bold text-slate-700 ring-1 ring-slate-200 hover:bg-slate-50">
                View place →
              </a>
            )}
          </p>
        </div>
      </div>
    </li>
  );
}

function Stat({ icon, label, value }: { icon: React.ReactNode; label: string; value: string }) {
  return (
    <div className="flex items-start gap-2.5">
      <div className="mt-0.5 grid h-7 w-7 shrink-0 place-items-center rounded-full bg-white text-emerald-600 shadow-sm">
        {icon}
      </div>
      <div className="min-w-0">
        <p className="text-[11px] uppercase tracking-wide text-slate-500">{label}</p>
        <p className="truncate text-sm font-bold text-slate-900">{value}</p>
      </div>
    </div>
  );
}

function Row({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex items-center justify-between">
      <dt className="text-slate-500">{label}</dt>
      <dd className="font-semibold text-slate-900">{value}</dd>
    </div>
  );
}
