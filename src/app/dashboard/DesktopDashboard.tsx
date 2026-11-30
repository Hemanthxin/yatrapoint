"use client";

import { useState } from "react";
import Link from "next/link";
import { motion } from "framer-motion";
import {
  ArrowRight,
  Binoculars,
  Briefcase,
  CalendarDays,
  Castle,
  Flag,
  Heart,
  Landmark,
  MapPin,
  Mountain,
  MountainSnow,
  PawPrint,
  Search,
  Users,
  Wallet,
  Waves,
  type LucideIcon,
} from "lucide-react";

import { formatINR } from "@/lib/format";
import { CATEGORIES } from "@/lib/catalog/categories";
import { WeatherCard } from "@/components/app/dashboard/WeatherCard";
import { UpcomingTrips } from "@/components/app/dashboard/UpcomingTrips";
import { BudgetOverview } from "@/components/app/dashboard/BudgetOverview";
import { NearbyPlaces } from "@/components/app/dashboard/NearbyPlaces";
import { DestinationCard } from "@/components/app/DestinationCard";
import { HeroSlideshow } from "@/components/app/HeroSlideshow";
import { CountUp } from "@/components/app/CountUp";
import type { DashboardStats, UpcomingTrip } from "@/lib/queries/trip-plans";
import type { CityPlace, Destination } from "@/lib/db/schema";

export interface DashboardFestival {
  name: string;
  dateLabel: string;
  emoji: string;
  days: number | null;
}

interface Props {
  firstName: string;
  stats: DashboardStats;
  citySeed: CityPlace[];
  popularTrips: Destination[];
  upcoming: UpcomingTrip[];
  festival: DashboardFestival | null;
  /** Admin-uploaded hero banner (data URL) — leads the slideshow when set. */
  heroImageUrl?: string | null;
}

const CATEGORY_ICON: Record<string, LucideIcon> = {
  pilgrimage: Landmark,
  adventure: Mountain,
  beach: Waves,
  hill_station: MountainSnow,
  heritage: Castle,
  wildlife: PawPrint,
};

const ACTIONS: { title: string; desc: string; href: string; icon: LucideIcon; tone: string }[] = [
  { title: "Plan a trip", desc: "Budget-smart routes", href: "/budget-planner", icon: Wallet, tone: "bg-emerald-50 text-emerald-700" },
  { title: "Tourist places", desc: "Explore by state", href: "/destinations", icon: Flag, tone: "bg-sky-50 text-sky-700" },
  { title: "Near me", desc: "What's around you", href: "/explore-bangalore", icon: MapPin, tone: "bg-rose-50 text-rose-700" },
  { title: "Group trip", desc: "Plan with friends", href: "/group-trip", icon: Users, tone: "bg-violet-50 text-violet-700" },
  { title: "Festivals", desc: "Events & dates", href: "/festivals", icon: CalendarDays, tone: "bg-amber-50 text-amber-700" },
  { title: "Community", desc: "Stories & tips", href: "/community", icon: Heart, tone: "bg-pink-50 text-pink-700" },
];

function greeting(): string {
  const h = new Date().getHours();
  if (h < 5) return "Good night";
  if (h < 12) return "Good morning";
  if (h < 17) return "Good afternoon";
  return "Good evening";
}

const rise = {
  hidden: { opacity: 0, y: 20 },
  show: { opacity: 1, y: 0 },
};

