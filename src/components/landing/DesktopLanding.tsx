"use client";

import "@/components/site/site.css";
import { useCallback, useEffect, useLayoutEffect, useRef, useState, type FormEvent, type ReactNode } from "react";
import Image from "next/image";
import { motion, useScroll, useTransform, useSpring, type MotionValue } from "framer-motion";
import { ArrowRight, ArrowUpRight, CalendarDays, Check, Compass, MapPin, Plane, Users, Wallet } from "lucide-react";

import { PlaceImage } from "@/components/app/PlaceImage";
import { SiteHeader } from "@/components/site/SiteHeader";
import { SiteFooter } from "@/components/site/SiteFooter";
import { SignInDrawer } from "@/components/site/SignInDrawer";
import { scrollToId } from "@/components/site/SmoothScroll";
import {
  ClipReveal,
  CountOnView,
  CursorArea,
  CursorLabelProvider,
  FadeUp,
  Magnetic,
  MaskLines,
  Parallax,
  VelocityMarquee,
} from "@/components/site/motion";

export interface LandingData {
  places: number;
  states: string[];
  festivalCount: number;
  categories: { slug: string; label: string; count: number; image: string | null }[];
  upcoming: { name: string; iso: string | null; dateLabel: string; days: number | null }[];
  spotlight: { slug: string; name: string; state: string; district: string | null; category: string; imageUrl: string | null }[];
}

const MARQUEE = ["Coorg", "Hampi", "Gokarna", "Chikmagalur", "Mysuru", "Ooty", "Munnar", "Pondicherry", "Badami", "Kabini"];
const CAT_FALLBACK: Record<string, string> = {
  pilgrimage: "/hero-slide-lake-temple.jpg",
  adventure: "/hero-slide-mountain-coast.jpg",
  beach: "/hero-slide-mountain-coast.jpg",
  hill_station: "/66242.jpg",
  heritage: "/66245.jpg",
  wildlife: "/66242.jpg",
};
const CAT_LINE: Record<string, string> = {
  pilgrimage: "Temple towns, shrines and sacred rivers.",
  adventure: "Treks, rapids and high mountain trails.",
  beach: "Quiet coves, long shores and sunsets.",
  hill_station: "Misty hills and coffee-estate mornings.",
  heritage: "Forts, ruins and royal palaces.",
  wildlife: "Safaris, sanctuaries and deep forests.",
};
const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

export function DesktopLanding({ data, auth }: { data: LandingData; auth: ReactNode }) {
  const [signIn, setSignIn] = useState(false);
  const [note, setNote] = useState<string | null>(null);
  const openSignIn = useCallback((why?: string) => {
    setNote(why ?? null);
    setSignIn(true);
  }, []);

  // Deep links: /?signin=1 (or a bounced protected page) opens the sheet; /#festivals etc. scroll there.
  useEffect(() => {
    const url = new URL(window.location.href);
    if (url.searchParams.get("from")) openSignIn("Sign in to continue to that page.");
    else if (url.searchParams.get("signin")) openSignIn();
    if (url.hash) window.setTimeout(() => scrollToId(url.hash.slice(1)), 350);
  }, [openSignIn]);

  const placesRounded = data.places >= 1000 ? Math.floor(data.places / 1000) * 1000 : Math.floor(data.places / 100) * 100;

  return (
    <div className="site min-h-screen overflow-x-clip">
      <CursorLabelProvider>
        <SiteHeader onSignIn={() => openSignIn()} />
        <main>
          <Hero data={data} placesRounded={placesRounded} onPlan={openSignIn} />
          <Marquee />
          <Destinations items={data.spotlight} total={placesRounded} onOpen={openSignIn} />
          <WhySaafera placesRounded={placesRounded} />
          <TripTypes categories={data.categories} onOpen={openSignIn} />
          <HowItWorks />
          <Festivals items={data.upcoming} onOpen={openSignIn} />
          <Stats data={data} placesRounded={placesRounded} />
          <Cta onStart={() => openSignIn()} />
        </main>
        <SiteFooter />
        <SignInDrawer open={signIn} onClose={() => setSignIn(false)} note={note}>
          {auth}
        </SignInDrawer>
      </CursorLabelProvider>
    </div>
  );
}

/* ═════════════════════════════ HERO ═════════════════════════════ */

