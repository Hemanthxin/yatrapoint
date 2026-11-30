"use client";

import { useEffect, type ReactNode } from "react";
import Image from "next/image";
import { AnimatePresence, motion } from "framer-motion";
import { X } from "lucide-react";

/**
 * Right-hand sheet holding the sign-in card (mounted only while open, so the
 * Google sign-in script loads only when someone actually wants to sign in).
 * Lenis is paused while open; Esc and the backdrop close it.
 */
export function SignInDrawer({ open, onClose, note, children }: { open: boolean; onClose: () => void; note?: string | null; children: ReactNode }) {
  useEffect(() => {
    if (!open) return;
    window.__lenis?.stop();
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && onClose();
    window.addEventListener("keydown", onKey);
    return () => {
      window.__lenis?.start();
      window.removeEventListener("keydown", onKey);
    };
  }, [open, onClose]);

  return (
    <AnimatePresence>
      {open && (
        <motion.div className="fixed inset-0 z-[90]" initial={{ opacity: 1 }} exit={{ opacity: 1 }}>
          <motion.button
            aria-label="Close sign in"
            onClick={onClose}
            className="absolute inset-0 bg-[#0b1f17]/55 backdrop-blur-[3px]"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            transition={{ duration: 0.4 }}
          />
          <motion.aside
            role="dialog"
            aria-modal="true"
            aria-label="Sign in to Saafera"
            data-lenis-prevent
            className="absolute inset-y-0 right-0 flex w-full max-w-[520px] flex-col overflow-y-auto bg-[var(--s-cream)]"
            initial={{ x: "100%" }}
            animate={{ x: 0 }}
            exit={{ x: "100%" }}
            transition={{ duration: 0.7, ease: [0.22, 1, 0.36, 1] }}
          >
            <div className="relative h-44 shrink-0 overflow-hidden">
              <Image src="/hero-slide-lake-temple.jpg" alt="" fill sizes="520px" className="object-cover" />
              <div className="absolute inset-0 bg-gradient-to-t from-[var(--s-cream)] to-transparent" />
              <button
                onClick={onClose}
                aria-label="Close"
                className="absolute right-5 top-5 grid h-11 w-11 place-items-center rounded-full bg-[var(--s-cream)] text-[var(--s-ink)] shadow-md transition hover:rotate-90"
              >
                <X className="h-5 w-5" />
              </button>
            </div>
            <div className="-mt-10 px-8 pb-10">
              <p className="script -rotate-2 text-[2rem]">welcome aboard</p>
              {note && <p className="mb-4 mt-1 text-[15px] text-[var(--s-soft)]">{note}</p>}
              <div className="mt-3">{children}</div>
            </div>
          </motion.aside>
        </motion.div>
      )}
    </AnimatePresence>
  );
}
