"use client";

import {
  createContext,
  useContext,
  useEffect,
  useRef,
  useState,
  type ReactNode,
  type PointerEvent as RPointerEvent,
} from "react";
import {
  animate,
  motion,
  useAnimationFrame,
  useInView,
  useMotionValue,
  useScroll,
  useSpring,
  useTransform,
  useVelocity,
  wrap,
} from "framer-motion";

const EASE = [0.22, 1, 0.36, 1] as const;

/** Headline lines that slide up out of a mask, one after another. */
export function MaskLines({
  lines,
  className = "",
  delay = 0,
  as: Tag = "h2",
  onMount = false,
}: {
  lines: ReactNode[];
  className?: string;
  delay?: number;
  as?: "h1" | "h2" | "h3" | "p";
  /** Animate on mount instead of when scrolled into view (for heroes). */
  onMount?: boolean;
}) {
  const ref = useRef<HTMLElement>(null);
  const inView = useInView(ref, { once: true, amount: 0.4 });
  const show = onMount || inView;
  const T = Tag as "h2";
  return (
    <T ref={ref as React.RefObject<HTMLHeadingElement>} className={className}>
      {lines.map((line, i) => (
        <span key={i} className="block overflow-hidden pb-[0.08em]">
          <motion.span
            className="block"
            initial={{ y: "110%" }}
            animate={show ? { y: "0%" } : undefined}
            transition={{ duration: 1.05, delay: delay + i * 0.09, ease: EASE }}
          >
            {line}
          </motion.span>
        </span>
      ))}
    </T>
  );
}

/** Simple rise-in on scroll. */
export function FadeUp({
  children,
  className = "",
  delay = 0,
  y = 34,
  onMount = false,
}: {
  children: ReactNode;
  className?: string;
  delay?: number;
  y?: number;
  onMount?: boolean;
}) {
  const vp = { once: true, amount: 0.2 } as const;
  return (
    <motion.div
      className={className}
      initial={{ opacity: 0, y }}
      {...(onMount ? { animate: { opacity: 1, y: 0 } } : { whileInView: { opacity: 1, y: 0 }, viewport: vp })}
      transition={{ duration: 0.95, delay, ease: EASE }}
    >
      {children}
    </motion.div>
  );
}

/** Photo that unveils with a clip-path wipe from the bottom, then settles from a slight zoom. */
// The in-view trigger sits on the UNCLIPPED outer box: Chrome's
// IntersectionObserver honours an element's own clip-path, so a fully clipped
// element would never count as visible and never reveal.
export function ClipReveal({ children, className = "", delay = 0 }: { children: ReactNode; className?: string; delay?: number }) {
  return (
    <motion.div className={className} initial="hidden" whileInView="show" viewport={{ once: true, amount: 0.2 }}>
      <motion.div
        className="relative h-full w-full overflow-hidden rounded-[inherit]"
        variants={{ hidden: { clipPath: "inset(100% 0% 0% 0%)" }, show: { clipPath: "inset(0% 0% 0% 0%)" } }}
        transition={{ duration: 1.2, delay, ease: EASE }}
      >
        <motion.div
          className="relative h-full w-full"
          variants={{ hidden: { scale: 1.18 }, show: { scale: 1 } }}
          transition={{ duration: 1.6, delay, ease: EASE }}
        >
          {children}
        </motion.div>
      </motion.div>
    </motion.div>
  );
}

/** Moves its child vertically as the page scrolls past (speed: px of travel). */
export function Parallax({ children, className = "", speed = 60 }: { children: ReactNode; className?: string; speed?: number }) {
  const ref = useRef<HTMLDivElement>(null);
  const { scrollYProgress } = useScroll({ target: ref, offset: ["start end", "end start"] });
  const y = useTransform(scrollYProgress, [0, 1], [speed, -speed]);
  return (
    <motion.div ref={ref} style={{ y }} className={className}>
      {children}
    </motion.div>
  );
}

