"use client";

// Empty-state drawings: isometric line figures that answer the pointer
// (@lucasmarkes/hairline, MIT), coloured from the app's palette in desktop.css.
import { Basket, Loupe, Terrain } from "@lucasmarkes/hairline/react";

const frame = "line-figure !h-auto !w-52";

export function EmptyCartIllustration({ className = "" }: { className?: string }) {
  return <div className={`${className} ${frame}`}><Basket aria-label="An empty basket" /></div>;
}
export function NoDataIllustration({ className = "" }: { className?: string }) {
  return <div className={`${className} ${frame}`}><Loupe aria-label="A magnifying glass over a blank page" /></div>;
}
export function LocationSearchIllustration({ className = "" }: { className?: string }) {
  return <div className={`${className} ${frame}`}><Terrain aria-label="A small patch of land" /></div>;
}