function Hero({ data, placesRounded, onPlan }: { data: LandingData; placesRounded: number; onPlan: (why?: string) => void }) {
  const { scrollY } = useScroll();
  const yArch = useTransform(scrollY, [0, 900], [0, -70]);
  const yCircle = useTransform(scrollY, [0, 900], [0, -170]);
  const yPolaroid = useTransform(scrollY, [0, 900], [0, -30]);
  const rStamp = useTransform(scrollY, [0, 900], [0, 140]);

  const states = data.states.length ? data.states : ["Karnataka"];
  const [where, setWhere] = useState(states.includes("Karnataka") ? "Karnataka" : states[0]);

  const submit = (e: FormEvent) => {
    e.preventDefault();
    onPlan(`Sign in and we'll build your ${where} trip with real costs and timings.`);
  };

  return (
    <section className="relative pb-24 pt-10">
      <div className="mx-auto grid max-w-[1320px] items-center gap-12 px-10 lg:grid-cols-[1.08fr_1fr]">
        {/* Copy + search */}
        <div className="relative z-10">
          <FadeUp onMount y={12}>
            <p className="script -rotate-[3deg] text-[2.3rem]">let&rsquo;s explore India —</p>
          </FadeUp>
          <MaskLines
            as="h1"
            onMount
            delay={0.1}
            className="display mt-3 text-[clamp(3.6rem,6.2vw,6rem)] leading-[0.94] text-[var(--s-ink)]"
            lines={[
              <>Explore more,</>,
              <>
                fulfill{" "}
                <span className="relative inline-block">
                  <em>soul.</em>
                  <BrushUnderline />
                </span>
              </>,
            ]}
          />
          <FadeUp onMount delay={0.4} y={18}>
            <p className="mt-7 max-w-[30rem] text-[1.15rem] leading-relaxed text-[var(--s-soft)]">
              Tell us your budget and days. Saafera plans the route, the stops and the real costs — from temple towns to hidden waterfalls.
            </p>
          </FadeUp>

        </div>

        {/* Collage */}
        <div className="relative h-[620px]">
          <motion.div style={{ y: yArch }} className="absolute right-0 top-0 h-[92%] w-[60%]">
            <motion.div
              className="relative h-full w-full overflow-hidden rounded-b-[34px] rounded-t-[999px] shadow-[0_40px_80px_-40px_rgba(15,58,44,0.55)]"
              initial={{ clipPath: "inset(100% 0% 0% 0%)" }}
              animate={{ clipPath: "inset(0% 0% 0% 0%)" }}
              transition={{ duration: 1.4, delay: 0.2, ease: [0.22, 1, 0.36, 1] }}
            >
              <motion.div className="absolute inset-0" initial={{ scale: 1.25 }} animate={{ scale: 1 }} transition={{ duration: 2, delay: 0.2, ease: [0.22, 1, 0.36, 1] }}>
                <Image src="/66245.jpg" alt="Temple by a waterfall lake at sunset" fill priority sizes="30vw" className="object-cover" />
              </motion.div>
            </motion.div>
          </motion.div>

          <motion.div style={{ y: yCircle }} className="absolute left-[4%] top-[6%]">
            <motion.div
              className="relative h-56 w-56 overflow-hidden rounded-full ring-[10px] ring-[var(--s-cream)]"
              initial={{ opacity: 0, scale: 0.6 }}
              animate={{ opacity: 1, scale: 1 }}
              transition={{ duration: 1.1, delay: 0.55, ease: [0.34, 1.4, 0.64, 1] }}
            >
              <Image src="/hero-slide-lake-temple.jpg" alt="Lake temple at sunrise" fill sizes="224px" className="object-cover" />
            </motion.div>
          </motion.div>

          <motion.div style={{ y: yPolaroid }} className="absolute bottom-[2%] left-[10%]">
            <motion.figure
              className="w-60 bg-white p-3 pb-4 shadow-[0_24px_50px_-20px_rgba(23,33,28,0.45)]"
              initial={{ opacity: 0, rotate: 4, y: 40 }}
              animate={{ opacity: 1, rotate: -6, y: 0 }}
              transition={{ duration: 1.1, delay: 0.8, ease: [0.22, 1, 0.36, 1] }}
              whileHover={{ rotate: -2, scale: 1.04 }}
            >
              <div className="relative h-40 w-full overflow-hidden">
                <Image src="/hero-slide-mountain-coast.jpg" alt="Coastline seen from a hilltop" fill sizes="240px" className="object-cover" />
              </div>
              <figcaption className="script mt-2 text-center text-[1.45rem] text-[var(--s-ink)]">where the ghats meet the sea</figcaption>
            </motion.figure>
          </motion.div>

          {/* Flight path with a plane flying it */}
          <svg className="pointer-events-none absolute left-[22%] top-[34%] h-[160px] w-[300px] overflow-visible" viewBox="0 0 300 160" aria-hidden>
            <motion.path
              d={FLIGHT}
              fill="none"
              stroke="var(--s-forest)"
              strokeOpacity="0.45"
              strokeWidth="2"
              strokeDasharray="2 9"
              strokeLinecap="round"
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              transition={{ delay: 1.2, duration: 0.8 }}
            />
          </svg>
          <span
            className="pointer-events-none absolute left-[22%] top-[34%] grid h-9 w-9 place-items-center rounded-full bg-[var(--s-terra)] text-white shadow-lg"
            style={{ offsetPath: `path("${FLIGHT}")`, offsetRotate: "auto 45deg", animation: "s-fly 7s 1.4s cubic-bezier(.45,0,.25,1) infinite both" } as React.CSSProperties}
            aria-hidden
          >
            <Plane className="h-4 w-4" />
          </span>

          {/* Passport stamp — spins on its own, turns further as you scroll */}
          <motion.div style={{ rotate: rStamp }} className="absolute bottom-[16%] right-[50%] z-10">
            <motion.div initial={{ opacity: 0, scale: 0.4 }} animate={{ opacity: 1, scale: 1 }} transition={{ duration: 0.9, delay: 1, ease: [0.34, 1.4, 0.64, 1] }}>
              <Stamp />
            </motion.div>
          </motion.div>
        </div>
      </div>
      {/* Planner bar — its own full-width row so every field has room */}
      <div className="relative z-20 mx-auto mt-6 max-w-[1320px] px-10">
          {/* Booking-style planner bar */}
          <FadeUp onMount delay={0.55} y={22}>
            <form
              onSubmit={submit}
              className="flex items-stretch rounded-[22px] bg-[var(--s-paper)] p-2 shadow-[0_30px_60px_-30px_rgba(23,33,28,0.35),0_0_0_1px_var(--s-line)]"
            >
              <Field icon={<MapPin className="h-4 w-4" />} label="Where to">
                <select value={where} onChange={(e) => setWhere(e.target.value)} className="w-full cursor-pointer appearance-none truncate bg-transparent font-semibold text-[var(--s-ink)] outline-none">
                  {states.map((s) => (
                    <option key={s}>{s}</option>
                  ))}
                </select>
              </Field>
              <Field icon={<CalendarDays className="h-4 w-4" />} label="How long">
                <select defaultValue="2 days" className="w-full cursor-pointer appearance-none bg-transparent font-semibold text-[var(--s-ink)] outline-none">
                  {["1 day", "2 days", "3 days", "4–5 days", "A week"].map((d) => (
                    <option key={d}>{d}</option>
                  ))}
                </select>
              </Field>
              <Field icon={<Users className="h-4 w-4" />} label="Travellers">
                <select defaultValue="2 people" className="w-full cursor-pointer appearance-none bg-transparent font-semibold text-[var(--s-ink)] outline-none">
                  {["Just me", "2 people", "3–4 people", "5+ people"].map((d) => (
                    <option key={d}>{d}</option>
                  ))}
                </select>
              </Field>
              <Field icon={<Wallet className="h-4 w-4" />} label="Budget" last>
                <select defaultValue="₹5,000" className="w-full cursor-pointer appearance-none bg-transparent font-semibold text-[var(--s-ink)] outline-none">
                  {["₹2,000", "₹5,000", "₹10,000", "₹25,000+"].map((d) => (
                    <option key={d}>{d}</option>
                  ))}
                </select>
              </Field>
              <Magnetic strength={0.18}>
                <button type="submit" className="s-btn s-btn-terra h-full rounded-[16px] px-6 text-[15px]">
                  Plan trip <ArrowRight className="h-4 w-4" />
                </button>
              </Magnetic>
            </form>
          </FadeUp>

          <FadeUp onMount delay={0.7} y={12}>
            <ul className="mt-6 flex flex-wrap gap-x-6 gap-y-2 text-sm text-[var(--s-soft)]">
              {["Free to use", "No booking fees", ...(placesRounded > 0 ? [`${placesRounded.toLocaleString("en-IN")}+ verified places`] : [])].map((t) => (
                <li key={t} className="flex items-center gap-1.5">
                  <Check className="h-4 w-4 text-[var(--s-green)]" strokeWidth={2.5} /> {t}
                </li>
              ))}
            </ul>
          </FadeUp>
      </div>
      <style>{`@keyframes s-fly{0%{offset-distance:0%;opacity:0}8%{opacity:1}85%{opacity:1}100%{offset-distance:100%;opacity:0}}@media (prefers-reduced-motion:reduce){[style*="s-fly"]{animation:none!important;offset-distance:60%}}`}</style>
    </section>
  );
}

