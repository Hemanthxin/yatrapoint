"use client";

import { useEffect, useRef, useState, type ReactNode, type MouseEvent } from "react";
import Link from "next/link";
import Image from "next/image";
import { AnimatePresence, motion, useScroll, useTransform } from "framer-motion";
import {
  ArrowRight,
  CalendarDays,
  Compass,
  Landmark,
  MapPin,
  Mountain,
  MountainSnow,
  PawPrint,
  Route,
  Sparkles,
  Users,
  Wallet,
  Waves,
  Castle,
  ShieldCheck,
  Bot,
  type LucideIcon,
} from "lucide-react";

import { HeroSlideshow } from "@/components/app/HeroSlideshow";
import { CountUp } from "@/components/app/CountUp";
import { PlaceImage } from "@/components/app/PlaceImage";

export interface LandingData {
  places: number;
  states: number;
  festivalCount: number;
  categories: { slug: string; label: string }[];
  upcoming: { name: string; dateLabel: string; days: number | null; emoji: string }[];
  spotlight: { slug: string; name: string; state: string; district: string | null; category: string; imageUrl: string | null }[];
}

const HERO_SLIDES = ["/66242.jpg", "/hero-slide-lake-temple.jpg", "/hero-slide-mountain-coast.jpg", "/66245.jpg"];
const ROTATING = ["Coorg", "Hampi", "Gokarna", "Mysuru", "Chikmagalur", "Ooty"];

const CATEGORY_ICON: Record<string, LucideIcon> = {
  pilgrimage: Landmark,
  adventure: Mountain,
  beach: Waves,
  hill_station: MountainSnow,
  heritage: Castle,
  wildlife: PawPrint,
};
const CATEGORY_TINT: Record<string, string> = {
  pilgrimage: "from-amber-500 to-orange-600",
  adventure: "from-rose-500 to-red-600",
  beach: "from-sky-500 to-cyan-600",
  hill_station: "from-emerald-500 to-teal-600",
  heritage: "from-violet-500 to-purple-600",
  wildlife: "from-lime-500 to-green-700",
};
const CATEGORY_BLURB: Record<string, string> = {
  pilgrimage: "Temples, shrines & sacred towns",
  adventure: "Treks, rafting & high trails",
  beach: "Coastlines, coves & sunsets",
  hill_station: "Misty hills & coffee estates",
  heritage: "Forts, ruins & royal palaces",
  wildlife: "Safaris, sanctuaries & forests",
};

const FEATURES: { icon: LucideIcon; title: string; desc: string; tone: string; wide?: boolean }[] = [
  { icon: Wallet, title: "Budget trip planner", desc: "Tell us your budget, days and travellers — get a ready route with costs for fuel, food, entry and stays.", tone: "bg-emerald-50 text-emerald-700", wide: true },
  { icon: Route, title: "One-day escapes", desc: "Hand-picked day trips that get you home by night.", tone: "bg-sky-50 text-sky-700" },
  { icon: Users, title: "Group trips", desc: "Invite friends, vote on places, build one itinerary.", tone: "bg-violet-50 text-violet-700" },
  { icon: MapPin, title: "Nearby places", desc: "Discover what's worth visiting around you right now.", tone: "bg-rose-50 text-rose-700" },
  { icon: CalendarDays, title: "Festivals calendar", desc: "Never miss Dasara, Hampi Utsav or a local jatre.", tone: "bg-amber-50 text-amber-700" },
  { icon: Bot, title: "AI travel assistant", desc: "Ask about any place, timing, or how to get there — get instant answers.", tone: "bg-teal-50 text-teal-700", wide: true },
];

const STEPS = [
  { icon: Compass, title: "Pick where & how", desc: "Choose a region, your budget, days and travel style." },
  { icon: Sparkles, title: "Get a smart plan", desc: "We build an optimised route with real costs and timings." },
  { icon: MapPin, title: "Travel & share", desc: "Navigate stop by stop, then share your story with the community." },
];

