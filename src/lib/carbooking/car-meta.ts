// What a traveller sees about each car type besides the price: a photo, a
// filter group, luggage and a few honest highlights. Prices live in rates.ts.
//
// Photos are from Wikimedia Commons and must keep their credit line
// (CC BY / CC BY-SA). They show the model, not the exact car that arrives.

export type CarGroup = "Hatchback" | "Sedan" | "SUV" | "Luxury";

export interface CarMeta {
  photo: string;
  group: CarGroup;
  /** Shown after the label, e.g. "Ertiga (Compact SUV)". */
  tag?: string;
  bags: number;
  ac: string;
  features: string[];
  credit: { author: string; licence: string; url: string };
}

export const CAR_GROUPS: CarGroup[] = ["Hatchback", "Sedan", "SUV", "Luxury"];

export const CAR_META: Record<string, CarMeta> = {
  hatchback: {
    photo: "/car-photos/hatchback.jpg",
    group: "Hatchback",
    bags: 2,
    ac: "AC",
    features: ["Trusted driver", "Free cancellation", "Pay after trip"],
    credit: { author: "Vauxford", licence: "CC BY-SA 4.0", url: "https://commons.wikimedia.org/wiki/File:2017_Suzuki_Swift_SZ-L_1.2_Front.jpg" },
  },
  sedan: {
    photo: "/car-photos/sedan.jpg",
    group: "Sedan",
    bags: 3,
    ac: "AC",
    features: ["Bigger boot", "Smooth highway ride", "Free cancellation"],
    credit: { author: "Biswarup Ganguly", licence: "CC BY 3.0", url: "https://commons.wikimedia.org/wiki/File:Maruti_Suzuki_Dzire_VXi_VVT_(front).JPG" },
  },
  ertiga: {
    photo: "/car-photos/ertiga.jpg",
    group: "SUV",
    tag: "Compact SUV",
    bags: 3,
    ac: "Rear AC vents",
    features: ["Ideal for families", "Comfortable third row"],
    credit: { author: "Alex Neman", licence: "CC BY-SA 4.0", url: "https://commons.wikimedia.org/wiki/File:2018_Suzuki_Ertiga_GX_(front),_Batu_City.jpg" },
  },
  innova: {
    photo: "/car-photos/innova.jpg",
    group: "SUV",
    bags: 4,
    ac: "Rear AC",
    features: ["Most popular for groups", "Roomy for long drives"],
    credit: { author: "EurovisionNim", licence: "CC BY-SA 4.0", url: "https://commons.wikimedia.org/wiki/File:2014_Toyota_Innova_(TGN40)_wagon_(2015-12-23).jpg" },
  },
  crysta: {
    photo: "/car-photos/crysta.jpg",
    group: "Luxury",
    tag: "Premium SUV",
    bags: 4,
    ac: "Rear AC",
    features: ["Premium comfort", "Best for long trips", "Top choice"],
    credit: { author: "Premnath Kudva", licence: "CC BY-SA 4.0", url: "https://commons.wikimedia.org/wiki/File:Toyota_Innova_Crysta_2.4_Z_front_right.jpg" },
  },
};

export const carMeta = (carType: string): CarMeta | undefined => CAR_META[carType];
