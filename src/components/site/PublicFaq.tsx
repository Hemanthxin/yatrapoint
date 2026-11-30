import Image from "next/image";
import { Mail, Plus } from "lucide-react";
import { PageBanner } from "./SiteShell";
import { FadeUp } from "./motion";

export function PublicFaq({ items }: { items: { q: string; a: React.ReactNode }[] }) {
  return (
    <>
      <PageBanner
        crumb="FAQ"
        kicker="good questions"
        title={[<span key="l1">Everything you</span>, <span key="l2">wanted <em>to ask.</em></span>]}
        lead="Quick answers about planning trips, costs, data and your account. Can't find yours? Write to us — a real person replies."
        photo="/hero-slide-mountain-coast.jpg"
      />

      <section className="mx-auto grid max-w-[1320px] gap-12 px-6 py-24 lg:grid-cols-[360px_1fr] lg:px-10">
        <aside className="lg:sticky lg:top-28 lg:self-start">
          <FadeUp className="overflow-hidden rounded-[28px] bg-[var(--s-forest)] text-white">
            <div className="relative h-48">
              <Image src="/66242.jpg" alt="" fill sizes="360px" className="object-cover" />
              <div className="absolute inset-0 bg-gradient-to-t from-[var(--s-forest)] to-transparent" />
            </div>
            <div className="p-8 pt-2">
              <p className="script -rotate-2 text-[1.8rem] text-[var(--s-gold)]">still curious?</p>
              <p className="display mt-2 text-[1.7rem] leading-tight">We&rsquo;re happy to help with anything else.</p>
              <a href="mailto:saafera@rexovitechnologies.com" className="s-btn s-btn-terra mt-6 px-5 py-3 text-sm">
                <Mail className="h-4 w-4" /> saafera@rexovitechnologies.com
              </a>
            </div>
          </FadeUp>
        </aside>

        <div>
          {items.map((item, i) => (
            <FadeUp key={item.q} delay={Math.min(i, 5) * 0.05} y={20}>
              <details className="s-faq group border-b border-[var(--s-line)]" open={i === 0}>
                <summary className="flex items-start gap-6 py-7">
                  <span className="display w-10 shrink-0 pt-1 text-lg text-[var(--s-terra)]">{String(i + 1).padStart(2, "0")}</span>
                  <span className="display flex-1 text-[1.4rem] leading-snug text-[var(--s-ink)] transition-colors group-hover:text-[var(--s-green)]">
                    {item.q}
                  </span>
                  <span className="s-faq-plus grid h-10 w-10 shrink-0 place-items-center rounded-full border border-[var(--s-line)] bg-[var(--s-paper)] text-[var(--s-ink)]">
                    <Plus className="h-4 w-4" />
                  </span>
                </summary>
                <div className="s-faq-body">
                  <div className="overflow-hidden">
                    <p className="max-w-2xl pb-8 pl-16 text-[1.05rem] leading-relaxed text-[var(--s-soft)]">{item.a}</p>
                  </div>
                </div>
              </details>
            </FadeUp>
          ))}
        </div>
      </section>
    </>
  );
}
