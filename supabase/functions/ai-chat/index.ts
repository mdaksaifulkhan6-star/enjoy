// supabase/functions/ai-chat/index.ts
// Model: env GEMINI_MODEL (না থাকলে gemini-3.8-flash — বর্তমান stable, কোনো shutdown date নেই)
// Fail হলে নিজেই fallback chain-এ পরের মডেলে যায় — অ্যাপ কখনো ভাঙবে না

const GEMINI_KEY = Deno.env.get("GEMINI_API_KEY");
const PRIMARY_MODEL = Deno.env.get("GEMINI_MODEL") || "gemini-3.8-flash";

// ✅ Fallback chain (নতুন → পুরনো)
const FALLBACK_MODELS = [
  PRIMARY_MODEL,
  "gemini-3.8-flash",
  "gemini-3.6-flash",
  "gemini-3.5-flash-lite",
];

async function callGemini(
  model: string,
  message: string,
  system?: string
): Promise<string> {
  const url =
    `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${GEMINI_KEY}`;
  const res = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      contents: [{ parts: [{ text: message }] }],
      ...(system ? { systemInstruction: { parts: [{ text: system }] } } : {}),
      // ⚠️ temperature/top_p/top_k deprecated (Google, July 2026) — বাদ দেওয়া হয়েছে
    }),
  });
  if (!res.ok) {
    throw new Error(`gemini_${res.status}`);
  }
  const data = await res.json();
  const reply = data?.candidates?.[0]?.content?.parts?.[0]?.text;
  if (!reply) throw new Error("empty_reply");
  return reply;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Headers": "authorization, content-type",
      },
    });
  }
  try {
    if (!GEMINI_KEY) {
      return Response.json({ error: "no_key" }, { status: 501 });
    }
    const { message, system } = await req.json();
    if (!message || typeof message !== "string") {
      return Response.json({ error: "bad_request" }, { status: 400 });
    }

    // ✅ Fallback chain চেষ্টা করি
    let lastError = "unknown";
    for (const model of FALLBACK_MODELS) {
      try {
        const reply = await callGemini(model, message, system);
        return Response.json({ reply, engine: model });
      } catch (e) {
        lastError = String(e);
        // এই মডেল fail → পরেরটা চেষ্টা
      }
    }
    return Response.json({ error: lastError }, { status: 502 });
  } catch (e) {
    return Response.json({ error: String(e) }, { status: 500 });
  }
});