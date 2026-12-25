const SITE_ORIGIN = "https://atlas-global-platform.pages.dev";

function response(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      "content-type": "application/json; charset=utf-8",
      "cache-control": "no-store",
      "access-control-allow-origin": SITE_ORIGIN
    }
  });
}

export async function onRequestOptions({ request }) {
  const origin = request.headers.get("Origin") || "";
  if (origin && origin !== SITE_ORIGIN) return new Response(null, { status: 403 });
  return new Response(null, {
    status: 204,
    headers: {
      "access-control-allow-origin": SITE_ORIGIN,
      "access-control-allow-methods": "GET, OPTIONS",
      "access-control-allow-headers": "Content-Type",
      "access-control-max-age": "86400"
    }
  });
}

export async function onRequestGet({ request, env }) {
  const origin = request.headers.get("Origin") || "";
  if (origin && origin !== SITE_ORIGIN) return response({ error: "Origin not allowed." }, 403);

  const url = new URL(request.url);
  const query = (url.searchParams.get("q") || "").trim();
  if (query.length < 2) return response({ error: "Enter at least two characters." }, 400);
  if (query.length > 200) return response({ error: "Search query is too long." }, 400);

  const apiKey = env.FIRECRAWL_API_KEY;
  if (!apiKey) return response({ error: "Global search setup is incomplete: add FIRECRAWL_API_KEY as a Cloudflare Pages secret." , setupRequired: true }, 503);

  try {
    const upstream = await fetch("https://api.firecrawl.dev/v2/search", {
      method: "POST",
      headers: { "Authorization": "Bearer " + apiKey, "Content-Type": "application/json" },
      body: JSON.stringify({ query, limit: 10, sources: [{ type: "web" }] })
    });
    if (!upstream.ok) return response({ error: "Global search provider is temporarily unavailable." }, 502);

    const data = await upstream.json();
    const rows = Array.isArray(data.data?.web) ? data.data.web : [];
    const results = rows.slice(0, 10).map(item => ({
      title: String(item.title || "Untitled result").slice(0, 240),
      snippet: String(item.description || "").slice(0, 650),
      url: String(item.url || "")
    })).filter(item => /^https?:\/\//i.test(item.url));

    return response({ engine: "ATLAS 3.O Global Search", query, count: results.length, results });
  } catch {
    return response({ error: "ATLAS global search is temporarily unavailable. Please try again." }, 502);
  }
}
