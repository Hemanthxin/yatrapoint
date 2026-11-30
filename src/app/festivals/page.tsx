import { redirect } from "next/navigation";

// The Festivals & Events section was removed from the app. The route stays so
// old links, bookmarks and shared URLs land somewhere useful instead of a 404.
export default function FestivalsPage() {
  redirect("/dashboard");
}
