import "./site.css";
import Link from "next/link";
import Image from "next/image";
import { ChevronRight } from "lucide-react";
import { SiteHeader } from "./SiteHeader";
import { SiteFooter } from "./SiteFooter";
import { FadeUp, MaskLines } from "./motion";

/** Public (signed-out) page frame: info strip + header, content, rich footer. */
export function SiteShell({ children }: { children: React.ReactNode }) {
  return (
    <div className="site min-h-screen overflow-x-clip">
      <SiteHeader />
      <main>{children}</main>
      <SiteFooter />
    </div>
  );
}

/** Inner-page banner: breadcrumb, hand-written kicker, serif title, arch photo. */
export function PageBanner({
  kicker,
  title,
  lead,
  crumb,
  photo = "/66245.jpg",
}: {
  kicker: string;
  title: React.ReactNode[];
  lead: string;
  crumb: string;
  photo?: string;
}) {
  return (
    <section className="topo-dark relative overflow-hidden border-b border-[var(--s-line)]">
      <div className="mx-auto grid max-w-[1320px] items-end gap-10 px-6 pb-16 pt-10 lg:grid-cols-[1.3fr_1fr] lg:px-10 lg:pb-0 lg:pt-16">
        <div className="lg:pb-20">
          <FadeUp onMount y={14}>
            <nav aria-label="Breadcrumb" className="flex items-center gap-1.5 text-sm text-[var(--s-muted)]">
              <Link href="/" className="s-link hover:text-[var(--s-ink)]">Home</Link>
              <ChevronRight className="h-3.5 w-3.5" />
              <span className="text-[var(--s-ink)]">{crumb}</span>
            </nav>
            <p className="script mt-8 -rotate-2 text-[2rem]">{kicker}</p>
          </FadeUp>
          <MaskLines onMount as="h1" delay={0.1} lines={title} className="display mt-2 text-[clamp(2.8rem,6vw,5.2rem)] leading-[0.98] text-[var(--s-ink)]" />
          <FadeUp onMount delay={0.35} y={16}>
            <p className="mt-6 max-w-xl text-lg leading-relaxed text-[var(--s-soft)]">{lead}</p>
          </FadeUp>
        </div>
        <FadeUp onMount delay={0.2} className="relative hidden h-[420px] lg:block">
          <div className="absolute bottom-0 right-0 h-full w-[78%] overflow-hidden rounded-t-[999px] ring-[10px] ring-[var(--s-paper)]">
            <Image src={photo} alt="" fill priority sizes="40vw" className="object-cover" />
          </div>
          <div className="absolute bottom-10 left-0 grid h-32 w-32 place-items-center rounded-full bg-[var(--s-terra)] text-center text-white shadow-xl">
            <span className="script text-[1.7rem] leading-[0.9] text-white">
              explore
              <br />
              india
            </span>
          </div>
        </FadeUp>
      </div>
    </section>
  );
}
