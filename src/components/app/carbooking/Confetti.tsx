"use client";

import { useEffect, useRef } from "react";

const COLORS = ["#d4612a", "#e9b44c", "#f08a4b", "#1f6b45", "#3b82f6", "#ec4899", "#8b5cf6", "#facc15"];

/** A party-popper burst from both bottom corners, then a gentle fall. No library. */
export function Confetti({ duration = 3800 }: { duration?: number }) {
  const ref = useRef<HTMLCanvasElement>(null);

  useEffect(() => {
    const canvas = ref.current;
    if (!canvas) return;
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const ctx = canvas.getContext("2d");
    if (!ctx) return;
    const dpr = Math.min(2, window.devicePixelRatio || 1);
    const resize = () => {
      canvas.width = window.innerWidth * dpr;
      canvas.height = window.innerHeight * dpr;
    };
    resize();
    window.addEventListener("resize", resize);

    const W = () => canvas.width;
    const H = () => canvas.height;
    type P = { x: number; y: number; vx: number; vy: number; r: number; rot: number; vr: number; w: number; h: number; c: string; shape: number };
    const parts: P[] = [];
    const burst = (fromLeft: boolean, n: number) => {
      for (let i = 0; i < n; i++) {
        const angle = (fromLeft ? -60 : -120) + (Math.random() - 0.5) * 50;
        const speed = (14 + Math.random() * 14) * dpr;
        const a = (angle * Math.PI) / 180;
        parts.push({
          x: fromLeft ? 0 : W(),
          y: H() * 0.95,
          vx: Math.cos(a) * speed,
          vy: Math.sin(a) * speed,
          r: 0,
          rot: Math.random() * Math.PI,
          vr: (Math.random() - 0.5) * 0.3,
          w: (6 + Math.random() * 6) * dpr,
          h: (8 + Math.random() * 10) * dpr,
          c: COLORS[(Math.random() * COLORS.length) | 0],
          shape: Math.random() < 0.3 ? 1 : 0,
        });
      }
    };
    burst(true, 110);
    burst(false, 110);
    const second = window.setTimeout(() => {
      burst(true, 60);
      burst(false, 60);
    }, 450);

    const start = performance.now();
    let raf = 0;
    const tick = (now: number) => {
      ctx.clearRect(0, 0, W(), H());
      const fade = Math.max(0, Math.min(1, (duration - (now - start)) / 800));
      for (const p of parts) {
        p.vy += 0.42 * dpr;
        p.vx *= 0.985;
        p.vy *= 0.985;
        p.x += p.vx;
        p.y += p.vy;
        p.rot += p.vr;
        ctx.save();
        ctx.globalAlpha = fade;
        ctx.translate(p.x, p.y);
        ctx.rotate(p.rot);
        ctx.fillStyle = p.c;
        if (p.shape) {
          ctx.beginPath();
          ctx.arc(0, 0, p.w / 2, 0, Math.PI * 2);
          ctx.fill();
        } else {
          ctx.fillRect(-p.w / 2, -p.h / 2, p.w, p.h * Math.abs(Math.cos(p.rot * 2)) + 2);
        }
        ctx.restore();
      }
      if (now - start < duration) raf = requestAnimationFrame(tick);
      else ctx.clearRect(0, 0, W(), H());
    };
    raf = requestAnimationFrame(tick);
    return () => {
      cancelAnimationFrame(raf);
      window.clearTimeout(second);
      window.removeEventListener("resize", resize);
    };
  }, [duration]);

  return <canvas ref={ref} aria-hidden className="pointer-events-none fixed inset-0 z-[2100] h-full w-full" />;
}