const FLIGHT = "M10 140 C 80 150, 110 40, 170 60 S 260 20, 290 10";

function Field({ icon, label, children, last = false }: { icon: ReactNode; label: string; children: ReactNode; last?: boolean }) {
  return (
    <label className={`group flex min-w-0 flex-1 cursor-pointer items-center gap-3 rounded-[16px] px-4 py-3 transition-colors hover:bg-[var(--s-cream)] ${last ? "" : "border-r border-[var(--s-line)]"}`}>
      <span className="grid h-9 w-9 shrink-0 place-items-center rounded-full bg-[var(--s-sand)] text-[var(--s-forest)] transition-colors group-hover:bg-[var(--s-forest)] group-hover:text-white">{icon}</span>
      <span className="min-w-0 flex-1">
        <span className="block text-[12px] text-[var(--s-muted)]">{label}</span>
        {children}
      </span>
    </label>
  );
}

function BrushUnderline() {
  return (
    <svg className="absolute -bottom-2 left-0 h-4 w-full overflow-visible" viewBox="0 0 200 16" preserveAspectRatio="none" aria-hidden>
      <motion.path
        d="M3 11 C 40 4, 90 3, 130 7 S 185 12, 197 6"
        fill="none"
        stroke="var(--s-terra)"
        strokeWidth="4.5"
        strokeLinecap="round"
        initial={{ pathLength: 0 }}
        animate={{ pathLength: 1 }}
        transition={{ duration: 0.9, delay: 1.05, ease: [0.65, 0, 0.35, 1] }}
      />
    </svg>
  );
}

