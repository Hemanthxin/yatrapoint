import Link from "next/link";
import Image from "next/image";
import { ArrowUpRight, Mail } from "lucide-react";

const COLS: { title: string; links: { label: string; href: string }[] }[] = [
  {
    title: "Explore",
    links: [
      { label: "Destinations", href: "/#destinations" },
      { label: "Trip types", href: "/#trips" },
      { label: "How it works", href: "/#how" },
      { label: "Festivals", href: "/#festivals" },
    ],
  },
  {
    title: "Saafera",
    links: [
      { label: "About us", href: "/about" },
      { label: "FAQ", href: "/faq" },
      { label: "Sign in", href: "/?signin=1" },
    ],
  },
  {
    title: "Legal",
    links: [
      { label: "Privacy policy", href: "/privacy" },
      { label: "Terms of service", href: "/terms" },
    ],
  },
];

export function SiteFooter() {
  return (
    <footer className="topo relative overflow-hidden bg-[var(--s-forest)] text-[#cfdbd3]">
      <div className="mx-auto max-w-[1320px] px-6 pb-10 pt-20 lg:px-10">
        <div className="grid gap-12 lg:grid-cols-[1.4fr_1fr_1fr_1fr]">
          <div>
            <Link href="/" className="flex items-center gap-3">
              <Image src="/saafera-logo.jpg" alt="" width={48} height={48} className="h-12 w-12 rounded-full object-cover" />
              <span className="display text-3xl text-white">Saafera</span>
            </Link>
            <p className="mt-5 max-w-sm leading-relaxed text-[#a9bbb0]">
              Plan India trips that fit your budget — real entry fees, fuel and food costs, drive times and the festivals worth timing a trip around.
            </p>
            <a href="mailto:saafera@rexovitechnologies.com" className="group mt-6 inline-flex items-center gap-2 text-white">
              <Mail className="h-4 w-4 text-[var(--s-gold)]" />
              <span className="s-link">saafera@rexovitechnologies.com</span>
            </a>
          </div>
          {COLS.map((c) => (
            <div key={c.title}>
              <p className="script text-2xl text-[var(--s-gold)]">{c.title}</p>
              <ul className="mt-4 space-y-3">
                {c.links.map((l) => (
                  <li key={l.href}>
                    <Link href={l.href} className="group inline-flex items-center gap-1 text-[15px] transition-colors hover:text-white">
                      <span className="s-link">{l.label}</span>
                      <ArrowUpRight className="h-3.5 w-3.5 -translate-x-1 opacity-0 transition duration-300 group-hover:translate-x-0 group-hover:opacity-100" />
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </div>

        {/* Oversized wordmark, cropped by the footer edge */}
        <p aria-hidden className="display outline-text-light pointer-events-none mt-16 select-none text-center text-[clamp(5rem,17vw,15rem)] leading-[0.8]">
          Saafera
        </p>

        <div className="mt-8 flex flex-col items-center justify-between gap-3 border-t border-white/10 pt-6 text-sm text-[#8fa398] md:flex-row">
          <p>© {new Date().getFullYear()} Saafera — a product of Rexovi Technologies (OPC) Private Limited.</p>
          <p>Prices and timings are indicative — always reconfirm before you travel.</p>
        </div>
      </div>
    </footer>
  );
}
