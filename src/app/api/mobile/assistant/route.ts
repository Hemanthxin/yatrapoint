import { answerAssistantQuestion } from "@/lib/ai/saafera-assistant";
import { writeReplyWithClaude, type ChatTurn } from "@/lib/ai/claude-reply";
import { mobileUserFromRequest } from "@/lib/mobile/token";
import { fail, ok, readJson } from "@/lib/mobile/http";

export const runtime = "nodejs";
export const maxDuration = 60;

// Same assistant as /api/assistant/chat, signed in with the app's token.
// Body: { messages: [{ role: "user" | "assistant", content }], location?: { lat, lng } }
export async function POST(req: Request) {
  const raw = await readJson<{ messages?: unknown[]; location?: { lat?: unknown; lng?: unknown } | null; contextPlace?: unknown }>(req);
  const turns: ChatTurn[] = (Array.isArray(raw?.messages) ? raw!.messages : [])
    .filter((m): m is ChatTurn => {
      const t = m as ChatTurn | null;
      return !!t && (t.role === "user" || t.role === "assistant") && typeof t.content === "string";
    })
    .slice(-20);
  const last = turns[turns.length - 1];
  if (!last || last.role !== "user" || !last.content.trim()) return fail("No question to answer.");

  const lat = raw?.location?.lat;
  const lng = raw?.location?.lng;
  const origin = typeof lat === "number" && typeof lng === "number" && Number.isFinite(lat) && Number.isFinite(lng) ? { lat, lng } : null;

  const user = await mobileUserFromRequest(req);
  const question = last.content.slice(0, 2000);
  const contextPlace = typeof raw?.contextPlace === "string" && raw.contextPlace.trim() ? raw.contextPlace.trim().slice(0, 200) : null;
  const result = await answerAssistantQuestion(question, { userId: user?.id ?? null, origin, contextPlace });
  const written = await writeReplyWithClaude({
    question,
    history: turns.slice(0, -1),
    lookup: result.reply,
    locationKnown: origin != null,
  });
  return ok({ reply: written ?? result.reply, place: result.place, suggestions: result.suggestions });
}