function Stamp() {
  return (
    <div className="relative grid h-36 w-36 place-items-center rounded-full bg-[var(--s-forest)] text-[var(--s-cream)] shadow-xl">
      <svg viewBox="0 0 100 100" className="stamp-spin absolute inset-0 h-full w-full" aria-hidden>
        <defs>
          <path id="stamp-circle" d="M50 50 m-38 0 a38 38 0 1 1 76 0 a38 38 0 1 1 -76 0" />
        </defs>
        <text fontSize="8.6" letterSpacing="2.6" fill="currentColor" fontWeight="600">
          <textPath href="#stamp-circle">EXPLORE · INDIA · WITH · SAAFERA ·</textPath>
        </text>
      </svg>
      <span className="grid h-14 w-14 place-items-center rounded-full bg-[var(--s-terra)]">
        <Compass className="h-7 w-7" />
      </span>
    </div>
  );
}

/* ═════════════════════════════ MARQUEE ═════════════════════════════ */

function Marquee() {
  return (
    <section aria-hidden className="border-y border-[var(--s-line)] bg-[var(--s-paper)] py-7">
      <VelocityMarquee baseVelocity={-1.6}>
        {MARQUEE.map((w) => (
          <span key={w} className="flex items-center">
            <span className="display outline-text px-8 text-[5.2rem] italic leading-none">{w}</span>
            <Plane className="h-7 w-7 rotate-45 text-[var(--s-terra)]" />
          </span>
        ))}
      </VelocityMarquee>
    </section>
  );
}

/* ═════════════════════════════ DESTINATIONS (bento) ═════════════════════════════ */

const BENTO = ["col-span-5 row-span-2", "col-span-4", "col-span-3", "col-span-3", "col-span-4"];

function Destinations({ items, total, onOpen }: { items: LandingData["spotlight"]; total: number; onOpen: (why?: string) => void }) {
  const picks = items.slice(0, 5);
  if (picks.length < 5) return null;
  return (
    <section id="destinations" className="mx-auto max-w-[1320px] px-10 py-28">
      <div className="flex items-end justify-between gap-10">
        <div>
          <p className="script -rotate-2 text-[2rem]">top picks this season</p>
          <MaskLines lines={[<>Places worth</>, <>the <em>detour.</em></>]} className="display mt-2 text-[clamp(2.8rem,4.6vw,4.4rem)] leading-[0.98]" />
        </div>
        <FadeUp className="max-w-sm pb-2">
          <p className="leading-relaxed text-[var(--s-soft)]">
            Hand-checked places with timings, entry fees and the best months to go — picked from {total.toLocaleString("en-IN")}+ across India.
          </p>
          <button onClick={() => onOpen("Sign in to browse every place.")} className="group mt-4 inline-flex items-center gap-2 font-semibold text-[var(--s-ink)]">
            <span className="s-link">Browse all places</span>
            <span className="grid h-8 w-8 place-items-center rounded-full bg-[var(--s-ink)] text-white transition-transform duration-500 group-hover:rotate-[-45deg]">
              <ArrowRight className="h-4 w-4" />
            </span>
          </button>
        </FadeUp>
      </div>

      <CursorArea label="Explore" className="mt-14 grid h-[660px] cursor-none grid-cols-12 grid-rows-2 gap-5">
        {picks.map((p, i) => (
          <ClipReveal key={p.slug} delay={i * 0.08} className={`${BENTO[i]} relative overflow-hidden rounded-[26px]`}>
            <button
              onClick={() => onOpen(`Sign in to see ${p.name} — timings, costs and how to get there.`)}
              aria-label={`${p.name}, ${p.state}`}
              className="group relative block h-full w-full cursor-none text-left"
            >
              <PlaceImage
                name={p.name}
                storedSrc={p.imageUrl}
                hint={[p.district, p.state].filter(Boolean).join(", ")}
                category={p.category}
                emoji="📍"
                gradient="from-[#1f6b45] to-[#0f3a2c]"
                className="h-full w-full transition-transform duration-[1.4s] ease-[cubic-bezier(.22,1,.36,1)] group-hover:scale-[1.07]"
                emojiClassName="text-5xl"
              />
              <span className="absolute inset-0 bg-gradient-to-t from-[#0b1f17]/80 via-[#0b1f17]/10 to-transparent" />
              <span className="absolute left-5 top-5 rounded-full bg-[var(--s-cream)] px-3 py-1 text-xs font-semibold capitalize text-[var(--s-forest)]">
                {p.category.replace("_", " ")}
              </span>
              <span className="absolute inset-x-6 bottom-6 text-white">
                <span className="flex items-center gap-1 text-sm text-white/80">
                  <MapPin className="h-3.5 w-3.5" /> {p.district ? `${p.district}, ${p.state}` : p.state}
                </span>
                <span className={`display mt-1 block leading-[1.05] ${i === 0 ? "text-[2.6rem]" : "text-[1.7rem]"}`}>{p.name}</span>
              </span>
            </button>
          </ClipReveal>
        ))}
      </CursorArea>
    </section>
  );
}