/** Gently follows the pointer while hovered, springs back on leave. */
export function Magnetic({ children, strength = 0.28, className = "" }: { children: ReactNode; strength?: number; className?: string }) {
  const x = useSpring(0, { stiffness: 220, damping: 16, mass: 0.4 });
  const y = useSpring(0, { stiffness: 220, damping: 16, mass: 0.4 });
  const onMove = (e: RPointerEvent<HTMLDivElement>) => {
    const r = e.currentTarget.getBoundingClientRect();
    x.set((e.clientX - (r.left + r.width / 2)) * strength);
    y.set((e.clientY - (r.top + r.height / 2)) * strength);
  };
  return (
    <motion.div
      className={`inline-block ${className}`}
      style={{ x, y }}
      onPointerMove={onMove}
      onPointerLeave={() => {
        x.set(0);
        y.set(0);
      }}
    >
      {children}
    </motion.div>
  );
}

/** Number that counts up the first time it scrolls into view. */
export function CountOnView({ value, suffix = "", className = "" }: { value: number; suffix?: string; className?: string }) {
  const ref = useRef<HTMLSpanElement>(null);
  const inView = useInView(ref, { once: true, amount: 0.6 });
  const [n, setN] = useState(0);
  useEffect(() => {
    if (!inView) return;
    const c = animate(0, value, { duration: 1.8, ease: EASE, onUpdate: (v) => setN(v) });
    return () => c.stop();
  }, [inView, value]);
  return (
    <span ref={ref} className={className}>
      {Math.round(n).toLocaleString("en-IN")}
      {suffix}
    </span>
  );
}

/**
 * An endless row that drifts left and speeds up (and reverses briefly) with
 * scroll velocity — scroll fast and the words rush past.
 */
export function VelocityMarquee({ children, baseVelocity = -2.2, className = "" }: { children: ReactNode; baseVelocity?: number; className?: string }) {
  const baseX = useMotionValue(0);
  const { scrollY } = useScroll();
  const velocity = useVelocity(scrollY);
  const smooth = useSpring(velocity, { damping: 50, stiffness: 400 });
  const factor = useTransform(smooth, [0, 1000], [0, 5], { clamp: false });
  const x = useTransform(baseX, (v) => `${wrap(-50, 0, v)}%`);
  const dir = useRef(1);

  useAnimationFrame((_, delta) => {
    let move = dir.current * baseVelocity * (delta / 1000);
    const f = factor.get();
    if (f < 0) dir.current = -1;
    else if (f > 0) dir.current = 1;
    move += dir.current * move * f;
    baseX.set(baseX.get() + move);
  });

  return (
    <div className={`overflow-hidden whitespace-nowrap ${className}`}>
      <motion.div className="s-marquee" style={{ x }}>
        {children}
        {children}
      </motion.div>
    </div>
  );
}

/* ── Cursor label: a round "Explore" badge that trails the pointer over [data-cursor] areas ── */

const CursorCtx = createContext<(label: string | null) => void>(() => {});

export function CursorLabelProvider({ children }: { children: ReactNode }) {
  const [label, setLabel] = useState<string | null>(null);
  const x = useSpring(0, { stiffness: 500, damping: 40, mass: 0.5 });
  const y = useSpring(0, { stiffness: 500, damping: 40, mass: 0.5 });

  useEffect(() => {
    const fine = window.matchMedia("(pointer: fine)").matches;
    if (!fine) return;
    const move = (e: PointerEvent) => {
      x.set(e.clientX);
      y.set(e.clientY);
    };
    window.addEventListener("pointermove", move, { passive: true });
    return () => window.removeEventListener("pointermove", move);
  }, [x, y]);

  return (
    <CursorCtx.Provider value={setLabel}>
      {children}
      <motion.div
        className="cursor-label"
        style={{ x, y, position: "fixed", left: 0, top: 0, zIndex: 80, pointerEvents: "none" }}
        aria-hidden
      >
        <motion.div
          className="-ml-12 -mt-12 grid h-24 w-24 place-items-center rounded-full bg-[var(--s-terra)] text-[13px] font-semibold text-white shadow-xl"
          initial={false}
          animate={label ? { scale: 1, opacity: 1 } : { scale: 0.2, opacity: 0 }}
          transition={{ type: "spring", stiffness: 380, damping: 26 }}
        >
          {label}
        </motion.div>
      </motion.div>
    </CursorCtx.Provider>
  );
}

/** Wrap an area so the cursor label shows while the pointer is over it. */
export function CursorArea({ label, children, className = "" }: { label: string; children: ReactNode; className?: string }) {
  const set = useContext(CursorCtx);
  return (
    <div className={className} onPointerEnter={() => set(label)} onPointerLeave={() => set(null)}>
      {children}
    </div>
  );
}
