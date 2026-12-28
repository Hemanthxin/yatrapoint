const inr = (n: number) => "₹" + n.toLocaleString("en-IN");

export type PriceLine = { label: string; amount: number };

/** How a car total is made up. Lines carry amounts only, never a per-km rate. */
export function PriceBreakdown({ lines, total, saved, className = "" }: { lines: PriceLine[]; total: number; saved?: number | null; className?: string }) {
  return (
    <div className={`rounded-2xl bg-[color:var(--surface-2,#f1e9d9)] p-3 text-sm ${className}`}>
      {lines.map((l) => (
        <div key={l.label} className="flex justify-between gap-3 py-0.5 text-[color:var(--text-soft,#4a564f)]">
          <span>{l.label}</span>
          <span className="font-semibold tabular-nums">{inr(l.amount)}</span>
        </div>
      ))}
      <div className="flex justify-between gap-3 py-0.5 text-[color:var(--muted,#7a857e)]">
        <span>Toll, permit &amp; parking</span>
        <span>at actuals</span>
      </div>
      <div className="mt-1.5 flex justify-between gap-3 border-t border-[color:var(--border,#e2d7c3)] pt-1.5 font-extrabold text-[color:var(--text,#17211c)]">
        <span>Total</span>
        <span className="tabular-nums">{inr(total)}</span>
      </div>
      {saved ? <p className="mt-1 text-xs font-bold text-emerald-600">You save {inr(saved)} compared with usual cab prices</p> : null}
    </div>
  );
}
