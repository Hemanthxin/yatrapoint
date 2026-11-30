import Image from "next/image";
import Link from "next/link";
import { ArrowUpRight, Mail } from "lucide-react";
import { PageBanner } from "./SiteShell";
import { ClipReveal, FadeUp, MaskLines, Parallax } from "./motion";

const FEATURES: { title: string; desc: string }[] = [
  { title: "Trip Planner", desc: "Tell us your budget, hours, group size and travel mode — Saafera builds an optimised multi-stop itinerary that fits, with a full cost breakdown (travel, entry fees, food and more)." },
  { title: "Nearby places", desc: "Curated attractions, restaurants, temples, parks and more, sorted by distance from your live location." },
  { title: "Tourist places", desc: "Top places across India, with recommended days, best months to visit and estimated budgets." },
  { title: "One-day trips", desc: "Ready-made day trips from your base city with driving time, entry fees and a live-tracking route." },
  { title: "Festivals & events", desc: "Discover what's happening, so you can time your trip around it." },
  { title: "Community", desc: "Share hidden places you've found, with photos and locations, and react to others' finds." },
  { title: "Stays", desc: "Browse hotels and stays with prices, ratings and map links." },
  { title: "Trip cart", desc: "Collect places and festivals you like, then turn them into a single planned route." },
];

const STEPS: { title: string; desc: string }[] = [
  { title: "Set your trip", desc: "Choose your budget, available hours or days, number of travellers, the kinds of places you want, and how far you're willing to go." },
  { title: "We find the best places", desc: "Saafera pulls from a large curated catalogue and live map data, keeps only places within your chosen reach, and removes duplicates." },
  { title: "We build the route", desc: "A smart planner picks the highest-value places that fit your time and budget, then orders them into an efficient loop — no backtracking." },
  { title: "You travel", desc: "Open the whole route or any single stop in Google Maps, follow live tracking, and adjust or swap stops any time." },
];

const SOURCES: { name: string; desc: string }[] = [
  { name: "OpenStreetMap", desc: "Map data, live nearby places and driving routes." },
  { name: "Wikipedia", desc: "Real, name-matched photos for well-known places." },
  { name: "Open-Meteo", desc: "Live weather and air quality on your dashboard." },
  { name: "Curated data", desc: "Entry fees, timings and budgets, calibrated to typical Indian costs." },
];

