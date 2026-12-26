const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json"
};

const respond = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), { status, headers: corsHeaders });

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return respond(405, { error: "Method not allowed." });
  }

  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) {
    return respond(503, { error: "The Gemini API key is not configured." });
  }
  const projectUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!projectUrl || !serviceRoleKey) {
    return respond(503, { error: "The server-side rate limiter is not configured." });
  }

  let body: { question?: unknown; portfolioContext?: unknown };
  try {
    body = await request.json();
  } catch {
    return respond(400, { error: "Request body must be valid JSON." });
  }

  const question = typeof body.question === "string" ? body.question.trim() : "";
  const portfolioContext = typeof body.portfolioContext === "string" ? body.portfolioContext.slice(0, 1800) : "";
  if (!question || question.length > 1500) {
    return respond(400, { error: "Question must be between 1 and 1,500 characters." });
  }

  const sourceIp = request.headers.get("cf-connecting-ip")
    || request.headers.get("x-forwarded-for")?.split(",")[0].trim();
  if (!sourceIp) {
    return respond(503, { error: "The request could not be rate-limited." });
  }
  const hmacKey = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(serviceRoleKey),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"]
  );
  const digest = await crypto.subtle.sign("HMAC", hmacKey, new TextEncoder().encode(sourceIp));
  const ipHash = Array.from(new Uint8Array(digest), (byte) => byte.toString(16).padStart(2, "0")).join("");
  let quotaResponse: Response;
  try {
    quotaResponse = await fetch(`${projectUrl}/rest/v1/rpc/consume_portfolio_ai_quota`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "apikey": serviceRoleKey,
        "Authorization": `Bearer ${serviceRoleKey}`
      },
      body: JSON.stringify({ p_ip_hash: ipHash })
    });
  } catch (error) {
    console.error("Could not check AI request quota:", error);
    return respond(503, { error: "The AI request limit could not be checked." });
  }
  if (!quotaResponse.ok) {
    console.error("AI quota check failed with status:", quotaResponse.status);
    return respond(503, { error: "The AI request limit could not be checked." });
  }
  if (await quotaResponse.json() !== true) {
    return respond(429, { error: "This network has reached its AI request limit. Please try again later." });
  }

  let googleResponse: Response;
  try {
    googleResponse = await fetch(
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent",
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-goog-api-key": apiKey
        },
        body: JSON.stringify({
          system_instruction: {
            parts: [{
              text: "You are a concise, friendly assistant for a personal portfolio website. Answer questions about the portfolio using only the supplied public context. If the context does not contain the answer, say that you do not know and suggest contacting Sooraj. Do not claim to be Sooraj."
            }]
          },
          contents: [{
            role: "user",
            parts: [{ text: `Public portfolio context:\n${portfolioContext}\n\nVisitor question:\n${question}` }]
          }],
          generationConfig: { maxOutputTokens: 220, temperature: 0.5 }
        })
      }
    );
  } catch (error) {
    console.error("Could not reach Gemini:", error);
    return respond(502, { error: "The AI provider could not be reached." });
  }

  if (!googleResponse.ok) {
    console.error("Gemini request failed with status:", googleResponse.status);
    return respond(502, { error: "The AI provider returned an error." });
  }

  const result = await googleResponse.json();
  const answer = result.candidates?.[0]?.content?.parts
    ?.map((part: { text?: string }) => part.text || "")
    .join("")
    .trim();
  if (!answer) {
    return respond(502, { error: "The AI provider returned no answer." });
  }
  return respond(200, { answer });
});
