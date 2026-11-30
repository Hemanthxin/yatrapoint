"use client";

import { useEffect, useState, type MouseEvent } from "react";
import Link from "next/link";
import Image from "next/image";
import { usePathname } from "next/navigation";
import { motion, useMotionValueEvent, useScroll } from "framer-motion";
import { ArrowUpRight, Mail, Menu, X } from "lucide-react";
import { scrollToId } from "./SmoothScroll";

const NAV: { label: string; href: string }[] = [
  { label: "Home", href: "/" },
  { label: "Destinations", href: "/#destinations" },
  { label: "Trip types", href: "/#trips" },
  { label: "How it works", href: "/#how" },
  { label: "Festivals", href: "/#festivals" },
  { label: "About", href: "/about" },
  { label: "FAQ", href: "/faq" },
];

export function SiteHeader({ onSignIn }: { onSignIn?: () => void }) {
  const path = usePathname();
  const [hidden, setHidden] = useState(false);
  const [solid, setSolid] = useState(false);
  const [open, setOpen] = useState(false);
  const { scrollY } = useScroll();

  // Hide while scrolling down, reveal on the way up.
  useMotionValueEvent(scrollY, "change", (y) => {
    const prev = scrollY.getPrevious() ?? 0;
    setSolid(y > 60);
    setHidden(y > 240 && y > prev && !open);
  });

  useEffect(() => setOpen(false), [path]);

  const onNav = (e: MouseEvent<HTMLAnchorElement>, href: string) => {
    if (href.startsWith("/#") && path === "/") {
      e.preventDefault();
      setOpen(false);
      scrollToId(href.slice(2));
    }
  };

  const signIn = onSignIn ? (
    <button onClick={onSignIn} className="s-btn s-btn-terra px-5 py-2.5 text-sm">
      Sign in <span className="s-btn-ico !h-6 !w-6"><ArrowUpRight className="h-3.5 w-3.5" /></span>
    </button>
  ) : (
    <Link href="/?signin=1" className="s-btn s-btn-terra px-5 py-2.5 text-sm">
      Sign in <span className="s-btn-ico !h-6 !w-6"><ArrowUpRight className="h-3.5 w-3.5" /></span>
    </Link>
  );

  return (
    <>
      {/* Info strip */}
      <div className="hidden bg-[var(--s-forest)] text-[13px] text-[#d9e3dc] md:block">
        <div className="mx-auto flex max-w-[1320px] items-center justify-between px-6 py-2 lg:px-10">
          <p>
            <span className="script mr-2 text-[17px] text-[var(--s-gold)]">Namaste!</span>
            A free trip planner for India — real costs, real places, no booking fees.
          </p>
          <a href="mailto:saafera@rexovitechnologies.com" className="s-link inline-flex items-center gap-1.5 hover:text-white">
            <Mail className="h-3.5 w-3.5" /> saafera@rexovitechnologies.com
          </a>
        </div>
      </div>

      <motion.header
        className={`sticky top-0 z-50 transition-[background-color,box-shadow,backdrop-filter] duration-500 ${
          solid ? "bg-[rgba(247,242,232,0.9)] shadow-[0_1px_0_var(--s-line)] backdrop-blur-md" : "bg-transparent"
        }`}
        animate={{ y: hidden ? "-110%" : "0%" }}
        transition={{ duration: 0.45, ease: [0.22, 1, 0.36, 1] }}
      >
        <div className="mx-auto flex max-w-[1320px] items-center gap-10 px-6 py-4 lg:px-10">
          <Link href="/" className="flex shrink-0 items-center gap-2.5" aria-label="Saafera home">
            <Image src="/saafera-logo.jpg" alt="" width={44} height={44} className="h-11 w-11 rounded-full object-cover ring-2 ring-[var(--s-paper)]" priority />
            <span className="display text-[1.6rem] leading-none text-[var(--s-forest)]">Saafera</span>
          </Link>

          <nav className="hidden flex-1 items-center justify-center gap-7 text-[15px] font-medium text-[var(--s-soft)] lg:flex">
            {NAV.map((n) => {
              const active = n.href === path;
              return (
                <Link
                  key={n.href}
                  href={n.href}
                  onClick={(e) => onNav(e, n.href)}
                  aria-current={active ? "page" : undefined}
                  className={`s-link transition-colors hover:text-[var(--s-ink)] ${active ? "text-[var(--s-ink)]" : ""}`}
                >
                  {n.label}
                </Link>
              );
            })}
          </nav>

          <div className="ml-auto hidden lg:block">{signIn}</div>

          <button
            onClick={() => setOpen((v) => !v)}
            aria-label={open ? "Close menu" : "Open menu"}
            aria-expanded={open}
            className="ml-auto grid h-11 w-11 place-items-center rounded-full bg-[var(--s-forest)] text-white lg:hidden"
          >
            {open ? <X className="h-5 w-5" /> : <Menu className="h-5 w-5" />}
          </button>
        </div>

        {/* Mobile menu */}
        <motion.div
          initial={false}
          animate={open ? { height: "auto", opacity: 1 } : { height: 0, opacity: 0 }}
          transition={{ duration: 0.4, ease: [0.22, 1, 0.36, 1] }}
          className="overflow-hidden bg-[var(--s-cream)] lg:hidden"
        >
          <nav className="flex flex-col gap-1 px-6 pb-6 pt-2">
            {NAV.map((n) => (
              <Link key={n.href} href={n.href} onClick={(e) => onNav(e, n.href)} className="display border-b border-[var(--s-line)] py-3 text-2xl text-[var(--s-ink)]">
                {n.label}
              </Link>
            ))}
            <div className="pt-4">{signIn}</div>
          </nav>
        </motion.div>
      </motion.header>
    </>
  );
}
