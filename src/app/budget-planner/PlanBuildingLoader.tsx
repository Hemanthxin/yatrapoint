"use client";

import { useEffect, useMemo, useState } from "react";
import { AnimatePresence, motion } from "framer-motion";
import { MapPin, Navigation } from "lucide-react";
import { formatINR } from "@/lib/format";

/**
 * Desktop loader shown while a trip plan is being built (finding places,
 * routing, costing takes a few seconds). A route line draws itself with a pin
 * travelling along it, while status lines roll over. The bar eases toward
 * ~92% and only the arrival of the plan replaces this component.
 */
export function PlanBuildingLoader({ budget, people, stops }: { budget: number; people: number; stops: number }) {
  const lines = useMemo(
    () => [
      "Finding places that match your style…",
      `Fitting everything into ${formatINR(budget)}…`,
      `Picking the best ${stops} stops for ${people} traveller${people === 1 ? "" : "s"}…`,
      "Optimising the route and drive times…",
      "Estimating fuel, food and entry costs…",
      "Almost ready…",
    ],
    [budget, people, stops],
  );
  const [phase, setPhase] = useState(0);
  const [pct, setPct] = useState(4);

  useEffect(() => {
    const a = window.setInterval(() => setPhase((p) => Math.min(lines.length - 1, p + 1)), 1800);
    const t0 = performance.now();
    const b = window.setInterval(() => {
      const t = (performance.now() - t0) / 1000;
      setPct(Math.min(92, 4 + 88 * (1 - Math.exp(-t / 6))));
    }, 120);
    return () => {
      window.clearInterval(a);
      window.clearInterval(b);
    };
  }, [lines.length]);

  const ROUTE = "M20 70 C 90 10, 150 110, 220 60 S 340 20, 400 60 S 500 100, 560 40";

  return (
    <section className="card overflow-hidden p-8" role="status" aria-live="polite">
      <div className="relative mx-auto h-[120px] w-[580px] max-w-full">
        <svg viewBox="0 0 580 120" className="absolute inset-0 h-full w-full" aria-hidden>
          <path d={ROUTE} fill="none" stroke="rgb(var(--br-100))" strokeWidth="6" strokeLinecap="round" />
          <motion.path
            d={ROUTE}
            fill="none"
            stroke="rgb(var(--br-500))"
            strokeWidth="6"
            strokeLinecap="round"
            strokeDasharray="1 14"
            initial={{ pathLength: 0 }}
            animate={{ pathLength: 1 }}
            transition={{ duration: 2.4, ease: "easeInOut", repeat: Infinity, repeatType: "loop", repeatDelay: 0.4 }}
          />
          {[20, 220, 400, 560].map((x, i) => (
            <circle key={x} cx={x} cy={[70, 60, 60, 40][i]} r="7" fill="white" stroke="rgb(var(--br-500))" strokeWidth="3" />
          ))}
        </svg>
        {/* Pin travelling along the same curve */}
        <span
          className="absolute left-0 top-0 grid h-9 w-9 -translate-y-1/2 place-items-center rounded-full bg-emerald-600 text-white shadow-lg shadow-emerald-600/40"
          style={{ offsetPath: `path("${ROUTE}")`, animation: "plan-pin 2.8s ease-in-out infinite", offsetRotate: "0deg" } as React.CSSProperties}
        >
          <Navigation className="h-4 w-4" />
        </span>
      </div>

      <div className="mt-6 text-center">
        <div className="relative mx-auto h-7 overflow-hidden">
          <AnimatePresence mode="popLayout" initial={false}>
            <motion.p
              key={phase}
              className="text-lg font-bold tracking-tight text-slate-900"
              initial={{ y: 24, opacity: 0 }}
              animate={{ y: 0, opacity: 1 }}
              exit={{ y: -24, opacity: 0 }}
              transition={{ duration: 0.5, ease: [0.22, 1, 0.36, 1] }}
            >
              {lines[phase]}
            </motion.p>
          </AnimatePresence>
        </div>
        <div className="mx-auto mt-5 h-2 max-w-md overflow-hidden rounded-full bg-slate-100">
          <div
            className="h-full rounded-full bg-gradient-to-r from-emerald-500 to-emerald-600 transition-[width] duration-300 ease-out"
            style={{ width: `${pct}%` }}
          />
        </div>
        <p className="mt-3 inline-flex items-center gap-1.5 text-xs font-medium text-slate-500">
          <MapPin className="h-3.5 w-3.5" /> Building your personalised itinerary
        </p>
      </div>
      <style>{`
        @keyframes plan-pin { 0% { offset-distance: 0%; } 100% { offset-distance: 100%; } }
        @media (prefers-reduced-motion: reduce) { [style*="plan-pin"] { animation: none !important; } }
      `}</style>
    </section>
  );
}
