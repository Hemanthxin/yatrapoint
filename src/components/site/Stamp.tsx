import { Compass } from "lucide-react";

/** Round "passport stamp": circular lettering that spins slowly around a compass. */
export function Stamp({ id, text = "EXPLORE · INDIA · WITH · SAAFERA ·", size = "h-36 w-36" }: { id: string; text?: string; size?: string }) {
  return (
    <div className={`relative grid ${size} place-items-center rounded-full bg-[var(--s-forest)] text-[var(--s-cream)] shadow-xl`}>
      <svg viewBox="0 0 100 100" className="stamp-spin absolute inset-0 h-full w-full" aria-hidden>
        <defs>
          <path id={id} d="M50 50 m-38 0 a38 38 0 1 1 76 0 a38 38 0 1 1 -76 0" />
        </defs>
        <text fontSize="8.6" letterSpacing="2.6" fill="currentColor" fontWeight="600">
          <textPath href={`#${id}`}>{text}</textPath>
        </text>
      </svg>
      <span className="grid h-[38%] w-[38%] place-items-center rounded-full bg-[var(--s-terra)]">
        <Compass className="h-1/2 w-1/2" />
      </span>
    </div>
  );
}
