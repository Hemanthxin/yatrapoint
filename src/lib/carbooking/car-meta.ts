// What a traveller sees about each car type besides the price: a photo, a
// filter group, luggage and a few honest highlights. Prices live in rates.ts.
//
// Photos are Saafera's own studio shots on white. They show the model, not
// the exact car that arrives.

export type CarGroup = "Hatchback" | "Sedan" | "SUV" | "Luxury";

export interface CarMeta {
  photo: string;
  group: CarGroup;
  /** Shown after the label, e.g. "Ertiga (Compact SUV)". */
  tag?: string;
  bags: number;
  ac: string;
  features: string[];
}

export const CAR_GROUPS: CarGroup[] = ["Hatchback", "Sedan", "SUV", "Luxury"];

export const CAR_META: Record<string, CarMeta> = {
  hatchback: {
    photo: "/car-photos/hatchback.jpg",
    group: "Hatchback",
    bags: 2,
    ac: "AC",
    features: ["Trusted driver", "Free cancellation", "Pay after trip"],
  },
  sedan: {
    photo: "/car-photos/sedan.jpg",
    group: "Sedan",
    bags: 3,
    ac: "AC",
    features: ["Bigger boot", "Smooth highway ride", "Free cancellation"],
  },
  ertiga: {
    photo: "/car-photos/ertiga.jpg",
    group: "SUV",
    tag: "Compact SUV",
    bags: 3,
    ac: "Rear AC vents",
    features: ["Ideal for families", "Comfortable third row"],
  },
  innova: {
    photo: "/car-photos/innova.jpg",
    group: "SUV",
    bags: 4,
    ac: "Rear AC",
    features: ["Most popular for groups", "Roomy for long drives"],
  },
  crysta: {
    photo: "/car-photos/crysta.jpg",
    group: "Luxury",
    tag: "Premium SUV",
    bags: 4,
    ac: "Rear AC",
    features: ["Premium comfort", "Best for long trips", "Top choice"],
  },
};

export const carMeta = (carType: string): CarMeta | undefined => CAR_META[carType];
