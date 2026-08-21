// A minimal relay between the app and the Claude Messages API.
//
// Why this exists: an API key inside an iOS app is readable by anyone who
// unzips the .ipa. The app therefore holds no key. It posts the request body to
// this relay, the relay adds the key, and the answer comes back untouched.
//
//   ANTHROPIC_API_KEY=sk-ant-... node relay/server.js
//   # then in the app: Settings > Planning > https://your-host/plan
//
// No dependencies, Node 18 or newer.

const http = require("node:http");

const API_KEY = process.env.ANTHROPIC_API_KEY;
const PORT = Number(process.env.PORT || 8787);
const UPSTREAM = "https://api.anthropic.com/v1/messages";

// The app is the only client, so the relay refuses anything that does not look
// like the request it sends. This keeps the key from becoming a free proxy.
const ALLOWED_MODELS = new Set(["claude-opus-5"]);
const MAX_BODY_BYTES = 64 * 1024;

if (!API_KEY) {
  console.error("Set ANTHROPIC_API_KEY before starting the relay.");
  process.exit(1);
}

const server = http.createServer((req, res) => {
  if (req.method !== "POST" || !req.url.startsWith("/plan")) {
    res.writeHead(404).end();
    return;
  }

  let size = 0;
  const chunks = [];
  req.on("data", (chunk) => {
    size += chunk.length;
    if (size > MAX_BODY_BYTES) {
      res.writeHead(413, { "content-type": "application/json" });
      res.end(JSON.stringify({ error: { message: "Request too large." } }));
      req.destroy();
      return;
    }
    chunks.push(chunk);
  });

  req.on("end", async () => {
    if (res.writableEnded) return;
    let body;
    try {
      body = JSON.parse(Buffer.concat(chunks).toString("utf8"));
    } catch {
      res.writeHead(400, { "content-type": "application/json" });
      res.end(JSON.stringify({ error: { message: "Body was not JSON." } }));
      return;
    }

    if (!ALLOWED_MODELS.has(body.model) || !Array.isArray(body.messages)) {
      res.writeHead(400, { "content-type": "application/json" });
      res.end(JSON.stringify({ error: { message: "Unexpected request shape." } }));
      return;
    }

    try {
      const upstream = await fetch(UPSTREAM, {
        method: "POST",
        headers: {
          "content-type": "application/json",
          "x-api-key": API_KEY,
          "anthropic-version": "2023-06-01",
        },
        body: JSON.stringify(body),
      });
      const text = await upstream.text();
      res.writeHead(upstream.status, { "content-type": "application/json" });
      res.end(text);
    } catch (error) {
      res.writeHead(502, { "content-type": "application/json" });
      res.end(JSON.stringify({ error: { message: String(error) } }));
    }
  });
});

server.listen(PORT, () => {
  console.log(`FoodLens relay on http://localhost:${PORT}/plan`);
});