/* ═════════════════════════════ WHY SAAFERA ═════════════════════════════ */

const REASONS = [
  { t: "Budget-true routes", d: "Set a number and the plan stays under it — fuel, entry tickets, food and stays all counted." },
  { t: "Real local costs", d: "Indian entry fees, fuel prices and drive times, not generic estimates from somewhere else." },
  { t: "Festivals on your calendar", d: "Time your trip around Dasara, Hampi Utsav or a village jatre — we tell you what's coming." },
  { t: "Plan together", d: "Invite friends, vote on places and settle on one itinerary everyone actually likes." },
];

function WhySaafera({ placesRounded }: { placesRounded: number }) {
  return (
    <section className="relative bg-[var(--s-sand)]">
      <div className="topo-dark absolute inset-0" aria-hidden />
      <div className="relative mx-auto grid max-w-[1320px] items-center gap-20 px-10 py-28 lg:grid-cols-2">
        <div className="relative h-[600px]">
          <Parallax speed={30} className="absolute left-0 top-0 h-[86%] w-[78%]">
            <ClipReveal className="h-full w-full overflow-hidden rounded-[30px]">
              <div className="relative h-full w-full">
                <Image src="/66242.jpg" alt="Waterfall valley with temples and a houseboat" fill sizes="35vw" className="object-cover" />
              </div>
            </ClipReveal>
          </Parallax>
          {placesRounded > 0 && (
            <Parallax speed={-40} className="absolute bottom-0 right-0">
              <FadeUp delay={0.3} className="w-64 rounded-[24px] bg-[var(--s-forest)] p-7 text-white shadow-2xl">
                <p className="display text-[3.2rem] leading-none">
                  <CountOnView value={placesRounded} suffix="+" />
                </p>
                <p className="mt-2 text-[#c7d6cc]">places checked for timings, fees and access</p>
                <p className="script mt-4 text-[1.6rem] text-[var(--s-gold)]">and counting…</p>
              </FadeUp>
            </Parallax>
          )}
        </div>

        <div>
          <p className="script -rotate-2 text-[2rem]">why travellers pick us</p>
          <MaskLines lines={[<>Planning that</>, <>thinks like <em>a local.</em></>]} className="display mt-2 text-[clamp(2.6rem,4.2vw,4rem)] leading-[0.98]" />
          <ol className="mt-12">
            {REASONS.map((r, i) => (
              <li key={r.t} className="group border-t border-dashed border-[rgba(15,58,44,0.25)] last:border-b">
                <FadeUp delay={i * 0.08} y={18} className="flex items-start gap-7 py-6 transition-transform duration-500 group-hover:translate-x-2">
                  <span className="display outline-text w-14 shrink-0 text-[2.4rem] leading-none transition-colors duration-500 group-hover:text-[var(--s-terra)] group-hover:[-webkit-text-stroke-color:var(--s-terra)]">
                    {String(i + 1).padStart(2, "0")}
                  </span>
                  <div className="flex-1">
                    <h3 className="display text-[1.5rem] leading-tight">{r.t}</h3>
                    <p className="mt-1.5 leading-relaxed text-[var(--s-soft)]">{r.d}</p>
                  </div>
                  <ArrowUpRight className="mt-2 h-5 w-5 shrink-0 text-[var(--s-terra)] opacity-0 transition-all duration-500 group-hover:opacity-100" />
                </FadeUp>
              </li>
            ))}
          </ol>
        </div>
      </div>
    </section>
  );
}

/* ═════════════════════════════ TRIP TYPES (pinned horizontal scroll) ═════════════════════════════ */

