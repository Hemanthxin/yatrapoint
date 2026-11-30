import { SiteShell } from "@/components/site/SiteShell";

// Frame for the legal pages when nobody is signed in — they must be readable
// before anyone has an account (and Google Play links to them). Uses the same
// header/footer as the rest of the public website. Signed-in visitors still
// get the normal app shell around the same content.
export function PublicInfoShell({ children }: { children: React.ReactNode }) {
  return (
    <SiteShell>
      <div className="px-4 py-12 md:py-16">{children}</div>
    </SiteShell>
  );
}
