"use client";

import { useEffect, useRef } from "react";
import { haversineKm, type LatLng } from "@/lib/geo";
import { useLocation } from "./LocationContext";

// The traveller's position for "near me" lists: followed live while the screen
// is open, but only handed on once they have really moved (150 m), so GPS
// jitter doesn't refetch everything every second. Rounding the coordinates was
// not enough — a 1 km grid is far too coarse for a 2 km radius.
const MIN_MOVE_KM = 0.15;

export function useLiveCoords() {
  const { coords, status, source, startWatch, stopWatch } = useLocation();
  // Without a real fix `coords` is the Bengaluru placeholder, never "near you".
  const located = status === "granted";
  const follow = located && source === "device"; // a hand-picked spot stays put

  useEffect(() => {
    if (!follow) return;
    startWatch();
    return stopWatch;
  }, [follow, startWatch, stopWatch]);

  const settled = useRef<LatLng>(coords);
  if (haversineKm(settled.current, coords) >= MIN_MOVE_KM) settled.current = coords;

  return { coords: settled.current, located, status };
}