export function DesktopDashboard({ firstName, stats, citySeed, popularTrips, upcoming, festival, heroImageUrl }: Props) {
  const slides = [heroImageUrl || "/66242.jpg", "/hero-slide-lake-temple.jpg", "/hero-slide-mountain-coast.jpg", "/66245.jpg"];
  const [slide, setSlide] = useState(0);
  const [hello] = useState(greeting);

  const statCards = [
    { label: "Trips planned", value: stats.tripsPlanned, icon: Briefcase, href: "/trip-history", format: undefined as ((n: number) => string) | undefined },
    { label: "Places explored", value: stats.placesExplored, icon: Binoculars, href: "/destinations", format: undefined },
    { label: "Total budget", value: stats.totalBudget, icon: Wallet, href: "/budget-planner", format: formatINR },
    { label: "Saved", value: stats.totalSaved, icon: Heart, href: "/profile", format: formatINR },
  ];

  return (
    <div className="space-y-10">
      {/* ── HERO ── */}
      <section className="relative isolate overflow-hidden rounded-[2rem] text-white shadow-[0_40px_80px_-40px_rgba(2,29,21,0.7)]">
        <HeroSlideshow images={slides} alt="Travel destinations" onIndexChange={setSlide} intervalMs={7000} className="-z-20" />
        <div aria-hidden className="absolute inset-0 -z-10 bg-gradient-to-r from-[#021d15]/90 via-[#021d15]/55 to-[#021d15]/10" />

        <div className="flex min-h-[25rem] flex-col justify-center px-12 py-12 xl:min-h-[27rem]">
          <p className="d-rise -rotate-2 font-script text-[2rem] font-semibold leading-none text-[#f3c66b]" style={{ ["--d" as string]: 0 }}>
            {hello.toLowerCase()}, {firstName}!
          </p>
          <h1 className="d-rise mt-2 max-w-2xl text-[3.6rem] leading-[1] [&_em]:text-[#f3c66b]" style={{ ["--d" as string]: 1 }}>
            Where to <em>next?</em>
          </h1>
          <p className="d-rise mt-3 max-w-lg text-base text-white/80" style={{ ["--d" as string]: 2 }}>
            Search places, temples, beaches and hill stations across India.
          </p>

          {/* Search — expands and glows on focus */}
          <form
            action="/destinations"
            className="d-rise group mt-7 flex w-full max-w-2xl items-center gap-2 rounded-2xl bg-white p-2 text-slate-900 shadow-2xl ring-1 ring-black/5 transition-all duration-500 focus-within:max-w-3xl focus-within:ring-4 focus-within:ring-emerald-400/40"
            style={{ ["--d" as string]: 3 }}
          >
            <Search className="ml-3 h-5 w-5 shrink-0 text-slate-400 transition group-focus-within:text-emerald-600" />
            <input
              name="q"
              type="search"
              placeholder="Try “Coorg”, “waterfalls” or “Hampi”"
              aria-label="Search destinations"
              className="min-w-0 flex-1 bg-transparent px-2 py-3 text-[15px] outline-none placeholder:text-slate-400"
            />
            <button type="submit" className="group/btn btn-primary px-6 py-3 text-sm">
              Search
            </button>
          </form>

          <div className="d-rise mt-5 flex flex-wrap gap-2" style={{ ["--d" as string]: 4 }}>
            {CATEGORIES.map((c) => {
              const Icon = CATEGORY_ICON[c.slug] ?? MapPin;
              return (
                <Link
                  key={c.slug}
                  href={`/destinations?category=${c.slug}`}
                  className="inline-flex items-center gap-1.5 rounded-full bg-white/10 px-3.5 py-1.5 text-xs font-semibold text-white ring-1 ring-white/20 backdrop-blur-md transition duration-300 hover:-translate-y-0.5 hover:bg-white hover:text-emerald-800"
                >
                  <Icon className="h-3.5 w-3.5" /> {c.label}
                </Link>
              );
            })}
          </div>
        </div>

        {/* Slide progress */}
        <div className="absolute bottom-6 right-8 flex gap-1.5">
          {slides.map((_, i) => (
            <span key={i} className="relative h-1 w-8 overflow-hidden rounded-full bg-white/25">
              {i === slide && <span key={slide} className="absolute inset-y-0 left-0 w-full origin-left animate-[d-progress_7s_linear_forwards] bg-white" />}
              {i < slide && <span className="absolute inset-0 bg-white/70" />}
            </span>
          ))}
        </div>
      </section>

      {/* ── QUICK ACTIONS ── */}
      <motion.section
        className="grid grid-cols-3 gap-4 xl:grid-cols-6"
        initial="hidden"
        animate="show"
        transition={{ staggerChildren: 0.06, delayChildren: 0.25 }}
      >
        {ACTIONS.map((a) => (
          <motion.div key={a.href} variants={rise} transition={{ duration: 0.6, ease: [0.22, 1, 0.36, 1] }}>
            <Link href={a.href} className="card card-hover group flex h-full items-center gap-3.5 p-4">
              <span className={`d-pop grid h-11 w-11 shrink-0 place-items-center rounded-xl ${a.tone}`}>
                <a.icon className="h-5 w-5" />
              </span>
              <span className="min-w-0">
                <span className="block truncate text-sm font-bold text-slate-900">{a.title}</span>
                <span className="block truncate text-xs text-slate-500">{a.desc}</span>
              </span>
            </Link>
          </motion.div>
        ))}
      </motion.section>

      <div className="flex gap-8">
        {/* ── MAIN COLUMN ── */}
        <div className="min-w-0 flex-1 space-y-12">
          {/* Stats */}
          <section className="grid grid-cols-2 gap-4 2xl:grid-cols-4">
            {statCards.map((s) => (
              <Link key={s.label} href={s.href} className="card card-hover group flex items-center gap-4 p-5">
                <span className="d-pop grid h-12 w-12 place-items-center rounded-2xl bg-gradient-to-br from-emerald-500 to-emerald-700 text-white shadow-lg shadow-emerald-600/25">
                  <s.icon className="h-5 w-5" />
                </span>
                <span className="min-w-0">
                  <CountUp value={s.value} format={s.format} className="block truncate text-2xl font-extrabold tracking-tight text-slate-900" />
                  <span className="text-xs font-medium text-slate-500">{s.label}</span>
                </span>
              </Link>
            ))}
          </section>

          {popularTrips.length > 0 && (
            <section>
              <SectionHeader kicker="Trending" title="Popular in Karnataka" href="/destinations?state=Karnataka" />
              <div className="grid grid-cols-2 gap-5 2xl:grid-cols-4">
                {popularTrips.slice(0, 8).map((d, i) => (
                  <DestinationCard key={d.id} destination={d} delay={Math.min(i, 6) * 0.05} />
                ))}
              </div>
            </section>
          )}

          <section>
            <SectionHeader kicker="Around you" title="Nearby places" href="/explore-bangalore" />
            <NearbyPlaces seed={citySeed} />
          </section>
        </div>

        {/* ── RIGHT RAIL ── */}
        <aside className="hidden w-80 shrink-0 space-y-5 xl:block">
          <div className="sticky space-y-5" style={{ top: "calc(var(--app-header-h) + 1.5rem)" }}>
            <WeatherCard />
            {festival && (
              <Link
                href="/festivals"
                className="group relative block overflow-hidden rounded-[1.25rem] bg-gradient-to-br from-amber-400 via-orange-500 to-rose-500 p-5 text-white shadow-[0_20px_40px_-20px_rgba(234,88,12,0.6)] transition duration-500 hover:-translate-y-1"
              >
                <span aria-hidden className="absolute -right-6 -top-6 text-[6rem] leading-none opacity-25 transition duration-700 group-hover:rotate-12 group-hover:scale-110">
                  {festival.emoji}
                </span>
                <p className="text-[11px] font-bold uppercase tracking-[0.16em] text-white/80">Next festival</p>
                <p className="mt-2 text-xl font-extrabold leading-tight">{festival.name}</p>
                <p className="mt-1 text-sm text-white/85">{festival.dateLabel}</p>
                <span className="mt-4 inline-flex items-center gap-1.5 rounded-full bg-white/20 px-3 py-1 text-xs font-bold backdrop-blur">
                  {festival.days == null ? "Plan ahead" : festival.days === 0 ? "Happening today" : `In ${festival.days} day${festival.days === 1 ? "" : "s"}`}
                  <ArrowRight className="d-nudge h-3.5 w-3.5" />
                </span>
              </Link>
            )}
            <UpcomingTrips trips={upcoming} />
            <BudgetOverview total={stats.totalBudget} />
          </div>
        </aside>
      </div>

      {/* Widgets below on lg (no right rail until xl) */}
      <section className="grid grid-cols-2 gap-5 xl:hidden">
        <WeatherCard />
        <UpcomingTrips trips={upcoming} />
      </section>
    </div>
  );
}

function SectionHeader({ kicker, title, href }: { kicker: string; title: string; href: string }) {
  return (
    <div className="mb-5 flex items-end justify-between">
      <div>
        <p className="text-[11px] font-bold uppercase tracking-[0.16em] text-emerald-700">{kicker}</p>
        <h2 className="mt-1 text-2xl font-extrabold tracking-tight text-slate-900">{title}</h2>
      </div>
      <Link href={href} className="group inline-flex items-center gap-1 text-sm font-bold text-emerald-700 hover:text-emerald-800">
        View all <ArrowRight className="d-nudge h-4 w-4" />
      </Link>
    </div>
  );
}