export function PublicAbout() {
  return (
    <>
      <PageBanner
        crumb="About"
        kicker="our story"
        title={[<span key="l1">Planning that</span>, <span key="l2">thinks like <em>a local.</em></span>]}
        lead="Saafera is a travel planning app for India — discover places, build a day-out or multi-day trip that fits your budget, and navigate to every stop, all in one place."
        photo="/66245.jpg"
      />

      {/* Intro — editorial split */}
      <section className="mx-auto grid max-w-[1320px] gap-14 px-6 py-24 lg:grid-cols-[1fr_1.1fr] lg:px-10">
        <div className="relative h-[520px]">
          <ClipReveal className="absolute left-0 top-0 h-[78%] w-[70%] overflow-hidden rounded-[28px]">
            <Image src="/hero-slide-lake-temple.jpg" alt="Temple on a lake at sunrise" fill sizes="(min-width:1024px) 30vw, 70vw" className="object-cover" />
          </ClipReveal>
          <Parallax speed={40} className="absolute bottom-0 right-0 h-[55%] w-[52%]">
            <ClipReveal delay={0.15} className="h-full w-full overflow-hidden rounded-[28px] ring-[10px] ring-[var(--s-cream)]">
              <Image src="/hero-slide-mountain-coast.jpg" alt="Coastline from a hilltop" fill sizes="(min-width:1024px) 22vw, 52vw" className="object-cover" />
            </ClipReveal>
          </Parallax>
        </div>
        <div className="self-center">
          <p className="script -rotate-2 text-[1.9rem]">why we built it</p>
          <MaskLines
            lines={[<span key="l1">Less spreadsheet maths.</span>, <span key="l2">More time on the road.</span>]}
            className="display mt-3 text-[clamp(2.2rem,4vw,3.4rem)] leading-[1.02]"
          />
          <FadeUp delay={0.15}>
            <p className="mt-6 text-lg leading-relaxed text-[var(--s-soft)]">
              Saafera is designed around real Indian travel: local entry fees, fuel and transport costs, driving distances, and the places people actually visit — from famous monuments to nearby hidden gems.
            </p>
            <p className="mt-4 text-lg leading-relaxed text-[var(--s-soft)]">
              Our goal is simple: take the guesswork out of planning a trip, so you can spend more time travelling and less time organising.
            </p>
            <a
              href="https://rexovi.vercel.app/"
              target="_blank"
              rel="noopener noreferrer"
              aria-label="Rexovi Technologies (OPC) Private Limited — opens in a new tab"
              className="group mt-8 inline-flex items-center gap-5 rounded-[20px] border border-[var(--s-line)] bg-white py-3 pl-4 pr-5 transition-[transform,box-shadow] duration-300 hover:-translate-y-0.5 hover:shadow-[0_14px_30px_-18px_rgba(15,58,44,0.45)]"
            >
              <Image src="/rexovi-logo.png" alt="Rexovi Technologies" width={168} height={48} className="h-12 w-auto" />
              <span className="border-l border-[var(--s-line)] pl-5 text-[14px] leading-snug text-[var(--s-soft)]">
                A product of
                <br />
                <strong className="font-semibold text-[var(--s-ink)]">Rexovi Technologies (OPC) Private Limited</strong>
              </span>
              <ArrowUpRight className="h-4 w-4 text-[var(--s-muted)] transition-transform group-hover:-translate-y-0.5 group-hover:translate-x-0.5 group-hover:text-[var(--s-terra)]" />
            </a>
          </FadeUp>
        </div>
      </section>

      {/* What you can do — numbered index */}
      <section className="border-y border-[var(--s-line)] bg-[var(--s-paper)]">
        <div className="mx-auto max-w-[1320px] px-6 py-24 lg:px-10">
          <div className="flex flex-wrap items-end justify-between gap-6">
            <div>
              <p className="script -rotate-2 text-[1.9rem]">everything in one app</p>
              <MaskLines lines={[<span key="l1">What you can do</span>]} className="display mt-2 text-[clamp(2.2rem,4vw,3.4rem)] leading-none" />
            </div>
            <p className="max-w-sm text-[var(--s-soft)]">Eight tools that work together — from the first idea to the last stop.</p>
          </div>
          <ol className="mt-14 grid gap-x-16 md:grid-cols-2">
            {FEATURES.map((f, i) => (
              <li key={f.title} className="group border-t border-dashed border-[var(--s-line)] py-7">
                <FadeUp delay={(i % 2) * 0.08} className="flex gap-6">
                  <span className="display outline-text w-14 shrink-0 text-[2.6rem] leading-none transition-colors duration-500 group-hover:text-[var(--s-terra)] group-hover:[-webkit-text-stroke-color:var(--s-terra)]">
                    {String(i + 1).padStart(2, "0")}
                  </span>
                  <div>
                    <h3 className="display text-[1.45rem] leading-tight">{f.title}</h3>
                    <p className="mt-2 leading-relaxed text-[var(--s-soft)]">{f.desc}</p>
                  </div>
                </FadeUp>
              </li>
            ))}
          </ol>
        </div>
      </section>

      {/* How it works — timeline */}
      <section className="mx-auto max-w-[1320px] px-6 py-24 lg:px-10">
        <div className="text-center">
          <p className="script -rotate-2 text-[1.9rem]">four simple steps</p>
          <MaskLines lines={[<span key="l1">How it works</span>]} className="display mt-2 text-[clamp(2.2rem,4vw,3.4rem)] leading-none" />
        </div>
        <div className="relative mt-16 grid gap-8 md:grid-cols-4">
          <span aria-hidden className="absolute left-0 right-0 top-7 hidden border-t-2 border-dashed border-[var(--s-line)] md:block" />
          {STEPS.map((s, i) => (
            <FadeUp key={s.title} delay={i * 0.12} className="relative">
              <span className="display relative grid h-14 w-14 place-items-center rounded-full bg-[var(--s-forest)] text-xl text-white ring-8 ring-[var(--s-cream)]">
                {i + 1}
              </span>
              <h3 className="display mt-6 text-[1.4rem]">{s.title}</h3>
              <p className="mt-2 leading-relaxed text-[var(--s-soft)]">{s.desc}</p>
            </FadeUp>
          ))}
        </div>
      </section>

      {/* Sources + contact */}
      <section className="mx-auto grid max-w-[1320px] gap-8 px-6 pb-28 lg:grid-cols-[1.25fr_1fr] lg:px-10">
        <FadeUp className="rounded-[28px] border border-[var(--s-line)] bg-[var(--s-paper)] p-10">
          <p className="script -rotate-2 text-[1.7rem]">open & honest</p>
          <h2 className="display mt-2 text-[2.2rem] leading-tight">Where our information comes from</h2>
          <p className="mt-4 leading-relaxed text-[var(--s-soft)]">
            A hand-curated catalogue of places combined with free, open data — so Saafera works anywhere without expensive licences.
          </p>
          <dl className="mt-8 grid gap-6 sm:grid-cols-2">
            {SOURCES.map((s) => (
              <div key={s.name} className="border-l-2 border-[var(--s-terra)] pl-4">
                <dt className="font-semibold text-[var(--s-ink)]">{s.name}</dt>
                <dd className="mt-1 text-sm leading-relaxed text-[var(--s-soft)]">{s.desc}</dd>
              </div>
            ))}
          </dl>
          <p className="mt-8 text-sm text-[var(--s-muted)]">
            Prices, timings and fees are indicative and can change — always reconfirm important details (entry fees, opening hours, fares) before you travel.
          </p>
        </FadeUp>
        <FadeUp delay={0.12} className="topo relative flex flex-col justify-between overflow-hidden rounded-[28px] bg-[var(--s-forest)] p-10 text-white">
          <div>
            <p className="script -rotate-2 text-[1.7rem] text-[var(--s-gold)]">say hello</p>
            <h2 className="display mt-2 text-[2.2rem] leading-tight">Found a wrong detail, or a place we should add?</h2>
            <p className="mt-4 leading-relaxed text-[#b9c9bf]">We read every message and appreciate the help keeping Saafera accurate.</p>
          </div>
          <div className="mt-10 flex flex-wrap items-center gap-4">
            <a href="mailto:saafera@rexovitechnologies.com" className="s-btn s-btn-terra px-6 py-3">
              <Mail className="h-4 w-4" /> saafera@rexovitechnologies.com
            </a>
            <Link href="/faq" className="group inline-flex items-center gap-1 text-[#d9e3dc] hover:text-white">
              <span className="s-link">Read the FAQ</span> <ArrowUpRight className="h-4 w-4" />
            </Link>
          </div>
          <a
            href="https://rexovi.vercel.app/"
            target="_blank"
            rel="noopener noreferrer"
            aria-label="Rexovi Technologies — opens in a new tab"
            className="mt-10 inline-block opacity-90 transition-opacity hover:opacity-100"
          >
            <Image src="/rexovi-logo-white.png" alt="Rexovi Technologies" width={140} height={40} className="h-10 w-auto" />
          </a>
          <p className="mt-3 text-xs leading-relaxed text-[#8fa398]">
            Saafera is a product of Rexovi Technologies (OPC) Private Limited.
            <br />
            Developed by Subramani Reddy V
          </p>
        </FadeUp>
      </section>
    </>
  );
}
