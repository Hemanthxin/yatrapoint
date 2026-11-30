"use client";

import { useState } from "react";
import Link from "next/link";
import Image from "next/image";
import { motion, useScroll, useTransform } from "framer-motion";
import {
  ArrowRight,
  ArrowUpRight,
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
import { PlaceImage } from "@/components/app/PlaceImage";
import { Stamp } from "@/components/site/Stamp";
import { ClipReveal, CountOnView, FadeUp, Magnetic, MaskLines } from "@/components/site/motion";
import type { DashboardStats, UpcomingTrip } from "@/lib/queries/trip-plans";
import type { CityPlace, Destination } from "@/lib/db/schema";

export interface DashboardFestival {
  name: string;
  dateLabel: string;
  emoji: string;
  days: number | null;
  iso?: string | null;
}

interface Props {
  firstName: string;
  stats: DashboardStats;
  citySeed: CityPlace[];
  popularTrips: Destination[];
  upcoming: UpcomingTrip[];
  festival: DashboardFestival | null;
  /** Admin-uploaded hero banner (data URL) — used as the arch photo when set. */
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

const ACTIONS: { title: string; desc: string; href: string; icon: LucideIcon }[] = [
  { title: "Plan a trip", desc: "Budget-true routes", href: "/budget-planner", icon: Wallet },
  { title: "Tourist places", desc: "Explore by state", href: "/destinations", icon: Flag },
  { title: "Near me", desc: "What's around you", href: "/explore-bangalore", icon: MapPin },
  { title: "Group trip", desc: "Plan with friends", href: "/group-trip", icon: Users },
  { title: "Festivals", desc: "Events & dates", href: "/festivals", icon: CalendarDays },
  { title: "Community", desc: "Stories & tips", href: "/community", icon: Heart },
];

const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
const BENTO = ["col-span-5 row-span-2", "col-span-4", "col-span-3", "col-span-3", "col-span-4"];

function greeting(): string {
  const h = new Date().getHours();
  if (h < 5) return "good night";
  if (h < 12) return "good morning";
  if (h < 17) return "good afternoon";
  return "good evening";
}

export function DesktopDashboard({ firstName, stats, citySeed, popularTrips, upcoming, festival, heroImageUrl }: Props) {
  const [hello] = useState(greeting);
  const { scrollY } = useScroll();
  const yArch = useTransform(scrollY, [0, 700], [0, -50]);
  const yCircle = useTransform(scrollY, [0, 700], [0, -110]);
  const rStamp = useTransform(scrollY, [0, 700], [0, 120]);

  const statItems = [
    { label: "Trips planned", value: stats.tripsPlanned, href: "/trip-history", money: false },
    { label: "Places explored", value: stats.placesExplored, href: "/destinations", money: false },
    { label: "Total budget", value: stats.totalBudget, href: "/budget-planner", money: true },
    { label: "Saved vs packages", value: stats.totalSaved, href: "/profile", money: true },
  ];

  return (
    <div className="space-y-14 pb-6">
      {/* ── HERO: greeting + search on the left, photo collage on the right ── */}
      <section className="topo-dark relative overflow-hidden rounded-[34px] border border-[var(--s-line)] bg-[var(--s-paper)]">
        <div className="grid min-h-[460px] grid-cols-[1.15fr_1fr] items-center gap-8 px-12 py-12">
          <div className="relative z-10">
            <FadeUp onMount y={10}>
              <p className="script -rotate-2 text-[2.1rem]">
                {hello}, {firstName}!
              </p>
            </FadeUp>
            <MaskLines
              as="h1"
              onMount
              delay={0.08}
              lines={[<>Where to</>, <>next? <em>Let&rsquo;s go.</em></>]}
              className="display mt-2 text-[clamp(3rem,4.6vw,4.4rem)] leading-[0.96] text-[var(--s-ink)]"
            />
            <FadeUp onMount delay={0.3} y={14}>
              <p className="mt-5 max-w-md text-[1.05rem] leading-relaxed text-[var(--s-soft)]">
                Search temples, beaches, hill stations and hidden waterfalls — then plan the trip in a minute.
              </p>
            </FadeUp>

            <FadeUp onMount delay={0.42} y={16}>
              <form
                action="/destinations"
                className="group mt-8 flex max-w-xl items-center gap-2 rounded-full bg-white p-2 pl-5 shadow-[0_24px_50px_-28px_rgba(23,33,28,0.4),0_0_0_1px_var(--s-line)] transition-shadow duration-500 focus-within:shadow-[0_24px_50px_-28px_rgba(23,33,28,0.4),0_0_0_2px_var(--s-green)]"
              >
                <Search className="h-5 w-5 shrink-0 text-[var(--s-muted)] transition-colors group-focus-within:text-[var(--s-green)]" />
                <input
                  name="q"
                  type="search"
                  aria-label="Search places"
                  placeholder="Try “Coorg”, “waterfalls” or “Hampi”"
                  className="min-w-0 flex-1 !border-0 !bg-transparent px-2 py-2.5 text-[15px] !shadow-none outline-none placeholder:text-[var(--s-muted)]"
                />
                <Magnetic strength={0.2}>
                  <button type="submit" className="s-btn s-btn-terra px-6 py-3 text-sm">
                    Search <ArrowRight className="h-4 w-4" />
                  </button>
                </Magnetic>
              </form>
            </FadeUp>

            <FadeUp onMount delay={0.55} y={12}>
              <div className="mt-6 flex flex-wrap gap-2">
                {CATEGORIES.map((c) => {
                  const Icon = CATEGORY_ICON[c.slug] ?? MapPin;
                  return (
                    <Link
                      key={c.slug}
                      href={`/destinations?category=${c.slug}`}
                      className="inline-flex items-center gap-1.5 rounded-full border border-[var(--s-line)] bg-[var(--s-cream)] px-3.5 py-1.5 text-[13px] font-medium text-[var(--s-soft)] transition duration-300 hover:-translate-y-0.5 hover:border-[var(--s-forest)] hover:bg-[var(--s-forest)] hover:text-white"
                    >
                      <Icon className="h-3.5 w-3.5" /> {c.label}
                    </Link>
                  );
                })}
              </div>
            </FadeUp>
          </div>

          {/* Collage */}
          <div className="relative h-[400px]">
            <motion.div style={{ y: yArch }} className="absolute bottom-0 right-0 top-0 w-[58%]">
              <motion.div
                className="relative h-full w-full overflow-hidden rounded-b-[28px] rounded-t-[999px]"
                initial={{ clipPath: "inset(100% 0% 0% 0%)" }}
                animate={{ clipPath: "inset(0% 0% 0% 0%)" }}
                transition={{ duration: 1.3, delay: 0.15, ease: [0.22, 1, 0.36, 1] }}
              >
                {heroImageUrl ? (
                  // eslint-disable-next-line @next/next/no-img-element
                  <img src={heroImageUrl} alt="" className="absolute inset-0 h-full w-full object-cover" />
                ) : (
                  <Image src="/66245.jpg" alt="Temple by a waterfall lake at sunset" fill priority sizes="25vw" className="object-cover" />
                )}
              </motion.div>
            </motion.div>
            <motion.div style={{ y: yCircle }} className="absolute left-[6%] top-[4%]">
              <motion.div
                className="relative h-44 w-44 overflow-hidden rounded-full ring-[8px] ring-[var(--s-paper)]"
                initial={{ opacity: 0, scale: 0.6 }}
                animate={{ opacity: 1, scale: 1 }}
                transition={{ duration: 1, delay: 0.45, ease: [0.34, 1.4, 0.64, 1] }}
              >
                <Image src="/hero-slide-lake-temple.jpg" alt="" fill sizes="176px" className="object-cover" />
              </motion.div>
            </motion.div>
            <motion.div style={{ rotate: rStamp }} className="absolute bottom-[6%] left-[16%] z-10">
              <motion.div initial={{ opacity: 0, scale: 0.4 }} animate={{ opacity: 1, scale: 1 }} transition={{ duration: 0.9, delay: 0.8, ease: [0.34, 1.4, 0.64, 1] }}>
                <Stamp id="dash-stamp" size="h-32 w-32" />
              </motion.div>
            </motion.div>
          </div>
        </div>
      </section>

      {/* ── QUICK ACTIONS ── */}
      <section className="grid grid-cols-3 gap-4 2xl:grid-cols-6">
        {ACTIONS.map((a, i) => (
          <FadeUp key={a.href} delay={i * 0.05} y={18}>
            <Link
              href={a.href}
              className="group flex h-full items-center gap-4 rounded-[22px] border border-[var(--s-line)] bg-[var(--s-paper)] p-4 transition duration-500 hover:-translate-y-1 hover:border-[var(--s-forest)] hover:shadow-[0_24px_40px_-26px_rgba(15,58,44,0.45)]"
            >
              <span className="grid h-12 w-12 shrink-0 place-items-center rounded-full bg-[var(--s-sand)] text-[var(--s-forest)] transition duration-500 group-hover:bg-[var(--s-forest)] group-hover:text-white">
                <a.icon className="h-5 w-5" />
              </span>
              <span className="min-w-0 flex-1">
                <span className="display block truncate text-[1.15rem] leading-tight text-[var(--s-ink)]">{a.title}</span>
                <span className="block truncate text-[13px] text-[var(--s-muted)]">{a.desc}</span>
              </span>
              <ArrowUpRight className="h-4 w-4 shrink-0 text-[var(--s-terra)] opacity-0 transition duration-500 group-hover:opacity-100" />
            </Link>
          </FadeUp>
        ))}
      </section>

      <div className="flex gap-8">
        {/* ── MAIN COLUMN ── */}
        <div className="min-w-0 flex-1 space-y-16">
          {/* Your travel numbers */}
          <FadeUp>
            <section className="topo relative overflow-hidden rounded-[28px] bg-[var(--s-forest)] px-10 py-9 text-white">
              <div className="flex items-end justify-between gap-6">
                <div>
                  <p className="script -rotate-2 text-[1.7rem] text-[var(--s-gold)]">your travel so far</p>
                  <h2 className="display mt-1 text-[2rem] leading-tight text-white">Every trip adds up.</h2>
                </div>
                <Link href="/budget-planner" className="s-btn s-btn-terra px-5 py-2.5 text-sm">
                  Plan another <span className="s-btn-ico !h-6 !w-6"><ArrowUpRight className="h-3.5 w-3.5" /></span>
                </Link>
              </div>
              <div className="mt-8 grid grid-cols-4 divide-x divide-white/15">
                {statItems.map((s) => (
                  <Link key={s.label} href={s.href} className="group px-6 first:pl-0">
                    {s.money ? (
                      <span className="display block text-[2.4rem] leading-none">{formatINR(s.value)}</span>
                    ) : (
                      <CountOnView value={s.value} className="display block text-[2.4rem] leading-none" />
                    )}
                    <span className="mt-2 block text-sm text-[#b9c9bf] transition-colors group-hover:text-white">{s.label}</span>
                  </Link>
                ))}
              </div>
            </section>
          </FadeUp>

          {popularTrips.length >= 5 && (
            <section>
              <SectionHead script="trending this season" title={<>Popular in <em>Karnataka</em></>} href="/destinations?state=Karnataka" />
              <div className="grid h-[560px] grid-cols-12 grid-rows-2 gap-4">
                {popularTrips.slice(0, 5).map((d, i) => (
                  <ClipReveal key={d.id} delay={i * 0.07} className={`${BENTO[i]} relative overflow-hidden rounded-[24px]`}>
                    <Link href={`/destinations/${d.slug}`} className="group relative block h-full w-full">
                      <PlaceImage
                        name={d.name}
                        storedSrc={d.imageUrl}
                        hint={[d.district, d.state].filter(Boolean).join(", ")}
                        category={d.category}
                        emoji="📍"
                        gradient="from-[#1f6b45] to-[#0f3a2c]"
                        className="h-full w-full transition-transform duration-[1.4s] ease-[cubic-bezier(.22,1,.36,1)] group-hover:scale-[1.07]"
                        emojiClassName="text-5xl"
                      />
                      <span className="absolute inset-0 bg-gradient-to-t from-[#0b1f17]/80 via-[#0b1f17]/10 to-transparent" />
                      <span className="absolute left-4 top-4 rounded-full bg-[var(--s-cream)] px-3 py-1 text-xs font-semibold capitalize text-[var(--s-forest)]">
                        {d.category.replace("_", " ")}
                      </span>
                      <span className="absolute right-4 top-4 grid h-10 w-10 place-items-center rounded-full bg-white/90 text-[var(--s-ink)] opacity-0 transition duration-500 group-hover:rotate-[-45deg] group-hover:opacity-100">
                        <ArrowRight className="h-4 w-4" />
                      </span>
                      <span className="absolute inset-x-5 bottom-5 text-white">
                        <span className="flex items-center gap-1 text-[13px] text-white/80">
                          <MapPin className="h-3.5 w-3.5" /> {d.district ? `${d.district}, ${d.state}` : d.state}
                        </span>
                        <span className={`display mt-1 block leading-[1.05] ${i === 0 ? "text-[2.3rem]" : "text-[1.5rem]"}`}>{d.name}</span>
                      </span>
                    </Link>
                  </ClipReveal>
                ))}
              </div>
            </section>
          )}

          <section>
            <SectionHead script="around you" title={<>Nearby <em>places</em></>} href="/explore-bangalore" />
            <NearbyPlaces seed={citySeed} />
          </section>
        </div>

        {/* ── RIGHT RAIL ── */}
        <aside className="hidden w-80 shrink-0 xl:block">
          <div className="sticky space-y-5" style={{ top: "calc(var(--app-header-h) + 1.5rem)" }}>
            <WeatherCard />
            {festival && <FestivalCard festival={festival} />}
            <UpcomingTrips trips={upcoming} />
            <BudgetOverview total={stats.totalBudget} />
          </div>
        </aside>
      </div>

      {/* Widgets below on lg (the right rail appears from xl) */}
      <section className="grid grid-cols-2 gap-5 xl:hidden">
        <WeatherCard />
        {festival ? <FestivalCard festival={festival} /> : <UpcomingTrips trips={upcoming} />}
      </section>
    </div>
  );
}

function SectionHead({ script, title, href }: { script: string; title: React.ReactNode; href: string }) {
  return (
    <div className="mb-6 flex items-end justify-between gap-6">
      <div>
        <p className="script -rotate-2 text-[1.7rem]">{script}</p>
        <h2 className="display mt-1 text-[2.3rem] leading-none text-[var(--s-ink)]">{title}</h2>
      </div>
      <Link href={href} className="group inline-flex items-center gap-2 pb-1 text-sm font-semibold text-[var(--s-ink)]">
        <span className="s-link">View all</span>
        <span className="grid h-8 w-8 place-items-center rounded-full bg-[var(--s-ink)] text-white transition-transform duration-500 group-hover:rotate-[-45deg]">
          <ArrowRight className="h-4 w-4" />
        </span>
      </Link>
    </div>
  );
}

/** Tear-off calendar page for the next festival (same motif as the website). */
function FestivalCard({ festival }: { festival: DashboardFestival }) {
  const d = festival.iso ? new Date(festival.iso) : null;
  return (
    <Link href="/festivals" className="group block">
      <motion.div
        whileHover={{ y: -6, rotate: -1.2 }}
        transition={{ type: "spring", stiffness: 260, damping: 18 }}
        className="binder relative overflow-hidden rounded-[22px] border border-[var(--s-line)] bg-[var(--s-paper)] pt-8 shadow-[0_20px_40px_-28px_rgba(23,33,28,0.4)]"
      >
        <div className="bg-[var(--s-terra)] px-5 py-1.5 text-center text-[12px] font-semibold uppercase tracking-[0.2em] text-white">
          {d ? `${MONTHS[d.getMonth()]} ${d.getFullYear()}` : "Next festival"}
        </div>
        <div className="px-5 pb-5 pt-3 text-center">
          <p className="script text-[1.3rem]">next festival</p>
          <p className="display text-[3.6rem] leading-none text-[var(--s-forest)]">{d ? d.getDate() : festival.emoji}</p>
          <p className="display mt-2 text-[1.25rem] leading-snug text-[var(--s-ink)]">{festival.name}</p>
          <p className="mt-3 inline-flex items-center gap-1 rounded-full bg-[var(--s-sand)] px-3 py-1 text-xs font-semibold text-[var(--s-forest)]">
            {festival.days == null ? festival.dateLabel : festival.days === 0 ? "Happening today" : `in ${festival.days} day${festival.days === 1 ? "" : "s"}`}
            <ArrowRight className="h-3 w-3 transition-transform group-hover:translate-x-0.5" />
          </p>
        </div>
      </motion.div>
    </Link>
  );
}
