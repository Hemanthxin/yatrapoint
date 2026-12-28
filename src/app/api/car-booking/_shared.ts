import { z } from "zod";
import { SOURCE_KINDS } from "@/lib/carbooking/sources";

export const sourceSchema = z.object({
  kind: z.enum(SOURCE_KINDS),
  ref: z.string().max(140).nullish(),
  title: z.string().max(200).optional(),
  summary: z.string().max(2000).nullish(),
  km: z.number().optional(),
  days: z.number().optional(),
  hours: z.number().optional(),
});
