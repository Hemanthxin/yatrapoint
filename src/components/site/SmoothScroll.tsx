"use client";

import { useEffect } from "react";
import { usePathname } from "next/navigation";
import type Lenis from "lenis";

declare global {
  interface Window {
    /** The shared Lenis instance (null where smooth scroll is off). */
    __lenis?: Lenis | null;
  }
}

// Screens that own their scrolling (snap feeds, live maps) — Lenis would fight them.
const NO_SMOOTH = [/^\/community\/reels/, /^\/multi-stop\/live/, /\/live$/];

/**
 * Lenis smooth scrolling on desktop (fine pointer, no reduced-motion). Phones
 * keep native momentum scrolling. Mounted once in the root layout.
 */
export function SmoothScroll() {
  const pathname = usePathname();

  useEffect(() => {
    const desktop = window.matchMedia("(min-width: 1024px) and (pointer: fine)");
    const calm = window.matchMedia("(prefers-reduced-motion: reduce)");
    if (!desktop.matches || calm.matches || NO_SMOOTH.some((re) => re.test(pathname))) {
      window.__lenis = null;
      return;
    }

    let lenis: Lenis | null = null;
    let raf = 0;
    let cancelled = false;

    import("lenis").then(({ default: LenisCtor }) => {
      if (cancelled) return;
      lenis = new LenisCtor({
        lerp: 0.09,
        wheelMultiplier: 1,
        allowNestedScroll: true,
        anchors: true,
        prevent: (node) =>
          !!node.closest?.(".leaflet-container, [data-lenis-prevent], [role='dialog'], textarea, select"),
      });
      window.__lenis = lenis;
      const loop = (t: number) => {
        lenis?.raf(t);
        raf = requestAnimationFrame(loop);
      };
      raf = requestAnimationFrame(loop);
    });

    return () => {
      cancelled = true;
      cancelAnimationFrame(raf);
      lenis?.destroy();
      window.__lenis = null;
    };
  }, [pathname]);

  return null;
}

/** Smooth-scroll to an element id (Lenis when active, native otherwise). */
export function scrollToId(id: string, offset = -80) {
  const el = document.getElementById(id);
  if (!el) return false;
  if (window.__lenis) window.__lenis.scrollTo(el, { offset, duration: 1.4 });
  else window.scrollTo({ top: el.getBoundingClientRect().top + window.scrollY + offset, behavior: "smooth" });
  return true;
}