export function DesktopLanding({ data, auth }: { data: LandingData; auth: ReactNode }) {
  const [scrolled, setScrolled] = useState(false);
  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 40);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  const goLogin = () => document.getElementById("login")?.scrollIntoView({ behavior: "smooth", block: "center" });
  const go = (id: string) => document.getElementById(id)?.scrollIntoView({ behavior: "smooth", block: "start" });

  return (
    <div className="min-h-screen bg-[#f6f8f7] text-slate-900">
      {/* ── NAV — transparent over the photo, turns into a frosted bar on scroll ── */}
      <header
        className={`fixed inset-x-0 top-0 z-50 transition-all duration-500 ${
          scrolled ? "bg-white/85 py-3 shadow-[0_1px_0_rgba(15,26,22,0.06)] backdrop-blur-xl" : "bg-transparent py-5"
        }`}
      >
        <div className="mx-auto flex max-w-7xl items-center gap-8 px-8">
          <button onClick={() => window.scrollTo({ top: 0, behavior: "smooth" })} className="flex items-center gap-2.5" aria-label="Saafera home">
            <Image src="/saafera-logo.jpg" alt="" width={40} height={40} className="h-10 w-10 rounded-xl object-cover ring-1 ring-black/5" priority />
            <span className={`text-xl font-extrabold tracking-tight transition-colors ${scrolled ? "text-slate-900" : "text-white"}`}>Saafera</span>
          </button>
          <nav className={`flex items-center gap-7 text-sm font-semibold transition-colors ${scrolled ? "text-slate-600" : "text-white/85"}`}>
            {[
              ["Destinations", "explore"],
              ["Features", "features"],
              ["How it works", "how"],
              ["Festivals", "festivals"],
            ].map(([label, id]) => (
              <button key={id} onClick={() => go(id)} className={`d-link pb-0.5 ${scrolled ? "hover:text-emerald-700" : "hover:text-white"}`}>
                {label}
              </button>
            ))}
          </nav>
          <div className="ml-auto flex items-center gap-3">
            <Link href="/about" className={`text-sm font-semibold transition-colors ${scrolled ? "text-slate-600 hover:text-slate-900" : "text-white/85 hover:text-white"}`}>
              About
            </Link>
            <button onClick={goLogin} className="group btn-primary px-5 py-2.5 text-sm">
              Get started <ArrowRight className="d-nudge h-4 w-4" />
            </button>
          </div>
        </div>
      </header>

      {/* ── HERO ── */}
      <section className="relative isolate min-h-[100svh] overflow-hidden">
        <HeroSlideshow images={HERO_SLIDES} alt="Scenic places across India" intervalMs={6500} className="-z-20" />
        <div aria-hidden className="absolute inset-0 -z-10 bg-gradient-to-r from-[#021d15]/90 via-[#021d15]/55 to-[#021d15]/20" />
        <div aria-hidden className="absolute inset-x-0 bottom-0 -z-10 h-48 bg-gradient-to-t from-[#f6f8f7] to-transparent" />

        <div className="mx-auto grid min-h-[100svh] max-w-7xl grid-cols-[1.15fr_1fr] items-center gap-12 px-8 pb-24 pt-32">
          <div className="text-white">
            <p className="d-rise inline-flex items-center gap-2 rounded-full bg-white/10 px-3.5 py-1.5 text-xs font-bold uppercase tracking-[0.18em] ring-1 ring-white/20 backdrop-blur-md" style={{ ["--d" as string]: 0 }}>
              <span className="h-1.5 w-1.5 animate-pulse rounded-full bg-emerald-300" /> Smart travel planning for India
            </p>
            <h1 className="d-rise mt-6 text-[4rem] font-extrabold leading-[1.02] tracking-[-0.035em] xl:text-[4.6rem]" style={{ ["--d" as string]: 1 }}>
              Your next trip to
              <br />
              <RotatingWord words={ROTATING} />
              <br />
              starts here.
            </h1>
            <p className="d-rise mt-6 max-w-lg text-lg leading-relaxed text-white/80" style={{ ["--d" as string]: 2 }}>
              Discover {data.places > 0 ? `${roundDown(data.places).toLocaleString("en-IN")}+` : "hundreds of"} places, build budget-friendly routes, and catch every festival — all in one app.
            </p>
            <div className="d-rise mt-8 flex items-center gap-4" style={{ ["--d" as string]: 3 }}>
              <button onClick={goLogin} className="group btn-primary px-7 py-3.5 text-base">
                Plan my trip <ArrowRight className="d-nudge h-5 w-5" />
              </button>
              <button onClick={() => go("explore")} className="group inline-flex items-center gap-2 rounded-[0.85rem] px-5 py-3.5 text-base font-semibold text-white ring-1 ring-white/30 backdrop-blur-md transition hover:bg-white/10">
                Explore places
              </button>
            </div>

            <div className="d-rise mt-12 flex gap-3" style={{ ["--d" as string]: 4 }}>
              {[
                { v: roundDown(data.places), plus: true, l: "Places" },
                { v: data.states, plus: false, l: "States" },
                { v: data.festivalCount, plus: true, l: "Festivals" },
              ].filter((s) => s.v > 0).map((s) => (
                <div key={s.l} className="rounded-2xl bg-white/10 px-5 py-3 ring-1 ring-white/15 backdrop-blur-md">
                  <p className="text-2xl font-extrabold leading-none">
                    <CountUp value={s.v} format={(n) => Math.round(n).toLocaleString("en-IN")} />
                    {s.plus ? "+" : ""}
                  </p>
                  <p className="mt-1 text-xs font-semibold uppercase tracking-wider text-white/70">{s.l}</p>
                </div>
              ))}
            </div>
          </div>

          <div className="flex justify-end">
          <div id="login" className="relative w-full max-w-md">
            {/* Floating glass badges orbiting the sign-in card */}
            <div className="d-float pointer-events-none absolute -left-14 -top-6 z-10 flex items-center gap-2 rounded-2xl bg-white/90 px-3.5 py-2.5 text-xs font-bold text-slate-800 shadow-xl ring-1 ring-black/5 backdrop-blur">
              <span className="grid h-7 w-7 place-items-center rounded-lg bg-emerald-100 text-emerald-700"><Wallet className="h-4 w-4" /></span>
              Trips under ₹2,000
            </div>
            <div className="d-float pointer-events-none absolute -bottom-6 -left-16 z-10 flex items-center gap-2 rounded-2xl bg-white/90 px-3.5 py-2.5 text-xs font-bold text-slate-800 shadow-xl ring-1 ring-black/5 backdrop-blur [animation-delay:-3s]">
              <span className="grid h-7 w-7 place-items-center rounded-lg bg-amber-100 text-amber-700"><ShieldCheck className="h-4 w-4" /></span>
              Verified places & timings
            </div>
            {auth}
          </div>
          </div>
        </div>

        <button onClick={() => go("explore")} aria-label="Scroll down" className="absolute bottom-8 left-1/2 grid h-11 w-7 -translate-x-1/2 justify-center rounded-full pt-2 ring-2 ring-slate-900/25">
          <span className="d-cue h-2 w-1 rounded-full bg-slate-900/60" />
        </button>
      </section>

      {/* ── CATEGORIES ── */}
      <section id="explore" className="mx-auto max-w-7xl scroll-mt-24 px-8 py-24">
        <SectionHead kicker="Travel your way" title="What kind of trip are you dreaming of?" />
        <div className="mt-12 grid grid-cols-3 gap-5 xl:grid-cols-6">
          {data.categories.map((c, i) => {
            const Icon = CATEGORY_ICON[c.slug] ?? Compass;
            return (
              <InView key={c.slug} delay={i * 0.06}>
                <Spotlight onClick={goLogin} className="group h-full rounded-3xl bg-white p-6 text-left ring-1 ring-slate-900/5 shadow-[0_1px_2px_rgba(15,26,22,0.05)] transition duration-500 hover:-translate-y-1.5 hover:shadow-[0_24px_44px_-20px_rgba(15,26,22,0.25)]">
                  <span className={`d-pop grid h-12 w-12 place-items-center rounded-2xl bg-gradient-to-br ${CATEGORY_TINT[c.slug] ?? "from-slate-500 to-slate-700"} text-white shadow-lg`}>
                    <Icon className="h-6 w-6" />
                  </span>
                  <p className="mt-5 text-base font-bold tracking-tight">{c.label}</p>
                  <p className="mt-1 text-sm leading-snug text-slate-500">{CATEGORY_BLURB[c.slug] ?? ""}</p>
                </Spotlight>
              </InView>
            );
          })}
        </div>
      </section>

      {/* ── DESTINATIONS RAIL — auto-scrolling, pauses on hover ── */}
      {data.spotlight.length > 0 && (
        <section className="overflow-hidden pb-24">
          <div className="mx-auto mb-10 flex max-w-7xl items-end justify-between px-8">
            <SectionHead kicker="Trending now" title="Places travellers love" align="left" />
            <button onClick={goLogin} className="group mb-1 inline-flex items-center gap-1.5 text-sm font-bold text-emerald-700">
              See all places <ArrowRight className="d-nudge h-4 w-4" />
            </button>
          </div>
          <div className="relative [mask-image:linear-gradient(90deg,transparent,#000_6%,#000_94%,transparent)]">
            <div className="d-rail gap-5 px-2.5">
              {[...data.spotlight, ...data.spotlight].map((p, i) => (
                <button
                  key={`${p.slug}-${i}`}
                  onClick={goLogin}
                  aria-hidden={i >= data.spotlight.length}
                  tabIndex={i >= data.spotlight.length ? -1 : 0}
                  className="group relative h-80 w-64 shrink-0 overflow-hidden rounded-3xl text-left shadow-[0_18px_40px_-24px_rgba(15,26,22,0.5)]"
                >
                  <PlaceImage
                    name={p.name}
                    storedSrc={p.imageUrl}
                    hint={[p.district, p.state].filter(Boolean).join(", ")}
                    category={p.category}
                    emoji="📍"
                    gradient={CATEGORY_TINT[p.category] ?? "from-emerald-500 to-teal-600"}
                    className="h-full w-full transition duration-[1.2s] ease-out group-hover:scale-110"
                    emojiClassName="text-5xl"
                  />
                  <div className="absolute inset-0 bg-gradient-to-t from-black/80 via-black/10 to-transparent" />
                  <div className="absolute inset-x-0 bottom-0 translate-y-2 p-5 text-white transition duration-500 group-hover:translate-y-0">
                    <p className="text-lg font-bold leading-tight">{p.name}</p>
                    <p className="mt-1 flex items-center gap-1 text-xs font-medium text-white/80">
                      <MapPin className="h-3 w-3" /> {p.district ? `${p.district}, ${p.state}` : p.state}
                    </p>
                    <span className="mt-3 inline-flex items-center gap-1 text-xs font-bold text-emerald-300 opacity-0 transition duration-500 group-hover:opacity-100">
                      Plan a visit <ArrowRight className="h-3.5 w-3.5" />
                    </span>
                  </div>
                </button>
              ))}
            </div>
          </div>
        </section>
      )}

      {/* ── FEATURES — bento grid ── */}
      <section id="features" className="scroll-mt-24 bg-white py-24">
        <div className="mx-auto max-w-7xl px-8">
          <SectionHead kicker="Everything in one place" title="Built for the way India travels" />
          <div className="mt-14 grid grid-cols-4 gap-5">
            {FEATURES.map((f, i) => (
              <InView key={f.title} delay={i * 0.07} className={f.wide ? "col-span-2" : ""}>
                <Spotlight className="group h-full rounded-3xl bg-[#f6f8f7] p-7 ring-1 ring-slate-900/5 transition duration-500 hover:-translate-y-1 hover:bg-white hover:shadow-[0_24px_44px_-22px_rgba(15,26,22,0.25)]">
                  <span className={`d-pop grid h-12 w-12 place-items-center rounded-2xl ${f.tone}`}>
                    <f.icon className="h-6 w-6" />
                  </span>
                  <p className="mt-6 text-lg font-bold tracking-tight">{f.title}</p>
                  <p className="mt-2 max-w-md text-sm leading-relaxed text-slate-500">{f.desc}</p>
                </Spotlight>
              </InView>
            ))}
          </div>
        </div>
      </section>

      {/* ── HOW IT WORKS — the connector line draws itself in ── */}
      <section id="how" className="mx-auto max-w-6xl scroll-mt-24 px-8 py-24">
        <SectionHead kicker="Simple as 1-2-3" title="From idea to itinerary in minutes" />
        <div className="relative mt-16 grid grid-cols-3 gap-10">
          <motion.span
            aria-hidden
            className="absolute left-[16%] right-[16%] top-8 h-0.5 origin-left bg-gradient-to-r from-emerald-400 via-emerald-500 to-amber-400"
            initial={{ scaleX: 0 }}
            whileInView={{ scaleX: 1 }}
            viewport={{ once: true, amount: 0.6 }}
            transition={{ duration: 1.4, ease: [0.22, 1, 0.36, 1] }}
          />
          {STEPS.map((s, i) => (
            <InView key={s.title} delay={0.25 + i * 0.25} className="relative text-center">
              <span className="relative mx-auto grid h-16 w-16 place-items-center rounded-2xl bg-white text-emerald-700 shadow-[0_12px_30px_-12px_rgba(5,138,99,0.45)] ring-1 ring-emerald-100">
                <s.icon className="h-7 w-7" />
                <span className="absolute -right-2 -top-2 grid h-6 w-6 place-items-center rounded-full bg-emerald-600 text-[11px] font-bold text-white ring-4 ring-[#f6f8f7]">
                  {i + 1}
                </span>
              </span>
              <p className="mt-6 text-lg font-bold tracking-tight">{s.title}</p>
              <p className="mx-auto mt-2 max-w-xs text-sm leading-relaxed text-slate-500">{s.desc}</p>
            </InView>
          ))}
        </div>
      </section>

      {/* ── FESTIVALS ── */}
      {data.upcoming.length > 0 && (
        <section id="festivals" className="mx-auto max-w-7xl scroll-mt-24 px-8 pb-24">
          <div className="rounded-[2rem] bg-gradient-to-br from-[#04392b] via-[#065f46] to-[#0b7a5a] p-12 text-white shadow-[0_40px_80px_-40px_rgba(4,57,43,0.7)]">
            <div className="flex items-end justify-between gap-8">
              <div>
                <p className="text-xs font-bold uppercase tracking-[0.18em] text-emerald-300">Coming up</p>
                <h2 className="mt-2 text-4xl font-extrabold tracking-tight">Festivals worth travelling for</h2>
              </div>
              <button onClick={goLogin} className="group inline-flex items-center gap-1.5 rounded-xl bg-white/10 px-5 py-3 text-sm font-bold ring-1 ring-white/20 transition hover:bg-white/20">
                Full calendar <ArrowRight className="d-nudge h-4 w-4" />
              </button>
            </div>
            <div className="mt-10 grid grid-cols-4 gap-4">
              {data.upcoming.map((f, i) => (
                <InView key={f.name} delay={i * 0.08}>
                  <div className="group h-full rounded-2xl bg-white/[0.07] p-5 ring-1 ring-white/10 backdrop-blur transition duration-500 hover:-translate-y-1 hover:bg-white/[0.12]">
                    <div className="flex items-center justify-between">
                      <span className="text-2xl transition duration-500 group-hover:scale-125">{f.emoji}</span>
                      {f.days != null && (
                        <span className="rounded-full bg-amber-400/90 px-2.5 py-0.5 text-[11px] font-bold text-amber-950">
                          {f.days === 0 ? "Today" : `in ${f.days} day${f.days === 1 ? "" : "s"}`}
                        </span>
                      )}
                    </div>
                    <p className="mt-4 text-base font-bold leading-snug">{f.name}</p>
                    <p className="mt-1 text-sm text-white/65">{f.dateLabel}</p>
                  </div>
                </InView>
              ))}
            </div>
          </div>
        </section>
      )}

      {/* ── FINAL CTA — parallax photo ── */}
      <ParallaxCta onStart={goLogin} />

      {/* ── FOOTER ── */}
      <footer className="border-t border-slate-200 bg-white">
        <div className="mx-auto flex max-w-7xl items-center justify-between gap-6 px-8 py-8 text-sm text-slate-500">
          <div className="flex items-center gap-2.5">
            <Image src="/saafera-logo.jpg" alt="" width={28} height={28} className="h-7 w-7 rounded-lg object-cover" />
            <span>© {new Date().getFullYear()} Saafera · Smart travel planning for India</span>
          </div>
          <div className="flex items-center gap-6 font-medium">
            <Link href="/about" className="d-link hover:text-slate-900">About</Link>
            <Link href="/faq" className="d-link hover:text-slate-900">FAQ</Link>
            <Link href="/privacy" className="d-link hover:text-slate-900">Privacy</Link>
            <Link href="/terms" className="d-link hover:text-slate-900">Terms</Link>
            <Link href="/admin-login" className="d-link text-slate-400 hover:text-slate-700">Admin</Link>
          </div>
        </div>
      </footer>
    </div>
  );
}

