import { redirect } from "next/navigation";

// Community has been retired; its place in the app is now Car bookings.
export default function CommunityLayout(): never {
  redirect("/cars");
}
