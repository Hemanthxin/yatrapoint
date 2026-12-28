import { redirect } from "next/navigation";
import Link from "next/link";
import { CarFront, Compass, Route, Sparkles, Users } from "lucide-react";
import { auth } from "@/auth";
import { AppShell } from "@/components/app/AppShell";
import { Reveal } from "@/components/app/Reveal";
import { toPublic, userCarBookings } from "@/lib/carbooking/core";
import { MyCarBookings } from "./MyCarBookings";

export const dynamic = "force-dynamic";

const WAYS = [
  { href: "/budget-planner", icon: Sparkles, title: "Plan a trip", sub: "Generate a plan, then book a car for it" },
  { href: "/group-trip", icon: Users, title: "Group trip", sub: "Finalise with friends, then book" },
  { href: "/budget-planner/long-trips", icon: Route, title: "Road trip packages", sub: "Ready-made trips with a car" },
  { href: "/one-day-trips", icon: Compass, title: "One-day trips", sub: "A car for a day out" },
];

export default async function CarsPage() {
  const session = await auth();
  if (!session?.user?.id) redirect("/");
  const u = session.user;
  const bookings = (await userCarBookings(u.id!)).map(toPublic);

  return (
    <AppShell userLabel={u.name || u.email || u.phone || "Traveller"} userImage={u.image}>
      <Reveal className="mx-auto max-w-2xl">
        <header className="flex items-center gap-3">
          <span className="grid h-12 w-12 shrink-0 place-items-center rounded-2xl bg-gradient-to-br from-amber-500 to-orange-600 text-white shadow-lg shadow-orange-500/30">
            <CarFront className="h-6 w-6" />
          </span>
          <div>
            <h1 className="text-2xl font-extrabold tracking-tight text-slate-900 sm:text-3xl">My car bookings</h1>
            <p className="text-sm font-medium text-slate-500">Cars with trusted drivers from our travel partner. Pay the driver after the trip.</p>
          </div>
        </header>

        <MyCarBookings bookings={JSON.parse(JSON.stringify(bookings))} />

        <h2 className="mb-3 mt-8 text-lg font-extrabold text-slate-900">Book a car for a trip</h2>
        <div className="grid grid-cols-2 gap-3">
          {WAYS.map(({ href, icon: Icon, title, sub }) => (
            <Link key={href} href={href} className="card card-hover rounded-3xl border border-slate-200 bg-white p-4 shadow-sm">
              <Icon className="h-6 w-6 text-orange-600" />
              <div className="mt-2 font-extrabold text-slate-900">{title}</div>
              <div className="text-xs text-slate-500">{sub}</div>
            </Link>
          ))}
        </div>
      </Reveal>
    </AppShell>
  );
}
