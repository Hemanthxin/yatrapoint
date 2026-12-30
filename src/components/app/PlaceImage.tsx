"use client";

import { useEffect, useState } from "react";
import { fallbackImageUrl } from "@/lib/place-images";
import { resolvePlaceImage } from "@/lib/actions/place-image";
import { photoAt, photoSrcSet } from "@/lib/photo-src";
import { Glyph, tileTone } from "@/components/app/Glyph";

// Shows a photo for a place, fast and reliably:
//   1. a stored image, else
//   2. an earthy tile with the category's line icon (INSTANT — no network).
//
// Cards deliberately do NOT hit an external image service: with hundreds of
// cards on screen, one request each to loremflickr/picsum made the whole app
// crawl. So a card with no stored image shows a clean gradient tile immediately.
// Detail heroes pass `preferWiki` to resolve a real, name-matched Wikipedia
// photo in the background and upgrade to it if found.
export function PlaceImage({
  name,
  storedSrc,
  hint,
  category,
  emoji,
  className = "",
  emojiClassName = "text-3xl",
  preferWiki = false,
  alwaysPhoto = false,
}: {
  name: string;
  storedSrc?: string | null;
  hint?: string;
  category?: string;
  emoji: string;
  // Kept for the call sites; tiles now take their colour from tileTone().
  gradient?: string;
  className?: string;
  emojiClassName?: string;
  preferWiki?: boolean;
  // With `preferWiki`: if no name-matched photo is found, show the neutral
  // fallback photo instead of leaving the gradient tile.
  alwaysPhoto?: boolean;
}) {
  // A stored image wins; otherwise show the gradient tile instantly (null src)
  // rather than fetching a slow external photo per card.
  const [src, setSrc] = useState<string | null>(storedSrc || null);
  // 0 = primary photo, 1 = neutral fallback, 2 = gradient tile.
  const [stage, setStage] = useState(0);

  // Adopt the new place when the props change.
  //
  // `src` is seeded from `storedSrc` ONCE, at mount. Whenever React reuses this
  // component instance for a DIFFERENT place — paging a catalogue grid is the
  // case that bites, since the grid renders the same number of cards in the
  // same positions — the initialiser does not run again, so the name and the
  // description updated while the photo stayed on the previous page's place.
  // It looked like a caching problem and cleared on refresh, because a refresh
  // remounts everything.
  useEffect(() => {
    setSrc(storedSrc || null);
    setStage(0);
  }, [storedSrc, name]);

  // Optional background upgrade to a name-matched Wikipedia photo (detail pages).
  useEffect(() => {
    if (storedSrc || !preferWiki) return;
    let alive = true;
    resolvePlaceImage(name, hint)
      .then((url) => {
        if (!alive) return;
        if (url) {
          setSrc(url);
          setStage(0);
        } else if (alwaysPhoto) {
          setSrc(fallbackImageUrl(name));
          setStage(1);
        }
      })
      .catch(() => {
        if (alive && alwaysPhoto) {
          setSrc(fallbackImageUrl(name));
          setStage(1);
        }
      });
    return () => {
      alive = false;
    };
  }, [name, hint, storedSrc, preferWiki, alwaysPhoto]);

  function onError() {
    if (stage === 0) {
      setStage(1);
      setSrc(fallbackImageUrl(name));
    } else {
      setStage(2);
      setSrc(null);
    }
  }

  if (!src) {
    return (
      <div
        className={`place-tile grid place-items-center text-white/70 ${emojiClassName} ${className}`}
        style={{ backgroundColor: tileTone(emoji) }}
      >
        <Glyph e={emoji} className="!h-[0.9em] !w-[0.9em] [stroke-width:1.1]" />
      </div>
    );
  }

  return (
    // eslint-disable-next-line @next/next/no-img-element
    <img
      key={src}
      src={photoAt(src, 960)}
      srcSet={photoSrcSet(src)}
      sizes="(max-width: 1023px) 50vw, 25vw"
      alt={name}
      loading="lazy"
      decoding="async"
      onError={onError}
      className={`object-cover ${className}`}
    />
  );
}