/* ───────────────────────── pieces ───────────────────────── */

function SectionHead({ kicker, title, align = "center" }: { kicker: string; title: string; align?: "center" | "left" }) {
  return (
    <InView className={align === "center" ? "text-center" : ""}>
      <p className="text-xs font-bold uppercase tracking-[0.18em] text-emerald-700">{kicker}</p>
      <h2 className="mt-2 text-4xl font-extrabold tracking-[-0.03em] text-slate-900">{title}</h2>
    </InView>
  );
}

/** Fade + rise + un-blur the first time it scrolls into view. */
function InView({ children, delay = 0, className = "" }: { children: ReactNode; delay?: number; className?: string }) {
  return (
    <motion.div
      className={className}
      initial={{ opacity: 0, y: 28, filter: "blur(6px)" }}
      whileInView={{ opacity: 1, y: 0, filter: "blur(0px)" }}
      viewport={{ once: true, amount: 0.25 }}
      transition={{ duration: 0.8, delay, ease: [0.22, 1, 0.36, 1] }}
    >
      {children}
    </motion.div>
  );
}

/** A soft green glow that follows the cursor across the card. */
function Spotlight({ children, className = "", onClick }: { children: ReactNode; className?: string; onClick?: () => void }) {
  const ref = useRef<HTMLDivElement>(null);
  const onMove = (e: MouseEvent<HTMLDivElement>) => {
    const el = ref.current;
    if (!el) return;
    const r = el.getBoundingClientRect();
    el.style.setProperty("--mx", `${e.clientX - r.left}px`);
    el.style.setProperty("--my", `${e.clientY - r.top}px`);
  };
  return (
    <div
      ref={ref}
      onMouseMove={onMove}
      onClick={onClick}
      role={onClick ? "button" : undefined}
      tabIndex={onClick ? 0 : undefined}
      onKeyDown={onClick ? (e) => (e.key === "Enter" || e.key === " ") && onClick() : undefined}
      className={`relative isolate overflow-hidden ${onClick ? "cursor-pointer" : ""} ${className}`}
    >
      <span
        aria-hidden
        className="pointer-events-none absolute inset-0 -z-10 opacity-0 transition-opacity duration-500 group-hover:opacity-100"
        style={{ background: "radial-gradient(260px circle at var(--mx, 50%) var(--my, 50%), rgba(16,185,129,0.14), transparent 70%)" }}
      />
      {children}
    </div>
  );
}

