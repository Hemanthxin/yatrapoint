import type { ReactNode } from "react";
import type { LucideIcon } from "lucide-react";
import Image from "next/image";
import { FadeUp } from "@/components/site/motion";

interface PageHeroProps {
  /** Small kicker above the headline, e.g. "Explore India" (shown hand-written). */
  eyebrow?: string;
  /** Main headline — pass a fragment for a two-tone title (wrap the accent in <em> or .italic). */
  title: ReactNode;
  subtitle?: string;
  icon?: LucideIcon;
  /** Quick stats under the subtitle, e.g. {label:"Places", value:"1,300+"}. */
  stats?: { label: string; value: string }[];
  /** Legacy Tailwind gradient prop — kept so existing call sites compile. */
  gradient?: string;
  /** Optional photo for the arch frame on the right. */
  backgroundImage?: string;
  /** Optional CTA / controls slot. */
  action?: ReactNode;
  className?: string;
}

// The illustrated 3D-render backgrounds some pages pass in don't fit the
// photographic travel look, so they're swapped for real travel photography.
const PHOTO_SWAP: Record<string, string> = {
  "/pagehero-bg.jpg": "/hero-slide-lake-temple.jpg",
  "/community-hero-bg.jpg": "/hero-slide-mountain-coast.jpg",
  "/festivals-hero-bg.jpg": "/66242.jpg",
  "/trip-planner-bg.jpg": "/hero-slide-lake-temple.jpg",
};
const DEFAULT_PHOTO = "/66245.jpg";

// Page banner, same language as the public site: cream paper with map contours,
// a hand-written kicker, a serif title and an arch-framed photo. Phones get the
// words only; the photo needs the width.
export function PageHero({ eyebrow, title, subtitle, icon: Icon, stats, backgroundImage, action, className = "" }: PageHeroProps) {
  const photo = backgroundImage ? PHOTO_SWAP[backgroundImage] ?? backgroundImage : DEFAULT_PHOTO;

  return (
    <section
      className={`topo-dark relative mb-6 overflow-hidden rounded-[26px] lg:mb-10 lg:rounded-[34px] border border-[var(--s-line)] bg-[var(--s-paper)] ${className}`}
    >
      <div className="grid items-end gap-8 px-5 lg:min-h-[300px] lg:grid-cols-[minmax(0,1.4fr)_minmax(0,1fr)] lg:pl-12 lg:pr-0">
        <div className="py-7 lg:py-12">
          <FadeUp onMount y={10}>
            <div className="flex items-center gap-3">
              {Icon && (
                <span className="grid h-10 w-10 place-items-center rounded-full bg-[var(--s-forest)] text-white">
                  <Icon className="h-[18px] w-[18px]" />
                </span>
              )}
              {eyebrow && <span className="script -rotate-2 text-[1.5rem] lowercase lg:text-[1.8rem]">{eyebrow}</span>}
            </div>
          </FadeUp>
          <FadeUp onMount delay={0.08} y={18}>
            <h1 className="display mt-3 text-[2.1rem] lg:text-[clamp(2.6rem,4vw,3.8rem)] leading-[1] text-[var(--s-ink)] [&_.italic]:font-medium [&_.italic]:italic [&_.italic]:text-[var(--s-terra)] [&_em]:text-[var(--s-terra)]">
              {title}
            </h1>
          </FadeUp>
          {subtitle && (
            <FadeUp onMount delay={0.16} y={14}>
              <p className="mt-3 max-w-xl text-[0.95rem] leading-relaxed text-[var(--s-soft)] lg:mt-4 lg:text-[1.05rem]">{subtitle}</p>
            </FadeUp>
          )}
          {(stats?.length || action) && (
            <FadeUp onMount delay={0.24} y={12}>
              <div className="mt-7 flex flex-wrap items-center gap-8">
                {stats?.map((s) => (
                  <div key={s.label}>
                    <p className="display text-[2rem] leading-none text-[var(--s-forest)]">{s.value}</p>
                    <p className="mt-1 text-[13px] text-[var(--s-muted)]">{s.label}</p>
                  </div>
                ))}
                {action && <div className="shrink-0">{action}</div>}
              </div>
            </FadeUp>
          )}
        </div>

        {/* Arch-framed photo, anchored to the banner's bottom-right */}
        <FadeUp onMount delay={0.1} y={30} className="relative hidden h-[300px] self-end lg:block">
          <div className="absolute bottom-0 right-10 h-[92%] w-[70%] overflow-hidden rounded-t-[999px] ring-[8px] ring-[var(--s-cream)]">
            {photo.startsWith("data:") ? (
              // eslint-disable-next-line @next/next/no-img-element
              <img src={photo} alt="" className="absolute inset-0 h-full w-full object-cover" />
            ) : (
              <Image src={photo} alt="" fill sizes="28vw" className="object-cover" />
            )}
          </div>
          <span className="script absolute bottom-10 left-0 grid h-24 w-24 -rotate-6 place-items-center rounded-full bg-[var(--s-terra)] text-center text-[1.35rem] leading-[0.9] text-white shadow-lg">
            let&rsquo;s
            <br />
            go!
          </span>
        </FadeUp>
      </div>
    </section>
  );
}
