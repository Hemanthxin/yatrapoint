import { NextRequest, NextResponse } from "next/server";
import { auth } from "@/auth";
import { answerAssistantQuestion } from "@/lib/ai/saafera-assistant";
import { writeReplyWithClaude, type ChatTurn } from "@/lib/ai/claude-reply";

export const runtime = "nodejs";
// Room for a database lookup plus the optional Claude reply.
export const maxDuration = 60;

interface IncomingMessage {
  role?: unknown;
  content?: unknown;
}

// Facts always come from Saafera itself: a hard-coded, accurate description of
// the app plus real rows from the `places` table (@/lib/ai/saafera-assistant).
// When ANTHROPIC_API_KEY is set, Claude then words the reply from that lookup
// and the conversation so far (@/lib/ai/claude-reply); without it, or if the
// call fails, the engine's own answer is sent as-is.
export async function POST(req: NextRequest) {
  let raw: {
    messages?: IncomingMessage[];
    location?: { lat?: unknown; lng?: unknown } | null;
    contextPlace?: unknown;
  };
  try {
    raw = await req.json();
  } catch {
    return NextResponse.json({ error: "Invalid JSON" }, { status: 400 });
  }

  const incoming = Array.isArray(raw.messages) ? raw.messages : [];
  const lastUser = [...incoming]
    .reverse()
    .find((m): m is { role: "user"; content: string } => m?.role === "user" && typeof m?.content === "string");

  if (!lastUser || !lastUser.content.trim()) {
    return NextResponse.json({ error: "No question to answer." }, { status: 400 });
  }

  const lat = raw.location?.lat;
  const lng = raw.location?.lng;
  const origin = typeof lat === "number" && typeof lng === "number" && Number.isFinite(lat) && Number.isFinite(lng)
    ? { lat, lng }
    : null;
  const contextPlace = typeof raw.contextPlace === "string" && raw.contextPlace.trim() ? raw.contextPlace.trim() : null;

  const session = await auth();
  const question = lastUser.content.slice(0, 2000);
  const result = await answerAssistantQuestion(question, {
    userId: session?.user?.id ?? null,
    origin,
    contextPlace,
  });

  // Everything before the current question, oldest first.
  const lastUserIdx = incoming.lastIndexOf(lastUser);
  const history: ChatTurn[] = incoming
    .slice(0, lastUserIdx)
    .filter(
      (m): m is ChatTurn =>
        (m?.role === "user" || m?.role === "assistant") && typeof m?.content === "string"
    );

  const written = await writeReplyWithClaude({
    question,
    history,
    lookup: result.reply,
    locationKnown: origin != null,
  });

  return NextResponse.json(written ? { ...result, reply: written } : result);
}