function TripTypes({ categories, onOpen }: { categories: LandingData["categories"]; onOpen: (why?: string) => void }) {
  const section = useRef<HTMLElement>(null);
  const track = useRef<HTMLDivElement>(null);
  const [dist, setDist] = useState(0);

  useLayoutEffect(() => {
    const measure = () => {
      if (!track.current) return;
      setDist(Math.max(0, track.current.scrollWidth - window.innerWidth + 80));
    };
    measure();
    window.addEventListener("resize", measure);
    return () => window.removeEventListener("resize", measure);
  }, [categories.length]);

  const { scrollYProgress } = useScroll({ target: section, offset: ["start start", "end end"] });
  const raw = useTransform(scrollYProgress, [0, 1], [0, -dist]);
  const x = useSpring(raw, { stiffness: 120, damping: 30, mass: 0.3 });
  const bar = useTransform(scrollYProgress, [0, 1], ["0%", "100%"]);

  if (!categories.length) return null;
  return (
    <section id="trips" ref={section} style={{ height: `calc(100vh + ${dist}px)` }} className="relative bg-[var(--s-cream)]">
      <div className="sticky top-0 flex h-screen flex-col justify-center overflow-hidden">
        <motion.div ref={track} style={{ x }} className="flex w-max items-start gap-6 pl-10 will-change-transform">
          <div className="flex h-[540px] w-[420px] shrink-0 flex-col justify-between pr-6">
            <div>
              <p className="script -rotate-2 text-[2rem]">pick your kind of trip</p>
              <h2 className="display mt-2 text-[4rem] leading-[0.96]">
                Six ways
                <br />
                to see <em>India.</em>
              </h2>
              <p className="mt-6 max-w-xs leading-relaxed text-[var(--s-soft)]">Keep scrolling — each one opens a different side of the country.</p>
            </div>
            <div className="h-[3px] w-48 overflow-hidden rounded-full bg-[var(--s-line)]">
              <motion.div style={{ width: bar }} className="h-full bg-[var(--s-terra)]" />
            </div>
          </div>

          {categories.map((c, i) => (
            <TripCard key={c.slug} c={c} i={i} total={categories.length} progress={scrollYProgress} onOpen={onOpen} />
          ))}
        </motion.div>
      </div>
    </section>
  );
}

function TripCard({
  c,
  i,
  total,
  progress,
  onOpen,
}: {
  c: LandingData["categories"][number];
  i: number;
  total: number;
  progress: MotionValue<number>;
  onOpen: (why?: string) => void;
}) {
  // Each photo drifts inside its frame as the row slides — depth without 3D.
  const imgX = useTransform(progress, [0, 1], ["-6%", "6%"]);
  const tall = i % 2 === 0;
  return (
    <button
      onClick={() => onOpen(`Sign in to explore ${c.label.toLowerCase()} trips.`)}
      className={`group relative w-[360px] shrink-0 overflow-hidden rounded-[28px] text-left ${tall ? "h-[540px]" : "mt-14 h-[480px]"}`}
    >
      <motion.div style={{ x: imgX }} className="absolute inset-[-8%]">
        <Image
          src={c.image && c.image.startsWith("https://") ? c.image : CAT_FALLBACK[c.slug] ?? "/66242.jpg"}
          alt=""
          fill
          sizes="400px"
          className="object-cover transition-transform duration-[1.4s] ease-[cubic-bezier(.22,1,.36,1)] group-hover:scale-110"
        />
      </motion.div>
      <span className="absolute inset-0 bg-gradient-to-t from-[#0b1f17]/85 via-[#0b1f17]/15 to-transparent" />
      <span className="display absolute right-6 top-5 text-lg text-white/80">
        {String(i + 1).padStart(2, "0")}/{String(total).padStart(2, "0")}
      </span>
      <span className="absolute inset-x-7 bottom-7 text-white">
        <span className="display block text-[2.3rem] leading-none">{c.label}</span>
        <span className="mt-2 block text-white/80">{CAT_LINE[c.slug] ?? ""}</span>
        <span className="mt-5 flex items-center justify-between border-t border-white/25 pt-4 text-sm">
          <span>{c.count > 0 ? `${c.count.toLocaleString("en-IN")} places` : "Explore"}</span>
          <span className="grid h-10 w-10 place-items-center rounded-full bg-white text-[var(--s-ink)] transition-all duration-500 group-hover:rotate-[-45deg] group-hover:bg-[var(--s-terra)] group-hover:text-white">
            <ArrowRight className="h-4 w-4" />
          </span>
        </span>
      </span>
    </button>
  );
}

/* ═════════════════════════════ HOW IT WORKS (boarding passes) ═════════════════════════════ */

const PASSES = [
  { from: "An idea", to: "A shortlist", t: "Tell us the basics", d: "Budget, days, travellers and the kind of places you love." },
  { from: "Shortlist", to: "A route", t: "We plan the route", d: "The best-value stops, ordered into one loop with real drive times." },
  { from: "Route", to: "The road", t: "You just go", d: "Navigate stop by stop, swap anything, and share the story after." },
];
const TILT = ["-rotate-[1.5deg]", "rotate-1", "-rotate-[0.6deg]"];
const PATH = "M0 70 C 150 10, 280 120, 420 60 S 700 0, 820 60 S 1060 120, 1200 40";

