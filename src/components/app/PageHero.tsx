import type { ReactNode } from "react";
import type { LucideIcon } from "lucide-react";

interface PageHeroProps {
  /** Small kicker above the headline, e.g. "Explore India". */
  eyebrow?: string;
  /** Main headline — pass a fragment for a two-tone title. */
  title: ReactNode;
  subtitle?: string;
  icon?: LucideIcon;
  /** Quick stat pills shown under the subtitle, e.g. {label:"Places", value:"1,300+"}. */
  stats?: { label: string; value: string }[];
  /** Legacy Tailwind gradient prop — kept so existing call sites compile. */
  gradient?: string;
  /** Optional photo behind the banner; a scrim keeps the title readable. */
  backgroundImage?: string;
  /** Optional CTA / controls slot, right-aligned on wide screens. */
  action?: ReactNode;
  className?: string;
}

// The illustrated 3D-render backgrounds some pages pass in don't fit the clean
// photographic desktop look, so they're swapped for real travel photography.
const PHOTO_SWAP: Record<string, string> = {
  "/pagehero-bg.jpg": "/hero-slide-lake-temple.jpg",
  "/community-hero-bg.jpg": "/hero-slide-mountain-coast.jpg",
  "/festivals-hero-bg.jpg": "/66242.jpg",
  "/trip-planner-bg.jpg": "/hero-slide-lake-temple.jpg",
};
const DEFAULT_PHOTO = "/66242.jpg";

// Desktop-only photo banner: full-bleed travel photo with a slow drift, a
// directional scrim, and the title rising in word-group by word-group. Only
// ever rendered from a page's desktop branch.
export function PageHero({
  eyebrow,
  title,
  subtitle,
  icon: Icon,
  stats,
  backgroundImage,
  action,
  className = "",
}: PageHeroProps) {
  const photo = backgroundImage ? PHOTO_SWAP[backgroundImage] ?? backgroundImage : DEFAULT_PHOTO;

  return (
    <section
      className={`group/hero relative isolate mb-10 overflow-hidden rounded-[1.75rem] text-white shadow-[0_30px_60px_-30px_rgba(4,40,30,0.55)] ${className}`}
    >
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src={photo}
        alt=""
        className="absolute inset-0 -z-10 h-full w-full animate-kenburns object-cover"
        decoding="async"
      />
      <div aria-hidden className="absolute inset-0 -z-10 bg-gradient-to-r from-[#03231a]/90 via-[#03231a]/55 to-transparent" />
      <div aria-hidden className="absolute inset-x-0 bottom-0 -z-10 h-1/2 bg-gradient-to-t from-black/40 to-transparent" />

      <div className="relative flex min-h-[17rem] flex-wrap items-end justify-between gap-8 px-10 py-11 xl:px-12">
        <div className="max-w-2xl">
          {(eyebrow || Icon) && (
            <div className="d-rise mb-4 flex items-center gap-2.5" style={{ ["--d" as string]: 0 }}>
              {Icon && (
                <span className="grid h-10 w-10 shrink-0 place-items-center rounded-xl bg-white/15 ring-1 ring-white/25 backdrop-blur-md">
                  <Icon className="h-5 w-5" />
                </span>
              )}
              {eyebrow && (
                <span className="rounded-full bg-white/15 px-3 py-1 text-[11px] font-bold uppercase tracking-[0.16em] ring-1 ring-white/20 backdrop-blur-md">
                  {eyebrow}
                </span>
              )}
            </div>
          )}
          <h1
            className="d-rise text-[2.75rem] font-extrabold [&_.italic]:not-italic [&_.italic]:text-emerald-300 leading-[1.05] tracking-tight drop-shadow-sm xl:text-[3.25rem]"
            style={{ ["--d" as string]: 1 }}
          >
            {title}
          </h1>
          {subtitle && (
            <p
              className="d-rise mt-3 max-w-xl text-[1.05rem] font-medium leading-relaxed text-white/85"
              style={{ ["--d" as string]: 2 }}
            >
              {subtitle}
            </p>
          )}
          {stats && stats.length > 0 && (
            <div className="mt-7 flex flex-wrap gap-3">
              {stats.map((s, i) => (
                <div
                  key={s.label}
                  className="d-rise rounded-2xl bg-white/15 px-4 py-2.5 ring-1 ring-white/20 backdrop-blur-md"
                  style={{ ["--d" as string]: 3 + i }}
                >
                  <p className="text-xl font-extrabold leading-none">{s.value}</p>
                  <p className="mt-1 text-[11px] font-semibold uppercase tracking-wide text-white/75">{s.label}</p>
                </div>
              ))}
            </div>
          )}
        </div>
        {action && (
          <div className="d-rise shrink-0" style={{ ["--d" as string]: 3 }}>
            {action}
          </div>
        )}
      </div>
    </section>
  );
}
