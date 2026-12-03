import {
  ArrowDown, ArrowLeft, ArrowRight, ArrowUp, Beer, Bike, CalendarDays, Car, CarFront, CarTaxiFront, Castle,
  Bus, Camera, Church, Clapperboard, Coffee, Compass, Crown, Droplets, FerrisWheel, Globe, Heart, Landmark, Luggage, MapPin,
  MoonStar, Mountain, MountainSnow, PawPrint, Ruler, ShoppingBag, ShoppingBasket, Star, Sunrise, Tag, ThumbsDown, ThumbsUp,
  Trees, Truck, Umbrella, Users, UtensilsCrossed, Wallet, type LucideIcon,
} from "lucide-react";

// One line-icon set for every category, vehicle and place type. The data still
// names its icon with an emoji (it is also used in plain text, e.g. shared
// messages); the interface draws the matching line icon, so it looks the same
// on every phone and takes the colour of the text around it.
const ICONS: Record<string, LucideIcon> = {
  "🛕": Landmark, "🏛": Landmark, "🛐": Landmark, "🕌": MoonStar, "⛪": Church, "🏯": Castle, "🏰": Castle,
  "🏔": MountainSnow, "⛰": Mountain, "🏖": Umbrella, "🐅": PawPrint, "🦁": PawPrint, "🦌": PawPrint,
  "🌳": Trees, "🌿": Trees, "🌷": Trees, "💧": Droplets, "🏞": Droplets, "🌄": Sunrise,
  "🍽": UtensilsCrossed, "🍔": UtensilsCrossed, "☕": Coffee, "🍻": Beer, "🍺": Beer, "🍸": Beer,
  "🛍": ShoppingBag, "🛒": ShoppingBasket, "🧺": ShoppingBasket, "🎬": Clapperboard, "🎭": Clapperboard,
  "🎢": FerrisWheel, "🎡": FerrisWheel, "🌐": Globe, "🧭": Compass, "📍": MapPin, "🧳": Luggage,
  "🏍": Bike, "🚗": Car, "🚘": CarFront, "🚙": Truck, "🚕": CarTaxiFront,
  "💰": Wallet, "📅": CalendarDays, "🗓": CalendarDays, "👥": Users, "👑": Crown,
  "📸": Camera, "❤": Heart, "📏": Ruler, "🏷": Tag, "🚌": Bus,
  "👍": ThumbsUp, "👎": ThumbsDown, "⭐": Star,
  "⬆": ArrowUp, "➡": ArrowRight, "⬇": ArrowDown, "⬅": ArrowLeft,
};

// The emoji without its invisible "draw me in colour" mark, which is optional.
const plain = (e: string) => e.replace(/️/g, "");

/** Sized by the text around it (1em) unless a class says otherwise. */
export function Glyph({ e, className = "" }: { e?: string | null; className?: string }) {
  if (!e) return null;
  const Icon = ICONS[plain(e)];
  if (!Icon) return <span className={className}>{e}</span>;
  return <Icon aria-hidden strokeWidth={1.75} className={`inline-block h-[1.15em] w-[1.15em] shrink-0 align-[-0.2em] ${className}`} />;
}

// Deep, earthy tiles from the app's own palette for places without a photo.
const TONES: [string, string][] = [
  ["🛕🛐🕌⛪", "#7d4522"],
  ["🏯🏰🏛", "#5d4a37"],
  ["🏖💧🏞", "#23565b"],
  ["🍽🍔☕🍻🍺🍸", "#8a4a2b"],
  ["🐅🦁🦌🌳🌿🌷", "#45562a"],
  ["🛍🛒🧺🎬🎭🎢🎡", "#4b4a5c"],
];
export function tileTone(e: string): string {
  return TONES.find(([set]) => set.includes(plain(e)))?.[1] ?? "#1b4a39";
}