function HowItWorks() {
  const ref = useRef<HTMLElement>(null);
  const pathRef = useRef<SVGPathElement>(null);
  const { scrollYProgress } = useScroll({ target: ref, offset: ["start 75%", "end 60%"] });
  const p = useSpring(scrollYProgress, { stiffness: 90, damping: 24 });
  const [pos, setPos] = useState({ x: 0, y: 70, a: 0 });

  useEffect(
    () =>
      p.on("change", (v) => {
        const el = pathRef.current;
        if (!el) return;
        const len = el.getTotalLength();
        const at = Math.max(0, Math.min(1, v)) * len;
        const a = el.getPointAtLength(at);
        const b = el.getPointAtLength(Math.min(len, at + 1));
        setPos({ x: a.x, y: a.y, a: (Math.atan2(b.y - a.y, b.x - a.x) * 180) / Math.PI });
      }),
    [p],
  );

  return (
    <section id="how" ref={ref} className="mx-auto max-w-[1320px] px-10 py-28">
      <div className="text-center">
        <p className="script -rotate-2 text-[2rem]">three stops, that&rsquo;s it</p>
        <MaskLines lines={[<>From idea to <em>itinerary</em></>]} className="display mt-2 text-[clamp(2.6rem,4.4vw,4.2rem)] leading-none" />
      </div>

      {/* Flight path that draws as you scroll, with the plane riding it */}
      <div className="relative mx-auto mt-14 h-[120px] w-full">
        <svg viewBox="0 0 1200 120" preserveAspectRatio="none" className="absolute inset-0 h-full w-full overflow-visible" aria-hidden>
          <path d={PATH} fill="none" stroke="var(--s-line)" strokeWidth="2" strokeDasharray="3 10" strokeLinecap="round" vectorEffect="non-scaling-stroke" />
          <motion.path ref={pathRef} d={PATH} fill="none" stroke="var(--s-terra)" strokeWidth="2.5" strokeLinecap="round" style={{ pathLength: p }} />
        </svg>
        <span
          className="absolute grid h-11 w-11 -translate-x-1/2 -translate-y-1/2 place-items-center rounded-full bg-[var(--s-forest)] text-white shadow-lg"
          style={{ left: `${(pos.x / 1200) * 100}%`, top: `${(pos.y / 120) * 100}%` }}
          aria-hidden
        >
          <Plane className="h-5 w-5" style={{ transform: `rotate(${pos.a + 45}deg)` }} />
        </span>
      </div>

      <div className="mt-10 grid grid-cols-3 gap-8">
        {PASSES.map((s, i) => (
          <FadeUp key={s.t} delay={i * 0.12}>
            <article
              className={`ticket group shadow-[0_24px_50px_-30px_rgba(23,33,28,0.4)] transition-transform duration-500 hover:-translate-y-2 hover:rotate-0 ${TILT[i]}`}
              style={{ ["--stub" as string]: "30%" } as React.CSSProperties}
            >
              <span className="ticket-perf" aria-hidden />
              <div className="flex">
                <div className="flex w-[30%] flex-col items-center justify-center gap-1 py-8">
                  <span className="text-[11px] font-semibold tracking-[0.2em] text-[var(--s-muted)]">STEP</span>
                  <span className="display text-[3.4rem] leading-none text-[var(--s-terra)]">{i + 1}</span>
                </div>
                <div className="flex-1 py-7 pl-7 pr-6">
                  <div className="flex items-center gap-2 text-[13px] font-semibold text-[var(--s-muted)]">
                    <span>{s.from}</span>
                    <Plane className="h-3.5 w-3.5 rotate-45 text-[var(--s-forest)]" />
                    <span>{s.to}</span>
                  </div>
                  <h3 className="display mt-3 text-[1.55rem] leading-tight">{s.t}</h3>
                  <p className="mt-2 text-[15px] leading-relaxed text-[var(--s-soft)]">{s.d}</p>
                </div>
              </div>
            </article>
          </FadeUp>
        ))}
      </div>
    </section>
  );
}

/* ═════════════════════════════ FESTIVALS (tear-off calendar) ═════════════════════════════ */

function Festivals({ items, onOpen }: { items: LandingData["upcoming"]; onOpen: (why?: string) => void }) {
  if (!items.length) return null;
  return (
    <section id="festivals" className="topo relative bg-[var(--s-forest)] text-white">
      <div className="mx-auto max-w-[1320px] px-10 py-28">
        <div className="flex items-end justify-between gap-10">
          <div>
            <p className="script -rotate-2 text-[2rem] text-[var(--s-gold)]">mark the calendar</p>
            <MaskLines
              lines={[<>Festivals worth</>, <>travelling <em className="!text-[var(--s-gold)]">for.</em></>]}
              className="display mt-2 text-[clamp(2.6rem,4.4vw,4.2rem)] leading-[0.98]"
            />
          </div>
          <button onClick={() => onOpen("Sign in to see the full festival calendar.")} className="s-btn s-btn-terra px-6 py-3">
            Full calendar <span className="s-btn-ico"><ArrowUpRight className="h-4 w-4" /></span>
          </button>
        </div>

        <div className="mt-16 grid grid-cols-4 gap-6">
          {items.map((f, i) => {
            const d = f.iso ? new Date(f.iso) : null;
            return (
              <FadeUp key={f.name} delay={i * 0.1}>
                <motion.button
                  onClick={() => onOpen(`Sign in to plan a trip around ${f.name}.`)}
                  whileHover={{ y: -10, rotate: i % 2 ? 1.5 : -1.5 }}
                  transition={{ type: "spring", stiffness: 260, damping: 18 }}
                  className="binder relative w-full overflow-hidden rounded-[20px] bg-[var(--s-paper)] pt-9 text-left text-[var(--s-ink)] shadow-[0_30px_50px_-25px_rgba(0,0,0,0.55)]"
                >
                  <div className="bg-[var(--s-terra)] px-6 py-2 text-center text-sm font-semibold uppercase tracking-[0.2em] text-white">
                    {d ? `${MONTHS[d.getMonth()]} ${d.getFullYear()}` : "Coming up"}
                  </div>
                  <div className="px-6 pb-6 pt-4 text-center">
                    <p className="display text-[4.6rem] leading-none text-[var(--s-forest)]">{d ? d.getDate() : "—"}</p>
                    <p className="display mt-3 text-[1.3rem] leading-snug">{f.name}</p>
                    <p className="mt-3 inline-block rounded-full bg-[var(--s-sand)] px-3 py-1 text-xs font-semibold text-[var(--s-forest)]">
                      {f.days == null ? f.dateLabel : f.days === 0 ? "Today" : `in ${f.days} day${f.days === 1 ? "" : "s"}`}
                    </p>
                  </div>
                </motion.button>
              </FadeUp>
            );
          })}
        </div>
      </div>
    </section>
  );
}