/** Destination name that rolls to the next one every few seconds. */
function RotatingWord({ words }: { words: string[] }) {
  const [i, setI] = useState(0);
  useEffect(() => {
    const id = window.setInterval(() => setI((n) => (n + 1) % words.length), 2600);
    return () => window.clearInterval(id);
  }, [words.length]);
  return (
    <span className="relative inline-flex h-[1.1em] overflow-hidden align-bottom">
      <AnimatePresence mode="popLayout" initial={false}>
        <motion.span
          key={words[i]}
          className="d-shine inline-block"
          initial={{ y: "100%", opacity: 0, filter: "blur(8px)" }}
          animate={{ y: "0%", opacity: 1, filter: "blur(0px)" }}
          exit={{ y: "-100%", opacity: 0, filter: "blur(8px)" }}
          transition={{ duration: 0.7, ease: [0.22, 1, 0.36, 1] }}
        >
          {words[i]}
        </motion.span>
      </AnimatePresence>
    </span>
  );
}

function ParallaxCta({ onStart }: { onStart: () => void }) {
  const ref = useRef<HTMLElement>(null);
  const { scrollYProgress } = useScroll({ target: ref, offset: ["start end", "end start"] });
  const y = useTransform(scrollYProgress, [0, 1], ["-12%", "12%"]);
  return (
    <section ref={ref} className="relative isolate mx-auto mb-24 max-w-7xl overflow-hidden rounded-[2rem] px-8">
      <div className="relative isolate overflow-hidden rounded-[2rem] px-16 py-24 text-white">
        <motion.div style={{ y }} className="absolute inset-[-14%] -z-20">
          <Image src="/hero-slide-mountain-coast.jpg" alt="" fill sizes="100vw" className="object-cover" />
        </motion.div>
        <div aria-hidden className="absolute inset-0 -z-10 bg-gradient-to-r from-[#021d15]/90 via-[#021d15]/60 to-transparent" />
        <InView>
          <h2 className="max-w-xl text-5xl font-extrabold leading-[1.05] tracking-[-0.03em]">Pack your bags. We&rsquo;ll handle the plan.</h2>
          <p className="mt-4 max-w-md text-lg text-white/80">Free to use. Your first trip plan is just a minute away.</p>
          <button onClick={onStart} className="group btn-primary mt-8 px-7 py-3.5 text-base">
            Start planning — it&rsquo;s free <ArrowRight className="d-nudge h-5 w-5" />
          </button>
        </InView>
      </div>
    </section>
  );
}

/** 10,137 → 10,000 · 1,340 → 1,000 · 840 → 800 — honest "N+" marketing figures. */
function roundDown(n: number): number {
  if (n >= 1000) return Math.floor(n / 1000) * 1000;
  return Math.floor(n / 100) * 100;
}
