// supabase/functions/ai-chat/index.ts
// Deploy: Supabase Dashboard → Edge Functions → ai-chat → paste → Deploy
// Secret: GEMINI_API_KEY (aistudio.google.com থেকে ফ্রি key)
// ✅ imageUrl এলে ছবি fetch করে Gemini-কে inlineData হিসেবে পাঠায় — AI আসলে দেখে

const GEMINI_KEY = Deno.env.get("GEMINI_API_KEY");
const PRIMARY_MODEL = Deno.env.get("GEMINI_MODEL") || "gemini-3.8-flash";
const FALLBACK_MODELS = [
  PRIMARY_MODEL,
  "gemini-3.8-flash",
  "gemini-3.6-flash",
  "gemini-3.5-flash-lite",
];

async function buildParts(message: string, imageUrl?: string) {
  const parts: Record<string, unknown>[] = [];
  if (imageUrl) {
    try {
      const imgRes = await fetch(imageUrl);
      if (imgRes.ok) {
        const buf = new Uint8Array(await imgRes.arrayBuffer());
        if (buf.length < 5 * 1024 * 1024) {
          let bin = "";
          for (let i = 0; i < buf.length; i += 8192) {
            bin += String.fromCharCode(...buf.subarray(i, i + 8192));
          }
          parts.push({
            inlineData: {
              mimeType:
                imgRes.headers.get("content-type") || "image/jpeg",
              data: btoa(bin),
            },
          });
        }
      }
    } catch (_) { /* ছবি ফেল → শুধু টেক্সট */ }
  }
  parts.push({ text: message });
  return parts;
}

async function callGemini(
  model: string,
  parts: Record<string, unknown>[],
  system?: string
): Promise<string> {
  const url =
    `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${GEMINI_KEY}`;
  const res = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      contents: [{ parts }],
      ...(system ? { systemInstruction: { parts: [{ text: system }] } } : {}),
    }),
  });
  if (!res.ok) throw new Error(`gemini_${res.status}`);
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
    const { message, system, imageUrl } = await req.json();
    if (!message || typeof message !== "string") {
      return Response.json({ error: "bad_request" }, { status: 400 });
    }
    const parts = await buildParts(message, imageUrl);
    let lastError = "unknown";
    for (const model of FALLBACK_MODELS) {
      try {
        const reply = await callGemini(model, parts, system);
        return Response.json({ reply, engine: model });
      } catch (e) {
        lastError = String(e);
      }
    }
    return Response.json({ error: lastError }, { status: 502 });
  } catch (e) {
    return Response.json({ error: String(e) }, { status: 500 });
  }
});