/* ═════════════════════════════ STATS ═════════════════════════════ */

function Stats({ data, placesRounded }: { data: LandingData; placesRounded: number }) {
  const items = [
    { v: placesRounded, s: "+", l: "Places to explore" },
    { v: data.states.length, s: "", l: "States & territories" },
    { v: data.festivalCount, s: "+", l: "Festivals tracked" },
    { v: data.categories.length, s: "", l: "Ways to travel" },
  ].filter((x) => x.v > 0);
  if (!items.length) return null;
  return (
    <section className="mx-auto max-w-[1320px] px-10 py-24">
      <div className="grid divide-x divide-[var(--s-line)]" style={{ gridTemplateColumns: `repeat(${items.length}, minmax(0, 1fr))` }}>
        {items.map((x) => (
          <div key={x.l} className="px-8 first:pl-0">
            <CountOnView value={x.v} suffix={x.s} className="display block text-[4.4rem] leading-none text-[var(--s-forest)]" />
            <p className="mt-3 text-[var(--s-soft)]">{x.l}</p>
          </div>
        ))}
      </div>
    </section>
  );
}

/* ═════════════════════════════ CTA ═════════════════════════════ */

function Cta({ onStart }: { onStart: () => void }) {
  return (
    <section className="mx-auto max-w-[1320px] px-10 pb-28">
      <div className="relative grid h-[480px] grid-cols-[1.05fr_1fr] overflow-hidden rounded-[36px] bg-[var(--s-forest)]">
        <div className="topo relative z-10 flex flex-col justify-center px-16 text-white">
          <p className="script -rotate-2 text-[2rem] text-[var(--s-gold)]">your turn</p>
          <MaskLines
            lines={[<>Your next story</>, <>starts with <em className="!text-[var(--s-gold)]">a plan.</em></>]}
            className="display mt-2 text-[3.6rem] leading-[0.98]"
          />
          <p className="mt-5 max-w-md text-lg text-[#c3d2c9]">Free to use. Your first trip plan is about a minute away.</p>
          <div className="relative mt-9 w-max">
            <Magnetic>
              <button onClick={onStart} className="s-btn s-btn-terra px-7 py-4 text-base">
                Start planning <span className="s-btn-ico"><ArrowRight className="h-4 w-4" /></span>
              </button>
            </Magnetic>
            {/* hand-drawn note + arrow */}
            <span className="script pointer-events-none absolute -right-52 -top-12 rotate-[-6deg] text-[1.6rem] text-[var(--s-gold)]">see you on the road!</span>
            <svg className="pointer-events-none absolute -right-24 -top-4 h-12 w-20" viewBox="0 0 80 48" aria-hidden>
              <path d="M74 6 C 58 2, 40 14, 30 30 M30 30 l 2 -11 M30 30 l 10 -4" fill="none" stroke="var(--s-gold)" strokeWidth="2" strokeLinecap="round" />
            </svg>
          </div>
        </div>
        <div className="relative overflow-hidden">
          <Parallax speed={40} className="absolute inset-x-0 -bottom-[12%] -top-[12%]">
            <Image src="/hero-slide-mountain-coast.jpg" alt="" fill sizes="45vw" className="object-cover" />
          </Parallax>
          {/* curved seam between panel and photo */}
          <svg className="absolute inset-y-0 -left-px z-10 h-full w-24" viewBox="0 0 100 480" preserveAspectRatio="none" aria-hidden>
            <path d="M0 0 H60 C 10 120, 100 240, 40 360 S 30 460, 60 480 H0 Z" fill="var(--s-forest)" />
          </svg>
        </div>
      </div>
    </section>
  );
}
